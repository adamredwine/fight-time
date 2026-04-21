# Combat Manager Roguelike — Developer Guide

## 1. Project Overview

A hybrid martial arts management sim and roguelike fighter built in Godot 4.6.2 (Compatibility renderer) targeting desktop platforms (Linux/Windows/Mac). Resolution: 1280×720. Development platform: Ubuntu Linux.

### Core Loop
- **Management phase** (between seasons/fights): allocate resources, train fighters, recruit staff, manage gym
- **Combat phase**: phased action selection system where the player queues moves, they resolve against the opponent, then the next phase begins

### Design Pillars
- Training directly dictates available moveset and stamina pool
- Combat is consequential — stamina, health, and move quality are all meaningful
- Roguelike progression: winning earns money to upgrade the gym and unlock perks
- Realism-anchored: combat resolution reflects real fighting physics where possible

### Current Development Stage
Full tutorial sequence implemented and playable end-to-end (bar fight → gym tour → sparring → gym owner fight → gym naming → hub). Tutorial can be skipped from the main menu. Procedural season generation working with a scrollable fight calendar and map overlay. Season end summary screen implemented. First-pass background images wired into fights, cutscenes, and the gym hub. Moveset gating implemented: player starts with sloppy moves, unlocks trained basics after the gym tour. Stamina greying implemented in the move menu. Debug panel implemented (F1, DEBUG flag). Management layer, detailed gym visuals, and map visuals are stubbed.

---

## 2. Architecture

### Autoloads (Global Singletons)
Seven autoloads are registered under **Project → Project Settings → Autoload**. Order matters — `Debug` must be last because it calls `GameState` and `SceneCoordinator` at startup.

| Name | File | Role |
|---|---|---|
| `CombatResolver` | `scripts/autoloads/combat_resolver.gd` | Pure damage math. No state. |
| `CombatManager` | `scripts/autoloads/combat_manager.gd` | Fight flow orchestration. Holds fight state. |
| `DialogueManager` | `scripts/autoloads/dialogue_manager.gd` | Loads and drives JSON dialogue trees. No UI. |
| `CutsceneManager` | `scripts/autoloads/cutscene_manager.gd` | Owns the cutscene CanvasLayer. Instantiates and plays cutscene scenes by path. |
| `GameState` | `scripts/autoloads/game_state.gd` | Single source of truth for all persistent game data. Owns save/load. |
| `SceneCoordinator` | `scripts/autoloads/scene_coordinator.gd` | The only place `change_scene_to_file` is called. Owns all top-level scene transitions. |
| `Debug` | `scripts/autoloads/debug.gd` | Debug panel (F1). No-op when `DEBUG = false`. See §Debug. |

The separation is intentional. `CombatResolver` is stateless. `CombatManager` owns fight state. `DialogueManager` owns dialogue state. `CutsceneManager` owns the cutscene layer and lifecycle. `GameState` owns persistent data. `SceneCoordinator` owns navigation. None of these know about each other except through deliberate calls.

`SeasonGenerator` is a `RefCounted` helper class (not an autoload). It is called by `SceneCoordinator.start_next_season()` and by `TutorialSequence` at tutorial completion. Its `class_name` makes it globally available.

### Folder Structure
```
assets/
├── backgrounds/    PNG fight/scene backgrounds (1280×720)
├── fighters/       SVG fighter pose sprites
└── fonts/          PressStart2P-Regular.ttf

data/
├── battles/        Hand-authored BattleData .tres files
├── dialogue/       JSON dialogue trees
├── fighters/       Hand-authored FighterData .tres files
└── moves/
    ├── boxing/     MoveData .tres files
    └── kickboxing/ (empty — reserved for future style)

scenes/
├── cutscenes/      Cutscene .tscn + .gd pairs; also cutscene_base.gd
├── screens/        Top-level navigable scenes
└── ui/             Reusable UI components (dialogue_box.tscn)

scripts/
├── autoloads/      All autoloads including debug.gd
├── helpers/        SeasonGenerator and future stateless helpers
├── resources/      Resource class definitions (MoveData, FighterData, etc.)
└── scenes/         Scene controller scripts
```

