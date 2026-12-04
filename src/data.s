;=====================================================================
; data.s : tables and texts
;=====================================================================
UG_BASE		equ	0			; price of level 0 -> 1 (Paris)
UG_GROW		equ	4			; % per level (115 = x1.15)
UG_MAX		equ	6
UG_NAME		equ	8
UG_TAB		equ	12
UG_SIZE		equ	16
DEMOMAX		equ	15			; the demo: up to level 15

	section	tables,data
UpgTab:	dc.l	25
	dc.w	115,200
	dc.l	TxtUGate
	dc.w	0,0
	dc.l	40
	dc.w	115,200
	dc.l	TxtUTicket
	dc.w	0,0
	dc.l	60
	dc.w	115,200
	dc.l	TxtUSpawn
	dc.w	0,0
	dc.l	30
	dc.w	115,200
	dc.l	TxtUSeating
	dc.w	1,0
	dc.l	400
	dc.w	160,9
	dc.l	TxtUSeats
	dc.w	1,0
	dc.l	100
	dc.w	115,300
	dc.l	TxtURevenue
	dc.w	1,0
	dc.l	500
	dc.w	115,200
	dc.l	TxtUCoffee
	dc.w	2,0
	dc.l	5000
	dc.w	500,3
	dc.l	TxtUDesks
	dc.w	2,0
TabUpg:	dc.b	U_GATE,U_TICKET,U_SPAWN,U_SEATING,U_SEATS,U_REVENUE,U_COFFEE,U_DESKS,-1
	even

; the cities: names and the lifetime coins that open them
CityNames:	dc.l	TxtParis,TxtLondon,TxtBerlin,TxtRome,TxtTokyo
CityUnlock:	dc.l	0,0
		dc.l	$0,$1dcd6500			; 500M
		dc.l	$17,$4876e800			; 100B
		dc.l	$16bc,$c41e9000			; 25T
		dc.l	$11c379,$37e08000		; 5Qa
DemoGoal:	dc.l	$0,$989680			; the demo: 10M
AutoFrames:	dc.w	FPS*10,FPS*60,FPS*300,0
AutoTexts:	dc.l	TxtA10,TxtA60,TxtA300,TxtAOff

; the crew: name, what they do, price (Paris)
CrewTab:	dc.l	TxtCr1,TxtCr1d,5000
		dc.l	TxtCr2,TxtCr2d,50000
		dc.l	TxtCr3,TxtCr3d,250000
		dc.l	TxtCr4,TxtCr4d,2000000

; the shop
ShopTab:	dc.l	TxtSh0,TxtSh0d,TxtSh1,TxtSh1d,TxtSh2,TxtSh2d,TxtSh3,TxtSh3d,TxtSh4,TxtSh4d
ShopPrice:	dc.l	TxtFree,TxtG8,TxtG10,TxtG5,TxtG50

; the tasks: type, param, gems, target (64 bit), text
TASK	macro
	dc.w	\1,\2,\3
	dc.l	\4,\5
	dc.l	\6
	endm
