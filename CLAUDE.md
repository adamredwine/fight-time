# CLAUDE.md — Project Context for AI Assistants

This file is the primary context document for Claude Code. Read it in full before
making any changes. Cross-reference ARCHITECTURE.md for deeper treatment of the
combat system and save/serialisation layer. Cross-reference ROADMAP.md for current
status and priorities.

---

## What This Project Is

A 2D martial arts management sim and roguelike fighter built in **Godot 4.4.2** targeting
desktop platforms (Linux / Windows / Mac). Resolution: **1280×720**. Renderer:
**Compatibility** (OpenGL). Development platform: Ubuntu Linux.

### Core Loop
1. **Management phase** — allocate money, purchase equipment, eventually train fighters
2. **Fight phase** — phased action-selection combat where the player queues moves, they
   resolve against the opponent, then the next phase begins
3. **Season end** — W/L summary, money earned, transition to next season

### Design Pillars
- Training directly dictates available moveset and stamina pool
- Combat is consequential — stamina, health, and move quality are all meaningful
- Roguelike progression: winning earns money to upgrade the gym and unlock perks
- Realism-anchored: combat resolution reflects real fighting physics where possible
- **1980s / 1990s aesthetic** throughout — this informs naming, UI tone, and art direction

---

## Tech Stack and Key Dependencies

