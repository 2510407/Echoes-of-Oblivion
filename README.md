# Echoes of Oblivion — Cinderwood
**v0.5.1 | Cinderwood — open-region and combat effects pass**

An original dark-fantasy isometric action RPG. The former third-person project is preserved in `archive/third-person-v0.2.1`.

## Play
- Tablet/web: [GitHub Pages](https://2510407.github.io/Echoes-of-Oblivion/) — landscape, virtual stick, attack/evade, bag, tap minimap, proximity interaction button.
- Windows: download the latest Windows artifact from [Actions](https://github.com/2510407/Echoes-of-Oblivion/actions), extract the entire ZIP, run EchoesOfOblivion.exe beside its PCK.
- PC: WASD/arrows or click move, Space attack (hold to repeat), Q/RMB cleave, Shift evade, R potion, E interact, M map, I inventory. Esc closes panels.
- Development: Godot 4.8 Standard, Compatibility renderer, F5. The single-threaded web preset works on Pages without cross-origin isolation.

## Cinderwood
A 66 × 70 engine-unit open outdoor region with Emberhollow village, a forest road, two ruins, a graveyard and the crypt entrance. Twelve optional field enemies and eleven dungeon enemies including the Ashen Keeper. The northern crypt entrance is always accessible. Speak to Mara for healing, draughts and the quest reward after defeating the keeper. Return through either the crypt entrance or the unlocked boss exit. Field and dungeon progress and equipment persist while traveling and on death; closing/reloading the app starts a fresh run (only the completion record is saved). Full campaign save, vendors, procedural respawns, and larger worlds are future work.

- Terrain and forest art are original procedural geometry and shaders, with static mesh/material and spatial batches for the tablet build.
- Minimap, region map, nearby enemy markers, region and quest labels, interactable portals and safe village.
- Blade-pose-based sword trail, layered cutting arcs, directional sparks, impact flash, dust, radial heavy shockwave, separate intense hit sounds, brief hitstop and stagger. No changes to the basic movement/evade rules.
- Character folio with 3D portrait, four equipment slots, 20-cell satchel, rarity colors, stat comparisons. Power, armor and vitality affect combat; equipped gear does not yet change the external model.
- Existing original exploration soundtrack retained provisionally.

This is the first open-region vertical slice, not the complete open world. Desktop and physical tablet performance remain playtest items.