TaskTab:
	TASK	T_PASS,0,2,0,10,TxtT1
	TASK	T_LEVEL,U_GATE,2,0,5,TxtT2
	TASK	T_EARN,0,3,0,10000,TxtT3
	TASK	T_LEVEL,U_SEATS,3,0,2,TxtT4
	TASK	T_PASS,0,3,0,250,TxtT5
	TASK	T_LEVEL,U_REVENUE,5,0,10,TxtT6
	TASK	T_LEVEL,U_DESKS,5,0,1,TxtT7
	TASK	T_EARN,0,5,0,1000000,TxtT8
	TASK	T_CREW,0,5,0,1,TxtT9
	TASK	T_LEVEL,U_COFFEE,3,0,5,TxtT10
	TASK	T_PASS,0,5,0,2500,TxtT11
	TASK	T_LEVEL,U_SPAWN,5,0,25,TxtT12
	TASK	T_EARN,0,8,0,100000000,TxtT13
	TASK	T_LEVEL,U_SEATING,5,0,25,TxtT14
	TASK	T_CREW,0,10,0,4,TxtT15
	TASK	T_CITY,0,15,0,2,TxtT16
	TASK	T_PASS,0,10,0,25000,TxtT17
	TASK	T_LEVEL,U_REVENUE,10,0,50,TxtT18
	TASK	T_EARN,0,10,$2,$540be400,TxtT19
	TASK	T_LEVEL,U_GATE,10,0,50,TxtT20
	TASK	T_CITY,0,20,0,3,TxtT21
	TASK	T_PASS,0,15,0,100000,TxtT22
	TASK	T_EARN,0,15,$e8,$d4a51000,TxtT23
	TASK	T_CREW,0,15,0,12,TxtT24
	TASK	T_CITY,0,25,0,4,TxtT25
	TASK	T_LEVEL,U_REVENUE,20,0,100,TxtT26
	TASK	T_EARN,0,25,$38d7e,$a4c68000,TxtT27
	TASK	T_CITY,0,30,0,5,TxtT28
	TASK	T_PASS,0,30,0,1000000,TxtT29
	TASK	T_CREW,0,40,0,20,TxtT30

; the way from a gate over the bridge to the platform (x, y ... -1)
PathGate1:	dc.w	208,80,208,32,258,32,258,42,-1
PathGate2:	dc.w	208,124,208,32,258,32,258,42,-1

; a passenger: 5 x 5
DotPat:		dc.b	$70,$f8,$f8,$f8,$70
	even

;---------------------------------------------------------------------
; the station (x, y, w, h, colour)
;---------------------------------------------------------------------
StaticRects:
	dc.w	0,0,320,24,C_DBLUE		; the top bar
	dc.w	0,23,320,1,C_NAVY
	dc.w	2,2,92,10,C_NAVY		; coins
	dc.w	96,2,48,10,C_NAVY		; gems
	dc.w	212,2,106,10,C_NAVY		; income
	dc.w	0,24,214,20,C_WALL		; the hall
	dc.w	0,43,214,1,C_SHADOW
	dc.w	0,44,214,116,C_FLOOR
	dc.w	0,44,3,116,C_WALL
	dc.w	0,156,214,4,C_WALL
	dc.w	14,156,30,4,C_LWOOD		; the entrance
	dc.w	100,27,64,11,C_DBLUE		; the city sign
	dc.w	214,24,92,14,C_SHADOW		; the roof over the tracks
	dc.w	214,24,92,2,C_GREY
	dc.w	304,38,16,122,C_GRASS		; outside
	dc.w	306,24,14,14,C_PANEL
	dc.w	0,160,320,78,C_PANEL		; the panel
	dc.w	0,160,320,1,C_NAVY
	dc.w	0,236,320,20,C_DBLUE		; the bottom bar
	dc.w	-1
FloorRects:
	dc.w	196,50,4,106,C_DGREY		; the gate line
	dc.w	196,75,4,11,C_FLOOR		; gate 1
	dc.w	196,119,4,11,C_FLOOR		; gate 2
	dc.w	194,73,8,2,C_GREEN
	dc.w	194,86,8,2,C_GREEN
	dc.w	194,117,8,2,C_GREEN
	dc.w	194,130,8,2,C_GREEN
	dc.w	140,98,36,5,C_LWOOD		; benches
	dc.w	140,103,36,1,C_WOOD
	dc.w	140,142,36,5,C_LWOOD
	dc.w	140,147,36,1,C_WOOD
	dc.w	204,37,9,14,C_GREY		; the stairs up to the bridge
	dc.w	204,40,9,1,C_DGREY
	dc.w	204,44,9,1,C_DGREY
	dc.w	204,48,9,1,C_DGREY
	dc.w	-1