### Scene Structure (Current)
```
scenes/screens/
├── main_menu.tscn
│     Root: Node. Title screen. Buttons: NEW GAME, TUTORIAL, CONTINUE, QUIT.
│     NEW GAME → SceneCoordinator.start_new_game_no_tutorial()
│     TUTORIAL → SceneCoordinator.start_new_game()
├── tutorial_sequence.tscn
│     Root: Node. Linear scripted tutorial. Step machine driven by GameState.tutorial_step.
│     Persists across scene changes via SceneCoordinator.post_fight_scene = TUTORIAL_SCENE.
├── gym_hub.tscn
│     Root: Node. Player's home base between fights.
│     Top bar: gym name and money. Nav bar: CALENDAR and MAP buttons.
│     Calendar and map open as CanvasLayer overlays (layers 5 and 6).
│     Background: bg_your_gym_interior.png, falls back to solid colour.
├── battle_sequence.tscn
│     Root: Node. Orchestrates full battle experience.
│     Reads BattleData from GameState.current_fight_record.battle_data.
│     Owns DialogueBox, loads FightScene at runtime.
│     Hides FightScene via set_fight_visible(false) before post-fight sequence.
│     Applies spar thresholds (50% health / 25% stamina) via phase_resolved signal.
├── fight_scene.tscn
│     Root: Node2D. Pure combat — no narrative knowledge.
│     Instantiated by BattleSequence at runtime.
│   └── _canvas (CanvasLayer, built in code)
│       ├── TextureRect or ColorRect  — background image or fallback
│       ├── VBoxContainer  — player status (name, health bar, stamina bar)
│       ├── VBoxContainer  — opponent status
│       ├── Label          — phase instruction
│       ├── Label          — telegraph hint
│       ├── RichTextLabel  — combat log (hidden; retained for future use)
│       ├── ScrollContainer/VBoxContainer — move menu (disabled+dimmed when unaffordable)
│       └── Button         — restart (hidden until fight ends)
├── season_end_screen.tscn
│     Root: Node. W/L record, money earned, gym funds. Next Season button.

scenes/ui/
└── dialogue_box.tscn
      Root: CanvasLayer. Reusable dialogue UI.

scenes/cutscenes/
├── cutscene_bar_intro.tscn / .gd
├── cutscene_bar_resolution_win.tscn / .gd
├── cutscene_bar_resolution_loss.tscn / .gd
├── cutscene_found_gym.tscn / .gd
├── cutscene_base.gd       (base class)
└── cutscene_manager.gd    (autoload; also registered at scripts/autoloads/)
```

All UI is built entirely in code — no editor-placed child nodes in any scene.

### Signal Flow — Combat
```
CombatManager                          FightScene
     |                                     |
     |-- request_player_input ------------>|  (show move menu)
     |<-- submit_player_queue -------------|  (player selects moves)
     |-- opponent_telegraphed ------------>|  (show region hint, if perception > 0)
     |-- phase_resolved ------------------>|  (update bars)
     |                      also --------->| BattleSequence (spar threshold check)
     |-- fight_ended --------------------->|  (show winner, reveal restart button)
     |-- fight_ended --------------------->| BattleSequence
                                             (set_fight_visible(false), post-fight sequence)
```

### Signal Flow — Dialogue
```
DialogueManager --> DialogueBox        node_advanced, choices_presented, dialogue_ended
DialogueManager --> BattleSequence     event_fired ("start_fight", "finish")
DialogueManager --> BattleSequence     dialogue_ended (fallback → _finish())
DialogueManager --> TutorialSequence   event_fired, dialogue_ended
```

### Signal Flow — Cutscenes
```
CutsceneManager.play(path) --> CutsceneBase._build(), AnimationPlayer.play("main")
CutsceneBase --> CutsceneManager: finished
CutsceneManager.cutscene_finished --> BattleSequence / TutorialSequence (CONNECT_ONE_SHOT)
```

### Top-Level Scene Flow
```
main_menu.tscn
     |-- NEW GAME  --> start_new_game_no_tutorial() --> tutorial_step=10 --> TutorialSequence
     |                    (step 10: unlock_basic_moves, gym naming → step 9 → hub)
     |-- TUTORIAL  --> start_new_game() --> tutorial_step=0 --> TutorialSequence
     |-- CONTINUE  --> continue_game() --> tutorial or hub depending on save state

After each fight:
     on_fight_complete(won) --> season end screen OR gym hub

Season end:
     start_next_season() --> generate season --> save --> gym hub
```

