#!/usr/bin/env python3
"""Print kit for Stronkie Station Tycoon: manual (A5 booklet), fold-up box (A3)
and disk labels (A4) -> print/.  Uses tools/print/printkit.py (from the toolkit)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from printkit import *
from reportlab.lib.pagesizes import A5, A4, A3, landscape
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas

NAME = 'StronkieStationTycoon'
VER = 'V0.5'
OUTD = os.path.join(ROOT, 'print')
os.makedirs(OUTD, exist_ok=True)
SKY = HexColor('#cceeff'); PANEL = HexColor('#99ccee'); DBLUE = HexColor('#1188bb')
TRAINGREEN = HexColor('#55cc77'); FLOOR = HexColor('#eeeedd')
LOGO = os.path.join(os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit'), 'art', 'stronkiesoft_logo.png')
TITLE = os.path.join(ROOT, 'build', 'title.png')


def train_row(c, x, y, w, s=8):
    """A little white train with green seats, like on the station screen."""
    n = int(w // (s * 12))
    for k in range(n):
        x0 = x + k * s * 12
        c.setFillColor(white); c.setStrokeColor(INK); c.setLineWidth(0.6)
        c.roundRect(x0, y, s * 11.4, s * 2.6, s * 0.5, stroke=1, fill=1)
        for i in range(5):
            c.setFillColor(TRAINGREEN if (i + k) % 3 else lighten(TRAINGREEN, 0.5))
            c.rect(x0 + s * (0.6 + i * 2.15), y + s * 1.1, s * 1.4, s * 1.0, stroke=0, fill=1)


# ------------------------------------------------------------------ manual
def manual():
    W, H = A5
    M = 30
    c = canvas.Canvas(os.path.join(OUTD, NAME + '_Manual.pdf'), pagesize=A5)
    c.setTitle('Stronkie Station Tycoon - Instruction Manual'); c.setAuthor('Mark Stronks - Stronkie Soft')
    pg = [0]

    def page(title):
        pg[0] += 1
        c.setFillColor(PAPER); c.rect(0, 0, W, H, stroke=0, fill=1)
        c.setFillColor(DBLUE); c.rect(0, H - 56, W, 56, stroke=0, fill=1)
        pixtext(c, title, M, H - 38, 2.2, white, shadow=NAVY)
        train_row(c, M, 18, W - 2 * M, 4)
        c.setFont('PopM', 8); c.setFillColor(INK); c.drawCentredString(W / 2, 8, str(pg[0]))
        return H - 72

    # cover
    c.setFillColor(SKY); c.rect(0, 0, W, H, stroke=0, fill=1)
    image(c, LOGO, M, H - 120, W - 2 * M)
    pixtext(c, 'STRONKIE', W / 2, H - 165, 3.4, white, shadow=NAVY, center=True)
    pixtext(c, 'STATION TYCOON', W / 2, H - 200, 3.0, YELLOW, shadow=NAVY, center=True)
    shot(c, 's02_station.png', M + 45, H - 222, W - 2 * M - 90)
    para(c, '<b>An idle train station tycoon for the Amiga 500</b><br/>Instruction manual - ' + VER,
         M, 120, W - 2 * M, size=10, align=1)
    train_row(c, M, 60, W - 2 * M, 6)
    para(c, 'Created By Mark Stronks, Stronkie Soft  (c) 2026', M, 40, W - 2 * M, size=8, align=1)
    c.showPage()

    y = page('WELCOME')
    y = para(c, 'Bonjour, station master! You have just been given the keys of a small Stronkie Rail station in '
             '<b>Paris</b>. Passengers walk in through the door, buy a ticket at a desk, go through the '
             'gates, climb the stairs, cross the bridge to the platform and get on a train. '
             '<b>Every seat that is taken pays coins.</b>', M, y, W - 2 * M, size=9.4)
    y = para(c, 'Trains come every 30 seconds to platform 1 and 2. They leave when they are full - or when '
             'their time is up, half empty. Spend your coins on upgrades so more passengers come in, the '
             'queues get shorter and every seat pays more. The numbers grow from hundreds to millions '
             'to billions... and with 500M coins earned, <b>London</b> opens. Then Berlin, Rome and Tokyo.',
             M, y - 8, W - 2 * M, size=9.4)
    y = shot(c, 's03_train.png', M + 30, y - 12, W - 2 * M - 60, 'Busy at the platform: the seats turn green as passengers board.')
    factbox(c, M, y - 10, W - 2 * M, 'THE SECRET', 'It is not about fast clicking - it is a puzzle. Look for the slowest '
            'part of your station: a long queue at the desks? Half-empty trains? A crowd on the platform? '
            'A red <b>!</b> on the station and "SLOW: ..." on the top bar show you where.', col=YELLOW)
    c.showPage()

    y = page('GETTING STARTED')
    y = para(c, '<b>Requirements:</b> Amiga 500, 68000 (7 MHz), Kickstart / Workbench 3.1, 1 MB chip memory '
             '(8372A Agnus), mouse. Floppy, hard disk or WHDLoad.', M, y, W - 2 * M, size=9)
    y = para(c, '<b>Floppy:</b> insert the disk and switch on. The Stronkie Soft intro plays, then the game loads; '
             'click or press fire on the loading picture.<br/><b>Hard disk:</b> double-click <i>Install-HD</i> '
             'on the disk, or copy the drawer from the hard drive zip.<br/><b>WHDLoad:</b> copy the WHDLoad '
             'drawer to your hard disk; HELP or F10 quits.', M, y - 6, W - 2 * M, size=9)
    y = shot(c, 's01_title.png', M + 40, y - 12, W - 2 * M - 80)
    y = para(c, '<b>CONTINUE</b> plays your saved station, <b>NEW GAME</b> starts again in Paris with 10 gems. '
             'M switches the music on and off.', M, y - 8, W - 2 * M, size=9)
    c.showPage()

    y = page('THE SCREEN')
    y = shot(c, 's02_station.png', M + 25, y, W - 2 * M - 50)
    y = para(c, '<b>Top:</b> your coins (yellow), gems (purple), the city, and the income per minute. Below: '
             'SPEED 2X, INCOME 2X, TASKS (lights up when a task is done) and SET (settings).<br/>'
             '<b>Middle:</b> the station. Left the hall with the ticket desks, the coffee bar, benches and the '
             'gates; right the bridge, platform 1 and 2 and the trains.<br/>'
             '<b>Bottom:</b> the tabs STATION / TRAIN / ROOMS / SHOPS with three upgrade cards, BUY X1 / X10 / MAX, '
             'and SHOP, ROUTES, HOME, UPGRADE, CREW.', M, y - 8, W - 2 * M, size=8.8)
    y = factbox(c, M, y - 8, W - 2 * M, 'BAGS AND GHOSTS', 'Now and then a bag of coins lies on the floor, or a '
                'ghost from Ghost Zappers floats through the hall. Click it before it disappears: a bag is worth '
                'half a minute of income, a zapped ghost twice that!', col=GREEN)
    y = factbox(c, M, y - 6, W - 2 * M, 'THINGS HAPPEN', 'Rush hour, a school trip, a pickpocket (click him!), a lost '
                'suitcase, a broken gate or a red signal (click FIX!): react fast for a reward. Your station also '
                'grows: a halt, a STATION HALL at 80 levels, a GRAND TERMINAL at 300 - each +10% fares and gems.',
                col=ORANGE)
    c.showPage()

    y = page('UPGRADES')
    rows = [('GATE SPEED', 'Faster through the gates, and everybody walks faster.'),
            ('TICKET SPEED', 'Faster service at the ticket desks.'),
            ('SPAWN RATE', 'More passengers walk in.'),
            ('FAST SEATING', 'Faster boarding at the train doors.'),
            ('SEAT COUNT', 'More seats on the next trains (12 up to 39).'),
            ('SEAT REVENUE', 'Coins per passenger: +10% a level, x2 every 10 levels.'),
            ('COFFEE BAR', 'Coins every second, even when nobody travels.'),
            ('TICKET DESKS', 'Open more desks: up to 4 queues side by side.'),
            ('SECOND LINE', 'You start with one line: this opens platform 2 and its train.'),
            ('KIOSKS', 'SHOPS tab: newsstand, snacks and flowers - coins every second.'),
            ('DECORATION', 'Plants, benches, a fountain and a statue: +5% fares a level.'),
            ('SIGNS + CLOCK', 'Station clock, departure board, ads: +5% fares a level.')]
    for n, t in rows:
        pixtext(c, n, M, y - 7, 0.95, DBLUE)
        y = para(c, t, M + 112, y + 1, W - 2 * M - 112, size=8.0) - 3
    y = para(c, 'Each card shows the level, the stat now and after buying (for example <b>1.98S&gt;1.88S</b>) '
             'and the price. A green price button means you can buy it. Prices go up 15% a level '
             '(base x 1.15<sup>level</sup>); seat count and ticket desks have only a few levels and go up '
             'faster. <b>BUY X10 / MAX</b> buys more levels with one click.', M, y - 4, W - 2 * M, size=8.6)
    c.showPage()

    y = page('CREW, SHOP, TASKS')
    y = para(c, '<b>CREW</b> - hire for good, in each city: <b>Porter Pierre</b> picks up the coin bags, '
             '<b>Clerk Clara</b> sells tickets 25% faster, <b>Conductor Kees</b> seats 25% faster and '
             '<b>Station Master Stronkie</b> gives +50% on all coins.', M, y, W - 2 * M, size=9)
    y = para(c, '<b>GEMS</b> come from <b>TASKS</b> (seat passengers, reach levels, earn coins, open cities). '
             'Spend them in the <b>SHOP</b>: speed 2x, income 2x, a coin pack (30 minutes of income) and the '
             '<b>Golden Ticket</b> (coins x2 in that city forever). Speed 2x for 30 seconds is free every '
             '5 minutes (SPACE).', M, y - 8, W - 2 * M, size=9)
    y = shot(c, 's13_journey_paris.png', M + 40, y - 12, W - 2 * M - 80)
    y = para(c, '<b>ROUTES</b> is a map of Europe and Japan: click a city (or press 1-6) and you travel there - '
             'a little train runs over the map, then you ride the Stronkie Rail express through the landscape '
             'to your new station. Every city has its own music. Each city has its own station, coins, upgrades and crew - and '
             'much bigger coins per passenger. London opens at 500M earned, Berlin at 100B, Rome at 25T, '
             'Tokyo at 5QA. <b>The Ravenmoor line</b> (Stronkie\'s home town) starts you again in Paris with '
             'Ravenmoor tickets: +10% income each, for good. <b>Stronkie</b> himself takes the train now and '
             'then: 10 fares and a gem! A <b>daily goal</b> in TASKS gives 5 gems more.', M, y - 8, W - 2 * M, size=8.6)
    c.showPage()

    y = page('KEYS AND SAVING')
    keys = [('MOUSE', 'buttons, bags, ghosts (joystick port 2 too)'), ('1 2 3 4', 'STATION / TRAIN / ROOMS / SHOPS'), ('Q W E', 'buy on card 1 / 2 / 3'),
            ('B', 'buy x1 / x10 / max'), ('SPACE', 'speed 2x, 30 seconds'), ('I', 'income 2x (3 gems)'),
            ('T', 'tasks'), ('ESC', 'settings'), ('F1-F5', 'shop, routes, home, upgrade, crew'),
            ('M', 'music on / off'), ('S', 'save now'), ('HELP', 'how to play')]
    for k, t in keys:
        pixtext(c, k, M, y - 8, 1.25, DBLUE)
        y = para(c, t, M + 80, y, W - 2 * M - 80, size=9) - 4
    y = para(c, '<b>Saving:</b> the game saves itself (settings: every 10 s, 1 min, 5 min or off) and when you '
             'quit, in <i>Station.sav</i> next to the game. When you come back, your station has earned 50% '
             'of its income for the time you were away (at most 2 hours; needs the Amiga clock, not under '
             'WHDLoad).', M, y - 6, W - 2 * M, size=8.8)
    c.showPage()

    y = page('CREDITS')
    y = para(c, '<b>Stronkie Station Tycoon</b> ' + VER + '<br/>Created By Mark Stronks, Stronkie Soft<br/><br/>'
             'Idea and game design: Mark Stronks<br/>Journey pictures: Mark Stronks<br/>Code, graphics and music written with Claude (Anthropic)<br/>'
             'Boot intro music "intro numma" by Animal / Superior Art Creations<br/><br/>'
             'Thanks to everybody who tests and sends feedback on itch.io and the Stronkie Soft Discord!<br/><br/>'
             'https://stronkie.itch.io/', M, y, W - 2 * M, size=9.6)
    image(c, LOGO, M + 40, 70, W - 2 * M - 80)
    c.showPage()
    c.save()


# ------------------------------------------------------------------ box
def box():
    PW, PH = landscape(A3)
    c = canvas.Canvas(os.path.join(OUTD, NAME + '_Box.pdf'), pagesize=(PW, PH))
    c.setTitle('Stronkie Station Tycoon - Fold-up box'); c.setAuthor('Mark Stronks - Stronkie Soft')
    FW, FH, D = 130 * mm, 170 * mm, 35 * mm          # front width, height, depth
    ox = (PW - (2 * FW + 2 * D)) / 2
    oy = (PH - (FH + 2 * D)) / 2
    def cut(x, y, w, h):
        c.setStrokeColor(INK); c.setLineWidth(0.4); c.setDash(3, 2); c.rect(x, y, w, h, stroke=1, fill=0); c.setDash()
    # faces: specs side, front, spine, back
    xs = [ox, ox + D, ox + D + FW, ox + 2 * D + FW]
    ws = [D, FW, D, FW]
    for x, w in zip(xs, ws):
        c.setFillColor(SKY); c.rect(x, oy + D, w, FH, stroke=0, fill=1)
    # front
    fx = xs[1]; fy = oy + D
    lh = (FW - 20) * 44 / 158
    image(c, LOGO, fx + 10, fy + FH - 8 - lh, FW - 20)
    pixtext(c, 'STRONKIE', fx + FW / 2, fy + FH - lh - 42, 3.6, white, shadow=NAVY, center=True)
    pixtext(c, 'STATION TYCOON', fx + FW / 2, fy + FH - lh - 72, 3.0, YELLOW, shadow=NAVY, center=True)
    shot(c, 's02_station.png', fx + 40, fy + FH - lh - 86, FW - 80)
    c.setFillColor(DBLUE); c.rect(fx, fy, FW, 40, stroke=0, fill=1)
    pixtext(c, 'AMIGA 500', fx + FW / 2, fy + 14, 2.4, white, center=True)
    train_row(c, fx + 10, fy + 50, FW - 20, 7)
    # back
    bx = xs[3]
    pixtext(c, 'ALL ABOARD!', bx + FW / 2, fy + FH - 26, 2.6, DBLUE, center=True)
    y = para(c, 'Run a train station, from one ticket desk in Paris to a giant hub in Tokyo. Passengers walk in, '
             'buy a ticket, pass the gates, cross the bridge and fill the trains - every seat pays coins. '
             'Upgrade gates, desks, seats and revenue, hire your crew, collect coin bags and watch the numbers '
             'grow to billions.', bx + 12, fy + FH - 40, FW - 24, size=8.4)
    sw = (FW - 36) / 2
    shot(c, 's03_train.png', bx + 12, y - 8, sw)
    shot(c, 's07_upgrades.png', bx + 24 + sw, y - 8, sw)
    y = para(c, '- 5 cities: Paris, London, Berlin, Rome, Tokyo<br/>- 8 upgrades per city, 4 crew members<br/>'
             '- 30 tasks, gems, shop, 2x speed and income<br/>- saves itself, earns while you are away',
             bx + 12, y - 8 - sw * 0.8 - 10, FW - 24, size=8.2)
    c.setFillColor(DBLUE); c.rect(bx, fy, FW, 40, stroke=0, fill=1)
    para(c, 'Amiga 500, 68000, Kickstart/Workbench 3.1, 1 MB chip RAM. Floppy, hard disk, WHDLoad.<br/>'
         'Created By Mark Stronks, Stronkie Soft (c) 2026', bx + 8, fy + 34, FW - 16, size=6.8, color=white, align=1)
    # spines
    for x in (xs[0], xs[2]):
        c.saveState(); c.translate(x + D / 2 + 6, fy + 20); c.rotate(90)
        pixtext(c, 'STRONKIE STATION TYCOON', 0, 0, 2.0, DBLUE)
        c.restoreState()
    # lid and bottom
    for y0 in (oy, oy + D + FH):
        c.setFillColor(PANEL); c.rect(fx, y0, FW, D, stroke=0, fill=1)
        pixtext(c, 'STRONKIE SOFT', fx + FW / 2, y0 + D / 2 - 6, 2.0, white, shadow=NAVY, center=True)
    for x, w in zip(xs, ws):
        cut(x, oy + D, w, FH)
    cut(fx, oy, FW, D); cut(fx, oy + D + FH, FW, D)
    c.setFont('PopM', 8); c.setFillColor(INK)
    c.drawCentredString(PW / 2, 10, 'Cut along the outside, fold on the dashed lines, glue the sides. ' + VER)
    c.showPage(); c.save()


# ------------------------------------------------------------------ labels
def labels():
    PW, PH = A4
    c = canvas.Canvas(os.path.join(OUTD, NAME + '_DiskLabels.pdf'), pagesize=A4)
    c.setTitle('Stronkie Station Tycoon - Disk labels'); c.setAuthor('Mark Stronks - Stronkie Soft')
    LW, LH = 70 * mm, 54 * mm
    for i in range(8):
        x = 20 * mm + (i % 2) * (LW + 15 * mm)
        y = PH - 25 * mm - (i // 2 + 1) * (LH + 8 * mm)
        demo = i >= 6
        c.setFillColor(SKY); c.rect(x, y, LW, LH, stroke=0, fill=1)
        image(c, LOGO, x + 6, y + LH - 30, LW - 12)
        pixtext(c, 'STATION TYCOON', x + LW / 2, y + LH - 50, 1.7, DBLUE, center=True)
        train_row(c, x + 8, y + 26, LW - 16, 4)
        para(c, ('FREE DEMO ' if demo else '') + VER + ' - Amiga 500, 1 MB chip<br/>Created By Mark Stronks, Stronkie Soft',
             x + 4, y + 22, LW - 8, size=6.4, align=1)
        c.setStrokeColor(INK); c.setLineWidth(0.4); c.setDash(3, 2); c.rect(x, y, LW, LH, stroke=1, fill=0); c.setDash()
    c.showPage(); c.save()


manual(); box(); labels()
print('print/: manual, box, labels')
