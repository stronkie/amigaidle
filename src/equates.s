;=====================================================================
; equates.s : hardware registers, keys, screen layout, record layouts
;=====================================================================

; ---------------- custom chip registers (offsets from $dff000) -------
CUSTOM		equ	$dff000
DMACONR		equ	$002
VPOSR		equ	$004
VHPOSR		equ	$006
JOY0DAT		equ	$00a
JOY1DAT		equ	$00c
ADKCONR		equ	$010
POTGOR		equ	$016
INTENAR		equ	$01c
INTREQR		equ	$01e
POTGO		equ	$034
BLTCON0		equ	$040
BLTCON1		equ	$042
BLTAFWM		equ	$044
BLTALWM		equ	$046
BLTCPT		equ	$048
BLTBPT		equ	$04c
BLTAPT		equ	$050
BLTDPT		equ	$054
BLTSIZE		equ	$058
BLTCMOD		equ	$060
BLTBMOD		equ	$062
BLTAMOD		equ	$064
BLTDMOD		equ	$066
BLTADAT		equ	$074
COP1LC		equ	$080
COPJMP1		equ	$088
DMACON		equ	$096
INTENA		equ	$09a
INTREQ		equ	$09c
ADKCON		equ	$09e
AUD0LC		equ	$0a0
AUD0VOL		equ	$0a8
AUD1LC		equ	$0b0
AUD1LEN		equ	$0b4
AUD1PER		equ	$0b6
AUD1VOL		equ	$0b8
AUD2LC		equ	$0c0
AUD2LEN		equ	$0c4
AUD2PER		equ	$0c6
AUD2VOL		equ	$0c8
AUD3LC		equ	$0d0
AUD3LEN		equ	$0d4
AUD3PER		equ	$0d6
AUD3VOL		equ	$0d8
CIAA_PRA	equ	$bfe001
CIAA_SDR	equ	$bfec01
CIAA_ICR	equ	$bfed01
CIAA_CRA	equ	$bfee01

; ---------------- raw key codes ----------------
KEY_ESC		equ	$45
KEY_SPACE	equ	$40
KEY_RETURN	equ	$44
KEY_ENTER	equ	$43
KEY_BACK	equ	$41
KEY_TAB		equ	$42
KEY_DEL		equ	$46
KEY_UP		equ	$4c
KEY_DOWN	equ	$4d
KEY_RIGHT	equ	$4e
KEY_LEFT	equ	$4f
KEY_HELP	equ	$5f
KEY_CTRL	equ	$63
KEY_LALT	equ	$64
KEY_1		equ	$01
KEY_2		equ	$02
KEY_3		equ	$03
KEY_4		equ	$04
KEY_5		equ	$05
KEY_6		equ	$06
KEY_7		equ	$07
KEY_8		equ	$08
KEY_9		equ	$09
KEY_0		equ	$0a
KEY_Q		equ	$10
KEY_W		equ	$11
KEY_E		equ	$12
KEY_R		equ	$13
KEY_T		equ	$14
KEY_Y		equ	$15
KEY_U		equ	$16
KEY_I		equ	$17
KEY_O		equ	$18
KEY_P		equ	$19
KEY_A		equ	$20
KEY_S		equ	$21
KEY_D		equ	$22
KEY_F		equ	$23
KEY_G		equ	$24
KEY_H		equ	$25
KEY_J		equ	$26
KEY_K		equ	$27
KEY_L		equ	$28
KEY_Z		equ	$31
KEY_X		equ	$32
KEY_C		equ	$33
KEY_V		equ	$34
KEY_B		equ	$35
KEY_N		equ	$36
KEY_M		equ	$37

; ---------------- screen ----------------
SCRW		equ	40			; bytes per row
SCRH		equ	256
PLANESIZE	equ	SCRW*SCRH		; 10240
NPLANES		equ	5
	ifnd	DEMO
DEMO		equ	0			; 1: the free demo (Paris only)
	endc

; ---------------- palette indices (tools/make_art.py) ----------------
C_BLACK		equ	0			; ink
C_WHITE		equ	1
C_LGREY		equ	2
C_GREY		equ	3
C_MGREY		equ	4
C_NAVY		equ	5
C_DBLUE		equ	6
C_BLUE		equ	7
C_LBLUE		equ	8
C_PBLUE		equ	9
C_DGREEN	equ	10
C_GREEN		equ	11
C_LIME		equ	12
C_PGREEN	equ	13
C_DGREY		equ	14
C_YELLOW	equ	15
C_ORANGE	equ	16
C_RED		equ	17
C_PINK		equ	18
C_SKIN		equ	19
C_WOOD		equ	20
C_LWOOD		equ	21
C_FLOOR		equ	22			; 22-26: the city colours
C_TILE		equ	23
C_GROUT		equ	24
C_WALL		equ	25
C_WALLD		equ	26
C_BALLAST	equ	27
C_SLEEPER	equ	28
C_CYAN		equ	29
C_PURPLE	equ	30
C_BROWN		equ	31
C_PANEL		equ	C_LBLUE			; (names the shared UI code uses)
C_PANELM	equ	C_BLUE
C_PANELL	equ	C_PBLUE
C_DRED		equ	C_RED
C_CREAM		equ	C_LIME
C_PEACH		equ	C_SKIN