### Battle Sequence Flow
```
launch_fight(record) --> GameState.current_fight_record = record --> battle_sequence.tscn

_ready(): load BattleData, player_data; instantiate DialogueBox; connect signals; _begin()

_begin():
  pre_fight_cutscene? --> play --> then pre_fight_dialogue or _start_fight()
  pre_fight_dialogue? --> show/start --> "start_fight" event --> _start_fight()
  else: _start_fight()

_start_fight():
  _dialogue_box.visible = false
  instantiate FightScene, init(player, opponent, background_image)
  await frame; CombatManager.start_fight()
  if is_spar: connect phase_resolved

on phase_resolved (spar): threshold check → end_fight_narratively if hit
on fight_ended: set_fight_visible(false) → _start_post_fight_sequence()
  win/loss cutscene? → play → then dialogue or _finish()
  win/loss dialogue? → show/start → "finish" event OR dialogue_ended → _finish()
  else: _finish()

_finish() [_finishing guard]:
  if is_spar: await 1.5s
  SceneCoordinator.on_fight_complete(_fight_won)
```

### Tutorial Sequence Flow
```
Step 0:  bar intro cutscene → tutorial_step=2, save, launch bar fight
Step 2:  set narrative flag → win/loss cutscene → win/loss dialogue → step 3
Step 3:  gym tour dialogue → unlock_basic_moves() → step 4
Step 4:  SPAR AGAIN → step 5, launch spar | I'M READY → step 7, launch gym owner fight
Step 5:  → step 4 (no save)
Step 7:  won → step 8 | lost → retry UI (TRY AGAIN → re-launch | MOVE ON → step 8)
Step 8:  found_gym cutscene → gym naming screen → step 9
Step 9:  set tutorial_complete, generate Season 1, save, open hub
Step 10: unlock_basic_moves() → gym naming screen → step 9
         (entry point for NEW GAME / skip-tutorial path)
```

Key rule: `tutorial_step` is always set **before** calling `launch_fight`.

---

## 3. Data Model

### MoveData (`scripts/resources/move_data.gd`)

| Field | Type | Purpose |
|---|---|---|
| `move_name` | String | Display name |
| `action_type` | ActionType enum | `ATTACK` or `BLOCK` |
| `region` | Region enum | `HIGH`, `MID`, or `LOW` |
| `stamina_cost` | float | Attacks: deducted. Blocks: restored. |
| `base_damage` | float | Raw damage before multipliers. 0 for BLOCK. |
| `block_efficiency` | float | BLOCK only. 1.0 = trained, 0.5 = sloppy. |
| `description` | String | Flavour text. |

**Naming convention:** Sloppy moves follow `Sloppy [Region] [Type]` (e.g. "Sloppy High Block", "Sloppy Low Kick").

**Move roster:**

| File | Name | Type | Region | Damage | Stamina | Block Eff. |
|---|---|---|---|---|---|---|
| move_sloppy_punch.tres | Sloppy Punch | ATTACK | HIGH | 15 | 22 | — |
| move_sloppy_low_kick.tres | Sloppy Low Kick | ATTACK | LOW | 22 | 26 | — |
| move_sloppy_block_high.tres | Sloppy High Block | BLOCK | HIGH | — | 6 | 0.5 |
| move_sloppy_block_mid.tres | Sloppy Mid Block | BLOCK | MID | — | 6 | 0.5 |
| move_sloppy_block_low.tres | Sloppy Low Block | BLOCK | LOW | — | 6 | 0.5 |
| move_jab.tres | Jab | ATTACK | HIGH | 12 | 12 | — |
| move_hook.tres | Hook | ATTACK | HIGH | 35 | 30 | — |
| move_body_blow.tres | Body Blow | ATTACK | MID | 22 | 20 | — |
| move_leg_kick.tres | Leg Kick | ATTACK | LOW | 18 | 18 | — |
| move_guard_high.tres | Guard High | BLOCK | HIGH | — | 4 | 1.0 |
| move_guard_mid.tres | Guard Mid | BLOCK | MID | — | 4 | 1.0 |
| move_guard_low.tres | Guard Low | BLOCK | LOW | — | 4 | 1.0 |

---

### FighterData (`scripts/resources/fighter_data.gd`)

