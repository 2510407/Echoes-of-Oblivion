# Creative direction

## Identity
- Working title: ECHOES OF OBLIVION / 망각의 메아리.
- Genre: third-person story-driven fantasy action adventure with small, interconnected semi-open regions.
- Emotional promise: beauty and solitude first, unease second, hope last. The world erases people, along with evidence they existed. A nameless traveler hears their echoes.
- Visual language: original verdant landscapes, faded teal textiles, weathered ochre wood, misty blue ridgelines, pale luminous memory motifs. Stylized painterly lighting, expressive silhouettes, warm sun against cool shadows. No reproduction of existing game characters, levels, or designs.

## Narrative arc (working, subject to creative approval)
1. **Vale of Ash**: a silent village, three fragments of a forgotten promise, the gate and a devastating discovery.
2. **The Salt Road**: meet a surviving archivist and uncover the process that removes names from history.
3. **The Garden of Names**: find Mira's trail and learn what the gate preserves.
4. **The Last Echo**: decide whether restoration returns memories at a price, or whether a world can move forward without them.

The memory system is the distinctive mechanic. Echoes are records with physical consequences, not just collectibles: in later levels, restoring an echo can rebuild a bridge, return a person or change a route. Avoid over-scoping the first chapter.

## Quality bars
- One well-framed view every thirty seconds of main-route traversal.
- Readable visual navigation without excessive HUD icons.
- No hard stops from collision or invisible steps; test both input methods.
- Authored story beats and distinct enemy attack signals before adding breadth.
- First 10 minutes deliver exploration, discovery, danger, and a clear emotional question.
- Frame rate goal 60 on mid-range desktop; measure on real hardware and optimize based on profiling.
- Build final art around reusable models, PBR/toon textures, skeletons, authored animation clips, and cinematic cameras.

## Next milestones
1. Verify native GPU visual captures and Windows build. Refine art after looking at the actual game.
2. Replace first-pass traveler/warden meshes with authored skinned character models, facial expression, walk/run/jump/dodge/attack animations, and in-world cloth.
3. Produce terrain texture sets and curated foliage, detailed ruin kits, cinematic sky and lighting, terrain LOD.
4. Develop echo reconstruction puzzle and branching memory dialogue; add one NPC scene, a real cutscene, a 10–20 minute testable chapter.
5. Expand the original exploration cue into a complete adaptive soundtrack, environmental sound design and cast recording; later accessibility, remappable controls, settings, localization, save slots, performance, release packaging.

## Testing notes
The deterministic smoke test runs in the game loop, exercises movement/jump/floor contact and player attack signals, and reaches the prologue ending. The test forces proximity to quest objects; it does not certify navigation of the full map. GPU-backed visual test is separate.