TrackRects:
	dc.w	TRK0X+5,38,2,122,C_RAIL
	dc.w	TRK0X+23,38,2,122,C_RAIL
	dc.w	TRK1X+5,38,2,122,C_RAIL
	dc.w	TRK1X+23,38,2,122,C_RAIL
	dc.w	ISLX,38,28,122,C_LGREY		; the island platform
	dc.w	ISLX,38,1,122,C_YELLOW
	dc.w	ISLX+27,38,1,122,C_YELLOW
	dc.w	200,28,74,9,C_LGREY		; the bridge
	dc.w	200,28,74,1,C_DGREY
	dc.w	200,36,74,1,C_DGREY
	dc.w	-1
CoffeeOff:	dc.w	150,44,16,12,C_GREY
	dc.w	152,46,12,2,C_LGREY
	dc.w	-1
CoffeeOn:	dc.w	150,44,16,12,C_DGREY
	dc.w	150,44,16,2,C_RED
	dc.w	152,48,12,3,C_PEACH
	dc.w	155,52,6,4,C_WHITE
	dc.w	-1
GemIcon:	dc.w	101,4,3,1,C_PURPLE
	dc.w	100,5,5,2,C_PURPLE
	dc.w	101,7,3,2,C_PURPLE
	dc.w	102,9,1,1,C_PURPLE
	dc.w	101,5,1,1,C_WHITE
	dc.w	-1
Plants:	dc.w	8,52,8,148,186,52,186,146,-1

; the landmarks on the wall (20 x 16, at 176,25)
Landmarks:	dc.l	LmParis,LmLondon,LmBerlin,LmRome,LmTokyo
LmParis:	dc.w	9,0,2,4,C_NAVY
	dc.w	8,4,4,4,C_NAVY
	dc.w	7,8,6,3,C_NAVY
	dc.w	5,11,10,1,C_NAVY
	dc.w	5,12,2,5,C_NAVY
	dc.w	13,12,2,5,C_NAVY
	dc.w	-1
LmLondon:	dc.w	7,3,6,14,C_LWOOD
	dc.w	8,5,4,4,C_WHITE
	dc.w	9,0,2,3,C_NAVY
	dc.w	9,6,1,2,C_NAVY
	dc.w	-1
LmBerlin:	dc.w	2,4,16,3,C_LWOOD
	dc.w	3,7,2,10,C_LWOOD
	dc.w	7,7,2,10,C_LWOOD
	dc.w	11,7,2,10,C_LWOOD
	dc.w	15,7,2,10,C_LWOOD
	dc.w	8,1,4,3,C_DGREEN
	dc.w	-1
LmRome:	dc.w	1,4,18,13,C_LWOOD
	dc.w	3,6,2,3,C_WOOD
	dc.w	7,6,2,3,C_WOOD
	dc.w	11,6,2,3,C_WOOD
	dc.w	15,6,2,3,C_WOOD
	dc.w	3,11,2,6,C_WOOD
	dc.w	7,11,2,6,C_WOOD
	dc.w	11,11,2,6,C_WOOD
	dc.w	15,11,2,6,C_WOOD
	dc.w	-1
LmTokyo:	dc.w	9,0,2,3,C_RED
	dc.w	8,3,4,4,C_RED
	dc.w	7,7,6,1,C_WHITE
	dc.w	6,8,8,4,C_RED
	dc.w	5,12,2,5,C_RED
	dc.w	13,12,2,5,C_RED
	dc.w	-1

;---------------------------------------------------------------------
; buttons: x, y, w, h, id, key, flags, text
;---------------------------------------------------------------------
TopBtns:	dc.w	2,13,72,10,0,KEY_SPACE,0
	dc.l	SpeedTxt
	dc.w	76,13,76,10,1,KEY_I,0
	dc.l	IncTxt
	dc.w	228,13,46,10,2,KEY_T,0
	dc.l	TxtTasks
	dc.w	276,13,42,10,3,KEY_ESC,0
	dc.l	TxtSet
	dc.w	-1
