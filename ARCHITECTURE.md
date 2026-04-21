# ARCHITECTURE.md — Deep Dives on Non-Obvious Design

This document covers domain logic and architectural decisions that are subtle enough
to cause mistakes if not understood. Read CLAUDE.md first for the overview.

---

## 1. The Money System

### Storage
All money values are **integer cent counts**. $87.55 is stored as `8755`. This avoids
floating-point display errors (e.g. $12.999999 instead of $13.00) without introducing
a separate float type.

### The Rule
**Every** money value in the codebase — stored in `GymData.money`, in `FightRecord.money_reward`,
in `EquipmentData.price`, in debug seed values — is in cents. There are no dollar floats
anywhere.

### Display
`GameState.format_money(cents: int) -> String` is the single formatting function.
It produces `"$87.55"` from `8755`. **Never** use `"$%d"` or `"$%.2f"` format strings
directly in UI code.

### Arithmetic
Integer arithmetic on cents is exact. `8755 + 1500 = 10255` ($87.55 + $15.00 = $102.55).
No rounding errors. When adding money from a fight win, `GameState.add_money(amount)` updates
both `gym_data.money` and `season_money_earned` atomically.

---

## 2. The Save / Serialisation Layer

### Single File, One Format
Everything lives in `user://savegame.json`. There is no binary save, no partial saves,
no separate files for seasons. The whole game state is written atomically on each save.

### Generated Seasons
`SeasonData`, `FightRecord`, `BattleData`, and `FighterData` objects are built in memory
by `SeasonGenerator` and never written to `.tres` files. They are serialised into the
`generated_season` key of the JSON save by `GameState.serialize_generated_season()` and
reconstructed by `load_generated_season()`.

What is and is not serialised:
- **Serialised**: opponent stats, fight metadata, background_image path, money rewards
- **Not serialised**: `available_moves` (derived from `moves_folder` at fight start),
  `current_health` / `current_stamina` (reset by `reset_for_fight()`)

### Backwards Compatibility
Every `data.get("key", default)` call in `load_save()` and `load_generated_season()`
has a safe default. Adding a new field to the save format requires:
1. Writing it in `save()`
2. Reading it with a default in `load_save()`
3. Nothing else — old saves will use the default silently.

### Key: `current_season_path`
`"generated"` means the season was procedurally built and lives in `generated_season`.
Any other non-empty string is a `.tres` path loaded directly. The tutorial uses
hand-authored `.tres` battle files; procedural seasons use the inline JSON approach.

---

## 3. The Combat System

### Phase Structure (one full cycle)
1. Passive stamina recovery (6% of max_stamina for both fighters)
2. Opponent queue built via weighted random (`_build_opponent_queue`)
3. Telegraph emitted if player's `perception > 0`
4. `request_player_input` signal → `FightScene` shows move menu
5. Player submits queue → `submit_player_queue` → `_resolve_phase`
6. Moves resolved pair-by-pair (see Move Resolution below)
7. Damage applied, stamina costs deducted
8. Knockout check; if none, phase limit check; if none, 1-second timer → next phase

### Move Resolution (pair-by-pair)
Each player move is paired with the corresponding opponent move by index. If queue
sizes differ, `_get_reflex_action()` fills gaps (only if `reflex_level > 0`; otherwise
the uncontested move hits freely).

| Scenario | Damage Calculation |
|---|---|
| ATTACK vs BLOCK (same region) | base × (1 − 0.10 × block_efficiency) × stamina_ratio |
| ATTACK vs BLOCK (different region) | base × 0.75 × stamina_ratio |
| ATTACK vs ATTACK | Both take damage per attack_matrix × stamina_ratio |
| BLOCK vs BLOCK | No damage |
| Uncontested ATTACK | Full base damage × stamina_ratio to defender |

`block_efficiency`: 1.0 for trained blocks, 0.5 for sloppy blocks. Lives in `MoveData`,
not in `FighterData` — the distinction is entirely in data.

