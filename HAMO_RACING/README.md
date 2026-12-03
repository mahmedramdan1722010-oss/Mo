# ★ HAMO RACING ★

**DRIVE YOUR LEGEND.** — An original, fully offline 3D racing game project for **Godot 4.3+**, written in GDScript.

This folder is a self-contained Godot project. It is intentionally separate from the pre-existing React portfolio in the repository root; neither project depends on the other.

## What is implemented

| System | Implementation |
|---|---|
| Driving | `VehicleBody3D` raycast physics, mass, center of mass, suspension, tire grip, RWD, six-speed telemetry, reverse, ABS-friendly braking, handbrake drifting, downforce, collision feedback, wet-weather grip |
| Cameras | Smooth collision-safe chase, close, far, cinematic orbit and side/replay cameras |
| Cars | **10 original cars** across Sport, Supercar, Hypercar, Muscle, Performance and Racing; data-driven stats, procedural stylized 3D bodies, glass, lights, interiors, spoilers, animated wheels |
| AI | Racing-line pursuit, curvature-based braking, overtaking/avoidance, recovery, four fair difficulty levels, bounded ±2% race-craft adjustment |
| Tracks | City GP, Mountain Pass, HAMO Pro Circuit and point-to-point Coastal Sprint; real spline road meshes, terrain, collision, barriers, checkpoints, start gantry, scenery and minimap data |
| Race modes | Circuit, Sprint, Time Trial, Elimination and multi-round Championships; countdown, grid, laps, checkpoints, positions, timing, best laps, results and rewards |
| Open world | Seamless streamed city/highway/mountain road network, terrain, tunnels, rest areas, signs, ocean, street lighting and collidable ambient traffic |
| Garage | 3D orbit/zoom, car selection/purchase, 12 paint colors, four wheel designs, seven upgrade systems with five levels each, live stat comparison |
| Progression | HAMO Coins, XP, levels, five career events, three championships, achievements, local-date daily challenge, records and unlocks |
| Presentation | Cinematic intro, 3D showroom menu, red/black/metal UI, weather/time presets, rain particles and wet handling, procedural engine/tire/UI/collision/win audio |
| Replay | Offline transform-recording at 20 Hz, interpolation, play/pause, 0.5×/1×/2×, seek, camera modes and highlight jumps |
| Persistence | Versioned JSON, SHA-256 checksum, atomic temporary write, rolling backup, corruption recovery and validation |
| Input | Keyboard, gamepad and touch controls; touch button scaling and left-handed layout options |
| Localization | English and Arabic with runtime RTL support |
| Platforms | Export presets for Windows, Linux, macOS, Android and iOS; Android Internet permission is disabled |
| Quality | Low/Medium/High/Ultra settings, 30/60 FPS caps, resolution scaling, shadow/MSAA controls and visibility ranges |

## Run

1. Install **Godot 4.3 or newer** (standard, non-.NET build is sufficient).
2. Open Godot → **Import** → select `HAMO_RACING/project.godot`.
3. Press **F5**. The main scene is already configured.

Command line:

```bash
godot --path HAMO_RACING

# static validation (Python 3, no dependencies)
python3 HAMO_RACING/tests/validate_project.py

# headless suites (each exits non-zero on failure)
godot --headless --path HAMO_RACING res://tests/test_runner.tscn
godot --headless --path HAMO_RACING res://tests/playtest.tscn
godot --headless --path HAMO_RACING res://tests/integration_test.tscn
```

> First launch: open the project in the Godot editor once (or run
> `godot --headless --path HAMO_RACING --editor --quit`) so the engine imports
> the bundled fonts and icons. After that the project runs from the command line
> or an export without touching the network.

See `tests/README.md` for what each suite covers.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Accelerate | W / ↑ | Right trigger |
| Brake / reverse | S / ↓ | Left trigger |
| Steer | A D / ← → | Left stick |
| Handbrake / drift | Space | A / Cross |
| Camera | C | Y / Triangle |
| Recover car | R | B / Circle |
| Pause | Esc | Start |
| Replay seek | ← → | — |
| World map | M | — |

Touch controls appear automatically on touch devices and can be forced on/off in **Settings → Controls**.

## Saving

Progress is stored only on the device:

- Main: `user://hamo_racing_save.json`
- Backup: `user://hamo_racing_save.bak`

The exact `user://` location depends on the OS and is shown by Godot. The game never requires an account, login, cloud save or network connection.

## Export

`export_presets.cfg` contains presets for Windows, Linux, macOS, Android and iOS. Install matching Godot export templates first. Android export requires the Android SDK/JDK setup described by Godot; iOS export requires macOS/Xcode and an Apple developer team for signing. Export paths point to `export/<platform>/`.

## Project layout

```text
HAMO_RACING/
  project.godot          # input bootstrap, autoloads, renderer, physics
  scenes/                # real Godot scenes
  scripts/               # vehicle, AI, racing, world, UI and systems
  resources/             # 10 cars, 4 tracks, 7 upgrade definitions
  assets/                # icon, bundled fonts, audio bus layout (other assets procedural)
  shaders/               # reserved for future visual shaders
  localization/          # runtime EN/AR dictionary
  tests/                 # logic, playtest and integration suites + static validator
  export/                # export output and platform notes
```

## Verification status

Everything below was executed on Godot **4.3 stable** (Linux, headless) against
this exact project state:

| Check | Result |
|---|---|
| `tests/validate_project.py` | **231 checks, 0 errors** |
| `tests/test_runner.tscn` | **99 checks, 0 failures** |
| `tests/playtest.tscn` | **20 checks, 0 failures** |
| `tests/integration_test.tscn` | **27 checks, 0 failures** |
| Boot smoke test (`--headless --quit-after 120`) | clean, no script errors |
| AI laps | two AI cars complete laps on Pro Circuit at 120–145 km/h |
| Race completion | player car drives a full lap, best lap and coins recorded |
| Sprint mode | point-to-point race finishes at the last checkpoint |
| Replay | recorded transforms replay, clock advances, speed control works |

The integration suite drives the car with the same AI brain the opponents use, so
a passing run means physics, track geometry, checkpoints, lap timing, rewards,
saving, replay and the garage all work together end to end.

What is **not** verified automatically, and needs a human with a screen:

- visual look of the procedural models, lighting, weather and UI on real GPUs;
- gamepad and touch feel, and audio mix through real speakers;
- exported Windows/Android/iOS binaries (the presets are validated as
  configuration only — building them needs the Godot export templates and, for
  iOS, macOS + Xcode).

## Quality and honesty notes

- The cars and environments are **original procedural stylized/low-poly models**, designed to be replaceable with higher-detail original assets. They are not represented as photorealistic studio assets.
- No paid assets, manufacturer logos, external services or downloaded files are used. All engine/UI sounds are synthesized at runtime.
- The UI font is a local subset merging DejaVu Sans (Latin, digits, symbols) with Noto Sans Arabic so Arabic phrases shape correctly offline; both licenses ship in `assets/fonts/` and are summarised in `LICENSES.md`.
- AI uses the same vehicle physics as the player. Difficulty does not grant bonus mass, grip or extreme top speed.
- Ambient traffic uses simplified kinematic movement; race opponents use full vehicle physics.
- Replays record transforms rather than video, keeping them small and fully offline.
- This is a complete playable systems foundation, not a claim of AAA content volume. More authored tracks, licensed-quality art and extensive device profiling would be needed for a commercial content release.

## License

Project source and procedural assets are provided for this HAMO RACING project. Godot Engine is MIT-licensed; see `LICENSES.md`. No third-party paid content is included.