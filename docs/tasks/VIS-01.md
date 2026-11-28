# VIS-01 — Experimental visual technology sandbox

## Brief

Build a playable sandbox using the existing ARCA third-person controller and animated predator. Dress and validate a laboratory and service corridor before developing the forest and shore. Compare Compatibility, Mobile and Forward+ in separate processes at native 1080p on the RTX 3050 Laptop. Target stable 60 FPS and up to 2 ms of GPU time for added effects where measurable.

Evaluate baked lighting and reflections, contact shadows, shafts, wetness, layered materials, normal detail, Third Energy distortion, localized time shifts and procedural animation. Add independent technique controls, four presets, matched A/B captures and a repeatable profiling route. Record measured costs and motion evidence before recommending adoption. The forest evaluates layered distance rendering, reactive vegetation and persistent footprints. The shore evaluates water reflections, ripples, caustics and large-creature interaction.

## Record

The isolated worktree is based on `848522a`. The earlier plan's checkpoint is pending because the main checkout has additional in-progress work. The sandbox uses the tracked TPS, HUD, raptor and atmosphere. The S2-12 benchmark runner in the main checkout is available as a reference.

### Run and rebuild

From `../ARCA-wt/vis-01` run `bash scripts/sandbox.sh --nvidia --renderer compat`. Walk forward from the corridor spawn to reach the laboratory. Escape pauses and Backspace reloads. F1 selects the baseline and F2 enables the indirect-light preview.

The Blender export contains both dressing states with a shared collision layout. The current runtime loads the intact state. Named GLB material slots resolve to Godot PBR materials and external texture maps. `python3 -I tools/sandbox/fetch_textures.py --force` regenerates textures with FFmpeg. With NumPy available to Blender 4.0.2, regenerate geometry using `blender -b --python-exit-code 1 --python tools/blender/build_visual_lab.py -- --no-bake`. For an isolated NumPy installation, add `--python-use-system-env` and set `PYTHONPATH` to that installation.

### Verification

- Compared all three channels of eleven ORM images against the decoded and resized source maps and exact fallback values. FFmpeg's initial black fallback returned 16, so constant inputs now use explicit greyscale values.
- Godot 4.5.1 headless import completed. `--headless --audio-driver Dummy --fixed-fps 60 --path . -s res://arca/tests/visual_sandbox_test.gd` passed 14 checks for collision, materials, navigation, movement, camera orientation, reversible light toggles, pause and restart.
- `bash scripts/check.sh` passed 3,151 checks on the worktree base with laboratory geometry present. The final sandbox-specific shader and capture paths were checked separately.
- Rendered X11 / Compatibility smoke at 1920×1080 on the RTX 3050 Laptop (driver 580.159.03) produced corridor, island and bay screenshots. Logs and screenshots are under `.artifacts/vis-01/`.
- A 256-pixel, 4-sample Cycles diagnostic produced nonzero diffuse and AO and four rendered probes after explicitly setting `uv_layer="UV2"` and making denoising optional. The playable preview uses the intact diffuse maps baked at 2K for the shell and 1K for the dressing, at 32 samples. Other bake channels and probes remain scratch outputs.
- The complete laboratory acceptance gate is open. See [visual technology report](../../VISUAL_TECHNOLOGY_REPORT.md).

### Reproduce the release trial

Use a Linux release template in a temporary export project. Export all resources and include `arca/sandbox/lab/lab_layout.json` as a non-resource file. Keep the executable and its PCK together. Run the following against each renderer in its own process:

```bash
XMODIFIERS=@im=none __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia \
  .artifacts/vis-01/release/ARCA.x86_64 --path .artifacts/vis-01/release \
  --rendering-method gl_compatibility --display-driver x11 --fullscreen \
  --resolution 1920x1080 --audio-driver Dummy \
  -s res://arca/sandbox/tools/sandbox_benchmark.gd -- "$PWD/.artifacts/vis-01/release-gl_compatibility"
python3 tools/sandbox/stats.py .artifacts/vis-01/release-gl_compatibility/frames.csv \
  .artifacts/vis-01/release-gl_compatibility/summary.csv
```

The runner discards a warm-up route before each measured lap, alternates baseline and indirect lighting twice per process, and records per-frame CPU and GPU timings where available. The raptor's combat is disabled during replay. The last three poses produce matched capture pairs while the scene tree is paused. Comparative screenshots and CSVs stay under `.artifacts/vis-01/release-<renderer>/`.

The three renderer processes each reported 15 checks and zero failures, with clean render logs. The warm trial did not register a frame over 16.67 ms. The A/B result and the 7.33-second Compatibility TPS clip are linked in the [visual technology report](../../VISUAL_TECHNOLOGY_REPORT.md). Human free play and acceptance remain open.

### Integrated verification

The same checkout launches the station through New Game and the laboratory
through `bash scripts/sandbox.sh --nvidia`. The integration gate ran the
laboratory suite with 14 checks and zero failures. Blender 4.0.2 regenerated
the laboratory geometry in scratch space with `--no-bake`. The gameplay
layout, vertex positions, UV1 and UV2 matched the acquired resources.
The two production-resolution EXR files remain paired with those UVs.
See [the integration record](S2-INTEGRATION.md) for the rendered F1/F2 check.