| Field | Type | Purpose |
|---|---|---|
| `fighter_name` | String | Display name |
| `max_health` | float | Health ceiling |
| `max_stamina` | float | Stamina ceiling |
| `current_health` | float | Live. Set by `reset_for_fight()`. Do not set in .tres. |
| `current_stamina` | float | Live. Same note. |
| `queue_size` | int | Moves queued per phase. |
| `randomness_reduction` | float | 0.0 = full ±20% variance. 1.0 = none. |
| `reflex_level` | int | 0 = no auto-fill. |
| `aggression` | float | AI only. 0.0 = defensive, 1.0 = aggressive. |
| `perception` | float | Player only. Telegraph hint quality. |
| `base_move_weights` | Array[float] | AI only. Empty = uniform. |
| `available_moves` | Array[MoveData] | Moves accessible in combat. Populated by `load_moves_from_folder()`. |
| `moves_folder` | String | If set, loads all .tres as MoveData at fight start. Set in code for player. |
| `unlocked_move_names` | Array[String] | If non-empty, filters `available_moves` to named moves only. Set in code, not .tres. |
| `_all_moves` | Array[MoveData] | Internal. Full folder pool before filtering. |

**Key methods:** `reset_for_fight()`, `load_moves_from_folder()`, `_apply_unlock_filter()`, `unlock_move(name)`, `get_weight_for_move(index)`

---

### BattleData (`scripts/resources/battle_data.gd`)

| Field | Type | Purpose |
|---|---|---|
| `opponent` | FighterData | The opponent |
| `pre_fight_cutscene` | String | Path. Empty = skip. |
| `pre_fight_dialogue` | String | Path. Empty = skip. |
| `win_cutscene` | String | Path. Empty = skip. |
| `win_dialogue` | String | Path. Empty = skip. |
| `loss_cutscene` | String | Path. Empty = skip. |
| `loss_dialogue` | String | Path. Empty = skip. |
| `background_image` | String | PNG path for fight background. Empty = dark fallback. |

**Important:** For tutorial fights handled by TutorialSequence directly (e.g. bar fight), all dialogue and cutscene fields must be empty.

---

### FightRecord (`scripts/resources/fight_record.gd`)

| Field | Type | Purpose |
|---|---|---|
| `display_name` | String | Shown in calendar/map UI |
| `description` | String | Optional flavour text |
| `fight_id` | String | Unique ID for completion tracking. Procedural format: `"s{season}_{index}"`. |
| `battle_data` | BattleData | Inline — no path loading needed. |
| `money_reward` | int | Added to funds on win |
| `is_required` | bool | Shown as REQUIRED in calendar |
| `is_spar` | bool | Threshold exit; no tracking. |
| `is_tournament` | bool | Shown as TOURNAMENT. No current mechanical effect. |
| `flags_on_completion` | Array[String] | Narrative flags set on completion |
| `required_flags` | Array[String] | All must be set for fight to appear |

---

### SeasonData (`scripts/resources/season_data.gd`)

| Field | Type | Purpose |
|---|---|---|
| `season_name` | String | e.g. "Season 1" |
| `fight_pool` | Array[FightRecord] | All available fights |
| `end_on_required_fight_ids` | Array[String] | Season ends when any matching fight_id is completed |
| `end_on_fight_count` | int | Season ends at this count (0 = disabled) |
| `end_on_flags` | Array[String] | Season ends if any flag is set |

---

### SeasonGenerator (`scripts/helpers/season_generator.gd`)
`class_name SeasonGenerator`, extends `RefCounted`. Called as `SeasonGenerator.generate_season(n)`.

Builds a full season in memory: 5–10 random fighters + 1 tournament fight. Season 1 stats: health 80–110, stamina 70–100, aggression 0.3–0.7. Tournament: health 110–130, stamina 100–120, aggression 0.5–0.8. All opponents: `queue_size = 1`, `reflex_level = 0`, `moves_folder = "res://data/moves/boxing"`.

---

### GymData (`scripts/resources/gym_data.gd`)

| Field | Type | Purpose |
|---|---|---|
| `gym_name` | String | Set by player at tutorial end. |
| `money` | int | Current funds. |
| `facilities` | Dictionary | Stub — nothing reads this yet. |

---

### GameState (`scripts/autoloads/game_state.gd`)

**Constants:**
```gdscript
SLOPPY_MOVES = ["Sloppy Punch", "Sloppy Low Kick", "Sloppy High Block", "Sloppy Mid Block", "Sloppy Low Block"]
BASIC_MOVES  = ["Jab", "Hook", "Body Blow", "Leg Kick", "Guard High", "Guard Mid", "Guard Low"]
```

