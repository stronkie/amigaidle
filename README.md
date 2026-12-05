# Stronkie Station Tycoon – Amiga 500

**An idle train station tycoon: earn → upgrade → earn faster.**

Passengers walk into your station, buy a ticket at a desk, go through the gates, over the bridge to the platform and fill the trains – every seat that is taken pays coins. Spend them on upgrades for the station, the trains and the rooms, hire a crew, collect coin bags and open new cities: Paris → London → Berlin → Rome → Tokyo.

Created By Mark Stronks, **Stronkie Soft**. Code, graphics and music written with Claude (Anthropic).

![Station](screenshots/s02_station.png)

**Status: V0.5 (station events, the station grows, new menus). V0.2 is on itch (2 euro); V0.3, V0.4 and V0.5 go up on the next Sunday release.** Free demo: `StronkieStationTycoon_V0.2_Demo.adf` (Paris only, upgrades up to level 15, no saving).

## Features

- 🚉 Top-down pixel-art Stronkie Rail station: ticket desks, coffee bar, gates, a bridge, an island platform and two tracks; every city has its own station (floor, walls, decor) and posters of Stronkie Soft games; passengers are little people with a state machine (spawn → ticket desk → gate → platform → board), more of them sit and stand around as the station grows.
- 🌟 The Stronkie universe: Stronkie himself takes the train now and then (+1 gem), ghosts from Ghost Zappers float through the hall (click to zap them for a bonus), and the Ravenmoor line (prestige) starts you again with Ravenmoor tickets (+10 % income each, for good).
- 🎯 Clear goals: a red "!" on the slowest part of the station (desks, gates or trains), a goal line on the station, a daily goal, 30 tasks / achievements, "LV 12" pop-ups and fanfares at every 10th level.
- 🚆 Trains slow down into platform 1 and 2, leave when full or when their time is up; the seats fill as people board, every seat pops up its coins.
- 🖥️ Smooth: double-buffered station (copper split), sprite-like people with masks, the game runs at the same speed whatever happens on the screen, button presses never stop the game.
- ⬆️ 8 upgrades per city in 3 tabs (STATION: gate speed, ticket speed, spawn rate · TRAIN: fast seating, seat count, seat revenue · ROOMS: coffee bar, ticket desks), price = base × 1.15^level, BUY x1 / x10 / MAX.
- 🧑‍✈️ Crew per city (porter, clerk, conductor, station master), shop for gems, 30 tasks, 2x speed (Space, free every 5 minutes) and 2x income.
- 🌍 5 cities with their own station colours, landmark, upgrades and much bigger coins: London opens at 500M lifetime coins, Berlin 100B, Rome 25T, Tokyo 5QA (64-bit numbers on a 68000).
- 💾 Saves itself (10 s / 1 min / 5 min / off), and pays 50% of the income per minute for the time away (max 2 hours, needs the Amiga clock).

| | |
|---|---|
| ![Title](screenshots/s01_title.png) | ![Train](screenshots/s03_train.png) |
| ![London](screenshots/s08_london.png) | ![Tokyo](screenshots/s09_tokyo.png) |
| ![Rome](screenshots/s10_rome.png) | ![Berlin](screenshots/s11_berlin.png) |
| ![Routes](screenshots/s05_routes.png) | ![Tasks](screenshots/s06_tasks.png) |
| ![The journey to Paris](screenshots/s13_journey_paris.png) | ![Shops](screenshots/s15_shops.png) |
| ![Grand terminal](screenshots/s16_terminal.png) | ![Gem shop](screenshots/s17_shop.png) |

## Requirements

Amiga 500, 68000 (7 MHz), Kickstart / Workbench 3.1, 1 MB chip memory (8372A Agnus). Mouse. Floppy (ADF), hard disk (Install-HD on the disk, or the hard drive zip) or WHDLoad.

## Files

| File | What |
|---|---|
| `StronkieStationTycoon_V0.5.adf` | the game (packed, Stronkie Soft boot intro) |
| `StronkieStationTycoon_V0.5_Demo.adf` | the free demo |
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

Mouse for everything (or a joystick in port 2: it moves the pointer, fire = click; or the cursor keys + Return on the buttons). Keys: 1/2/3/4 tabs (1–6 on the world map: travel), Q/W/E buy on card 1/2/3, B buy mode, Space speed 2x, I income 2x, T tasks, Esc settings, F1–F5 shop/routes/home/upgrade/crew, M music, S save, HELP help.

## Developer mode

CTRL + left ALT + D in the station (DEV on the top bar): F6 coins ×10 + 1M, F7 +100 gems, F8 open all cities, F9 one hour of income.

## Changelog

### Since the last itch release (for the next Sunday release)