; ---------------- layout ----------------
TOPH		equ	24			; the top bar
MAPY		equ	24			; the station map 24..159
MAPB		equ	160
PANY		equ	160			; the upgrade panel
CARDY		equ	178
CARDH		equ	56
NAVY		equ	238			; the bottom navigation
TRCLIP		equ	38			; trains are drawn from this line down
DOCKY		equ	46			; top of a train standing at the platform
TRK0X		equ	224			; track 1 (word aligned)
TRK1X		equ	288			; track 2 (word aligned)
TRKW		equ	32
ISLX		equ	256			; the island platform 256..287
GATEX		equ	182			; the gates (service spots)
DESKY		equ	62			; ticket desk service spots
NSPOT		equ	28			; waiting spots on the platform (2 x 14)
NOSEH		equ	10			; train pieces in the sprite sheet
ROWH		equ	7
TAILH		equ	4

; ---------------- game sizes ----------------
MAXP		equ	40			; passengers on screen
NCITY		equ	5
NUPG		equ	8			; upgrades per city (in Levels)
NUPGX		equ	12			; V0.4: + line 2, kiosk, decor, signs (ExtLevels)
NCREW		equ	4
NSRV		equ	8			; 4 desks, 2 gates, 2 train doors
NPOP		equ	8			; coin pop-ups
NTASK		equ	30
QMAX		equ	8			; queue length per desk / gate
FPS		equ	50

; upgrades
U_GATE		equ	0
U_TICKET	equ	1
U_SPAWN		equ	2
U_SEATING	equ	3
U_SEATS		equ	4
U_REVENUE	equ	5
U_COFFEE	equ	6
U_DESKS		equ	7
U_LINE		equ	8			; V0.4: the second line (platform 2)
U_KIOSK		equ	9			; kiosks: coins every second
U_DECOR		equ	10			; plants, flowers, lamps, statue: +5 % fares
U_SIGNS		equ	11			; clock, LED board, ad boards: +5 % fares

; a passenger
P_STATE		equ	0			; PS_...
P_X		equ	2			; 1/16 pixels
P_Y		equ	4
P_TX		equ	6			; target, pixels
P_TY		equ	8
P_SRV		equ	10			; the server whose queue it is in
P_POS		equ	12			; place in that queue (0 = served)
P_SPOT		equ	14			; the spot on the platform
P_WP		equ	16			; the waypoint list (PATH)
P_ORDER		equ	20			; when it reached the platform
P_COL		equ	22
P_OX		equ	24			; drawn at, per map buffer (-1: not)
P_OY		equ	26
P_OX1		equ	28
P_OY1		equ	30
P_SIZE		equ	32
PS_FREE		equ	0
PS_QUEUE	equ	1
PS_PATH		equ	2
PS_WAIT		equ	3

; a server (desk, gate or train door)
SV_X		equ	0			; the service spot = queue place 0
SV_Y		equ	2
SV_DX		equ	4			; queue step
SV_DY		equ	6
SV_N		equ	8			; passengers in the queue (incl. the one served)
SV_ON		equ	10			; 1: serving place 0
SV_TIMER	equ	12
SV_HEAD		equ	14			; the passenger at place 0 (-1)
SV_SIZE		equ	16

; a train (one per platform)
TR_STATE	equ	0			; 0 away, 1 arriving, 2 boarding, 3 leaving
TR_Y		equ	2			; top line (may be negative)
TR_TIMER	equ	4
TR_SEATS	equ	6
TR_FILLED	equ	8
TR_VEL		equ	10			; 1/16 pixels per frame
TR_YF		equ	12			; y in 1/16
TR_DIRTY	equ	14
TR_OLDY		equ	16
TR_ROWS		equ	18
TR_SIZE		equ	20

; a coin pop-up
PO_LIFE		equ	0
PO_X		equ	2
PO_Y		equ	4
PO_OX		equ	6			; drawn at, per map buffer (-1)
PO_OY		equ	8
PO_W		equ	10
PO_TEXT		equ	12			; 10 bytes
PO_OX1		equ	22
PO_OY1		equ	24
PO_KEY		equ	26			; where it belongs (one per train)
PO_SIZE		equ	28

; tasks
T_PASS		equ	0			; passengers seated (all cities)
T_EARN		equ	1			; coins earned (lifetime)
T_LEVEL		equ	2			; an upgrade of the current city to a level
T_CREW		equ	3			; crew hired (all cities)
T_CITY		equ	4			; cities open
TK_TYPE		equ	0
TK_PARAM	equ	2
TK_GEMS		equ	4
TK_TARGET	equ	6			; 64 bit
TK_TEXT		equ	14
TK_SIZE		equ	18

; sprites (sprites.s): 9 rows, a row = mask + 5 planes (longs), 16 shifts
SPRH		equ	9
SPRROW		equ	24
SPRSIZE		equ	SPRH*SPRROW*16
SPR_BAG		equ	8
SPR_STRONKIE	equ	9
SPR_GHOST	equ	10
SPR_THIEF	equ	11			; V0.4b events
SPR_CASE	equ	12

; the message box on the station (the Stronkie news line)
TOASTX		equ	4
TOASTY		equ	146
TOASTW		equ	184