**Persistent fields:**

| Field | Type | Notes |
|---|---|---|
| `player_data` | FighterData | Loaded from fighter_player.tres. `moves_folder` and `unlocked_move_names` set in code. |
| `gym_data` | GymData | |
| `current_season_path` | String | `"generated"` or .tres path |
| `current_season` | SeasonData | |
| `current_season_number` | int | |
| `completed_fight_ids` | Array[String] | fight_ids completed this season |
| `season_wins` | int | Post-tutorial only. Reset each season. |
| `season_losses` | int | Post-tutorial only. Reset each season. |
| `season_money_earned` | int | Reset each season. |
| `narrative_flags` | Dictionary | String → bool |
| `tutorial_step` | int | |

**Transient (not saved):** `current_fight_record`, `last_fight_won`

**Key methods:**
- `initialize_new_game()` — full reset; sets `moves_folder` and seeds `unlocked_move_names` with `SLOPPY_MOVES`
- `unlock_basic_moves()` — replaces `unlocked_move_names` with `BASIC_MOVES`; filter applied at next fight start
- `set_flag(flag)` / `has_flag(flag)`
- `mark_fight_completed(record)`
- `add_money(amount)`
- `get_available_fights() -> Array[FightRecord]`
- `check_season_end() -> bool`
- `save()` / `load_save() -> bool`

**Save file format** (`user://savegame.json`):
```json
{
    "gym_name": "...",
    "money": 0,
    "facilities": {},
    "completed_fight_ids": [],
    "season_wins": 0,
    "season_losses": 0,
    "season_money_earned": 0,
    "current_season_number": 1,
    "narrative_flags": {},
    "current_season_path": "generated",
    "tutorial_step": 0,
    "player_unlocked_moves": ["Sloppy Punch", "Sloppy Low Kick", "Sloppy High Block", "Sloppy Mid Block", "Sloppy Low Block"],
    "generated_season": { ... }
}
```
`player_unlocked_moves` defaults to `SLOPPY_MOVES` if absent (old save compatibility).

---

### SceneCoordinator (`scripts/autoloads/scene_coordinator.gd`)
The only place `change_scene_to_file()` is called — with one documented exception (see §Debug).

**Scene constants:**
```
MAIN_MENU_SCENE       = "res://scenes/screens/main_menu.tscn"
GYM_HUB_SCENE         = "res://scenes/screens/gym_hub.tscn"
BATTLE_SEQUENCE_SCENE = "res://scenes/screens/battle_sequence.tscn"
TUTORIAL_SCENE        = "res://scenes/screens/tutorial_sequence.tscn"
SEASON_END_SCENE      = "res://scenes/screens/season_end_screen.tscn"
```

**Key methods:**
- `start_new_game()` — initialize, tutorial step 0
- `start_new_game_no_tutorial()` — initialize, tutorial step 10 (gym naming only)
- `continue_game()` — load save, route to tutorial or hub
- `launch_fight(record)` — set current_fight_record, load BattleSequence
- `on_fight_complete(won)` — update GameState, save, check season end, transition
- `open_hub()`
- `start_next_season()`

**`post_fight_scene`** — normally `GYM_HUB_SCENE`. Set to `TUTORIAL_SCENE` by TutorialSequence before fights. Reset to GYM_HUB_SCENE after each use.

---

## 4. Debug System

`scripts/autoloads/debug.gd` — registered autoload, must be **last** in autoload list.

**`const DEBUG := true`** — set to `false` before shipping. When false, the autoload is completely inert.

**Toggle:** F1 at any time. Renders on CanvasLayer 100.

### Panel Sections

**Tutorial Steps** — `initialize_new_game()`, set step, save, load TutorialSequence:

| Button | Step |
|---|---|
| Step 0 — Bar Intro | 0 |
| Step 2 — Post Bar Fight | 2 |
| Step 3 — Gym Tour | 3 |
| Step 4 — Spar Loop | 4 |
| Step 7 — Post Gym Owner | 7 |
| Step 8 — Found Gym | 8 |
| Step 10 — Name Gym Only | 10 |

**Game State:**
- *Hub — Season 1*: debug gym, $500, Season 1 generated, tutorial_complete set
- *Season End Screen*: 4W/2L, $450 earned