### Attack Matrix (directional)
```
[attacker_region][defender_region] = [dealt_mult, received_mult]

HIGH/HIGH: [1.00, 1.00]   HIGH/MID: [1.00, 0.95]   HIGH/LOW: [0.75, 1.15]
MID/HIGH:  [0.95, 1.00]   MID/MID:  [1.00, 1.00]   MID/LOW:  [0.90, 0.85]
LOW/HIGH:  [0.85, 0.75]   LOW/MID:  [0.90, 0.90]   LOW/LOW:  [1.00, 1.00]
```
Numbers are current placeholders. The structure (two asymmetric multipliers per pair)
is permanent. `dealt_mult` scales damage to the defender; `received_mult` scales
counter-damage taken by the attacker in an exchange.

### Stamina Model
- Attacks: deduct `stamina_cost` from attacker
- Blocks: restore `stamina_cost` to blocker (defence is active recovery)
- Passive: +6% max_stamina per phase for both fighters
- Damage scaled by `current_stamina / max_stamina` — exhausted fighters hit softer
- Clamped to [0, max_stamina]

### Opponent AI
Weighted random with reactive adjustment (`_apply_reactivity`):
- Base weights from `base_move_weights` (empty = uniform 1.0)
- Losing fighters attack more (desperation), scaled by `aggression`
- Winning fighters: high `aggression` → attack more; low `aggression` → block more
- All weights floored at 0.1 (no move ever fully disabled)

### Fight End Conditions
1. **Knockout** — either fighter's `current_health` reaches 0 mid-phase
2. **Decision** — `MAX_PHASES = 20` reached; winner is whoever dealt more total damage
3. **Draw** — decision with equal damage
4. **Narrative** — `end_fight_narratively(winner)` called externally (tutorial, spar threshold)
5. **Forced** (debug) — `force_end(winner)` sets `_fight_active = false`, emits
   `fight_ended` with `"decision"` method

### The `_fight_active` Flag
`CombatManager` uses a 1-second `get_tree().create_timer()` between phases. If the
fight ends (by any means) while this timer is pending, the timer callback could fire
into an already-finished fight. `_fight_active` is set `false` by `force_end()` and
checked at the top of `_begin_phase()` — if false, it returns immediately.

---

## 4. The Moveset Gating System

### How It Works
`FighterData.load_moves_from_folder()` loads all `.tres` files from `moves_folder`
into `_all_moves`. Then `_apply_unlock_filter()` copies only the moves whose
`move_name` appears in `unlocked_move_names` into `available_moves`. If
`unlocked_move_names` is empty, all loaded moves are available.

### Tutorial Progression
- New game: `unlocked_move_names = SLOPPY_MOVES` (5 moves)
- After gym tour: `unlock_basic_moves()` replaces the list with `BASIC_MOVES` (7 moves)
- Filter is applied at next fight start (inside `load_moves_from_folder()`)

### Why in Code, Not .tres
If the unlock state were baked into `fighter_player.tres`, a new game reset would need
to rewrite the .tres file, and saves would need to track the .tres content. Instead,
`unlocked_move_names` is set in code (`initialize_new_game`, `unlock_basic_moves`) and
saved as a plain string array in the JSON. Clean separation.

---

## 5. Scene Coordination and the Post-Fight Flow

### The `post_fight_scene` Field
`SceneCoordinator` has a `post_fight_scene` field (normally `GYM_HUB_SCENE`).
`TutorialSequence` sets it to `TUTORIAL_SCENE` before launching a tutorial fight.
After the fight, `on_fight_complete()` uses this field to decide where to go, then
**resets it to `GYM_HUB_SCENE`**. This is a one-shot pattern — set it, use it, reset it.

### The `_finishing` Guard in BattleSequence
`BattleSequence._finish()` can be reached two ways: via a `"finish"` event in a
dialogue JSON, or via the `dialogue_ended` signal as a fallback (in case a dialogue
tree lacks a terminal event). `_finishing` is set true on first call; subsequent calls
return immediately. Without this guard, if both signals fire, `SceneCoordinator` would
receive two `on_fight_complete` calls.

### Spar Threshold
Spar fights connect `CombatManager.phase_resolved` to a threshold check in
`BattleSequence`. If either fighter drops below 50% health or 25% stamina,
`end_fight_narratively(player)` is called (player always "wins" a spar for threshold
purposes). Spars are not tracked in `completed_fight_ids` and award no money.

---

## 6. The Cutscene System

### Ownership
`CutsceneManager` owns a `CanvasLayer` at layer 10. It instantiates cutscene scenes
by path, plays them, and emits `cutscene_finished` when done. Consumers connect to
this signal with `CONNECT_ONE_SHOT` so they don't need to disconnect manually.

