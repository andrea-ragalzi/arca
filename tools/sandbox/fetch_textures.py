"""Fetch the VIS-01 laboratory PBR sets (CC0) and derive Godot-ready maps.

Sources: ambientCG (https://ambientcg.com) and Poly Haven (https://polyhaven.com),
both CC0. Raw downloads stay in ignored `.artifacts/vis-01/downloads/<asset>/`.
Only the derived maps are written to `arca/sandbox/lab/textures/<name>/`:

    albedo.jpg   sRGB colour
    normal.png   OpenGL (Y+) tangent normal, as Godot expects
    orm.png      R = ambient occlusion, G = roughness, B = metallic
    height.png   displacement (optional, used for height blending)
    opacity.png  alpha mask (optional)

Usage (from the ARCA root, needs ffmpeg):
    python3 -I tools/sandbox/fetch_textures.py [--force]
"""

import json
import shutil
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOWNLOADS = ROOT / ".artifacts/vis-01/downloads"
OUTPUT = ROOT / "arca/sandbox/lab/textures"
AGENT = {"User-Agent": "arca-texture-fetch/1.0"}
# mergeplanes needs identical aspect, time base and timestamps on every plane.
SYNC = "setsar=1,settb=AVTB,setpts=0"

# name, source, asset id, resolution, role
MANIFEST = [
	("lab_floor", "polyhaven", "floor_tiles_06", "2k", "Laboratory checker floor (hero)"),
	("lab_wall_tiles", "polyhaven", "long_white_tiles", "2k", "Clinical wall tiles (hero)"),
	("lab_plaster", "ambientcg", "Plaster001", "1k", "Upper walls"),
	("panel_blue", "polyhaven", "blue_metal_plate", "1k", "Industrial blue enamel panels"),
	("ceiling_concrete", "polyhaven", "concrete_wall_008", "1k", "Soffit and service void"),
	("rust", "ambientcg", "Rust009", "1k", "Weathering layer"),
	("corridor_floor", "ambientcg", "DiamondPlate008A", "2k", "Service corridor floor (hero)"),
	("grating", "ambientcg", "MetalWalkway010", "1k", "Sump grating with opacity"),
	("corridor_wall", "polyhaven", "dirty_concrete", "1k", "Service corridor walls"),
	("leak_streaks", "ambientcg", "Leaking012A", "1k", "Water streak overlay"),
	("imperfections", "ambientcg", "SurfaceImperfections017", "1k", "Roughness smudges for glass and wet film"),
]


def fetch(url: str, target: Path) -> None:
	request = urllib.request.Request(url, headers=AGENT)
	with urllib.request.urlopen(request, timeout=120) as response, target.open("wb") as handle:
		shutil.copyfileobj(response, handle)


def ffmpeg(*args: str) -> None:
	subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *args], check=True)


def pack_orm(ao: Path | None, rough: Path, metal: Path | None, target: Path, size: int) -> None:
	"""Pack three greyscale maps into RGB (gbrp plane order is G, B, R)."""
	inputs: list[str] = []
	chains: list[str] = []
	for path, fallback, label in ((ao, 255, "a"), (rough, 128, "r"), (metal, 0, "m")):
		if path is None:
			# A single-frame constant plane; an endless lavfi input would stall frame sync.
			chains.append(f"nullsrc=s={size}x{size}:d=0.04,format=gray,geq=lum={fallback},{SYNC}[{label}]")
		else:
			chains.append(f"[{len(inputs) // 2}:v]scale={size}:{size},format=gray,{SYNC}[{label}]")
			inputs.extend(["-i", str(path)])
	graph = ";".join(chains) + ";[r][m][a]mergeplanes=0x001020:gbrp[out]"
	ffmpeg(*inputs, "-filter_complex", graph, "-map", "[out]", "-frames:v", "1", "-update", "1", str(target))


