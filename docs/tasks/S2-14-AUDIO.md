# S2-14-AUDIO · EX-07 station cues

Prepare varied, spatial-ready one-shots and a local transformer loop for the
Troodon paths through Maintenance, Security and Lift and Freight. The station
integration task owns emitter positions, encounter timing and game-state
gating. See the [cue catalogue](../assets/AUDIO_MANIFEST.md#troodon-cue-catalogue)
for the stream mapping and initial mix values.

## Record

- Added 20 48 kHz mono PCM WAVs and seven `AudioStreamRandomizer` resources
  under `arca/audio/troodon/`. The transformer WAV is the only loop.
- The Freesound CDN returned HTTP 403 for new public previews. This bake used
  the credited local sprint footsteps and breathing, existing pack calls and
  original ARCA effects. [Attributions](../../ATTRIBUTIONS.md#troodon-station-audio)
  records the licences, upstream recordings and exact input hashes.
- `python3 -I arca/tools/assets/prepare_troodon_audio.py` generated the WAVs and
  randomizers twice with identical SHA-256 hashes for all 27 outputs.
- The focused Godot 4.5.1 asset check found nine expected failures before the
  resources were present. After import, `godot --headless --audio-driver Dummy
  --path . -s res://arca/tools/assets/check_audio.gd` passed 269 checks.
- `GODOT_BIN="$HOME/Applications/Godot_v4.5.1-stable_linux.x86_64" bash scripts/check.sh`
  passed 3,757 checks on the shared station working tree. The route used the
  existing temporary EX-07 streams. Logs are under `.artifacts/test-logs/`.
- The 17-second [stereo preview](../../.artifacts/troodon-audio/preview.wav)
  stages V1, V2 and V3 with a peak of −7.21 dBFS. Its pan and gain were set
  offline. Live spatial clarity, task sound balance and cue scheduling remain
  for verification on the wired mission route.
- The station baseline checkpoint remains pending coordination with the
  concurrent session.

### Integrated verification

The integrated area scenes already reference the dedicated Troodon package.
All eight EX-07 emitters match the manifest's V1–V3 stream mapping. The
package, import metadata, generator and source attributions are included once.
On the integrated checkout, the audio asset suite passed 269 checks, runtime
audio passed 22 and the checkpoint suite passed 27. The latter covers pause,
death with a pending cue, and restart during playback. See
[the integration record](S2-INTEGRATION.md) for the game and listening runs.
