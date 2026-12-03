# Design

Fill this in as you go. Your partner, future teammates, and the review bot read it
to learn where your project is headed. Replace each _italic prompt_.

## Target

TODO

## Menu choices

Two items from two different groups (see the D4 guide's "The menu" tab).

| Item | Group | Done when (in your words) |
| --- | --- | --- |
| _item_ | _group_ | _what you will be able to show_ |
| _item_ | _group_ | _what you will be able to show_ |

## Words we use

Each word your project uses, what it means, and where it lives in code. A few are
already here from the starter; keep them accurate as you change things.

| Word | Meaning | In code |
| --- | --- | --- |
| cell | one square of the grid | `Vector2i` |
| session | one run at the game, from the first tick until it ends; owns the board, the dragon, the food, and the score | `Session` in `core/session.gd` |
| tick | one step of the rules; the dragon moves one cell | `Session.tick()`, `Dragon.tick()` |
| tile kind | what a cell is made of, such as `floor` or `wall` | `Board.TILES`, `TILES` in `tools/build_art.py` |
| piece | one model in the kit: head, straight, turn, tail | `Kit.Piece`, `PIECES` in `tools/build_art.py` |
| food | the one fruit on the board; the head entering its cell eats it | `Session.food`, `"food"` in `pickups` in `tools/build_art.py` |
| free cell | a cell that is not solid and not part of the dragon; the only place food can appear | `Session._place_food()` |
| no food | the value `food` holds when no free cell is left (the board is full) | `Session.NO_FOOD` |
| grow per bite | how many cells the dragon grows for each fruit it eats | `Session.GROW_PER_BITE` |
| pending growth | cells the dragon still has to grow; while above zero, the tail stays put each tick | `Dragon._pending_growth`, `Dragon.grow()` |
| score | points earned this session; goes up by `POINTS_PER_BITE` for each fruit | `Session.score`, `Session.POINTS_PER_BITE` |
| seed | the number a random number generator starts from; the same seed always places food in the same cells | `rng_seed` in `Session._init()`, `Session._rng` |
| pickup | a model that sits on a cell but is neither part of the dragon nor a tile | `pickups` in `tools/build_art.py` |
| palette | the voxel characters a builder can draw with, each mapped to a material | `PALETTE`, `make_materials()` in `tools/build_art.py` |
| HUD | text drawn flat over the 3D view, such as the score | `_build_hud()`, `score_label` in `app/main.gd` |
| started | whether the run has begun; nothing moves until the first arrow key | `Session.started`, `Session.turn()` |
| crash | the head entering a solid tile or its own body; ends the run (the cell the tail is leaving is safe) | `Session.tick()` |
| over | whether the run has ended in a crash; Enter starts a new session | `Session.over`, `_restart()` in `app/main.gd` |

## Where things live

- **Rules** live in `core/`. These are plain `RefCounted` classes with no Nodes and no
  engine callbacks, so tests can run them without opening a scene. `Dragon` owns
  movement, turning, and growth. `Session` owns every rule that needs the dragon plus
  something else: starting, food, eating, score, and crashes.
- **Drawing** lives in `app/`. `app/main.gd` keeps the clock, passes keys to the
  session, and draws whatever the session holds. It never decides a rule.
  `app/stage.gd` builds the sky, light, and tiles.
- **Art** is built by `tools/build_art.py` (`deno task art`), which writes
  `art/dragon_kit.glb`. The game loads only that `.glb`, through `Stage.load_kit()`.

How a key press becomes a move: `_unhandled_input()` in `main.gd` calls
`session.dragon.turn()`, which queues the turn. On each tick, `_process()` calls
`session.tick()`. That takes the next queued turn, moves the dragon, and checks whether
the head reached the food. Then `main.gd` redraws the dragon, the food, and the score
from the session's current state.

## Adding a tile kind

TODO

1. In `tools/build_art.py`, write a builder `build_<kind>(bm)`. Floors lie with their
   top at z = 0; anything else stands on z = 0. If it needs a new color, add a
   material to `make_materials()` under a voxel character that isn't used yet.
2. Add one line to `TILES` in `tools/build_art.py`: `"<kind>": build_<kind>`.
3. Add the matching entry to `TILES` in `core/board.gd`, including whether it is solid.
4. Run `deno task art`, then `deno task kit` to look at the new tile.
5. Place the tile on the board wherever the board's layout is built.
6. Commit `tools/build_art.py`, `core/board.gd`, and `art/dragon_kit.glb`.

## Patterns, and what they bought us

- **Command:** `Dragon.turn()` doesn't change direction right away. It queues the turn
  in `_turns`, and `tick()` uses it on the next step. So two quick key presses inside
  one tick both count, and the input code never has to know when ticks happen.
- **Core kept apart from the engine (Adapter):** `core/` knows nothing about Godot
  Nodes, and `app/main.gd` adapts it to the engine. This is why food placement and
  growth can be tested without opening a scene. Single responsibility: `Dragon` only
  moves, `Session` holds the rules, and `main.gd` only draws.
- **Flyweight:** `meshes` in `main.gd` loads each kit mesh once, and every segment
  that shows it shares it. Growing the dragon adds a `MeshInstance3D`, not a new mesh.
- **Data-driven content, open/closed:** `PIECES`, `TILES`, and `pickups` in
  `build_art.py` are registries. Adding the fruit meant adding a builder and a line,
  not editing the export code. Voxel models are written as text drawings, so a change
  is easy to see in a diff.
- **Seeded randomness:** `Session` takes a seed, so tests pass a fixed number and know
  exactly where food goes. The game passes `randi()` so each run is different.

## One idea we carried over

TODO

## Sources we relied on

Claims about how Godot or Blender behaves, checked against the documentation for the
versions we run (Godot 4.7, Blender 5.2). Add a row when a decision depends on one.

| Claim | Source (link) | How we checked it |
| --- | --- | --- |
| Base Color, Metallic, and Roughness set on a Principled BSDF are exported to glTF | [Blender manual, glTF 2.0: Exported Materials](https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html) | 
| An emission color whose strength takes it above 1.0 is exported using the `KHR_materials_emissive_strength` extension, which is how the fruit's glow survives export | [Blender manual, glTF 2.0: Emissive](https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html) |