TabBtns:	dc.w	4,162,66,12,0,KEY_1,0
	dc.l	TxtTabS
	dc.w	72,162,66,12,1,KEY_2,0
	dc.l	TxtTabT
	dc.w	140,162,66,12,2,KEY_3,0
	dc.l	TxtTabR
	dc.w	250,162,66,12,3,KEY_B,0
	dc.l	TxtBuy1
	dc.w	-1
CardBtns:	dc.w	8,CARDY+38,92,16,0,KEY_Q,0
	dc.l	CostTxt
	dc.w	114,CARDY+38,92,16,1,KEY_W,0
	dc.l	CostTxt+16
	dc.w	220,CARDY+38,92,16,2,KEY_E,0
	dc.l	CostTxt+32
	dc.w	-1
NavBtns:	dc.w	2,239,62,16,0,$50,0		; F1 .. F5
	dc.l	TxtShop
	dc.w	66,239,62,16,1,$51,0
	dc.l	TxtRoutes
	dc.w	130,239,60,16,2,$52,2
	dc.l	TxtHome
	dc.w	192,239,62,16,3,$53,0
	dc.l	TxtUpgrade
	dc.w	256,239,62,16,4,$54,0
	dc.l	TxtCrew
	dc.w	-1
BackBtn:	dc.w	124,214,72,16,9,KEY_ESC,0
	dc.l	TxtBack
	dc.w	-1
SetBtns:	dc.w	212,47,96,18,0,KEY_1,0
	dc.l	TxtChange
	dc.w	212,69,96,18,1,KEY_2,0
	dc.l	TxtChange
	dc.w	212,91,96,18,2,KEY_3,0
	dc.l	TxtChange
	dc.w	212,113,96,18,3,KEY_4,0
	dc.l	TxtSave
	dc.w	212,135,96,18,4,KEY_5,0
	dc.l	TxtHelpB
	dc.w	212,157,96,18,5,KEY_6,0
	dc.l	TxtQuit
	dc.w	124,214,72,16,9,KEY_ESC,0
	dc.l	TxtBack
	dc.w	-1
SetLabels:	dc.l	TxtMusic,SetMusicP,TxtSound,SetSfxP,TxtAutoS,SetAutoP
	dc.l	TxtSaveGame,0,TxtHowTo,0,TxtQuitT,0
TitleBtns:	dc.w	8,224,96,14,0,KEY_C,0
	dc.l	TxtContinue
	dc.w	112,224,96,14,1,KEY_N,0
	dc.l	TxtNewGame
	dc.w	216,224,96,14,2,KEY_H,0
	dc.l	TxtHowToB
	dc.w	8,241,96,14,3,KEY_R,0
	dc.l	TxtCreditsB
	dc.w	216,241,96,14,4,KEY_Q,0
	dc.l	TxtQuitB
	dc.w	-1
HelpBtns:	dc.w	60,228,96,16,0,KEY_SPACE,0
	dc.l	TxtNext
	dc.w	164,228,96,16,1,KEY_ESC,0
	dc.l	TxtBack
	dc.w	-1
OkButtons:	dc.w	124,0,72,16,0,KEY_RETURN,0
	dc.l	TxtOk
	dc.w	-1
YesNoButtons:	dc.w	60,0,90,16,1,KEY_Y,0
	dc.l	TxtYes
	dc.w	170,0,90,16,0,KEY_N,0
	dc.l	TxtNo
	dc.w	-1
BuyTexts:	dc.l	TxtBuy1,TxtBuy10,TxtBuyMax
HelpPages:	dc.l	TxtHelp1,TxtHelp2,TxtHelp3
BtnImgs:	dc.l	0
VoiceTable:	dc.l	smp_null
	dc.w	2,500

