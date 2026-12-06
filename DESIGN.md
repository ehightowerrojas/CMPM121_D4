# Design

Fill this in as you go. Your partner, future teammates, and the review bot read it
to learn where your project is headed. Replace each _italic prompt_.

## Target

A magenta Japanese-style dragon, with a big horned, whiskered head and a long slim body,
winds across a dark stone courtyard patched with purple moss. It eats glowing purple
fruit and grows one segment longer with each one. Playing should feel ferocious and snappy. 

## Menu choices

Two items from two different groups (see the D4 guide's "The menu" tab).

| Item | Group | Done when (in your words) |
| --- | --- | --- |
| Levels in text files | Language | At least three playable maps are loaded from text files using a shared tile legend. Adding a map requires no GDScript changes. Tests load every map and verify that the dragon's starting area is clear. |
| Sound as code | Content | A Python script generates three distinct sound effects for starting a run, collecting fruit, and crashing. Each sound is played in response to a signal emitted by Session. |

## Menu item: Levels in text files (Language)

The levels folder contains three playable maps: Courtyard, Pillars, and Maze.

Each character in a level file represents a tile kind. The shared legend and parser live in core/level.gd. The parser creates a Board, which is passed to Session.

The game discovers .txt files automatically and the player presses N to cycle through them. Enter restarts
the current level after a crash.

Adding another level requires only a new text file, not a change to the gameplay code.

The tests in tests/level_test.gd verify that every level loads, the dragon's starting cells are clear, food spawns correctly, and malformed levels are rejected.

Pattern: data-driven content and an external domain-specific language for level layouts.

## Menu item: Sound as code (Content)

All sound effects are synthesized by tools/build_sfx.py. Running deno task sfx regenerates the WAV files in sfx/.

The three sound effects are:
- Start: a rising chime when a run begins.
- Fruit: a bright bell when the dragon eats.
- Crash: a descending impact when a run ends.

Session emits run_started, ate, and crashed signals. The adapter connects these signals to AudioStreamPlayer objects and reconnects them whenever a new Session is created.

The core never references an audio player or decides how an event should sound.

Pattern: Observer. The gameplay core reports events without depending on the systems that respond to them.

This also demonstrates single responsibility and dependency inversion, since sound playback belongs to the adapter rather than the rules.

## Words we use

Each word your project uses, what it means, and where it lives in code. A few are
already here from the starter; keep them accurate as you change things.

| Word | Meaning | In code |
| --- | --- | --- |
| cell | one square of the grid | `Vector2i` |
| session | one run at the game, from the first tick until it ends; owns the board, the dragon, the food, and the score | `Session` in `core/session.gd` |
| tick | one step of the rules; the dragon moves one cell | `Session.tick()`, `Dragon.tick()` |
| tile kind | what a cell is made of, such as `floor` or `wall`, and what that means to the rules (whether it is solid) | `Board.TILES` in `core/board.gd`, `TILES` in `tools/build_art.py` |
| piece | one model in the kit: head, straight, turn, tail | `Kit.Piece`, `PIECES` in `tools/build_art.py` |
| opening | a side of a piece where the next piece joins it; the pieces' openings must line up so the body looks continuous | `Kit.OPENINGS` in `core/kit.gd` |
| food | the one fruit on the board; the head entering its cell eats it | `Session.food`, `"food"` in `pickups` in `tools/build_art.py` |
| free cell | a cell that is not solid and not part of the dragon; the only place food can appear | `Session._place_food()` |
| no food | the value `food` holds when no free cell is left (the board is full) | `Session.NO_FOOD` |
| grow per bite | how many cells the dragon grows for each fruit it eats | `Session.GROW_PER_BITE` |
| pending growth | cells the dragon still has to grow; while above zero, the tail stays put each tick | `Dragon._pending_growth`, `Dragon.grow()` |
| score | points earned this session; goes up by `POINTS_PER_BITE` for each fruit | `Session.score`, `Session.POINTS_PER_BITE` |
| seed | the number a random number generator starts from; the same seed always places food in the same cells | `rng_seed` in `Session._init()`, `Session._rng` |
| started | whether the run has begun; nothing moves until the first arrow key | `Session.started`, `Session.turn()` |
| crash | the head entering a solid tile or its own body; ends the run (the cell the tail is leaving is safe) | `Session.tick()` |
| over | whether the run has ended in a crash; Enter starts a new session | `Session.over`, `_restart()` in `app/main.gd` |
| pickup | a model that sits on a cell but is neither part of the dragon nor a tile | `pickups` in `tools/build_art.py` |
| palette | the voxel characters a builder can draw with, each mapped to a material | `PALETTE`, `make_materials()` in `tools/build_art.py` |
| overhang | a voxel drawing bigger than 4 × 4 that reaches past its cell: extra columns spread to both sides, extra rows reach forward, and the back row stays on the cell's back edge | `voxels()` in `tools/build_art.py`, used by `build_head()` |
| mane | the cream tufts on the dragon's head, spine, and tail tip | `"m"` in `make_materials()` |
| HUD | text drawn flat over the 3D view: the score, and the start and game-over messages | `_build_hud()`, `score_label`, `message_label` in `app/main.gd` |

## Where things live

- **Rules** live in `core/`. These are plain `RefCounted` classes with no Nodes and no
  engine callbacks, so tests can run them without opening a scene. `Dragon` owns
  movement, turning, and growth. `Session` owns every rule that needs the dragon plus
  something else: starting, food, eating, score, and crashes. `Board` owns the tiles.
- **Drawing** lives in `app/`. `app/main.gd` keeps the clock, passes keys to the
  session, and draws whatever the session holds. It never decides a rule.
  `app/stage.gd` builds the sky, light, and tiles.
- **Art** is built by `tools/build_art.py` (`deno task art`), which writes
  `art/dragon_kit.glb`. The game loads only that `.glb`, through `Stage.load_kit()`.
- **Tests** live in `tests/` (`deno task test`) and only use `core/`.

How a key press becomes a move: `_unhandled_input()` in `main.gd` calls
`session.turn()`. The first arrow key starts the run, and the turn is queued in the
dragon. On each tick, `_process()` calls `session.tick()`, which takes the next queued
turn, moves the dragon, and checks where the head landed: a solid tile or the body ends
the run, and the food is eaten. Then `main.gd` redraws the dragon, the food, the score,
and the message from the session's current state. After a crash, Enter calls
`_restart()`, which starts a new session.

## Adding a tile kind

Example: a `lava` tile that ends the run.

1. In `core/board.gd`, add a row to `TILES` saying what the kind means to the rules:
   `"lava": {"solid": true},`. Rules only ask `is_solid()`, never which kind a cell is,
   so nothing else in `core/` changes.
2. In `tools/build_art.py`, write a builder `build_lava(bm)`. Floors lie with their top
   at z = 0; anything else stands on z = 0. If it needs a new color, add a material to
   `make_materials()` under a voxel character that isn't used yet.
3. Add one line to `TILES` in `tools/build_art.py`: `"lava": build_lava,`. The name
   must match the key in `Board.TILES`, because the stage finds each tile's mesh by
   that name.
4. Run `deno task art`, then `deno task kit` to look at the new tile.
5. Put it on the board. Right now `Board.bordered()` in `core/board.gd` decides every
   cell's kind (walls around the edge, floor inside), so place it there, or in a level
   loader if you add one.
6. Run `deno task test`: `test_every_kind_has_rules` fails if a cell uses a kind that
   has no row in `Board.TILES`.
7. Commit `core/board.gd`, `tools/build_art.py`, and `art/dragon_kit.glb`.

## Patterns, and what they bought us

- **Command:** `Dragon.turn()` doesn't change direction right away. It queues the turn
  in `_turns`, and `tick()` uses it on the next step. So two quick key presses inside
  one tick both count, and the input code never has to know when ticks happen.
- **Core kept apart from the engine (Adapter):** `core/` knows nothing about Godot
  Nodes, and `app/main.gd` adapts it to the engine. This is why food placement, growth,
  and crashes can be tested without opening a scene. Single responsibility: `Dragon`
  only moves, `Session` holds the rules, and `main.gd` only draws.
- **Type Object:** `Board.TILES` says what each tile kind means (`solid`), and the rules
  ask about that meaning instead of checking names. Open/closed: a new kind is a new
  row, not an edit to `Session`.
- **Flyweight:** `meshes` in `main.gd` loads each kit mesh once, and every segment
  that shows it shares it. Growing the dragon adds a `MeshInstance3D`, not a new mesh.
- **Data-driven content, open/closed:** `PIECES`, `TILES`, and `pickups` in
  `build_art.py` are registries. Adding the fruit meant adding a builder and a line,
  not editing the export code. Voxel models are written as text drawings, so a change
  is easy to see in a diff. Teaching `voxels()` to draw overhangs let the big head
  reuse the same drawing style without changing any other piece.
- **Seeded randomness:** `Session` takes a seed, so tests pass a fixed number and know
  exactly where food goes. The game passes `randi()` so each run is different.

## One idea we carried over

The idea: **a core kept apart from the framework, enforced by a boundary gate.**

- **The problem:** when game rules reach into the engine (nodes, input, the screen),
  you can only test them by running the whole game, and a change to how things are
  drawn can quietly break a rule.
- **The practice:** keep the rules in their own folder that never touches the engine,
  let a thin adapter feed it input and draw its state, and have a script fail the
  build if the rules ever reach for the engine. Same as our D3 TypeScript project.
- **The mechanism:** in Godot, `core/` scripts extend `RefCounted` instead of `Node`,
  `app/main.gd` is the adapter, and `deno task boundary` (`scripts/check-boundary.ts`)
  reads the `core/` scripts and fails on engine words like `Node`, `Input`, or
  `get_tree`. What changed from TypeScript: GDScript has no imports to check, because
  every `class_name` is visible everywhere, so the gate reads the source text for
  engine names instead. In exchange, tests run headless with
  `godot --headless --script`, with no browser or DOM to fake.

## Sources we relied on

Claims about how Godot or Blender behaves, checked against the documentation for the
versions we run (Godot 4.7, Blender 5.2). Add a row when a decision depends on one.

| Claim | Source (link) | How we checked it |
| --- | --- | --- |
| Base Color, Metallic, and Roughness set on a Principled BSDF are exported to glTF | [Blender manual, glTF 2.0: Exported Materials](https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html) | Blue scales with white glowing horns.
| An emission color whose strength takes it above 1.0 is exported using the `KHR_materials_emissive_strength` extension, which is how the fruit's glow survives export | [Blender manual, glTF 2.0: Emissive](https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html) |
| Non-resource level files can be read using FileAccess | [Godot 4.7 FileAccess](https://docs.godotengine.org/en/4.7/classes/class_fileaccess.html) | Check all three levels in the native and web builds. |
| Signals allow listeners to react to events without directly referencing each other | [Godot 4.7 Signal](https://docs.godotengine.org/en/4.7/classes/class_signal.html) | Run the gameplay signal test. |
| AudioStreamPlayer plays non-positional audio | [Godot 4.7 AudioStreamPlayer](https://docs.godotengine.org/en/4.7/classes/class_audiostreamplayer.html) | Listen for all three sound effects during gameplay. |