**Test Fights:** Easy (80hp/0.3), Medium (100hp/0.5), Hard (130hp/0.75). Returns to hub after fight. Auto-initialises post-tutorial state if needed.

### Architecture Exception
`Debug` calls `get_tree().change_scene_to_file()` directly for tutorial step jumps and season end screen — the one permitted exception to the SceneCoordinator rule. Acceptable because it only runs when `DEBUG = true` and is isolated in one file. If scene paths change, update `debug.gd` alongside `scene_coordinator.gd`.

---

## 5. Dialogue System

### DialogueManager
Pure state machine. No UI knowledge.

**API:** `start_dialogue(path)`, `advance(choice_index)`, `is_active()`

**Signals:** `dialogue_started`, `node_advanced(speaker, text)`, `choices_presented(choices)`, `event_fired(event_name)`, `dialogue_ended(dialogue_id)`

### JSON Format
```json
{
    "id": "example",
    "nodes": {
        "start": { "speaker": "Name", "text": "Line.", "next": "node2" },
        "choice_node": {
            "speaker": "Name", "text": "Question?",
            "choices": [
                { "text": "Option A", "next": "node_a" },
                { "text": "Option B", "next": "node_b" }
            ]
        },
        "terminal": { "speaker": "Name", "text": "Last line.", "event": "finish", "next": null }
    }
}
```

`next: null` emits `dialogue_ended`. `event` fires `event_fired` before advancing.

**Known events:** `"start_fight"` → `BattleSequence._start_fight()`, `"finish"` → `BattleSequence._finish()`

### Dialogue Files
```
res://data/dialogue/
├── tutorial_bar_win.json
├── tutorial_bar_loss.json
├── tutorial_gym_tour.json
├── tutorial_ready_to_fight.json
├── tutorial_gym_owner_post_fight_win.json
└── tutorial_gym_owner_post_fight_loss.json
```

---

## 6. Cutscene System

### CutsceneManager
Owns CanvasLayer at layer 10. **API:** `play(path)`, `skip()`. **Signal:** `cutscene_finished`.

### CutsceneBase
`class_name CutsceneBase`, `res://scenes/cutscenes/cutscene_base.gd`. Override `_build()`.

**Helpers:** `_make_background(color)`, `_make_sprite(path, pos, scale)`, `_make_label(text, pos, size, color)`, `_make_panel(pos, size, color)`, `_add_value_track(anim, path, interp)`, `_register_animation(anim)`

**Background images in cutscenes** — use a TextureRect with ResourceLoader.exists() guard:
```gdscript
var bg_path := "res://assets/backgrounds/bg_your_gym_exterior.png"
var node: Node
if ResourceLoader.exists(bg_path):
    var rect        := TextureRect.new()
    rect.texture     = load(bg_path) as Texture2D
    rect.stretch_mode = TextureRect.STRETCH_SCALE
    rect.size        = Vector2(1280, 720)
    rect.position    = Vector2.ZERO
    rect.name        = "NodeName"
    node             = rect
else:
    node      = _make_background(Color(0.12, 0.11, 0.10))
    node.name = "NodeName"
add_child(node)
```
Node name must match animation track path. TextureRect and ColorRect both support `modulate` animation.

### Existing Cutscenes

| Scene | Description | Duration | Step |
|---|---|---|---|
| `cutscene_bar_intro.tscn` | Bar fight intro | — | 0 |
| `cutscene_bar_resolution_win.tscn` | Player walks out confidently | 5s | 2 (win) |
| `cutscene_bar_resolution_loss.tscn` | Player staggers out | 5s | 2 (loss) |
| `cutscene_found_gym.tscn` | Title card → street walk → abandoned building | 9s | 8 |

### Background Assets
All 1280×720 PNG. ResourceLoader.exists() guards throughout — missing files fall back to colour.

```
res://assets/backgrounds/
├── bg_bar_interior.png           Set in battle_tutorial_bar.tres (inspector)
├── bg_tutorial_gym_interior.png  Set in code: _make_spar_record(), _make_gym_owner_record()
├── bg_your_gym_interior.png      Gym hub; cutscene_found_gym beat 3
├── bg_your_gym_exterior.png      cutscene_found_gym beat 2
└── bg_punching_bag.png           Prop in cutscene_found_gym beat 3 (~100×200px, transparent bg)
```

---

## 7. Combat System