;---------------------------------------------------------------------
; texts (8 x 8 font, 39 letters a line)
;---------------------------------------------------------------------
TxtUGate:	dc.b	'GATE SPEED',0
TxtUTicket:	dc.b	'TICKET SPEED',0
TxtUSpawn:	dc.b	'SPAWN RATE',0
TxtUSeating:	dc.b	'FAST SEATING',0
TxtUSeats:	dc.b	'SEAT COUNT',0
TxtURevenue:	dc.b	'SEAT REVENUE',0
TxtUCoffee:	dc.b	'COFFEE BAR',0
TxtUDesks:	dc.b	'TICKET DESKS',0
TxtParis:	dc.b	'PARIS',0
TxtLondon:	dc.b	'LONDON',0
TxtBerlin:	dc.b	'BERLIN',0
TxtRome:	dc.b	'ROME',0
TxtTokyo:	dc.b	'TOKYO',0
TxtTickets:	dc.b	'TICKETS',0
TxtPlat1:	dc.b	'1',0
TxtPlat2:	dc.b	'2',0
TxtPerMin:	dc.b	'/MIN',0
TxtDev:		dc.b	'DEV',0
TxtSaved:	dc.b	'SAVED',0
TxtX2:		dc.b	'2X ',0
TxtSpeed:	dc.b	'SPEED 2X',0
TxtSpeedFree:	dc.b	'2X FREE',0
TxtIncome:	dc.b	'INCOME 2X',0
TxtTasks:	dc.b	'TASKS',0
TxtSet:		dc.b	'SET',0
TxtTabS:	dc.b	'STATION',0
TxtTabT:	dc.b	'TRAIN',0
TxtTabR:	dc.b	'ROOMS',0
TxtBuy1:	dc.b	'BUY X1',0
TxtBuy10:	dc.b	'BUY X10',0
TxtBuyMax:	dc.b	'BUY MAX',0
TxtShop:	dc.b	'SHOP',0
TxtRoutes:	dc.b	'ROUTES',0
TxtHome:	dc.b	'HOME',0
TxtUpgrade:	dc.b	'UPGRADE',0
TxtCrew:	dc.b	'CREW',0
TxtBack:	dc.b	'BACK',0
TxtOk:		dc.b	'OK',0
TxtYes:		dc.b	'YES',0
TxtNo:		dc.b	'NO',0
TxtNext:	dc.b	'NEXT',0
TxtLv:		dc.b	'LEVEL ',0
TxtMaxed:	dc.b	' (MAX)',0
TxtMax:		dc.b	'MAX',0
TxtNextCity:	dc.b	'NEXT CITY',0
TxtEarned:	dc.b	' EARNED',0
TxtAllOpen:	dc.b	'ALL OPEN!',0
TxtFullOnly:	dc.b	'FULL GAME ONLY',0
TxtCoinsC:	dc.b	'COINS ',0
TxtGo:		dc.b	'GO THERE',0
TxtHere:	dc.b	'YOU ARE HERE',0
TxtLocked:	dc.b	'LOCKED',0
TxtOpensAt:	dc.b	'OPENS AT ',0
TxtHired:	dc.b	'HIRED',0
TxtOwned:	dc.b	'OWNED',0
TxtClaim:	dc.b	'CLAIM',0
TxtNotYet:	dc.b	'NOT YET',0
TxtTaskGems1:	dc.b	'   +',0
TxtTaskGems2:	dc.b	' GEMS',0
TxtAllTasks:	dc.b	'ALL TASKS DONE - WELL DONE!',0
TxtFree:	dc.b	'FREE',0
TxtG5:		dc.b	'5 GEMS',0
TxtG8:		dc.b	'8 GEMS',0
TxtG10:		dc.b	'10 GEMS',0
TxtG50:		dc.b	'50 GEMS',0
TxtShopT:	dc.b	'SHOP - SPEND YOUR GEMS',0
TxtRoutesT:	dc.b	'ROUTES - YOUR CITIES',0
TxtCrewT:	dc.b	'CREW - HIRE FOR THIS CITY',0
TxtTasksT:	dc.b	'TASKS - EARN GEMS',0
TxtSetT:	dc.b	'SETTINGS',0
TxtUpgT:	dc.b	'ALL UPGRADES',0
TxtSh0:		dc.b	'SPEED 2X - 30 SECONDS',0
TxtSh0d:	dc.b	'FREE EVERY 5 MINUTES',0
TxtSh1:		dc.b	'SPEED 2X - 5 MINUTES',0
TxtSh1d:	dc.b	'TWICE AS FAST',0
TxtSh2:		dc.b	'INCOME 2X - 10 MINUTES',0
TxtSh2d:	dc.b	'EVERY COIN COUNTS TWICE',0
TxtSh3:		dc.b	'COIN PACK',0
TxtSh3d:	dc.b	'30 MIN OF INCOME AT ONCE',0
TxtSh4:		dc.b	'GOLDEN TICKET',0
TxtSh4d:	dc.b	'COINS X2 HERE FOREVER',0
TxtCr1:		dc.b	'PORTER PIERRE',0
TxtCr1d:	dc.b	'PICKS UP THE COIN BAGS',0
TxtCr2:		dc.b	'CLERK CLARA',0
TxtCr2d:	dc.b	'TICKETS 25% FASTER',0
TxtCr3:		dc.b	'CONDUCTOR KEES',0
TxtCr3d:	dc.b	'SEATING 25% FASTER',0
TxtCr4:		dc.b	'STATION MASTER STRONKIE',0
TxtCr4d:	dc.b	'ALL COINS +50%',0
TxtMusic:	dc.b	'MUSIC',0
TxtSound:	dc.b	'SOUND',0
TxtAutoS:	dc.b	'AUTOSAVE',0
TxtSaveGame:	dc.b	'SAVE THE GAME',0
TxtHowTo:	dc.b	'HOW TO PLAY',0
TxtQuitT:	dc.b	'QUIT TO TITLE',0
TxtChange:	dc.b	'CHANGE',0
TxtSave:	dc.b	'SAVE',0
TxtHelpB:	dc.b	'HELP',0
TxtQuit:	dc.b	'QUIT',0
TxtOn:		dc.b	'ON',0
TxtOff:		dc.b	'OFF',0
TxtA10:		dc.b	'10 SEC',0
TxtA60:		dc.b	'1 MIN',0
TxtA300:	dc.b	'5 MIN',0
TxtAOff:	dc.b	'OFF',0
TxtContinue:	dc.b	'CONTINUE',0
TxtNewGame:	dc.b	'NEW GAME',0
TxtHowToB:	dc.b	'HOW TO PLAY',0
TxtCreditsB:	dc.b	'CREDITS',0
TxtQuitB:	dc.b	'QUIT',0
TxtNewT:	dc.b	'NEW GAME',0
TxtNewQ:	dc.b	'START AGAIN IN PARIS?',10
		dc.b	'YOUR SAVED STATION WILL BE LOST.',0
