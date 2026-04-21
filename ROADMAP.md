# ROADMAP.md — Project Status and Priorities

Last updated: session ending with equipment catalogue, background images, debug
force-win/lose, and money-in-cents refactor.

---

## ✅ Completed

### Core Systems
- Full phase-based combat loop (health, stamina, damage model)
- Stamina greying in move menu
- Moveset gating: SLOPPY_MOVES → BASIC_MOVES after gym tour
- Move roster: 5 sloppy + 7 trained basics (boxing)
- Weighted opponent AI with reactive adjustment
- Telegraph / perception system
- Narrative fight exit (`end_fight_narratively`)
- Restart handling
- Decision by points (phase limit), knockout, draw

### Progression and Data
- Money stored in cents (integer); `GameState.format_money()` for display
- Starting money: random $50.00–$99.99 on new game
- Fight money rewards in cents (regular: $75–$200, tournament: $500)
- Equipment catalogue: `EquipmentData` resource, `EquipmentCatalogue` static helper
- Gym inventory: `Array[String]` of owned item_ids, persisted in save file
- `GymData.inventory` field; save/load compatible with old saves

### Narrative and Tutorial
- Full tutorial sequence (steps 0–9), playable end-to-end
- Skip-tutorial path (step 10): unlock moves, gym naming, hub
- Bar fight → gym tour → sparring → gym owner fight → gym naming → hub
- Spar fights (threshold exit at 50% health / 25% stamina; no tracking)

### Scenes and UI
- Main menu: NEW GAME, TUTORIAL, CONTINUE, QUIT
- Gym hub with top bar (gym name, funds), nav bar
- Calendar overlay (CanvasLayer 5) — scrollable fight list
- Map overlay (CanvasLayer 6) — stubbed visual, fight list
- Equipment catalogue overlay (CanvasLayer 7) — new/classified sections, BUY/OWNED
- Battle sequence: pre-fight cutscene/dialogue → fight → post-fight cutscene/dialogue
- Season end summary screen (W/L, earnings, gym funds — all in dollars and cents)
- Fight scene: health/stamina bars, move menu, telegraph, combat log (hidden)

### Procedural Generation
- `SeasonGenerator`: 5–10 regular fights + 1 tournament per season
- Background assignment: 2–3 gym backgrounds cycled across regular fights per season;
  separate tournament background pool (3 images)
- Background image serialised into save file and restored on load
- Season name pools (regular fighters, tournament fighters)
- Multi-season loop with season end detection

### Save System
- JSON save file; all generated season data embedded
- Backwards-compatible: missing keys have safe defaults
- `GameState.serialize_generated_season()` / `load_generated_season()`

### Cutscenes and Dialogue
- Cutscene system: `CutsceneBase`, `CutsceneManager`, `AnimationPlayer`
- Existing cutscenes: bar intro, bar win/loss, found gym
- Dialogue system: JSON trees, `DialogueManager`, `DialogueBox`
- Background image support in cutscenes (with colour fallback)

### Art Assets
- Background images: bar interior, tutorial gym, your gym interior/exterior,
  punching bag prop
- Season fight backgrounds: 6 regular gym slots, 3 tournament slots (to be filled)
- Fighter sprites: basic pose set for player and opponent (SVG, pending rework)

### Debug System
- F1 debug panel (CanvasLayer 100)
- Tutorial step jumps
- Game state jumps (hub, season end)
- Test fights (easy / medium / hard)
- Force WIN / Force LOSE buttons (active during a fight via `CombatManager.force_end()`)
- `_fight_active` flag in `CombatManager` prevents stale timer callbacks after forced end

---

## 🔄 In Progress / Partially Done

### Fighter Sprites
- Current state: small number of SVG poses; player and opponent are flipped versions
  of the same image
- Decision made: move to PNG frame sequences; one subfolder per character
- Naming convention established (`opp_001/`, pose frames `neutral_001.png` etc.)
- **Code not yet written**: `FighterData.sprite_folder`, animated sprite loading,
  `AnimatedSprite2D` integration in `FightScene`, random opponent sprite assignment
  in `SeasonGenerator`

### Season Fight Backgrounds
- Code complete (generator assigns backgrounds, serialises/deserialises correctly)
- **Assets not yet created**: need 6 × `bg_season_gym_NN.png` and
  3 × `bg_season_tournament_NN.png` at 1280×720

### Equipment Catalogue
- Catalogue UI and purchase flow working
- `stat_effects` field on `EquipmentData` is a stub — nothing reads it yet
- No gameplay consequence to owning equipment yet (management phase not started)

---

## 📋 Next Priorities

### 1. Fighter Sprite System (immediate)
- Add `sprite_folder: String` to `FighterData`
- Build a pool of available opponent sprite folders in `SeasonGenerator`; assign
  randomly per fight; serialise into save
- Replace `Sprite2D` + texture-swap with `AnimatedSprite2D` + `SpriteFrames`
  in `FightScene`
- Loader scans the assigned folder for PNG frames and builds `SpriteFrames` at
  fight start
- Pose names: `neutral`, `attack`, `block`, `hit`, `kick`

### 2. Season Fight Backgrounds (asset work)
- Produce 6 gym interior images and 3 tournament venue images at 1280×720 PNG
- Drop into `assets/backgrounds/` with the established naming convention

### 3. Management Phase Foundation
- Training sessions: cost money, consume fight slots, unlock/improve moves or stats
- Decide what the training UI looks like (likely another hub overlay)
- Decide what stats/moves are trainable at Season 1 tier

### 4. Season Differentiation
- Different stat ranges per season tier (Season 1 = local circuit already done;
  Season 2+ need their own parameter sets)
- Different name pools per tier
- Potentially different move folders per tier (kickboxing opponents in later seasons)

### 5. Gym Hub Visual Enhancement
- Clickable equipment in the hub background image
- Purchased equipment should eventually appear in the gym interior image
- Calendar and map shown on the "wall" rather than nav bar buttons

---

## 🗓️ Backlog (no current priority order)

- **Settings screen** — audio, display options
- **Cornerman mechanics** — between-phase advice, stamina boosts
- **Injury and aging** — persistent consequences across seasons
- **Multiple fighters / roster management** — recruit, train, schedule different fighters
- **Tournament bracket expansion** — multi-fight bracket structure within a season
- **Map visual** — location pins, geography, travel costs
- **Reflex auto-fill** — logic exists in `CombatManager`, untested
- **Fighting style variety** — kickboxing, wrestling opponents (new move folders)
- **Multiplayer** — flagged for much later
- **Weapons disciplines** — flagged for much later
- **Post-fight summary screen** — combat log is already populated, just hidden;
  re-exposing it is a small task

---

## Known Issues

None currently.

---

## Files Modified This Session

| File | Change |
|---|---|
| `scripts/autoloads/game_state.gd` | Money → cents; `format_money()`; `inventory` save/load; `background_image` in season serialisation |
| `scripts/autoloads/combat_manager.gd` | `_fight_active` flag; `force_end(winner)` method |
| `scripts/autoloads/debug.gd` | Force WIN/LOSE buttons; debug money values → cents |
| `scripts/helpers/season_generator.gd` | Background pool constants; background assigned per fight; money rewards → cents |
| `scripts/resources/gym_data.gd` | Added `inventory: Array[String]` field |
| `scripts/resources/equipment_data.gd` | **New file** |
| `scripts/helpers/equipment_catalogue.gd` | **New file** |
| `scenes/screens/gym_hub.gd` | Catalogue panel; `_close_all_panels()`; money display → `format_money()` |
| `scenes/screens/season_end_screen.gd` | Money display → `format_money()` |