| Item | Detail |
|---|---|
| Engine | Godot 4.4.2 (GDScript only — no C#, no GDNative) |
| Renderer | Compatibility (OpenGL 3.3) |
| Font | PressStart2P-Regular.ttf (pixel font, all UI) |
| Sprite format | PNG (raster). SVG only for simple silhouette/UI art. |
| Background art | PNG 1280×720 |
| Save format | JSON (`user://savegame.json`) |
| Art pipeline | Stable Diffusion → ComfyUI (frame sequences) → PNG |
| No external GDScript libraries | Everything is vanilla Godot |

---

## Architecture Overview

### Autoloads (Global Singletons)

Registered under Project → Project Settings → Autoload. **Order matters** — `Debug`
must be last because it references `GameState` and `SceneCoordinator` at startup.

| Name | File | Role |
|---|---|---|
| `CombatResolver` | `scripts/autoloads/combat_resolver.gd` | Pure damage math. Stateless. |
| `CombatManager` | `scripts/autoloads/combat_manager.gd` | Fight flow orchestration. Owns fight state. |
| `DialogueManager` | `scripts/autoloads/dialogue_manager.gd` | Loads/drives JSON dialogue trees. No UI. |
| `CutsceneManager` | `scripts/autoloads/cutscene_manager.gd` | Owns the cutscene CanvasLayer. |
| `GameState` | `scripts/autoloads/game_state.gd` | Single source of truth for all persistent data. Owns save/load. |
| `SceneCoordinator` | `scripts/autoloads/scene_coordinator.gd` | **Only place `change_scene_to_file` is called.** |
| `Debug` | `scripts/autoloads/debug.gd` | F1 debug panel. Inert when `DEBUG = false`. |

### Key Non-Autoload Classes

| Class | File | Role |
|---|---|---|
| `SeasonGenerator` | `scripts/helpers/season_generator.gd` | Stateless. Builds `SeasonData` in memory. `class_name` makes it globally accessible. |
| `EquipmentCatalogue` | `scripts/helpers/equipment_catalogue.gd` | Stateless. Returns full item list in memory. No .tres files. |
| `FighterData` | `scripts/resources/fighter_data.gd` | Resource. Player and opponent stats + moveset. |
| `MoveData` | `scripts/resources/move_data.gd` | Resource. Individual move definition. |
| `BattleData` | `scripts/resources/battle_data.gd` | Resource. Opponent + dialogue/cutscene paths + background image. |
| `FightRecord` | `scripts/resources/fight_record.gd` | Resource. BattleData + meta (fight_id, money, flags). |
| `SeasonData` | `scripts/resources/season_data.gd` | Resource. Fight pool + end conditions. |
| `GymData` | `scripts/resources/gym_data.gd` | Resource. gym_name, money (cents), inventory, facilities. |
| `EquipmentData` | `scripts/resources/equipment_data.gd` | Resource. Item definition for the catalogue. |

### Top-Level Scene Flow

```
main_menu.tscn
  ├── NEW GAME  → start_new_game_no_tutorial() → tutorial_step=10 → TutorialSequence
  ├── TUTORIAL  → start_new_game()             → tutorial_step=0  → TutorialSequence
  └── CONTINUE  → continue_game()              → tutorial or hub

TutorialSequence → (various fight/cutscene steps) → gym naming → hub

GymHub (between fights)
  ├── CALENDAR overlay  (CanvasLayer 5)
  ├── MAP overlay       (CanvasLayer 6)
  └── CATALOGUE overlay (CanvasLayer 7)

Any fight:  launch_fight(record) → BattleSequence → FightScene
After fight: on_fight_complete(won) → season end OR gym hub
Season end:  start_next_season() → generate season → save → gym hub
```

### Signal Flow — Combat

```
CombatManager                          FightScene
     |-- request_player_input -------->|  (show move menu)
     |<-- submit_player_queue ---------|  (player selects moves)
     |-- opponent_telegraphed -------->|  (show region hint)
     |-- phase_resolved -------------->|  (update bars, poses)
     |-- phase_resolved -------------->| BattleSequence (spar threshold check)
     |-- fight_ended ---------------->|  (show winner, reveal restart)
     |-- fight_ended ---------------->| BattleSequence (post-fight sequence)
```

---

## Critical Architectural Constraints

These are **non-negotiable**. Do not violate them.

1. **`change_scene_to_file` is only called in `SceneCoordinator`** — one documented
   exception: `debug.gd`, which calls it directly. This is intentional and isolated.

2. **All UI is built entirely in code** — no editor-placed child nodes in any scene.
   Every node is instantiated and added in `_ready()` or `_build_ui()`.

3. **`CombatResolver` is stateless** — it is called only by `CombatManager`. It holds
   no state between calls.

4. **`FightScene` has no narrative knowledge** — it communicates only with
   `CombatManager` via signals. It does not know whether a fight is a spar, tutorial,
   or season fight.

5. **No procedural `.tres` files written to disk** — generated season data is
   constructed in memory and serialised into the JSON save file.

6. **Money is stored in cents (integer)** — `gym_data.money`, `money_reward`, all
   catalogue prices, and all debug seed values are integer cent counts.
   Use `GameState.format_money(cents)` everywhere money is displayed. Never use
   `"$%d"` format strings directly.

7. **`set_fight_visible(bool)` not `hide()`** — `FightScene`'s UI is a `CanvasLayer`
   child. `CanvasLayer` ignores parent `Node2D` visibility. Always call
   `set_fight_visible()` which toggles `_canvas.visible` directly.

---

## Design Decisions Already Made

- **Phased queuing over real-time** — player queues moves, then they resolve together.
  Tractable and testable.
- **Blocking restores stamina** — realistic anchoring; makes defence an active choice.
- **block_efficiency separate from base_damage** — sloppy/trained distinction lives
  entirely in data; no logic changes as moves upgrade.
- **FightRecord holds BattleData inline** — procedural fights have no file path;
  inline allows SeasonGenerator to build complete records in memory.
- **fight_id over battle_data_path** — stable string ID assigned at creation.
  Procedural format: `"s{season}_{index}"`, `"s{season}_tournament"`.
- **Generated season in save file** — atomic save; one file to back up.
- **Money as integer cents** — avoids float display errors. $1.23 = 123.
- **tutorial_step set before launch_fight** — scene change destroys TutorialSequence;
  step must be saved first.
- **Spars not tracked** — no money, no narrative flags; tracking would pollute
  `completed_fight_ids`.
- **unlocked_move_names set in code** — move tier is runtime state; baking it into
  .tres would break new game resets.
- **Equipment inventory as Array[String] of item_ids** — simple, serialisable,
  compatible with the catalogue's in-memory item construction.
- **Background images are optional everywhere** — all image loading is guarded with
  `ResourceLoader.exists()`. Missing files fall back to a solid colour. Never crash
  on a missing asset.
- **PNG for character sprites, not SVG** — art pipeline is raster (Stable Diffusion →
  ComfyUI frame sequences). SVG auto-trace of complex character art is lossy and
  produces large files. Godot rasterizes SVGs at import anyway.

---

## Directory Structure

```
assets/
├── backgrounds/    PNG 1280×720 fight/scene backgrounds
│   ├── bg_bar_interior.png
│   ├── bg_tutorial_gym_interior.png
│   ├── bg_your_gym_interior.png
│   ├── bg_your_gym_exterior.png
│   ├── bg_punching_bag.png           (~100×200px, transparent, cutscene prop)
│   ├── bg_season_gym_01.png          (regular season fight backgrounds)
│   ├── bg_season_gym_02.png          … through bg_season_gym_06.png
│   ├── bg_season_tournament_01.png   (tournament fight backgrounds)
│   ├── bg_season_tournament_02.png
│   └── bg_season_tournament_03.png
├── fighters/       Character sprite folders (PNG frame sequences)
│   ├── player/                       Player character frames
│   └── opp_001/ … opp_NNN/          Opponent character folders
└── fonts/
    └── PressStart2P-Regular.ttf

data/
├── battles/        Hand-authored BattleData .tres files (tutorial fights)
├── dialogue/       JSON dialogue trees
├── fighters/       Hand-authored FighterData .tres files (player, tutorial opponents)
└── moves/
    └── boxing/     MoveData .tres files

scenes/
├── cutscenes/      Cutscene .tscn + .gd pairs; cutscene_base.gd
├── screens/        Top-level navigable scenes (.tscn files)
└── ui/             Reusable UI components (dialogue_box.tscn)

scripts/
├── autoloads/      All autoload singletons (see table above)
├── helpers/        Stateless helper classes (SeasonGenerator, EquipmentCatalogue)
├── resources/      Resource class definitions
└── scenes/         Scene controller scripts (attached to .tscn roots)
```

---

## How to Build and Run

1. Open the project in **Godot 4.4.2** (Compatibility renderer).
2. Run from the editor with F5, or export via Project → Export.
3. No build step, no dependencies to install — pure GDScript.
4. Save file location: `user://savegame.json`
   - On Linux: `~/.local/share/godot/app_userdata/<project_name>/savegame.json`
   - Delete this file to reset to a fresh game state.
5. Debug panel: press **F1** at any time while `DEBUG := true` in `debug.gd`.
   Set `DEBUG := false` before any release build.

---

## Conventions

### Naming

| Thing | Convention | Example |
|---|---|---|
| Background images | `bg_<context>_<descriptor>.png` | `bg_season_gym_03.png` |
| Season gym backgrounds | `bg_season_gym_NN.png` | `bg_season_gym_01.png` |
| Tournament backgrounds | `bg_season_tournament_NN.png` | `bg_season_tournament_02.png` |
| Fighter sprite folders | `player/` and `opp_NNN/` | `opp_007/` |
| Sprite frame files | `<pose>_NNN.png` (zero-padded) | `neutral_001.png`, `attack_003.png` |
| Pose names | `neutral`, `attack`, `block`, `hit`, `kick` | (matches combat logic) |
| Move .tres files | `move_<name>.tres` | `move_guard_high.tres` |
| Fighter .tres files | `fighter_<name>.tres` | `fighter_player.tres` |
| fight_id (procedural) | `s{season}_{index}` or `s{season}_tournament` | `s2_fight_3` |
| Equipment item_id | snake_case noun | `heavy_bag`, `used_wraps` |
| Dialogue JSON | `<context>_<beat>.json` | `tutorial_bar_win.json` |
| Autoload scripts | `<name>.gd` matching the autoload name exactly | `game_state.gd` |

### Code Patterns

- **UI always built in code.** `_build_ui()` called from `_ready()`. No editor nodes.
- **CanvasLayer overlays** for panels that float over the scene (calendar, map,
  catalogue, debug, cutscenes). Never use `Popup` or editor-placed layers.
- **ResourceLoader.exists() guard** before every `load()` of an asset that might not
  exist. Always provide a colour fallback.
- **Static functions** on helper classes (`SeasonGenerator.generate_season()`,
  `EquipmentCatalogue.get_all()`). Do not instantiate these classes.
- **`_finishing` guard pattern** in `BattleSequence` — prevents `_finish()` running
  twice when both a dialogue `"finish"` event and `dialogue_ended` signal fire.
- **Typed arrays** — use `Array[SomeType]` wherever possible for GDScript type safety.
- **push_error not assert** for recoverable filesystem/resource failures.
- **Money formatting** — always `GameState.format_money(cents)`. Never `"$%d"`.
- **Cents throughout** — all money values (stored, passed, compared) are integer cents.
  $87.55 = 8755. Document cent values in comments: `# $500.00 in cents`.

### What Goes Where

- **Persistent data changes** → `GameState`
- **Scene transitions** → `SceneCoordinator`
- **Fight flow decisions** → `CombatManager`
- **Damage calculation** → `CombatResolver`
- **Procedural generation** → `SeasonGenerator` (seasons), `EquipmentCatalogue` (items)
- **UI rendering** → the scene's own `.gd` file

---

## Save File Schema (current)

```json
{
    "gym_name": "string",
    "money": 8755,
    "inventory": ["item_id", ...],
    "facilities": {},
    "completed_fight_ids": ["s1_fight_0", ...],
    "season_wins": 0,
    "season_losses": 0,
    "season_money_earned": 0,
    "current_season_number": 1,
    "narrative_flags": { "tutorial_complete": true },
    "current_season_path": "generated",
    "tutorial_step": 9,
    "player_unlocked_moves": ["Jab", "Hook", ...],
    "generated_season": {
        "season_name": "Season 1",
        "end_on_required_fight_ids": ["s1_tournament"],
        "fight_pool": [
            {
                "display_name": "vs. Danny Kowalski",
                "fight_id": "s1_fight_0",
                "money_reward": 12500,
                "is_required": false,
                "is_tournament": false,
                "background_image": "res://assets/backgrounds/bg_season_gym_03.png",
                "flags_on_completion": [],
                "required_flags": [],
                "opponent": {
                    "fighter_name": "Danny Kowalski",
                    "max_health": 94.3,
                    "max_stamina": 83.1,
                    "queue_size": 1,
                    "randomness_reduction": 0.12,
                    "reflex_level": 0,
                    "aggression": 0.48,
                    "perception": 0.0,
                    "moves_folder": "res://data/moves/boxing"
                }
            }
        ]
    }
}
```

Old saves missing `inventory` default to `[]`. Old saves missing `background_image`
default to `""` (dark colour fallback). Schema is backwards-compatible by design.
