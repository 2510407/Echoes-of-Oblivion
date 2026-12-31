# Echoes of Oblivion — Cinderwood
**v0.6.0 | Cinderwood — classes, talents, and itemization**

An original dark-fantasy isometric action RPG. The former third-person project is preserved in `archive/third-person-v0.2.1`.

## Play
- Tablet/web: [GitHub Pages](https://2510407.github.io/Echoes-of-Oblivion/) — landscape, virtual stick, attack/evade, bag, tap minimap, proximity interaction button.
- Windows: download the latest Windows artifact from [Actions](https://github.com/2510407/Echoes-of-Oblivion/actions), extract the entire ZIP, run EchoesOfOblivion.exe beside its PCK.
- PC: WASD/arrows or click move, Space attack (hold to repeat), Q/RMB secondary skill, F signature skill, Shift evade, R potion, E interact, M map, I inventory, T talents. Esc closes panels.
- Development: Godot 4.8 Standard, Compatibility renderer, F5. The single-threaded web preset works on Pages without cross-origin isolation.

## Cinderwood
A 66 × 70 engine-unit open outdoor region with Emberhollow village, a forest road, two ruins, a graveyard and the crypt entrance. Twelve optional field enemies and eleven dungeon enemies including the Ashen Keeper. The northern crypt entrance is always accessible. Speak to Mara for healing, draughts and the quest reward after defeating the keeper. Return through either the crypt entrance or the unlocked boss exit. Field and dungeon progress and equipment persist when traveling and on death. A local checkpoint automatically saves class, talent ranks, experience, equipment, inventory, defeated enemies, quest progress and uncollected loot. Continue restores you at Emberhollow; starting a new journey explicitly replaces the checkpoint. Browser storage is device/browser-specific and can be cleared by the player. Vendors, procedural respawns and larger worlds remain future work.

- Terrain and forest art are original procedural geometry and shaders, with static mesh/material and spatial batches for the tablet build.
- Minimap, region map, nearby enemy markers, region and quest labels, interactable portals and safe village.
- Blade-pose-based sword trail, layered cutting arcs, directional sparks, impact flash, dust, radial heavy shockwave, separate intense hit sounds, brief hitstop and stagger. No changes to the basic movement/evade rules.
- Three distinct playable classes: Oathwarden (sword and shield), Emberweaver (ranged staff and area flames), Veilstrider (bow, volleys and piercing shots).
- Three talent branches per class, twelve nodes each with ranks and prerequisites. Earn a point per level, unlock signature skills, freely refund points in this prototype.
- Character folio with 3D portrait, four equipment slots, 20-cell satchel, four rarity tiers, randomized unique affixes, and stat comparisons. Power, armor, vitality, critical chance, haste, resource, life on hit, skill damage and movement bonuses affect combat. Equipped gear does not yet change the external model.
- Existing original exploration soundtrack retained provisionally.

This is the first open-region vertical slice, not the complete open world. Desktop and physical tablet performance remain playtest items.
