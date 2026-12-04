# Stronkie Station Tycoon – Amiga 500

**An idle train station tycoon: earn → upgrade → earn faster.**

Passengers walk into your station, buy a ticket at a desk, go through the gates, over the bridge to the platform and fill the trains – every seat that is taken pays coins. Spend them on upgrades for the station, the trains and the rooms, hire a crew, collect coin bags and open new cities: Paris → London → Berlin → Rome → Tokyo.

Created By Mark Stronks, **Stronkie Soft**. Code, graphics and music written with Claude (Anthropic).

![Station](screenshots/s02_station.png)

**Status: V0.1 – released on itch (2 euro).** Free demo: `StronkieStationTycoon_V0.1_Demo.adf` (Paris only, upgrades up to level 15, no saving).

## Features

- 🚉 Top-down flat pastel station: ticket desks, coffee bar, gates, a bridge, an island platform and two tracks; passengers are coloured dots with a little state machine (spawn → ticket desk → gate → platform → board).
- 🚆 Trains come every 30 seconds to platform 1 and 2, leave when full or when their time is up; the seats fill green as people board, every seat pops up its coins.
- ⬆️ 8 upgrades per city in 3 tabs (STATION: gate speed, ticket speed, spawn rate · TRAIN: fast seating, seat count, seat revenue · ROOMS: coffee bar, ticket desks), price = base × 1.15^level, BUY x1 / x10 / MAX.
- 🧑‍✈️ Crew per city (porter, clerk, conductor, station master), shop for gems, 30 tasks, 2x speed (Space, free every 5 minutes) and 2x income.
- 🌍 5 cities with their own station colours, landmark, upgrades and much bigger coins: London opens at 500M lifetime coins, Berlin 100B, Rome 25T, Tokyo 5QA (64-bit numbers on a 68000).
- 💾 Saves itself (10 s / 1 min / 5 min / off), and pays 50% of the income per minute for the time away (max 2 hours, needs the Amiga clock).

| | |
|---|---|
| ![Title](screenshots/s01_title.png) | ![Train](screenshots/s03_train.png) |
| ![Tasks](screenshots/s06_tasks.png) | ![Upgrades](screenshots/s07_upgrades.png) |

## Requirements

Amiga 500, 68000 (7 MHz), Kickstart / Workbench 3.1, 1 MB chip memory (8372A Agnus). Mouse. Floppy (ADF), hard disk (Install-HD on the disk, or the hard drive zip) or WHDLoad.

## Files

| File | What |
|---|---|
| `StronkieStationTycoon_V0.1.adf` | the game (packed, Stronkie Soft boot intro) |
| `StronkieStationTycoon_V0.1_Demo.adf` | the free demo |
| `itch/…_harddrive.zip`, `itch/…_WHDLoad.zip` | hard drive and WHDLoad versions (game and demo) |
| `print/` | manual (A5), fold-up box (A3) and disk labels (A4) |
| `src/` | 68000 source (vasm), `tools/` generators and build script |

## Building

```sh
. amiga-toolkit/setup.sh ; (cd $AMIGA_TK/intro && ./build.sh)
python3 tools/make_art.py ; python3 tools/make_sound.py     # (generated files are in src/)
sh tools/build.sh
python3 tools/print/make_print.py                           # print kit
```

## Controls

Mouse for everything. Keys: 1/2/3 tabs, Q/W/E buy on card 1/2/3, B buy mode, Space speed 2x, I income 2x, T tasks, Esc settings, F1–F5 shop/routes/home/upgrade/crew, M music, S save, HELP help.

## Developer mode

CTRL + left ALT + D in the station (DEV on the top bar): F6 coins ×10 + 1M, F7 +100 gems, F8 open all cities, F9 one hour of income.

## Changelog

### On itch

- **V0.1 (04.12.2026)** – released, full game 2 euro (ADF, hard drive, WHDLoad); free demo, manual, box and labels.
- **V0.1 (04.12.2026) details** – first version: the Paris station with desks, gates, bridge, platform and two trains; passengers state machine; 8 upgrades with 1.15^level prices and BUY x1/x10/MAX; income per minute; coin bags; crew; shop; 30 tasks with gems; 2x speed / 2x income; 5 cities (London at 500M); saving (autosave setting) and money while away (50 %, max 2 h); music and sound effects; developer mode; Stronkie Soft boot intro; free demo; hard drive and WHDLoad versions; print kit.

- **V0.1 Demo (04.12.2026)** – the first free demo (page "In development" until the release the same day).
