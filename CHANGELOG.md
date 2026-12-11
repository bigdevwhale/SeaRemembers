# Changelog

## [0.13.0] - 2026-12-11

Pacing
- Level-up cards are chosen after a wave, in a short calm before the next one, never in the middle of a fight. New ranks of the shoal wait until the field thins out, and pearls left on the water are collected when a wave is cleared.

Variety
- Every station has its own battle backdrop: 46 new paintings across the seas.
- Waves have goals: rescue a sinking echo capsule by striking it upwards, hold out for 30 seconds against an endless shoal, catch a fleeing pack leader before it escapes, guard a convoy buoy from enemy shots, or fight in dark water where only the balls give light (double score).
- After every station outside the harbour you choose a course: a normal shoal, dangerous water (a tougher shoal that ends with a relic), a quiet cove (no fight, the hull is mended) or a meeting with a choice and its consequences.
- Eight relics, up to three per sea, each change how the fight plays: Trident, Glass Helmet, Silent Bell, Tuning Fork, Pearl Mail, Chain Lightning, Deep Pulse and Hunter's Mark.

Story
- A rescued capsule brings up the echo of its sea: one of 20 voices from the night of the flood, shown on the sea chart.

Replay
- After the last sea, a new tide restarts the campaign with enemies 30% tougher per tide.

Other
- Every finished wave is written to a play log on the device; Settings shows a summary.

## [0.12.1] - 2026-12-11

Fixes
- The game no longer crashes on Android while music plays. The looping sea themes ended on their last sample, and Godot 4.5 reads one sample past a loop's end, so the mixer could read past the music buffer.

## [0.12.0] - 2026-12-11

Story
- A new player now sees the prologue before the first dive. It runs for ten pages over four pictures, three of them new, and tells what happened to the harbour, who Nika is looking for, and what the bathyscaphe, the shoals and the guardians are. It can be skipped and stays in the journal.
- Every other journal scene has a fourth line. They add the story of Nika's father at the weather tower and explain what each guardian has been keeping.
- Nika speaks over the radio at the start of every station: 68 new lines across the 20 seas. Her gameplay tips moved to the second wave.
- Every guardian speaks as it enters its second and third phase.

## [0.11.0] - 2026-12-11

Gameplay
- The sonar fires more slowly and every catch tempers a ball (up to three times), so catching is now the main source of damage.
- Guardians fight in three phases with a hull bar across the top of the water. At each third they are stunned, call a rank of the shoal and attack faster; the last phase adds an aimed burst after every attack. Their hull is weighed by weakness, so every fight lasts about a minute.
- Shoals arrive in five formations, and the third wave of a station is led by a crowned pack leader that drops three pearls.
- When three or fewer enemies remain, the sonar leads balls onto them, so a wave no longer drags.
- Experience comes faster, and one level-up card always continues a ball type already on board, so fusions can be built on purpose.
- Supply cards (hull patch, full resonance charge, trophy) appear when the hull is nearly gone or nothing is left to upgrade.
- From the second retry of a wave the hull gets one more plate and the resonance is fully charged.

Look
- Every sea has a new, finely drawn backdrop, shown on its own smooth layer.
- Balls, enemy shots, pearls and sparks are pixel sprites. Each ball type has its own silhouette, and a fusion shows both parent colours.
- Creatures are drawn at their native 64px and guardians at 128px. The Keeper, the Mirrorer and the Crucible are redrawn to match the other guardians, and the bathyscaphe has a new sprite.
- The shipyard is a harbour scene: lots that are not built stay in the dark and light up when built, and every building has its own picture.
- The sea chart names each sea's water feature and its guardian's weakness and counts the stars. Instrument lettering is larger.

## [0.10.0] - 2026-12-10

First public release.

- A ball-bouncing arcade campaign across 20 seas, 66 stations and 198 waves, with a guardian at the end of every sea.
- Every sea is a run: experience, level-up cards in the middle of a fight, six ball types in four slots, six ball fusions and four devices.
- The port is a base: pearls build five buildings with lasting bonuses and unlock two more bathyscaphes.
- Pixel art throughout: creatures, guardians, ships, seas, the cover, the interface and all 23 journal scenes.
- A ship's journal with a scene after every sea, a field guide to 24 species, and the «Echo Archive» with 19 acoustic puzzles.
- Stars for every station, a score record for every sea, a left-handed layout, and switches for sound, music, vibration and hints.
