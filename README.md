# Echoes of Oblivion — The Curse of Blackfen
**v0.7.0 | Blackfen Reach and the Drowned Sanctum**

An original dark-fantasy isometric action RPG. The original third-person prototype is preserved in `archive/third-person-v0.2.1`.

## Play
- Tablet/web: [GitHub Pages](https://2510407.github.io/Echoes-of-Oblivion/) — landscape, virtual stick, attack/evade, bag, tap minimap, proximity interaction button.
- Windows: download the latest Windows artifact from [Actions](https://github.com/2510407/Echoes-of-Oblivion/actions), extract the entire ZIP, run EchoesOfOblivion.exe beside its PCK.
- PC: WASD/arrows or click move, Space attack (hold to repeat), Q/RMB secondary skill, F signature skill, Shift evade, R potion, E interact, M map, I inventory, T talents. Esc closes panels.
- Development: Godot 4.8 Standard, Compatibility renderer, F5. Single-threaded web preset works on Pages without cross-origin isolation.

## Campaign
The continuous outdoor region now covers 108 × 70 engine units, compared with 66 × 70 in v0.6.0. Walk from Emberhollow and Cinderwood into Blackfen Reach via the east road. The marsh features flooded pools, broken causeways, standing stones, reeds, dead trees and the Drowned Sanctum entrance.

- 26 field enemies across the two areas. The Ashen Crypt retains its 11-enemy, three-chamber layout. The Drowned Sanctum adds 11 enemies and a branching temple: clear the eastern and western courts in either order to open the boss gate. The Sanctum entrance unlocks upon clearing the Ashen Crypt.
- Three new regular enemy types: Mire Hound (quadruped with a telegraphed lunge), Fen Hexer (delayed lingering hazard), Drowned Bulwark (frontal block while idle and heavy slam). Ashen Keeper gains new charge, fan and radial projectile patterns. Veskar, the Hollow Root, uses damage zones, fan barrage, slam and radial shards. Both bosses accelerate and strengthen attacks at 48% life.
- Clear each dungeon, return to Mara for separate quest rewards. Blackfen has its own item names and unique reward, Heart of Blackfen.
- Maps show both outdoor regions and each dungeon. Attack danger areas are shown before impact, with boss phase and move readouts.

## Progression
Three playable classes, 12 talents per class, four equipment slots, 20-cell inventory, four rarity tiers, randomized affixes, and item comparison. Persistent local checkpoint restores class, talents, experience, equipment, loot, defeated enemies, gates and quest rewards in Emberhollow. v0.6 checkpoints retain their original enemy IDs and remain compatible. Browser storage is device/browser-specific.

Original procedural geometry, shaders and music; static mesh/material and spatial batches to keep the web renderer lightweight.

This is a growing vertical slice, not the final open world. Final production assets, gear visuals, broader campaigns, vendors, repeatable endgame and balance are future work. Actual tablet performance and encounter balance need player feedback.
