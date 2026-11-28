"""Bake the EX-07 station cues from the credited ARCA audio library."""

from hashlib import sha256
from pathlib import Path
import struct
import subprocess
import wave

AUDIO = Path(__file__).resolve().parents[2] / "audio"
OUTPUT = AUDIO / "troodon"
RATE = 48000
PEAK = 29000
METAL = "regina/impact_metal.wav"
WALL = "regina/impact_wall.wav"
BREATH = "raptor/breath_01.wav"
HUM = "env/equipment_hum.wav"
DRIP = "env/condensate.wav"


def decode(source, speed, highpass, lowpass, *, start=0, length=0):
    filters = (
        f"aresample={RATE},asetrate={round(RATE * speed)},aresample={RATE},"
        f"highpass=f={highpass},lowpass=f={lowpass}"
    )
    trim = ["-t", str(length)] if length else []
    raw = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-ss", str(start),
        "-i", str(AUDIO / source), *trim, "-ac", "1", "-af", filters,
        "-c:a", "pcm_f32le", "-f", "f32le", "-",
    ])
    return [frame[0] for frame in struct.iter_unpack("<f", raw)]


def event(duration, *layers):
    """Mix offset layers and preserve their attack while tapering the tail."""
    frames = [0.0] * round(duration * RATE)
    for delay, gain, samples in layers:
        offset = round(delay * RATE)
        for index, sample in enumerate(samples[:len(frames) - offset], offset):
            frames[index] += gain * sample
    fade_out = min(round(0.075 * RATE), len(frames) // 3)
    for index in range(len(frames)):
        frames[index] *= min(1, index / (0.006 * RATE), (len(frames) - 1 - index) / fade_out)
    return frames


def hum_loop():
    frames = decode(HUM, 1.11, 38, 420)
    # Overlap the end and beginning so the wrap does not click.
    overlap = RATE // 3
    seam = [
        tail + (head - tail) * index / (overlap - 1)
        for index, (tail, head) in enumerate(zip(frames[-overlap:], frames))
    ]
    return seam + frames[overlap:-overlap]


def write_clip(name, frames, loop=False):
    gain = PEAK / max(map(abs, frames))
    pcm = b"".join(struct.pack("<h", round(frame * gain)) for frame in frames)
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(pcm)
    mode = "Forward" if loop else "No"
    print(f"| troodon/{name} | arca/audio/troodon/{name}.wav | {len(frames) / RATE:.3f} | {mode} | -1.06 |")


def write_randomizer(role, count):
    lines = [f'[gd_resource type="AudioStreamRandomizer" load_steps={count + 1} format=3]', ""]
    for index in range(count):
        clip = f"{role}_{index + 1:02d}.wav"
        lines.append(f'[ext_resource type="AudioStream" path="res://arca/audio/troodon/{clip}" id="{index + 1}"]')
    lines.extend([
        "", "[resource]", "playback_mode = 0", "random_pitch = 1.08",
        "random_volume_offset_db = 2.0", f"streams_count = {count}",
    ])
    for index in range(count):
        lines.append(f'stream_{index}/stream = ExtResource("{index + 1}")')
        lines.append(f"stream_{index}/weight = 1.0")
    (OUTPUT / (role + ".tres")).write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    roles = {
        "duct_flex": [], "claw_scrape": [], "duct_crawl": [],
        "grille_rattle": [], "breath_close": [], "call_distant": [], "drip": [],
    }
    for index, speed in enumerate((0.90, 1.0, 1.12), 1):
        panel = decode(METAL, 0.61 * speed, 100, 1450)
        knock = decode(WALL, 0.72 * speed, 70, 680)
        roles["duct_flex"].append(event(
            0.31, (0.0, 1.0, panel), (0.027, 0.42, knock), (0.081, -0.16, panel),
        ))

        scrape = decode(METAL, 0.53 * speed, 560, 3650)
        tick = decode(METAL, 1.22 * speed, 690, 5100)
        roles["claw_scrape"].append(event(
            0.40, (0.0, 1.0, scrape), (0.068 + 0.012 * index, 0.27, tick),
            (0.164, 0.42, scrape),
        ))

        step = decode(f"raptor/footstep_{index:02d}.wav", 0.91 * speed, 65, 980)
        roles["duct_crawl"].append(event(
            0.38, (0.0, 1.0, step), (0.019, 0.36, panel), (0.11 + 0.024 * index, 0.23, knock),
        ))
        roles["grille_rattle"].append(event(
            0.32, (0.0, 1.0, tick), (0.041 + 0.006 * index, 0.63, tick),
            (0.085, 0.40, panel), (0.139 + 0.007 * index, 0.28, tick),
        ))

        drop = decode(DRIP, speed, 510, 4100, start=1.948)
        roles["drip"].append(event(0.20, (0.0, 1.0, drop), (0.046, 0.11, drop)))

    for index, start in enumerate((0.02, 1.28), 1):
        breath = decode(BREATH, 0.82 + 0.04 * index, 95, 1350, start=start, length=1.24)
        roles["breath_close"].append(event(1.24, (0.0, 1.0, breath)))
        call = decode(f"raptor/call_{index:02d}.wav", 0.90, 190, 1450)
        roles["call_distant"].append(event(
            1.05, (0.0, 1.0, call), (0.10, 0.28, call), (0.22, 0.12, call),
        ))

    for role, variants in roles.items():
        for index, frames in enumerate(variants, 1):
            write_clip(f"{role}_{index:02d}", frames)
        write_randomizer(role, len(variants))
    write_clip("electric_hum_01", hum_loop(), loop=True)

    for source in (METAL, WALL, DRIP, HUM, BREATH, "raptor/call_01.wav", "raptor/call_02.wav",
                   *(f"raptor/footstep_{index:02d}.wav" for index in range(1, 4))):
        print(sha256((AUDIO / source).read_bytes()).hexdigest(), source)


if __name__ == "__main__":
    main()