TxtNewCityT:	dc.b	'A NEW CITY!',0
TxtCityOpen:	dc.b	' IS OPEN NOW!',10,10
		dc.b	'GO TO ROUTES TO TRAVEL THERE.',10
		dc.b	'A NEW STATION - BIGGER COINS!',0
TxtWelcomeT:	dc.b	'WELCOME BACK!',0
TxtAway1:	dc.b	'YOU WERE AWAY ',0
TxtAway2:	dc.b	' (H:MM).',10,10
		dc.b	'YOUR STATION EARNED ',0
TxtAway3:	dc.b	10,'COINS (50% OF YOUR INCOME,',10
		dc.b	'AT MOST 2 HOURS).',0
TxtCredit:	dc.b	'CREATED BY MARK STRONKS, STRONKIE SOFT',0
TxtCopyright:	dc.b	'(C) 2026 STRONKIE SOFT',0
TxtFreeDemo:	dc.b	'FREE DEMO',0
	ifne	DEMO
TxtVersion:	dc.b	'DEMO V0.1',0
	else
TxtVersion:	dc.b	'V0.1',0
	endc
TxtCredits:	dc.b	1,C_DBLUE,'STRONKIE STATION TYCOON',10,10
		dc.b	1,C_NAVY,'CREATED BY MARK STRONKS,',10
		dc.b	'STRONKIE SOFT',10,10
		dc.b	'IDEA AND GAME DESIGN: MARK STRONKS',10,10
		dc.b	'CODE, GRAPHICS AND MUSIC WRITTEN',10
		dc.b	'WITH CLAUDE (ANTHROPIC)',10,10
		dc.b	'BOOT INTRO MUSIC "INTRO NUMMA"',10
		dc.b	'BY ANIMAL / SUPERIOR ART CREATIONS',10,10
		dc.b	'THANKS TO EVERYBODY WHO TESTS AND',10
		dc.b	'SENDS FEEDBACK ON ITCH AND DISCORD!',0