### Phase Structure
1. Passive stamina recovery (6% of max_stamina)
2. Opponent queue built via weighted random selection
3. Telegraph emitted if perception > 0
4. Player input requested
5. Player submits queue
6. Moves resolved pair-by-pair
7. Damage applied, stamina costs deducted
8. Check knockout / phase limit
9. 1-second delay

### Move Menu Stamina Gating
Attack buttons with `stamina_cost > player_data.current_stamina` are disabled and dimmed (`modulate = Color(0.5, 0.5, 0.5)`). Blocks are never greyed.

### Spar Fights
Either fighter reaching ≤ 50% health or ≤ 25% stamina ends the spar via `end_fight_narratively(player)`. No money, no tracking.

### Move Resolution (per pair)

| Player | Opponent | Result |
|---|---|---|
| ATTACK (X) | BLOCK (X) | Damage = base × (1 − 0.10 × block_efficiency) × stamina_ratio |
| ATTACK (X) | BLOCK (Y) | Damage = base × 0.75 × stamina_ratio |
| BLOCK (X) | ATTACK (X) | Symmetric |
| BLOCK (X) | ATTACK (Y) | Symmetric |
| ATTACK (X) | ATTACK (Y) | Both take damage per attack_matrix × stamina_ratio |
| BLOCK | BLOCK | No damage |

**Constants:** `BLOCK_SUCCESS_MULT = 0.10`, `BLOCK_FAIL_MULT = 0.75`, `BASE_VARIANCE = 0.20`

### Attack Matrix
```
[attacker][defender] = [dealt_mult, received_mult]
HIGH/HIGH:[1.00,1.00]  HIGH/MID:[1.00,0.95]  HIGH/LOW:[0.75,1.15]
MID/HIGH: [0.95,1.00]  MID/MID: [1.00,1.00]  MID/LOW: [0.90,0.85]
LOW/HIGH: [0.85,0.75]  LOW/MID: [0.90,0.90]  LOW/LOW: [1.00,1.00]
```
Numbers are placeholders — structure is permanent.

### Stamina Model
Attacks deduct, blocks restore, 6% passive recovery per phase. Damage multiplied by stamina ratio. Clamped to [0, max].

### Opponent AI
Weighted random with reactive adjustment. Losing fighters attack more (aggression-scaled). Winning fighters: high aggression attacks, low aggression blocks. Weights floored at 0.1.

### Telegraph System
`perception = 0`: no hint. `0 < p < 0.5`: hint, may be wrong. `p >= 0.5`: reliable.

### Fight Resolution
Knockout (health = 0), Decision (MAX_PHASES = 20, points), Draw, or Narrative (`end_fight_narratively`).

---

## 8. Design Decisions

**Phased queuing over real-time** — tractable, testable, strategically interesting. Real-time mode would only need to honour the four-point interface: `start_fight`, `end_fight_narratively`, `fight_ended`, `phase_resolved`.

**Blocking restores stamina** — realistic anchoring; makes defence an active tactical choice.

**Attack matrix as [attacker][defender]** — the two multipliers are directional; a symmetric table loses information.

**block_efficiency separate from base_damage** — sloppy/trained distinction is entirely in data; no logic changes as moves upgrade.

**FightRecord holds BattleData inline** — procedural fights have no file path; inline allows SeasonGenerator to build complete records in memory.

**fight_id over battle_data_path** — same reason; stable string ID assigned at creation.

**Generated season in save file** — atomic save; one file to back up.

**dialogue_ended fallback in BattleSequence** — prevents player getting stuck if a JSON tree lacks a "finish" event. `_finishing` guard prevents double execution.

**Spars not tracked** — no money, no narrative flags; tracking would pollute completed_fight_ids.

**Money as integer** — avoids float display errors.

**tutorial_step set before launch_fight** — scene change destroys TutorialSequence; step must be saved first.

**set_fight_visible() over hide()** — FightScene's UI is a CanvasLayer child; CanvasLayer ignores Node2D parent visibility. `set_fight_visible()` toggles `_canvas.visible` directly.

**unlocked_move_names set in code** — move tier is runtime state; baking it into .tres would break new game resets and require writing .tres files to persist progression.

**Combat log hidden, not removed** — data still populated; trivial to re-expose for debugging or a post-fight summary screen.

**Skip-tutorial routes through step 10** — reuses gym naming screen and step 9 completion logic; step 10 calls `unlock_basic_moves()` to compensate for the skipped gym tour.