- **V0.5 (05.12.2026)** – Things happen in the station every minute or two: RUSH HOUR (three times the passengers for 30 s), a SCHOOL TRIP (a class in yellow shirts walks in at once), a PICKPOCKET running through the hall (click him: a reward), a LOST SUITCASE (click it: a reward, sometimes a gem), a BROKEN GATE and a RED SIGNAL (click FIX! before the crew gets there: a minute of income). Every station grows with what you build there: it starts as a plain halt with a dull floor, becomes a STATION HALL at 80 levels (lamps over the hall, a canopy with iron pillars on the platform, +3 gems) and a GRAND TERMINAL at 300 (red carpet, golden chandeliers, a gold ring around the star, a polished floor, +10 gems); each stage gives +10 % fares. New look for all menus: station-sign windows with a purple title bar and gold trim, the gem shop as railway tickets, tasks on a black departures board, crew cards with portraits, all 12 upgrades as cards with icons, message boxes in the same style.
- **V0.4 (04.12.2026)** – ROUTES is now a world map of Europe with Japan: click a city (or press 1–6) and a little train runs over the map to it, then a photo-like journey plays – a parallax train ride made from Mark's pictures, about 300 colours on screen (16 per band, the copper swaps the colour banks), every layer scrolling at its own speed; the trip to Paris runs into the evening panorama and stops at the Eiffel tower, the other cities get their own light (London grey day, Berlin dusk, Rome warm afternoon, Tokyo night, Ravenmoor moonlight). The journey pictures load from `Station.trv` on the disk. You start with one line: platform 2 is closed until you buy SECOND LINE (ROOMS). New SHOPS tab: kiosks (coins every second), decoration and signs + clock (+5 % fares a level and a prettier station). Every city has its own music: Paris musette accordion, London pop, Berlin electro, Rome tarantella mandolin, Tokyo city pop. Station sounds: the crowd murmurs (louder with more people), bing-bong announcements, brakes when a train comes in, the guard's whistle and the door beeps when it leaves. Old saves keep platform 2 in every city they had opened.
- **V0.3 (04.12.2026)** – fixes: the screen no longer goes black while the game saves (the display stays on during disk access; under WHDLoad it autosaves every 5 minutes at most, a WHDLoad save swaps to the OS); every message box waits for a fresh click on OK (no left-over click or key closes it), a station picture can no longer cover a message; a "Welcome to your station in ..." box when you travel to a city and a box when the Ravenmoor line opens; station messages stay 5 seconds; tabs and the UPGRADE button turn purple when there is an upgrade you can buy.

### On itch

- **V0.2 (04.12.2026)** – published on itch (full game 2 euro + free demo V0.2, print kit), devlog and Discord changelog; V0.1 files hidden.

### V0.2 details

- **V0.2 (04.12.2026)** – the big overhaul:
  - **Smooth**: no more stutter when clicking. The station is double buffered (copper split: the top bar and the panel stay on their own screen), people are drawn as masked sprites, only what moved is redrawn, the game time follows the 50 Hz clock (2x speed included), a button press no longer waits 3 frames, a buy updates only its own card and its own price (no full price recalculation), cards are checked one at a time.
  - **New graphics**: hand-made pixel-art stations for all 5 cities (Paris tiles and star mosaic, London boards + red phone box, Berlin slabs + kiosk, Rome terracotta + fountain, Tokyo mats + vending machines and cherry blossom), new trains built from pieces (nose, seat rows, tail), new people, coin bag, new proportional font, new buttons, new title screen, card icons and hints ("TICKETS 8% FASTER").
  - **New sound**: calmer, slower music (lower volume), softer coin sound (max 6 a second), softer train horn, cleaner chime, a new fanfare.
  - **The Stronkie universe**: STRONKIE RAIL station, posters of Stronkie Soft games on the walls, Stronkie as a VIP passenger (10 fares + 1 gem), Ghost Zappers ghosts to zap, the Ravenmoor line (prestige: Ravenmoor tickets, +10 % income each).
  - **More to do**: bottleneck warning ("SLOW: TICKETS / GATES / TRAINS" and a red !), a goal line every 40 s, daily goal (5 gems), tasks show as achievements (x/30 done), LV pop-ups and fanfares at every 10th level, more people in the hall as the spawn rate grows, coffee steam, trains slow down into the station.
  - **Balance**: faster start (ticket desk 2.2 s instead of 3 s, the first train after 1 s, more desks cheaper: 2000 coins, x4).
  - Joystick in port 2 moves the pointer; WHDLoad BaseMem raised for the new graphics.

- **V0.1 (04.12.2026)** – released, full game 2 euro (ADF, hard drive, WHDLoad); free demo, manual, box and labels.
- **V0.1 (04.12.2026) details** – first version: the Paris station with desks, gates, bridge, platform and two trains; passengers state machine; 8 upgrades with 1.15^level prices and BUY x1/x10/MAX; income per minute; coin bags; crew; shop; 30 tasks with gems; 2x speed / 2x income; 5 cities (London at 500M); saving (autosave setting) and money while away (50 %, max 2 h); music and sound effects; developer mode; Stronkie Soft boot intro; free demo; hard drive and WHDLoad versions; print kit.

- **V0.1 Demo (04.12.2026)** – the first free demo (page "In development" until the release the same day).