### CutsceneBase
All cutscene scripts extend `CutsceneBase`. Override `_build()` to construct the scene.
Use the provided helpers: `_make_background()`, `_make_sprite()`, `_make_label()`,
`_make_panel()`, `_add_value_track()`, `_register_animation()`.

### Background Images in Cutscenes
Always use the `ResourceLoader.exists()` guard pattern:
```gdscript
if ResourceLoader.exists(bg_path):
    var rect := TextureRect.new()
    # ... configure rect
else:
    node = _make_background(Color(0.12, 0.11, 0.10))
```
The node name must match the animation track path. Both `TextureRect` and `ColorRect`
support `modulate` animation, so fade-in/fade-out works with either.

---

## 7. The Equipment System

### Data Model
`EquipmentData` (resource class) holds: `item_id`, `item_name`, `description`,
`price` (cents), `category` (`"new"` or `"classified"`), `stat_effects` (Dictionary, stub).

`EquipmentCatalogue.get_all()` returns the full item list constructed in memory —
no `.tres` files for catalogue items.

`GymData.inventory` is `Array[String]` of owned `item_id` strings. Ownership is
binary (you either own it or you don't). No quantity tracking.

### Purchase Flow
1. Player opens catalogue (hub nav bar → CATALOGUE button)
2. `_rebuild_catalogue_scroll()` builds the item list fresh each open
3. Items are split into "NEW EQUIPMENT" and "CLASSIFIED ADS" sections
4. Each row shows: name, description, price, and either OWNED label or BUY button
5. BUY button is disabled (and dimmed) if `gym_data.money < item.price`
6. On purchase: deduct price, append item_id to inventory, save, rebuild scroll

### What `stat_effects` Will Eventually Do
The `stat_effects` Dictionary on `EquipmentData` is a stub. The intended future
behaviour is that owned equipment modifies player stats (e.g. a heavy bag adds
stamina, gloves affect damage or block efficiency). The management phase will read
this when calculating effective stats for fights. Nothing reads it yet.

---

## 8. Procedural Season Generation

### Background Assignment
`SeasonGenerator.generate_season()` pre-selects a subset of backgrounds before the
fight loop:
1. Shuffle `REGULAR_BACKGROUNDS` (6 paths), pick first 2–3 as `active_bgs`
2. Shuffle `TOURNAMENT_BACKGROUNDS` (3 paths), pick first as `tournament_bg`
3. Regular fights cycle through `active_bgs` by index (`i % active_bgs.size()`)
4. This means fights 0, 2, 4 share one background; fights 1, 3, 5 share another —
   giving a natural "same gym" clustering without explicit gym assignment

This is deterministic per fight index given the shuffled subset, and the assignment
is preserved in the save file via `background_image` on each serialised fight record.

### Name Pools
`REGULAR_NAMES` (20 names) and `TOURNAMENT_NAMES` (5 names) are constants in
`SeasonGenerator`. The generator shuffles the regular pool and takes the first
`fight_count` (5–10) names, cycling if fight_count > pool size. Tournament picks
randomly from its pool.

### Fight IDs
Format: `"s{season_number}_fight_{index}"` and `"s{season_number}_tournament"`.
These are stable string identifiers used in `completed_fight_ids` to track which
fights have been completed. They must be unique across seasons — embedding the season
number guarantees this.

---

## 9. The Debug System

### Architecture Exception
`debug.gd` calls `get_tree().change_scene_to_file()` directly for tutorial step jumps
and the season end screen jump. This is the **one documented exception** to the
SceneCoordinator rule. It is acceptable because it only runs when `DEBUG = true` and
is isolated in a single file. If scene paths change, update `debug.gd` alongside
`scene_coordinator.gd`.

### `force_end` Flow
`Debug._force_win()` calls `CombatManager.force_end(CombatManager.player)`.
`CombatManager.force_end()`:
1. Checks `_fight_active` — does nothing if no fight is running
2. Sets `_fight_active = false`
3. Emits `fight_ended(winner, "decision")`

`BattleSequence` receives `fight_ended` as normal, runs the full post-fight sequence
(cutscene, dialogue, money, transition). From `BattleSequence`'s perspective, a forced
end is indistinguishable from a normal decision win.