TxtDemoEndT:	dc.b	'THE END OF THE DEMO',0
TxtDemoEnd:	dc.b	'10M COINS - YOU RUN A GREAT STATION!',10,10
		dc.b	'THE FULL GAME HAS:',10
		dc.b	'- 5 CITIES: PARIS, LONDON, BERLIN,',10
		dc.b	'  ROME AND TOKYO',10
		dc.b	'- ALL UPGRADES UP TO LEVEL 300',10
		dc.b	'- SAVING + COINS WHILE YOU ARE AWAY',10,10
		dc.b	'YOU CAN PLAY ON IN THE DEMO.',0
TxtHelp1:	dc.b	1,C_DBLUE,'HOW TO PLAY  (1/3)',10,10,1,C_NAVY
		dc.b	'YOU RUN A TRAIN STATION. PASSENGERS',10
		dc.b	'(THE DOTS) WALK IN, BUY A TICKET AT A',10
		dc.b	'DESK, GO THROUGH THE GATES, OVER THE',10
		dc.b	'BRIDGE TO THE PLATFORM AND GET ON',10
		dc.b	'THE TRAIN. EVERY SEAT THAT IS TAKEN',10
		dc.b	'PAYS COINS. TRAINS COME EVERY 30',10
		dc.b	'SECONDS AND LEAVE WHEN THEY ARE FULL.',10,10
		dc.b	'SPEND THE COINS ON UPGRADES TO MAKE',10
		dc.b	'IT ALL FASTER AND WORTH MORE. FIND',10
		dc.b	'THE SLOWEST PART OF YOUR STATION:',10
		dc.b	'A LONG QUEUE AT THE DESKS? HALF EMPTY',10
		dc.b	'TRAINS? THAT IS WHAT TO UPGRADE NEXT.',10,10
		dc.b	'EARN 500M COINS TO OPEN LONDON!',0
TxtHelp2:	dc.b	1,C_DBLUE,'THE UPGRADES  (2/3)',10,10,1,C_NAVY
		dc.b	'STATION: GATE SPEED (FASTER GATES AND',10
		dc.b	'  WALKING), TICKET SPEED, SPAWN RATE',10
		dc.b	'  (MORE PASSENGERS COME IN)',10
		dc.b	'TRAIN: FAST SEATING, SEAT COUNT (MORE',10
		dc.b	'  SEATS ON THE NEXT TRAINS), SEAT',10
		dc.b	'  REVENUE (COINS A PASSENGER, X2',10
		dc.b	'  EVERY 10 LEVELS)',10
		dc.b	'ROOMS: COFFEE BAR (COINS EVERY',10
		dc.b	'  SECOND), TICKET DESKS (UP TO 4)',10,10
		dc.b	'BUY X1 / X10 / MAX: HOW MANY LEVELS',10
		dc.b	'A CLICK BUYS. PRICES GO UP 15% A',10
		dc.b	'LEVEL. CREW: HIRE HELPERS FOR GOOD.',10
		dc.b	'COIN BAGS ON THE FLOOR: CLICK THEM!',0
