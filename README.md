# Sea Remembers

*Море помнит · Гавань тысячи окон* — a pixel-art arcade roguelite for Android made with Godot 4.5.1. The game text is in Russian.

Nika takes her brass bathyscaphe through 20 seas, 66 stations and 198 waves to find her brother, who vanished twelve years ago. Her ship fires balls that ricochet off walls and sea creatures. The sonar fires slowly, so the balls you keep in play do most of the work: every catch tempers a ball, and a centred catch turns it gold.

## Features

- **Every sea is a run.** Kills fill an experience bar, and each level-up pauses the fight with three cards: a new ball type, an upgrade or a device.
- **Six ball types in four slots**: spark (chains to a neighbour), ice (slows), harpoon (pierces), anchor (heavy hit), venom (stacking poison) and bubble (bursts into small balls). A volley fires every installed type in turn.
- **Ball fusion.** Two ball types at level 3 merge into one fused ball that frees a slot: storm frost, ram, plague foam, live line, scalding ice, depth charge.
- **The port is a base.** Pearls from every dive build a forge, an infirmary, a greenhouse, a sonar room and a shipyard. They give lasting bonuses and unlock two more bathyscaphes.
- **20 guardians**, each with its own rule: ricochet only, exposed after a resonance blast, a cycling shield or an escort. Every guardian fights in three phases: at each third of its hull it is stunned, calls a rank of the shoal and attacks faster.
- **Shoals with a shape.** Waves arrive as a grid, a wedge, two flanks, a ring or a staircase, and the third wave of a station is led by a crowned pack leader that drops three pearls.
- **A ship's journal with 23 illustrated scenes**, a field guide to 24 species with maneuver breakdowns, and the «Echo Archive», a separate route of 19 acoustic puzzles.
- Stars for every station, a score record for every sea, a left-handed layout, sound, music, vibration and hint switches.

## Build

Use the Android export preset in the editor, or from the project folder:

```powershell
godot --headless --editor --import
godot --headless --export-debug Android build/SeaRemembers-Harbor.apk
```

## Tests

The checks create saves, so run them with a temporary profile:

```powershell
$env:APPDATA = Join-Path $env:TEMP 'sea-remembers-check-profile'
$env:HARBOR_TEST_PROFILE = 'isolated'
godot --headless --script res://tests/harbor_check.gd
godot --headless --script res://tests/layout_check.gd
godot --headless --script res://tests/battle_check.gd
```

`battle_check` plays the whole campaign with a bot and takes about two minutes.

## License

Code: MIT. The font Handjet is under the SIL Open Font License (`fonts/OFL.txt`).