**Debug as autoload** — always present regardless of active scene; F1 works anywhere without scene modifications. Inert when `DEBUG = false`.

---

## 9. Current State

### Working
- Full phase loop, health/stamina tracking, damage model
- Stamina greying in move menu
- Moveset gating (SLOPPY_MOVES → BASIC_MOVES after gym tour)
- Move roster: 5 sloppy + 7 trained basics
- Weighted opponent AI with reactive adjustment
- Telegraph/perception system
- Narrative fight exit, restart handling
- Dialogue system, cutscene system
- Full tutorial (steps 0–9) + skip-tutorial path (step 10)
- Main menu: NEW GAME (skip), TUTORIAL, CONTINUE, QUIT
- Spar fights, gym owner fight, gym naming
- Gym hub with calendar and map overlays
- Procedural season generation, season end screen, multi-season loop
- Save/load (JSON)
- Background images: fights, hub, cutscenes (all with colour fallback)
- Debug panel (F1, DEBUG flag, tutorial step jumps, test fights)

### Stubbed / Not Yet Implemented
- Settings screen
- Reflex auto-fill (logic exists, untested)
- Management phase (training, recruitment, facilities)
- GymData.facilities (exists, nothing reads it)
- Multiple fighters / roster management
- Tournament bracket expansion
- Cornerman mechanics
- Injury and aging
- Weapons disciplines (flagged for later)
- Gym hub clickable equipment
- Map visual with location pins
- Season differentiation (all seasons use same generator parameters)
- Fighting style variety (all opponents boxing only)
- Background images for procedural season fights
- Multiplayer

### Known Issues
- None currently

### Immediate Next Steps
1. **Management phase foundation** — training sessions that cost money/slots; unlock or improve moves and stats
2. **Season differentiation** — stat ranges and name pools per tier
3. **Gym hub visual** — clickable equipment, calendar/map on wall
4. **Tournament bracket** — multi-fight structure
5. **Season fight backgrounds** — wire `background_image` into SeasonGenerator

---

## 10. Glossary

| Term | Meaning |
|---|---|
| Phase | One cycle: opponent queues → player queues → resolution |
| Queue | Moves committed for the current phase |
| Region | HIGH (head/neck), MID (torso), LOW (legs) |
| Resolution | Pairing moves and computing damage |
| Block efficiency | Damage absorption. 1.0 = trained, 0.5 = sloppy |
| Stamina ratio | current/max. Damage multiplier for attacks. |
| Perception | Player attribute. Controls telegraph hint quality. |
| Aggression | AI attribute. Controls attack/block weighting. |
| Reflex level | Auto gap-fill attribute. |
| Narrative exit | `end_fight_narratively()` — ends fight outside normal conditions |
| Sloppy | Untrained move prefix. Worse stamina economy, lower block efficiency. |
| Telegraph | Per-phase region hint, gated by perception |
| BattleData | Battle definition: opponent, dialogue/cutscene paths, background image |
| FightRecord | BattleData + meta: fight_id, money, flags, is_spar, is_tournament |
| SeasonData | Fight pool + end conditions |
| SeasonGenerator | Stateless helper. Builds SeasonData in memory. |
| GymData | gym_name, money, facilities |
| fight_id | Stable string ID for completion tracking |
| is_spar | Enables threshold exit; skips all tracking |
| is_tournament | Labels the season-closing fight |
| completed_fight_ids | fight_ids completed this season |
| SLOPPY_MOVES | GameState constant. Starting moveset. |
| BASIC_MOVES | GameState constant. Post-gym-tour moveset. |
| unlocked_move_names | Filter on FighterData. Applied by load_moves_from_folder(). Empty = all. |
| player_unlocked_moves | Save file key for move tier persistence |
| post_fight_scene | SceneCoordinator field. Destination after fight. Resets to GYM_HUB after use. |
| _finishing | BattleSequence guard. Prevents _finish() running twice. |
| set_fight_visible(bool) | FightScene method. Toggles _canvas.visible directly (CanvasLayer ignores parent visibility). |
| background_image | BattleData field. PNG path for fight background. Empty = dark fallback. |
| DEBUG | Constant in debug.gd. False before shipping. |
| tutorial_step | GameState int. Position in tutorial step machine. |
| narrative flag | Named bool in GameState.narrative_flags. Gates content. |
