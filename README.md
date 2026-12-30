# ECHOES OF OBLIVION / 망각의 메아리

**v0.2.1 — Vale of Ash | playable pre-alpha vertical slice**

### v0.2.1 — Rendering hotfix
- Reduced geometry and pixel-shader cost; improved shadow bias and test captures without waiting on real-time timers.

### v0.2.0 — Grounded traveler and environment art pass
- Actual terrain triangle sampling, planted boot correction, lower collision margin and a contact shadow.
- Revised outdoor light, textured terrain and vegetation, connected mountain ridges, village facade details and new flower/brush meshes.
- Layered character costume and blade details, more compact HUD, compatible v0.1.0 saves.
- Automated smoke test now measures standing and moving boot-clearance.

An original third-person fantasy story adventure about a traveler who remembers people the world has erased. This repository is the foundation for a Windows PC indie game, not a recreation of another title. A short complete prologue takes the player from an abandoned road through a deserted village to a forgotten gate.

## Run

1. Install [Godot 4.8 Standard](https://godotengine.org/download/). Open the repository's `project.godot` and press **F6/F5** (F5 runs the project).
2. Select **Begin journey**. Recover three echo stones, defeat the two wardens, and approach the gate.
3. For a Windows executable, download the Windows artifact from a successful [GitHub Actions run](https://github.com/2510407/Echoes-of-Oblivion/actions), extract the whole archive, then run `EchoesOfOblivion.exe` beside its `.pck`. The Web artifact can be served by a static HTTP host; double-clicking its HTML file is not supported by browsers.

The automatic build workflow requires access to the official Godot binaries and export templates. This repository does not include engine binaries or Steam SDK files.

## Controls

| Keyboard / mouse | Gamepad | Action |
| --- | --- | --- |
| WASD / arrows | Left stick | Move |
| Mouse / Q and R | Right stick | Orbit camera |
| Space | A / Cross | Jump |
| Left Shift | Left stick press | Sprint |
| Ctrl | B / Circle | Dodge |
| Left click / F | X / Square | Sword attack |
| E | Y / Triangle | Interact / advance story |
| Esc | Start | Pause |
| Mouse wheel | — | Camera zoom |

Gamepad support refers to mapped gameplay inputs. Menus can also use standard Godot focus navigation; physical gamepad testing is still pending.

## Current content

- Deterministic terrain, trails, pond, forests, village, ancient gate, distant ridgelines.
- Original procedural meshes and shaders: painterly terrain, layered roof tiles, wind-driven grasses and foliage, water ripples, atmospheric clouds, toon character lighting and luminous sigils.
- Third-person camera, collision, sprint/stamina, jump, dodge, sword combat, warning circles and hit effects.
- Three memory scenes, two wardens, final story revelation and prologue completion.
- Original ambient exploration score (Sound generated, crossfaded loop), procedural footsteps, wind and combat cues.
- English/Korean, pause menu, title, contextual HUD, waypoint, checkpoint saves.
- Native Windows export and browser preview export presets, deterministic functional smoke test, optional GPU-backed capture test.

## Test

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . -- --smoke-test
```

Expected: `SMOKE PASS: collision, movement, jump, pause, 3 echoes, sword hits, 2 wardens, ending`.

On a graphical desktop:
```sh
godot --path . -- --visual-test
```
Screenshots are written to Godot's user data captures folder (or a path supplied with `--screenshot-dir=...`).

## Status and scope

This version is a **playable pre-alpha**, not a release-ready Steam game. The meshes are first-pass procedural assets rather than final sculpted / skeletal animated character assets. The headless gameplay test validates the flow, but headless mode cannot validate GPU rendering, shaders on real graphics hardware, or frame rate. Run the visual captures and test on PC before judging visual fidelity. Gameplay is approximately a short prologue, not a 3–6-hour adventure. No full adaptive soundtrack, voice acting, full narrative chapters, cutscene character performance, save-slot UI, climbing, swimming, advanced inventory or Steam integration yet.

All included game code, authored story and procedural geometry/effects are original project material. No copied game assets are included. The exploration score is an original AI-generated recording made specifically for this project; the edit is a cyclic overlap loop. Review licenses and any AI-assisted asset disclosures before commercial release.

See [design bible](docs/DESIGN.md) for the creative direction and next milestones.