def pack_cutout(albedo: Path, opacity: Path, target: Path, size: int) -> None:
	graph = (
		f"[0:v]scale={size}:{size},format=rgb24,{SYNC}[rgb];"
		f"[1:v]scale={size}:{size},format=gray,{SYNC}[alpha];[rgb][alpha]alphamerge"
	)
	ffmpeg("-i", str(albedo), "-i", str(opacity), "-filter_complex", graph,
		"-frames:v", "1", "-update", "1", str(target))


def polyhaven(asset: str, resolution: str, raw: Path) -> dict[str, Path]:
	request = urllib.request.Request(f"https://api.polyhaven.com/files/{asset}", headers=AGENT)
	files = json.load(urllib.request.urlopen(request, timeout=60))
	wanted = {"albedo": "Diffuse", "normal": "nor_gl", "rough": "Rough", "ao": "AO", "height": "Displacement"}
	result: dict[str, Path] = {}
	for key, label in wanted.items():
		entry = files.get(label, {}).get(resolution, {})
		url = entry.get("jpg", entry.get("png", {})).get("url")
		if not url:
			continue
		target = raw / Path(url).name
		if not target.exists():
			fetch(url, target)
		result[key] = target
	metal = files.get("Metal", {}).get(resolution, {})
	if metal:
		url = metal.get("jpg", metal.get("png", {})).get("url")
		target = raw / Path(url).name
		if not target.exists():
			fetch(url, target)
		result["metal"] = target
	return result


def ambientcg(asset: str, resolution: str, raw: Path) -> dict[str, Path]:
	archive = raw / f"{asset}_{resolution.upper()}-JPG.zip"
	if not archive.exists():
		fetch(f"https://ambientcg.com/get?file={archive.name}", archive)
	with zipfile.ZipFile(archive) as bundle:
		for member in bundle.namelist():
			# Refuse paths that would escape the download directory.
			if Path(member).is_absolute() or ".." in Path(member).parts:
				raise RuntimeError(f"Unsafe archive member {member}")
		bundle.extractall(raw)
	suffixes = {
		"albedo": "_Color.jpg", "normal": "_NormalGL.jpg", "rough": "_Roughness.jpg",
		"ao": "_AmbientOcclusion.jpg", "metal": "_Metalness.jpg", "height": "_Displacement.jpg",
		"opacity": "_Opacity.jpg",
	}
	result: dict[str, Path] = {}
	for key, suffix in suffixes.items():
		matches = sorted(raw.glob(f"*{suffix}"))
		if matches:
			result[key] = matches[0]
	return result


def main() -> int:
	force = "--force" in sys.argv
	if shutil.which("ffmpeg") is None:
		print("ffmpeg is required", file=sys.stderr)
		return 1
	for name, source, asset, resolution, _role in MANIFEST:
		out = OUTPUT / name
		if out.exists() and not force:
			print(f"keep {name}")
			continue
		raw = DOWNLOADS / asset
		raw.mkdir(parents=True, exist_ok=True)
		maps = polyhaven(asset, resolution, raw) if source == "polyhaven" else ambientcg(asset, resolution, raw)
		size = 2048 if resolution == "2k" else 1024
		out.mkdir(parents=True, exist_ok=True)
		if "albedo" in maps:
			ffmpeg("-i", str(maps["albedo"]), "-vf", f"scale={size}:{size}", "-q:v", "2", str(out / "albedo.jpg"))
		if "normal" in maps:
			ffmpeg("-i", str(maps["normal"]), "-vf", f"scale={size}:{size}", str(out / "normal.png"))
		if "rough" in maps:
			pack_orm(maps.get("ao"), maps["rough"], maps.get("metal"), out / "orm.png", size)
		if "height" in maps:
			ffmpeg("-i", str(maps["height"]), "-vf", f"scale={size // 2}:{size // 2},format=gray", str(out / "height.png"))
		if "opacity" in maps:
			ffmpeg("-i", str(maps["opacity"]), "-vf", f"scale={size}:{size},format=gray", str(out / "opacity.png"))
			pack_cutout(maps["albedo"], maps["opacity"], out / "albedo_cutout.png", size)
		print(f"wrote {name} from {source}:{asset} at {resolution}: {sorted(maps)}")
	return 0


if __name__ == "__main__":
	sys.exit(main())
