# Animations

Few on purpose: an action shows its result at once, and only a handful of things move.

## What each one must pass

1. Arms never look long, and no hand reaches for something far.
2. What is held stays in the hands, fingers closed around the handle or the edge.
3. A utensil touches what it works on, and goes through nothing.
4. Nothing freezes the game: see "Lag" below.
5. One movement at a time, soft at the start and at the end.

## Utensils that move alone

| What | Where | Code |
|---|---|---|
| The spatula follows what lands on the grill | grill | `src/stations/grill.gd`, `_lay` |
| The spoon turns, faster when a cook stirs | pot | `src/stations/pot.gd`, `_move_spoon` |
| The wheel cuts, the dish turns under it | prep board | `src/stations/prep_board.gd`, `_cut_it` |
| The sponge goes round the plate, or up and down a carafe | sink | `src/stations/sink.gd`, `_scrub` |

## Hands at work (`src/actors/job.gd`)

| What | Time |
|---|---|
| Sprinkle cheese, the bowl in the other hand | 1.1 s |
| Turn the wrench on a broken machine | 0.9 s |
| Hold out the first aid box | 0.7 s |
| Sweep | 0.6 s |

The extinguisher is held with both hands for as long as the key is pressed (`src/actors/player.gd`).

## Doors

The fridge and the freezer open on E, and shut once nobody stands in front (`src/stations/stock_station.gd`).

## Lag

At 60 pictures a second there are 16 ms for each. What is seen for the first time during a day is made behind the
loading screen (`src/game/warm_up.gd`), and shapes come from `assets/meshes.res`: run `tools/bake_meshes.gd` after changing one.