TxtHelp3:	dc.b	1,C_DBLUE,'KEYS AND GEMS  (3/3)',10,10,1,C_NAVY
		dc.b	'MOUSE: CLICK THE BUTTONS AND BAGS',10
		dc.b	'1 2 3   STATION / TRAIN / ROOMS',10
		dc.b	'Q W E   BUY ON CARD 1 / 2 / 3',10
		dc.b	'B       BUY X1 / X10 / MAX',10
		dc.b	'SPACE   SPEED 2X FOR 30 SECONDS',10
		dc.b	'I       INCOME 2X (3 GEMS)',10
		dc.b	'T       TASKS     ESC  SETTINGS',10
		dc.b	'F1-F5   SHOP ROUTES HOME UPGRADE CREW',10
		dc.b	'M MUSIC  S SAVE  HELP THIS HELP',10,10
		dc.b	'GEMS: FROM TASKS. SPEED 2X IS FREE',10
		dc.b	'EVERY 5 MINUTES, ELSE 1 GEM. THE GAME',10
		dc.b	'SAVES BY ITSELF; WHILE YOU ARE AWAY',10
		dc.b	'YOUR STATION EARNS 50% (MAX 2 HOURS).',0
TxtT1:		dc.b	'SEAT 10 PASSENGERS',0
TxtT2:		dc.b	'GATE SPEED TO LEVEL 5',0
TxtT3:		dc.b	'EARN 10K COINS',0
TxtT4:		dc.b	'SEAT COUNT TO LEVEL 2',0
TxtT5:		dc.b	'SEAT 250 PASSENGERS',0
TxtT6:		dc.b	'SEAT REVENUE TO LEVEL 10',0
TxtT7:		dc.b	'OPEN A SECOND TICKET DESK',0
TxtT8:		dc.b	'EARN 1M COINS',0
TxtT9:		dc.b	'HIRE YOUR FIRST CREW',0
TxtT10:		dc.b	'COFFEE BAR TO LEVEL 5',0
TxtT11:		dc.b	'SEAT 2,500 PASSENGERS',0
TxtT12:		dc.b	'SPAWN RATE TO LEVEL 25',0
TxtT13:		dc.b	'EARN 100M COINS',0
TxtT14:		dc.b	'FAST SEATING TO LEVEL 25',0
TxtT15:		dc.b	'HIRE 4 CREW',0
TxtT16:		dc.b	'OPEN LONDON',0
TxtT17:		dc.b	'SEAT 25,000 PASSENGERS',0
TxtT18:		dc.b	'SEAT REVENUE TO LEVEL 50',0
TxtT19:		dc.b	'EARN 10B COINS',0
TxtT20:		dc.b	'GATE SPEED TO LEVEL 50',0
TxtT21:		dc.b	'OPEN BERLIN',0
TxtT22:		dc.b	'SEAT 100,000 PASSENGERS',0
TxtT23:		dc.b	'EARN 1T COINS',0
TxtT24:		dc.b	'HIRE 12 CREW',0
TxtT25:		dc.b	'OPEN ROME',0
TxtT26:		dc.b	'SEAT REVENUE TO LEVEL 100',0
TxtT27:		dc.b	'EARN 1QA COINS',0
TxtT28:		dc.b	'OPEN TOKYO',0
TxtT29:		dc.b	'SEAT 1,000,000 PASSENGERS',0
TxtT30:		dc.b	'HIRE ALL 20 CREW',0
SaveName:	dc.b	'Station.sav',0
	even
	section	code,code
