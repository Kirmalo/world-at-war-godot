# World at War

A real-time strategy tactical defense game built in Godot 4.6. Players defend iconic global locations from procedurally-generated enemy waves by deploying unit types with distinct roles and abilities. Features real satellite imagery and road data from Mapbox and OpenStreetMap, with fully procedural audio synthesis and dynamic difficulty scaling.

## Tech Stack

| Layer | Technology | Version | Purpose |
|-------|-----------|---------|---------|
| Engine | Godot | 4.6 | 3D real-time game engine with Forward Plus renderer |
| Language | GDScript | 4.6 | Godot's Python-like scripting language with full type hints |
| Platform | Web/Mobile | Multi | Exports to HTML5, iOS, Android with safe area handling |
| Audio | Procedural | Native | Zero-asset audio synthesis using sine waves, noise, envelopes |
| Maps | Mapbox API | v1 | Satellite imagery and map static images |
| OSM | Overpass API | Latest | Real-world road and building data (static query in generation.gd) |

## Quick Start

### Prerequisites
- Godot 4.6 (download from https://godotengine.org)
- Optional: Mapbox API key for satellite imagery (sign up at https://mapbox.com)

### Installation
```bash
# Clone repository
git clone [repo-url]
cd world-at-war-godot

# Create secrets file from example
cp scripts/secrets.gd.example scripts/secrets.gd
# Edit scripts/secrets.gd and add your Mapbox token (optional for procedural fallback)

# Open in Godot
# File > Open Project > select project.godot
```

### Development
```
# Run from Godot Editor
- Press F5 or Scene > Run Scene (game.tscn)
- Main menu starts from main.tscn

# Build and Export
- Project > Export > Configure for target platform
- HTML5 exports to web without modification
- Mobile exports handle safe area insets and notch auto-detection
```

### Testing
- Scene > Run Scene (game.tscn) for game loop testing
- Scene > Run Current Scene from globe.tscn for location selection flow
- Scene > Run Current Scene from generation.tscn for map generation testing

## Project Structure

```
world-at-war-godot/
├── scenes/
│   ├── main.tscn              # Scene manager (globe → generation → game flow)
│   ├── globe.tscn             # Location picker UI
│   ├── generation.tscn        # Procedural map generation UI
│   └── game.tscn              # Core 3D gameplay (units, HQ, HUD)
│
├── scripts/
│   ├── main.gd                # Scene transitions and shared game state
│   ├── globe.gd               # Location selection, Mapbox integration
│   ├── generation.gd          # Map generation (satellite + OSM fetching)
│   ├── game.gd                # Game loop: world build, units/AI, combat, input, HUD
│   ├── game/                  # Subsystems split out of game.gd (child nodes, hold a `game` ref)
│   │   ├── fog_minimap.gd     #   fog of war + minimap
│   │   ├── camera_controller.gd # camera target/zoom/yaw, keyboard pan, shake
│   │   ├── wave_director.gd   #   wave timing/spawning, endless waves, incoming markers, final assault
│   │   ├── pathfinder.gd      #   A* grid pathing + path following (RefCounted)
│   │   ├── touch_command.gd   #   touch aids: dp picking + overlap fan, squad bar, control groups, CANCEL, tactical pause, slow-mo
│   │   └── touch_gestures.gd  #   drag-to-deploy / drag-to-aim from HUD buttons, long-press radial menu
│   ├── unit.gd                # Individual unit AI, stats, and behavior
│   ├── unit_defs.gd           # SINGLE source of unit stats, wave templates, CP positions
│   ├── campaign_mgr.gd        # Campaign state + save (autoload "Campaign")
│   ├── campaign_data.gd       # Missions, dialogue, city adjacency
│   ├── dev_uitest.gd          # Dev-only checks: `godot --path . -- --uitest`
│   ├── audio_mgr.gd           # Procedural audio synthesis (autoload singleton)
│   ├── secrets.gd             # [GITIGNORED] API keys and credentials
│   └── secrets.gd.example     # Template for secrets.gd
│
├── assets/
│   └── units/
│       └── KayKit_Character_Animations_1.1/
│           ├── Mannequin Character/  # Base character models
│           └── Animations/
│               └── gltf/Rig_Medium/  # Animation sets (walk, combat, death)
│
├── project.godot              # Godot engine configuration
└── .gitignore                 # Ignores .godot/, secrets.gd, *.uid files
```

## Architecture Overview

### Scene Flow
1. **main.tscn** (entry point) → Shows fade transitions between screens
2. **globe.tscn** → Players select a real-world location (name, lat/lon)
3. **generation.tscn** → Fetches satellite/OSM data, generates terrain tilemap
4. **game.tscn** → Core gameplay: units, waves, HUD, camera control

### Game Loop (game.gd)
- **Wave spawning:** Enemies spawn on roads near the map edges every 60/50/40s (easy/normal/hard), plus `CARRYOVER_DELAY_PER_ENEMY` (3s, max 24s) per enemy still alive at launch; later waves use more edges
- **Unit AI:** Movement pathfinding, cover seeking, suppression, garrison mechanics
- **Supply system:** `INCOME_BASE` (8/s) + `INCOME_PER_CP` (5/s per capture point held) + `KILL_REWARD` per enemy type + catch-up `INCOME_CATCHUP_PER_ENEMY` (2/s per enemy outnumbering your living units, max 16/s); start with 400
- **HQ health:** Each enemy within 3.5 of the HQ drains `HQ_DPS_PER_ENEMY` (2 HP/s), total capped at `HQ_DPS_MAX` (6 HP/s); 0 HP = loss
- **HQ defences:** HQ guns hit the nearest enemy within `HQ_GUN_RANGE` (14) every 1.6s, or 0.9s with fewer than 2 defenders nearby; units fresh from deploying take 40% damage for `DEPLOY_SHIELD_TIME` (4s)
- **Final assault:** `FINAL_ASSAULT_DELAY` (20s) after the last wave timer expires, surviving enemies leave cover and rush the HQ
- **Victory:** Survive 5 waves and defeat all enemies
- **Modes:** Quick Play (globe → generate), Endless (toggle on globe; scaling waves), Campaign (`campaign_*.gd`: world map, briefings, debrief, stars)
- **Debug:** In debug builds, F9 spawns an enemy soldier at the HQ
- **Dev tests (debug builds):** `godot --path . -- --autotest [--slow]` runs a self-playing battle and prints `AUTOTEST:` lines; `-- --uitest` checks campaign save/load, city links, the retry button and saves UI screenshots to user://. `-- --touchtest` starts a battle and checks the touch command layer (squad bar, picking/fan, slow-mo, cancel, pause, cover snap, quick-cast, groups, drag-to-deploy/aim, radial), printing `TOUCHTEST:` lines. Run all three after any refactor; use `--headless` for batches so no game windows pile up. Battle outcomes are bimodal run to run (clean win or collapse), so judge balance over several runs.

### Touch Controls (phones; `scripts/game/touch_command.gd`, `touch_gestures.gd`)
- **Squad bar** (left edge): ALL tile + one tile per unit type. Tap a type = select all of it; tap again = step through those units one by one (camera follows). Long-press = add to the selection.
- **Tap a friendly** = switch selection to it (tap the lone selected unit again to deselect; Shift+click adds on desktop).
- **Finger pick** uses a dp radius (`PICK_DP` 40) with team priority (enemies when something is selected). Different unit types/teams under one finger open a small **fan** to choose from.
- **Ground tap** with units selected = **attack-move** (units halt to fight enemies in range, `Unit.am_halted`), snapped onto cover within `COVER_SNAP_R` 2.5; capture points and buildings still garrison. The MOVE button gives a pure move.
- **Slow-mo while commanding** (setting, touch only): 0.4× after selecting until an order (6 s timeout), 0.25× while deploying/aiming/fan. **⏸ FREEZE** in the top bar is a tactical pause (time 0, orders still work). Camera uses real frame time so it stays responsive.
- **Control groups** G1–G3 above the squad bar (same groups as keys 1–3): tap an empty slot = save the selection, tap = recall, long-press = replace (or clear with nothing selected).
- **Drag from a button**: drag a deploy card onto the map (ghost ring, green inside the deploy zone), or drag MORTAR / the grenadier's GRENADE button to aim; release on the HUD cancels. Tapping the buttons still arms tap-to-target.
- **Long-press radial** (0.5 s, world): on a friendly = ability, HOLD, RETREAT, ALL <type>; on ground with a selection = ENGAGE (enemy there), ADVANCE (attack-move + cover snap), MOVE ONLY, GRENADE, MORTAR; with nothing selected = MORTAR, SELECT ALL. Slide onto an option and lift, or lift in place and tap one.
- **Quick-cast**: with several units selected, the ability button fires every ready unit of the leading type (e.g. `BARRICADE ×3`); grenadiers still aim one throw.
- **✕ CANCEL** (right edge) appears whenever deploy, mortar, grenade or a command mode is armed. Finger touches that start on HUD controls never pan or tap the world.

### Unit Types & Roles
```
PLAYER UNITS (Militia):
  - Militia (75¢)      : Weak individually, deadly en masse. Barricade ability.
  - Grenadier (130¢)   : Area suppression. Grenade lobber.
  - Sniper (200¢)      : One-shot high-damage. Overwatch ability.
  - MG Team (195¢)     : Sustained suppression fire. Suppressive fire ability.
  - Medic (150¢)       : Auto-heals friendlies within 3.5 units. Stimpack ability.

ENEMY UNITS (Military, stronger stats):
  - Soldier            : Infantry counterpart to militia
  - E.Grenadier        : Stronger grenadier variant
  - E.Sniper           : Stronger sniper variant
  - E.MG Team          : Stronger MG variant
```

### Procedural Audio System (audio_mgr.gd autoload)
- **No asset files:** All sounds synthesized in real-time from sine waves and noise
- **Cached generation:** Sounds pre-generated at startup to prevent combat stutter
- **Master volume:** Persistent storage in user://settings.json
- **Ambient loop:** Procedurally generated background drone that loops seamlessly

### Map Generation (generation.gd)
1. **Satellite fetch:** Mapbox Static API for preview and ground texture (15 s timeout; no key → no imagery, streets still load)
2. **OSM data, first hit wins:**
   - **Bundled:** `res://data/maps/{lat}_{lon}.json` for the preset cities (`campaign_data.gd` `LOCATIONS`). Built by `python tools/fetch_maps.py` (polite, one city at a time; slim tags, 5-decimal coords; `--force` refetches). Exported via `include_filter="data/maps/*.json"` in `export_presets.cfg`; keep that when adding presets.
   - **User cache:** `user://map_cache/{lat}_{lon}.json`. Corrupt/empty files are deleted and treated as missing; files older than 30 days are refreshed but kept as a fallback.
   - **Network:** Overpass, hard-coded query (no Gemini call exists yet), tried on `OSM_ENDPOINTS` in order (overpass-api.de 40 s, kumi.systems 25 s, private.coffee 25 s). The loading screen shows the elapsed seconds and the server being tried. Only good, non-empty responses are cached.
   - **Stale cache**, if every server failed.
   - **Procedural fallback** last: the loading screen says "USING A GENERATED CITY" for 2.5 s.
3. **Tilemap creation:** Roads, buildings, trees, parks converted to tile grid
4. **Dev check:** `godot --headless --path . -s res://tools/gen_test.gd -- --lat=.. --lon=.. [--osm-offline] [--clear-cache]` runs generation alone and prints `GENTEST:`/`GENERATION:` lines. `--osm-offline` (debug builds, also works on the full game) points every server at an invalid host.

## Development Guidelines

### File Naming
- Script files: `snake_case.gd` (e.g., `audio_mgr.gd`, `unit_defs.gd`)
- Scene files: `snake_case.tscn` (e.g., `game.tscn`, `generation.tscn`)
- Test files: Not yet established; use `test_*.gd` convention if adding tests
- Asset folders: Organize by category (units/, fx/, ui/)

### Code Naming Conventions
```gdscript
# Classes/Enums: PascalCase
class_name Unit
enum State { HOLDING, MOVING, ATTACKING }

# Variables: snake_case, prefixed for private
var hp: int = 100
var _cache: Dictionary = {}
var is_selected: bool = false

# Constants: SCREAMING_SNAKE_CASE
const RATE := 44100
const MAX_UNITS := 100
const TG := 20

# Functions: snake_case with verb prefix
func take_damage(amount: int) -> void:
func set_selected(v: bool) -> void:

# Type hints: Always used (strict mode)
var supplies: int = 300
func _process(delta: float) -> void:

# Private/internal functions: _prefixed
func _refresh_hp_bar() -> void:
func _gen_ambient() -> PackedVector2Array:
```

### Import Patterns
- **External first:** Preload paths at top of file (scenes, assets)
- **Type imports:** Use `type` keyword for type-only imports (rarely needed in GDScript)
- **Paths:** Use `res://` for project files, `user://` for persistent data
- **Preload for performance:** Heavy scenes/models preloaded; others loaded on-demand

```gdscript
extends Node3D

const Unit = preload("res://scripts/unit.gd")
var globe_scene := preload("res://scenes/globe.tscn")

@onready var units_node: Node3D = $Units
@onready var camera: Camera3D = $CameraPivot/Camera3D
```

### @onready vs Direct Refs
- Use `@onready` for nodes that exist at scene startup (UI labels, cameras)
- Use `get_node()` only for dynamic lookups (e.g., `get_node_or_null("SelRing")`)
- Cache frequently-accessed nodes as class variables

### Async Patterns (Tweens & Await)
- Fade transitions use `create_tween()` with `await t.finished`
- HTTP requests use signal connections: `http.request_completed.connect(callback)`
- Generator coroutines use `await` to pause execution for smooth animations

```gdscript
func _do_transition(node: Node) -> void:
    # Fade to black
    var t := create_tween()
    t.tween_property(_fade, "color:a", 1.0, 0.32)
    await t.finished
    _switch_to(node)
```

### Constants & Magic Numbers
- Define game constants at top of files (e.g., `TG`, `TCELL`, `HALF` in game.gd)
- Use named dictionary keys for unit/wave definitions (readability over brevity)
- One-off magic numbers acceptable only with clear purpose comments

### Type Hints (Strict)
- All function parameters and return types must be annotated
- All class variables should have explicit types
- Use proper Godot types: `Vector3`, `PackedByteArray`, `Dictionary`, etc.

## Available Commands

| Command | Description |
|---------|-------------|
| F5 (in Editor) | Run game from main.tscn (entry point) |
| F6 (in Editor) | Stop running scene |
| Scene > Run Current Scene | Test individual scenes (globe.tscn, generation.tscn, etc.) |
| Project > Export | Configure and export to web/mobile |
| Scene > Reload Current Scene | Quick reload during development |

## Environment Variables & Secrets

| Variable | Required | Location | Purpose |
|----------|----------|----------|---------|
| MAPBOX | Optional | `scripts/secrets.gd` | Mapbox Static API key for satellite imagery |
| volume_db | Persisted | `user://settings.json` | Master audio volume (saved in user data) |
| map_cache | Cached | `user://map_cache/*.json` | Cached OSM/satellite data (auto-generated) |

**Secrets Setup:**
1. Copy `scripts/secrets.gd.example` → `scripts/secrets.gd`
2. Add your Mapbox token: `const MAPBOX = "pk_..."`
3. `secrets.gd` is gitignored; never commit actual keys
4. Without MAPBOX key, map generation uses procedural fallback

## Testing

**Manual Testing Checklist:**
- [ ] **Globe Scene:** Select different locations, verify coordinates update correctly
- [ ] **Generation Scene:** No API key → fallback procedural map; with key → fetches satellite/OSM
- [ ] **Game Loop:** Units spawn in waves, respond to clicks, take damage, die
- [ ] **Audio:** Procedural synthesis; ambient loop plays, sound effects on events
- [ ] **Difficulty:** Easy/Normal/Hard affect enemy stats and wave variance
- [ ] **Mobile:** Safe area insets respected on notch devices, portrait orientation works
- [ ] **Persistence:** Volume saved across sessions, scores tracked in high-score list

**Test Scenarios:**
- Survive 5 waves on easy (verify wave timer, supply accumulation)
- Deploy all unit types and verify their special abilities (barricade, grenade, etc.)
- Enable/disable audio and verify settings persist
- Rapid unit selection to test selection ring highlight
- Deploy unit at HQ and verify garrison mechanics

## Deployment

### Web Export (HTML5)
```
Project > Export > Add HTML5 target
- Uses safe canvas stretching for responsive UI
- Full audio support (procedural synthesis works in browser)
- Deploy exported .html + .wasm + .js to web server
```

### Mobile Export (iOS/Android)
```
Project > Export > Add iOS/Android targets
- Safe area auto-detected (notch/home indicator respected)
- Portrait orientation enforced via project.godot [display] section
- Touch input mapped to "tap" input action
- Audio works on device (permission required on iOS)
```

### Build Output
- `dist/` → Exported HTML5 build
- `build/` → Compiled executables (after export)
- `.godot/` → Engine cache (gitignored)

## Platform-Native Production Patterns

Before implementing production behavior, identify the runtime, hosting platform, database, queue, storage, auth, payment, analytics, and email systems involved.

For changes touching abuse protection, rate limits, background work, scheduled jobs, queues, caching, shared state, secrets, file/object storage, database connectivity, webhooks, payments, auth/session flows, email sending, analytics events, or externally visible side effects:

1. Prefer managed/platform-native primitives over in-process memory, local timers, singleton clients, ad hoc counters, or frontend-only controls.
2. Wire platform capabilities through the repository's infrastructure/config layer, runtime environment, and typed app/context boundary.
3. Place guards before expensive or externally visible side effects such as payment APIs, auth mutations, email sends, analytics events, storage writes, or database mutations.
4. Preserve privacy and anti-enumeration behavior in auth, recovery, invite, checkout, and email flows.
5. Decide and document the failure stance: fail open, fail closed, retry, or degrade gracefully.
6. Check concurrency, retries, serverless/edge isolates, transaction boundaries, and multi-instance behavior before choosing a storage or coordination pattern.
7. Keep the change consistent with the repo's existing deployment/runtime setup rather than introducing a parallel mechanism.

### Runtime & Database
- **Godot Engine:** Stateless game loop; persistent data via `user://` directory
- **Audio:** In-process synthesis (no external service calls)
- **Maps:** Mapbox/Overpass APIs called at generation time only (cached locally)

### Shared State & Concurrency
- **Single-threaded:** Game loop is single-threaded; no race conditions
- **State Machine:** Units use enums for state (HOLDING, MOVING, ATTACKING)
- **Async I/O:** HTTP requests for map fetching use signals (no blocking)

### External APIs & Side Effects
- **Mapbox Static API:** Called once per location to fetch satellite preview + static map
- **Overpass API:** Called once per location to fetch road/building geometries (rate-limited)
- **Caching:** Results cached in `user://map_cache/` to avoid repeat fetches
- **Failure Mode:** No API key or network error → fallback to procedural generation (graceful degradation)

### Data Persistence
- **User Settings:** `user://settings.json` stores volume_db (JSON format)
- **Map Cache:** `user://map_cache/{lat}_{lon}.json` stores OSM geometries
- **High Scores:** Tracked in memory during session; persisted to user:// (implementation TBD)
- **Encryption:** No sensitive data stored locally; API keys kept in gitignored secrets.gd

### Audio & Synthesis
- **No streaming:** All sounds pre-generated or synthesized at runtime
- **Loop-safe:** Ambient loop has no clicks/pops (proper envelope padding)
- **Volume persistence:** Master volume saved to JSON; restored on startup
- **Stutter prevention:** Sounds cached at startup, not generated during gameplay

### Abort/Retry Patterns
- **Map Generation:** Bundled → cache → Overpass mirrors → stale cache → procedural fallback (shown on the loading screen)
- **API Timeouts:** HTTPRequest retries via Godot's built-in timeout; generation proceeds offline
- **Audio Failures:** Gracefully disabled if synthesis fails; game continues muted

## Additional Resources

- **Godot Docs:** https://docs.godotengine.org/en/stable/index.html
- **GDScript Guide:** https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/index.html
- **Mapbox API:** https://docs.mapbox.com/api/overview/
- **Overpass Turbo:** https://overpass-turbo.osm.de/ (visualize OSM queries)
- **KayKit Assets:** https://kaylousberg.itch.io/ (character models & animations)
- **Design Document:** (Link TBD)


## Skill Usage Guide

When working on tasks involving these technologies, invoke the corresponding skill:

| Skill | Invoke When |
|-------|-------------|
| gdscript | Implements game logic with type hints, signals, and Godot node APIs |
| overpass | Fetches real-world OSM road and building geometries via Overpass API |
| gemini | Generates dynamic queries and processes data via Google Gemini integration |
| mapbox | Integrates Mapbox Static API for satellite imagery and map previews |
| godot | Manages Godot 4.6 engine configuration, scene management, and multi-platform exports |
