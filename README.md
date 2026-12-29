# Feed the French Kids

A school-canteen cooking game for one to four cooks, made with Godot 4.8.
Everything you see is built by code: there are no 3D model files; only the small icons are drawn as pictures.

## Run it

1. Install [Godot 4.8](https://godotengine.org).
2. Open this folder in Godot once, so it imports the pictures and sounds.
3. Make the shapes: `godot --headless --path . -s res://tools/bake_meshes.gd`. It takes about three minutes and saves `assets/meshes.res`, which is too big for GitHub. The game also runs without it, but starts more slowly. Do it again after changing how something is shaped.
4. Press F5.

## Where things are

| Folder | What is in it |
| --- | --- |
| `src/main.gd` | Puts the parts together and moves between screens |
| `src/game/` | The rules. `config.gd` has every number and the five days, `menu.gd` the recipes and what is ordered, `calendar.gd` the weeks, `controls.gd` the keys, `settings.gd` what the player chose in the options, `steps.gd` how each dish is made (the cards before a day) |
| `src/stations/` | Everything used with E or a left click: fridge, oven, pot, dishes… One file each, all built on `station.gd`; machines that cook also use `cooker.gd` |
| `src/actors/` | Kids and cooks: bodies, arms, hair, walking, what they hold, the bubbles |
| `src/playground/` | What cooks play on behind the canteen, all built on `toy.gd`, itself a station |
| `src/world/` | The rooms and the furniture. `canteen.gd` lists where each station stands |
| `src/art/` | Colours, materials, textures, shapes, food models, and `fittings.gd`, the doors, handles and knobs all machines share |
| `src/audio/` | `sounds.gd` watches the kitchen and the cooks, and plays the music and the noises |
| `src/ui/` | Menus and the in-game display. `kit.gd` has the buttons, cards and colours they all share, `backdrop.gd` the exercise-book page behind full screens |
| `assets/textures/` | Textures painted by `textures.gd`, saved so the game starts quickly |
| `assets/pictures/` | Photos of the machines, for those cards |
| `assets/sounds/` | Music and noises, all made by `tools/make_sounds.mjs`, then `tools/make_more_sounds.mjs` |
| `assets/icons/`, `assets/fonts/` | The icons (SVG, one per name) and the Nunito font (free licence, in `LICENSE.txt`) |
| `tests/`, `tools/` | Checks, and helper scripts |

## Common changes

- **New machines:** `MACHINES` and `MACHINE_PRICES` in `src/game/config.gd` are what the shop sells, and `EARLY_MENUS` what is cooked until then; the carton is `src/stations/big_box.gd` and `src/art/big_box.gd`.
- **How hard each day is:** `MENUS` in `src/game/config.gd` (which dishes, so how many machines and steps) and `DAYS` (kids, times).
- **A new food:** add it to `FOODS` and `GOODS` in `src/game/menu.gd`, draw it in `src/art/food.gd` or `src/art/dishes.gd` (stews, bread, feasts),
  then add its raw and cooked forms to a machine's `recipes` and to `src/game/items.gd`.
  Say how it is made in `HOW` in `src/game/steps.gd`.
  A dish put together before the oven goes in `RECIPES` in `src/stations/prep_board.gd`.
  Raw goods are kept where `holds` lists them (fridge, freezer, pantry), and need an icon of the same name.
- **Feasts and dishes of the world:** the days with `flags` in `MENUS` (`src/game/config.gd`); the flags are the colours of the garlands.
- **What goes in the pot together:** `DISHES` in `src/stations/pot.gd`.
- **A day's starter and dessert:** `starter` and `dessert` in `MENUS` (`src/game/config.gd`); kids take them from
  `src/stations/cold_shelf.gd`, which cooks fill with the trolley, `src/stations/cart.gd`.
- **How crowded the hall gets:** `kids` in `DAYS`, `MORE_KIDS`, and `TROLLEY_MAX`.
- **How often dishes must be washed:** `TABLEWARE` in `src/game/config.gd`: how many plates and glasses.
- **Kids' characters and allergies:** `src/game/characters.gd`. What comes when (characters, messes, allergies, power cuts, breakdowns, cut fingers) is `FROM_DAY` in `src/game/config.gd`, with how often below it.
- **Power cuts:** `ELECTRIC` lists what stops; `service.gd` plans them, `src/world/lighting.gd` turns the lamps off, `src/stations/breaker.gd` brings the power back.
- **Before and after the kids:** `preparing` and `closing` in `src/game/service.gd`; everyone presses Enter to go on.
- **Is everyone ready?** `src/game/everyone.gd` counts who said yes, before a day, at the opening and at the end.
- **Building and shopping together:** every cook can; friends ask the host, who does it and shares it (`ask` in `src/game/layout.gd`). It is the host's money.
- **Two main dishes a day:** `mains` in `MENUS`, meat or fish first, then one without.
- **Jumping:** `JUMP` in `src/actors/player.gd`; `_get_unstuck` takes cooks out of narrow gaps.
- **Spills in the kitchen:** `DRIPS` and `SPILL_…` in `config.gd`, `spill_near` and `_spill_anywhere` in `messes.gd`. **Fights in the line:** `_pick_fights` in `kids.gd`.
- **Yard:** `src/world/yard.gd` is behind the back door. The delivery truck (`src/stations/truck.gd`) comes there with the crates, and leaves once it is empty.
- **Playground:** `src/world/playground.gd` is behind the doors of the kids: the court, the hopscotch and the goal. What cooks play on (scooters, swings, the slide, the roundabout, the rope net, the ball) is in `src/playground/`; the first ones are built on `toy.gd`, and "In the playground" in `src/actors/player.gd` takes the cook along.
- **Rubbish:** from `FROM_DAY.rubbish` in `config.gd` on, `bin.gd` gets full (`BIN_HOLDS`) and its bag goes in `yard_bins.gd`.
- **Seasons:** `src/art/seasons.gd` has their colours and plants; `season` and `is_christmas` in `src/game/calendar.gd` follow the date of the computer. What changes with them is in the group `SHOWS_SEASONS`.
- **Flags:** `assets/flags/`, hung by `src/art/flags.gd` on the days with a dish from another country.
- **Trays:** `src/stations/trolley.gd` is pushed to `bin.gd` and `dishwasher.gd`.
- **Breakdowns:** what a broken machine looks like is `src/stations/damage.gd`; when one breaks is in `src/game/service.gd`, which ones and how many turns of the wrench in `src/game/config.gd`.
- **The broom, the medikit and the wrench:** each hangs on a `src/stations/hook.gd`. Food on the floor is `src/game/messes.gd`.
- **Strike:** some days, from the one set in `Config.FROM_DAY`, the line stops for fries, pizza or pasta (`_tick_strike` in `src/game/service.gd`, `on_strike` in `src/game/calendar.gd`). The menu changes, vegetables go, and it ends once `Config.STRIKE_READY` helpings are in the dish.
- **Cooks who fall** drop what they hold in front of them, and can take it back: `request_drop` in `src/game/hands.gd`.
- **Patience:** it starts once a kid is in line; `patience` in `DAYS`, and `TURN_PATIENCE` more for each kid ahead (`src/actors/kid.gd`).
- **Falls:** kids who carry a meal through food or water on the floor may slip and come back for another plate (`src/game/kids.gd`).
- **The shop:** `src/ui/shop_screen.gd`, opened from the day's page. **The school grows:** `SCHOOLS` in `src/game/config.gd` (price, tables, kids, where the right wall stands); `src/world/hall_side.gd` builds the new part, `src/game/layout.gd` keeps the size.
- **A new save:** `start_over` in `src/main.gd`; the one before stays in `cantine_avant.cfg` and `cuisine_avant.cfg`. **Only one game at a time:** `src/game/only_once.gd`.
- **Decor:** the pieces, their prices and sizes are `DECOR` in `src/game/config.gd`, their shapes `src/art/decor.gd`; `src/game/decor.gd` places them on floors and walls.
- **Machines:** cooks fill them (`load_up`, state "loaded"), then start them, full or not: `src/stations/cooker.gd`.
- **Cards over machines:** the ring before food burns and what a dish needs are `src/stations/float_card.gd`.
- **Money:** food is free. `takings`, what kids pay, goes to the savings, which pay for the kitchen and the school (`src/game/service.gd`).
- **Robots:** bought with the savings in the shop, at the prices of `Config.ROBOTS`. `src/game/robots.gd` keeps which ones are there; `src/robots/` has the floor cleaner, the tray carrier and the arm of the fryer.
- **Fun:** `src/game/throws.gd` is the food that flies; cooks slip in `src/actors/player.gd` (`_watch_step`); kids fight in the line in `src/game/kids.gd`, from the day set in `Config.FROM_DAY`.
- **Playing online:** the host gets a short code (`src/ui/friends_screen.gd`), a friend types it (`src/ui/join_screen.gd`). `src/game/meeting.gd` asks a public STUN server how each game is seen from the internet; `src/game/mailbox.gd` lets the two games swap that through a free public notice board (ntfy.sh, no account), locked with the short code; `src/game/network.gd` (`host_online`, `_join_short`) then connects them directly. When the board can't be reached, friends swap long codes themselves (`_join_with`, `let_in`). No server of ours.
- **Deliveries:** they come in crates (`src/art/crate.gd`) to `src/stations/drop_off.gd` by the back door, or straight on the flat trolley `src/stations/dolly.gd`; `stock_station.gd` puts them away.
- **The kitchen grows:** `KITCHENS` in `config.gd` (which machines come with which size), `src/world/kitchen_side.gd` (the right wall), `_move_wall` in `layout.gd`.
- **Pasta:** boiled in the pot, drained and mixed in `src/stations/sink.gd`.
- **The doors of the kids:** `src/world/playground_door.gd`; they start from `PLAYGROUND` in `config.gd`.
- **The secret room:** `src/world/secret_room.gd`, behind `painting.gd`; `_meet_secret_way` in `player.gd` lets trolleys through. The hats are `src/stations/witch_hats.gd`.
- **Buttons:** `MAIN` and `PLAIN` in `src/ui/kit.gd`, their shape in `key_style.gd`.
- **Riding the flat trolley:** `src/stations/dolly.gd` (`ride`, `shove`) and "On the flat trolley" in `src/actors/player.gd`. Both trolleys are built on `wheeled.gd`. Two can ride, each on their `SEATS`, and someone pushes: E takes the handle, F climbs on.
- **How cooks look:** the choices are in `src/game/cook_look.gd`, the shapes in `src/actors/cook_head.gd` and `cook_body.gd`, the screen in `src/ui/cook_screen.gd`.
- **What each day brings:** the lists are in `src/game/gifts.gd`; clothes and furniture need a picture of the same name in `assets/pictures/`. At the end of the day, a shadow turns into it once the stars are lit (`src/ui/level_screen.gd`). The title of that page is `assets/pictures/title_end.svg`.
- **What comes on which day:** in `src/game/config.gd`, `FROM_DAY` for troubles and `SHOP_DAYS` for what the shop sells later.
- **Wooden furniture:** the styles players choose from are in `src/art/woodwork.gd`; those of the shelf above the sink in `src/art/kitchenware.gd`, with what the shop sells for the kitchen walls (the utensils are in `src/art/utensils.gd`).
- **Water:** kids take a clean carafe from its rack (`src/stations/carafe_rack.gd`), fill it at the fountain and bring it to their table (`carafes` in `src/game/kids.gd`), `CARAFE` glasses in each. Cooks clear the empty ones, wash them in the sink and put them back; there are `CARAFES`.
- **The start of the line:** a kid takes a tray, then cutlery, then a glass (`_help_themselves` in `src/game/kids.gd`; the movement is `take` in `src/actors/kid_body.gd`).
- **Shopping:** the desk is `src/stations/order_desk.gd` (drawn by `src/art/desk.gd`), what it opens is `src/ui/order_screen.gd`; one of anything is enough for one tray of the recipe (`BATCH` in `config.gd`), with at most `TRAYS_MAX` of each on the truck; what comes in bags has `per` in `src/game/menu.gd`.
- **Stock:** what is left at the end of a day is kept for the next one (`stock` in `src/game/progress.gd`); any food of a recipe the machines allow can be ordered (`to_order` in `src/game/service.gd`), up to `STOCK_MAX` trays
- **Walking:** `src/actors/walk_cycle.gd`; steps are as quick as it takes for feet not to slide (`TRAVEL` in `cook_body.gd`), and what the player feels is `STEP_DOWN`, `STEP_ASIDE` in `player.gd`
- **The changing room:** `src/world/changing_room.gd`; its mirror (`src/stations/mirror.gd`) opens the screen where cooks dress.
- **Keeping it light:** `src/art/settle.gd` joins still things into a few big shapes, saved by the bake command below. Whatever moves, hides or changes must be held in a script variable. `tools/lighter.gd` gives what it saves simpler versions for when it is far.
- **Burgers:** `src/art/burger.gd`; they are made on any counter, in any order (`src/game/burger_tray.gd`), or on the board (`src/stations/prep_board.gd`).
- **Packages** (bags, tins, jars, cartons): `src/art/packs.gd`. Bake after changing one.
- **The dark line** around what you look at: `src/game/pointer.gd` and `src/art/line*.gdshader`.
- **Drafts:** `drafts/` holds ideas waiting for a choice (the secret room). Nothing in it is in the game.
- **The kitchen's colours:** `src/art/palette.gd` names them by role (what is hot, what is cold…); `src/art/themes.gd` has the sets players choose from. After changing tile colours, run the texture bake.
- **Where machines and counters stand at first:** `STATIONS` and `COUNTERS` in `src/world/canteen.gd`.
  Players can move them, and pick the colours, just before a day (`src/game/layout.gd`).
- **A sound:** change `tools/make_sounds.mjs` or `tools/make_more_sounds.mjs`, run the first then the second with node, then `godot --headless --path . --import`.
- **A texture:** change `src/art/textures.gd`, then run the bake command below.

## Commands

`godot` stands for the Godot 4.8 console program.

```
godot --headless -s res://tests/serve_test.gd                      # test, solo
godot --headless --path . -- --host --autostart --fast --calm      # test, co-op: first the host…
godot --headless -s res://tests/coop_test.gd -- --join=127.0.0.1   # …then the friend
godot --headless -s res://tools/bake_textures.gd                   # repaint the textures
godot --headless --path . -s res://tools/bake_meshes.gd           # save the 3D shapes again, after changing one
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-release "Windows Desktop" "build/Feed the French Kids.exe"
node tools/serve-web.mjs                                           # play the web version on localhost:8765
```

Start-up options for screenshots (`?solo&autostart&level=1&demo`) are listed in `src/game/launch_options.gd`.
