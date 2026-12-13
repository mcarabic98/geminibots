# GeminiBots — smarter bots for Garry's Mod

This addon replaces the static behavior of stock bots (`bot`) with a full AI: bots roam the map, hear, fight, pick up weapons, chat and follow gamemode rules. Version 1.0.0.

## Features

- **Movement**: navmesh, jumps, crouching under low openings, breaking glass, opening doors, bunny-hop.
- **Combat**: smoothed aiming, target leading, spread, strafes, range-based weapon picks, arched grenades, glass wallbangs.
- **Senses**: vision cone, footstep/gunfire hearing, memory of targets behind cover.
- **Chat**: kill/death lines, smart context (K/D, streaks, ping), greetings and duels with players.
- **Weapons**: Arsenal window scanning installed packs (HL2, M9K, TFA, ArcCW, CW2.0, SWCS, FA:S), ground-weapon pickup.
- **Gamemodes**: SWCS (tactics, flashes, molotovs, C4), Murder, HL2 deathmatch, NPCs and PvE.
- **Allied orders**: follow, regroup, attack, hold or guard a point, board LVS vehicles and swap seats. Group orders and orders addressed by full nickname in RU/EN/UK/ES/PT.
- **LVS vehicles**: drivers, gunners and passengers, teams and alliances, bot personalities and repairs. Driving uses local obstacle avoidance; automatic aircraft landing is not supported.
- **Sandbox spawning**: bots spawn health, armor and ammo when needed, plus vanilla and addon vehicles from the spawn menu. Intervals, chance and limits are in Transport settings. Spawning a vehicle does not add driving AI for its base.
- **Menu**: standalone window with dark/light themes and RU/EN/UK/ES/PT (auto from game language), accent, font and scale settings, remembered tab and scroll positions. Dependent settings are dimmed, and admin controls are locked for regular players.
- **Custom FSM states**: drop-in files in `data/`, no addon edits needed.

Details (in Russian for now): `docs/` — see [README.md](README.md) for the index.

## Requirements

Spawning pools: `geminibots_spawn_entity_pool "class1,class2"` adds non-admin spawn-menu entities when supplies are not needed. `geminibots_spawn_vehicle_pool "Jeep,Airboat,lvs_class"` selects Vehicles IDs (case-insensitive) or SENT classes; empty selects vehicles automatically, including LVS. Other bases can be selected explicitly when they support standard SENT spawning. Sandbox permissions and limits apply. Defaults: 20 items / 3 vehicles globally, 2 items / 1 vehicle per bot; items expire after 90 seconds and unoccupied vehicles after 10 minutes. Spawning requires Sandbox or a derived gamemode.

- Garry's Mod, a map **with a navmesh**.
- Optional: ULX, SWCS, VJ Base / DrGBase, weapon packs.

## Install

1. Copy `geminibots` to `GarrysMod/garrysmod/addons/` (developers: `tools/deploy_to_gmod.bat` copies addon files without development files and verifies their hashes).
2. Start a map. No navmesh — an admin gets a generate offer 10 seconds after load (`nav_generate` by hand works too; the server freezes for minutes).
3. Console (`~`):
   ```console
   geminibots_add
   ```

## Quick start

| Command | What it does |
|---|---|
| `geminibots_add` | Add one bot |
| `geminibots_menu` | Open settings (`bind p geminibots_menu`) |
| `geminibots_weapons_menu` | Open the Arsenal |
| `geminibots_esp` | Toggle ESP (admins) |
| `geminibots_spawn_max` | Fill the server with bots |
| `geminibots_kick_all` | Remove all bots |

Menu and console settings persist in `data/geminibots/convars.json`. Server and client Lua apply only after a map change.

## Chat orders

Order all living allies with `!bots follow`, `!bots come`, `!bots hold`, `!bots attack` (target under your crosshair), or `!bots dismiss`. Address one bot by its full current nickname: `Bot1, follow me`, `Bot1 get in`, `Bot2: guard this point`. Names containing spaces are supported; an addressed order is rejected if multiple bots share that nickname.

`Hold` keeps the bot at its current position; `guard this point` uses the point under your crosshair. To board, aim at an LVS vehicle or sit in it yourself. To swap seats, the player and allied bot must be in the same stopped LVS vehicle. Alliance, available-seat and vehicle permission checks still apply. In team gamemodes, orders on foot also work without LVS. Commands in all five languages work regardless of the menu language; phrase variants and limitations are documented in [docs/CONFIG.md](docs/CONFIG.md#транспорт-lvs) (Russian).

## Planned: command context

This is a future idea and is not implemented yet: bots notice orders in public chat, tell teammates about likely enemy intentions and choose actual search tasks. For example, one enemy notices a player calling a bot over, and another goes to check their last known position.

Planned limits: a message alone reveals no coordinates, enemy team chat is inaccessible, and information expires. Searches should rely on sightings and sounds, account for the bot's current task and end when no clues are found. This is separate from the existing K/D, streak and ping context used for chat lines.
