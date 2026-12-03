# HAMO RACING — test suites

All suites are ordinary Godot scenes, so autoloads (`GameState`, `Localization`,
`Replay`, `AudioManager`…) exist exactly as they do in the game. Run them
headless from a checkout:

```bash
GODOT=godot   # path to a Godot 4.3+ binary (editor or template build)

# 1. static validation — no Godot required
python3 tests/validate_project.py

# 2. logic tests (saves, rewards, formulas, upgrade costs, checksum, …)
$GODOT --headless --path . res://tests/test_runner.tscn

# 3. gameplay playtest — real physics, real AI, real race session
$GODOT --headless --path . res://tests/playtest.tscn

# 4. end-to-end integration — full race → rewards → scenes → garage
$GODOT --headless --path . res://tests/integration_test.tscn
```

Each suite prints `PASS`/`FAIL` lines and ends with a summary line; the process
exits with code `0` on success and `1` when anything fails, so the same commands
can be used in CI. Headless runs use a dummy renderer and can take a minute or
two because they simulate physics at real speed.

| Suite | Checks | Covers |
|---|---|---|
| `validate_project.py` | 241 | project files, `res://` references, autoloads, input actions, export presets, no placeholder text, no network calls |
| `test_runner.tscn` | 99 | save schema/checksum/recovery, coin + XP rewards, levels, career/championship data, achievements, upgrades, car unlocks, localization keys |
| `playtest.tscn` | 20 | car spawns on the grid, accelerates, reaches ride height, follows the racing line, AI completes checkpoints, open world streams, career and championship screens build |
| `integration_test.tscn` | 27 | a driven lap of Pro Circuit with a real AI car, sprint finish, rain grip, elimination, replay playback, every major screen building, championship points, upgrade and car purchase persistence |

## Manual diagnostics (not part of the pass/fail set)

| Scene | Prints |
|---|---|
| `drive_probe.tscn` | speed, gear, ride height and position every second — use when tuning suspension/engine values |
| `balance_probe.tscn` | AI distance/speed on Pro Circuit for easy → normal → hard → pro, to confirm difficulty stays a fair, bounded difference |
| `world_probe.tscn` | teleports the free-roam car 0.9–4.7 km down the highway and reports ground hit, chunk count and node count (streaming and leak check) |

Latest diagnostic results:

```text
BALANCE easy   opp_score=203.1 opp_speed=119.4
BALANCE normal opp_score=210.0 opp_speed=124.3
BALANCE hard   opp_score=210.4 opp_speed=127.0
BALANCE pro    opp_score=212.3 opp_speed=128.9

WORLD z=-920  ground hit at (20.2, 2.03, -920)  chunks=5 nodes=12
WORLD z=-4720 ground hit at (-16.4, 1.85, -4720) chunks=5 nodes=12
```

## Notes for headless runs

- The dummy rasterizer prints benign `Parameter "m" is null` messages while
  building procedural meshes; they are not errors.
- Physics still runs at real speed, so the integration suite uses
  `Engine.time_scale` plus a shortened countdown to stay under ~30 s wall time.
