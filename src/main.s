;=====================================================================
;
;   S T R O N K I E   S T A T I O N   T Y C O O N
;
;   An idle train station tycoon: passengers walk in, buy a ticket,
;   go through the gates and fill the trains - every seat pays coins.
;   Upgrade the station, the trains and the rooms, open new cities.
;   Created By Mark Stronks, Stronkie Soft  -  Programming AI : Claude
;
;   Target: Amiga 500, 68000, Kickstart / Workbench 3.1, 1 MB chip
;   (8372A Agnus).  68000 assembler, vasm Motorola syntax:
;     vasmm68k_mot -m68000 -Fhunkexe -kick1hunks -nosym -o Station.game main.s
;
;=====================================================================
	include	"equates.s"

	section	code,code
Start:
	movem.l	d1-d7/a0-a6,-(sp)
	clr.w	LoaderMode
	clr.w	WHDMode
	cmp.l	#4,d0				; started by the loader / the slave?
	blt.s	.nl
	move.l	a0,d1
	btst	#0,d1
	bne.s	.nl
	cmp.l	#'SSTW',(a0)			; the WHDLoad slave
	bne.s	.nw
	move.w	#1,WHDMode
	move.l	4(a0),WHDQuit
	move.w	#1,LoaderMode
	bra.s	.nl
.nw:	cmp.l	#'SSTL',(a0)			; the loader
	bne.s	.nl
	move.w	#1,LoaderMode
.nl:
	move.w	#C_PANEL,PopBody		; V0.4b
	bsr	SysInit
	tst.l	d0
	bne.s	.fail
	lea	CUSTOM,a5
	bsr	InitAll
	bsr	LoadSave
	jsr	TitleScreen
	bsr	SysExit
.fail:	movem.l	(sp)+,d1-d7/a0-a6
	moveq	#0,d0
	rts

InitAll:
	jsr	InitVoice
	move.b	#$ff,LastKey
	move.w	#1,MusicOn
	move.w	#1,SfxOn
	move.w	#1,AutoMode
	move.w	#160,MouseX
	move.w	#128,MouseY
	move.l	#Screen,DrawTarget
	move.l	#$2f6e2b1d,d0
	move.w	VHPOSR(a5),d1
	swap	d1
	move.w	VHPOSR(a5),d1
	eor.l	d1,d0
	bne.s	.s
	moveq	#1,d0
.s:	move.l	d0,RandSeed
	bsr	ClearScreen
	rts

	include	"system.s"
	include	"gfx.s"
	include	"ui.s"
	include	"math.s"
	include	"big.s"
	include	"game.s"
	include	"draw.s"
	include	"screens.s"
	include	"title.s"
	include	"save.s"
	include	"data.s"
	include	"font.s"
	include	"gen.s"
	include	"events.s"
	include	"travel_gen.s"
	include	"travel.s"
	include	"sprites.s"
	section	code,code
	include	"player.s"
	include	"music.s"

;=====================================================================
; variables
;=====================================================================
	section	vars,bss
ExecBase:	ds.l	1
GfxBase:	ds.l	1
DosBase:	ds.l	1
WBMsg:		ds.l	1
OurProc:	ds.l	1
OldWinPtr:	ds.l	1
OldView:	ds.l	1
OldLOF:		ds.l	1
OldSHF:		ds.l	1
FrameCount:	ds.l	1
VblCount:	ds.l	1
LastVbl:	ds.l	1
MapShown:	ds.l	1
MapFront:	ds.l	1
MapBack:	ds.l	1
MapNext:	ds.l	1
PressBtn:	ds.l	1
WarnText:	ds.l	1
WarnMsg:	ds.l	1
ToastShown:	ds.l	2
ToastText:	ds.l	1
TopStatOld:	ds.l	1
LastTopKey:	ds.l	1
RandSeed:	ds.l	1
LastButton:	ds.l	1
PalPtr:		ds.l	1
CurCols:	ds.l	1
WHDQuit:	ds.l	1
DrawTarget:	ds.l	1
VbrBase:	ds.l	1
OldVbl:		ds.l	1
FocusTab:	ds.l	1
FocusBtn:	ds.l	1
SetMusicP:	ds.l	1
SetSfxP:	ds.l	1
SetAutoP:	ds.l	1
DateNow:	ds.l	3
WhdQuitReq:	ds.w	1
OldDma:		ds.w	1
OldInt:		ds.w	1
OldAdk:		ds.w	1
TDOpen:		ds.w	1
FadeLevel:	ds.w	1
MouseX:		ds.w	1
MouseY:		ds.w	1
OldJoy0:	ds.w	1
MouseLock:	ds.w	1
JoyAcc:		ds.w	1
Buttons:	ds.w	1
Clicks:		ds.w	1
Busy:		ds.w	1
Click:		ds.w	1
Key:		ds.w	1
NoColCodes:	ds.w	1
LoaderMode:	ds.w	1
WHDMode:	ds.w	1
VblOn:		ds.w	1
SndLock:	ds.w	1
SfxStereo:	ds.w	1
SfxPan:		ds.w	1
SfxVol:		ds.w	1
SfxPanNext:	ds.w	1
InGame:		ds.w	1
HaveSave:	ds.w	1
ShowMap:	ds.w	1
ShowPending:	ds.w	1
BackIdx:	ds.w	1
PressTimer:	ds.w	1
PressGen:	ds.w	1
ScreenGen:	ds.w	1
HaveArt:	ds.w	1
ArtCity:	ds.w	1
PopTitle:	ds.w	1			; V0.4b menus
PopBody:	ds.w	1
StageNow:	ds.w	1			; V0.4b the station grows
StagePending:	ds.w	1
EvKind:		ds.w	1			; V0.4b events
EvTimer:	ds.w	1
EvNext:		ds.w	1
EvGate:		ds.w	1
EvX:		ds.w	1
EvY:		ds.w	1
EvVal:		ds.l	2
AmbQ:		ds.w	2			; V0.4 the station sounds
AmbQN:		ds.w	1
AmbPA:		ds.w	1
TrvDest:	ds.w	1			; V0.4 the journey
TrvT:		ds.w	1
TrvOut:		ds.w	1
TrvFade:	ds.w	1
TrvFinal:	ds.w	1
TrvClack:	ds.w	1
TrvGravel:	ds.w	1
TrvX:		ds.w	8
TrvLook:	ds.l	1
TrvBack:	ds.l	1
WmHover:	ds.w	1			; V0.4 the world map
WmBlink:	ds.w	1
WmOldY:		ds.w	1
WarnOn:		ds.w	1
StronkieOn:	ds.w	1
BagKind:	ds.w	1
BagDX:		ds.w	1
CoinCool:	ds.w	1
AvailMask:	ds.w	1
AvailTick:	ds.w	1
PopCool:	ds.w	1
ToastOn:	ds.w	1
WarnX:		ds.w	1
WarnY:		ds.w	1
WarnW:		ds.w	1
ToastTimer:	ds.w	1
TopDirty:	ds.w	1
TopBtnDirty:	ds.w	1
PanelDirty:	ds.w	1
StationDirty:	ds.w	1
DevMode:	ds.w	1
Tab:		ds.w	1
BuyMode:	ds.w	1
SpeedTimer:	ds.w	1
IncTimer:	ds.w	1
FreeCool:	ds.w	1
SavedTimer:	ds.w	1
AutoTimer:	ds.w	1
SecTick:	ds.w	1
ShopTick:	ds.w	1
TasksReady:	ds.w	1
NewCity:	ds.w	1
DemoShown:	ds.w	1
WelcomeBack:	ds.w	1
AwayMins:	ds.w	1
; the station now
NPass:		ds.w	1
NWait:		ds.w	1
OrderNow:	ds.w	1
SpawnTimer:	ds.w	1
CoffeeTick:	ds.w	1
BIdx:		ds.w	1
BTimer:		ds.w	1
BagOn:		ds.w	1
BagTimer:	ds.w	1
BagX:		ds.w	1
BagY:		ds.w	1
BagOX:		ds.w	4			; x,y as drawn in map buffer 0 / 1
WarnOX:		ds.w	5			; x,y buffer 0, x,y buffer 1, width
SteamOX:	ds.w	5
GateT:		ds.w	1
TicketT:	ds.w	1
SpawnT:		ds.w	1
SeatT:		ds.w	1
WalkSpd:	ds.w	1
Seats:		ds.w	1
NDesks:		ds.w	1
TaskRow:	ds.w	8
LastKey:	ds.b	1
IcrLost:	ds.b	1
OldFilter:	ds.b	1
		even
CurPal:		ds.w	32
KeyMap:		ds.b	128
TDPort:		ds.b	34
TDReq:		ds.b	48
PathBuf:	ds.b	80
NumTmp:		ds.b	16
MileBuf:	ds.b	128
GoalBuf:	ds.b	48
CardLast:	ds.w	3
CardTickN:	ds.w	1
GoalTick:	ds.w	1
StrBuf:		ds.b	200
CharRows:	ds.b	32
MenuBtns:	ds.b	BT_SIZE*14+2
SpeedTxt:	ds.b	16
IncTxt:		ds.b	16
CostTxt:	ds.b	16*3+16*NUPGX
CrewTxt:	ds.b	16*4
ShopFreeTxt:	ds.b	16
DotRows:	ds.w	5
TopCoinStr:	ds.b	24
TopCoinOld:	ds.b	24
TopGemStr:	ds.b	16
TopGemOld:	ds.b	16
TopIncStr:	ds.b	32
TopIncOld:	ds.b	32
		cnop	0,4
; 64 bit numbers
BTmp1:		ds.l	2
RavenTmp:	ds.l	2
KioskTmp:	ds.l	2
BTmp2:		ds.l	2
PassValue:	ds.l	2
CoffeeVal:	ds.l	2
CostCache:	ds.l	2*NUPGX
BuySum:		ds.l	2
BuyTmp:		ds.l	2
CoinsTmp:	ds.l	2
StatTmp:	ds.l	2
BagVal:		ds.l	2
BagTmp:		ds.l	2
DevTmp:		ds.l	2
TaskCur:	ds.l	2
CrewCost:	ds.l	2
AwayEarn:	ds.l	2
Buckets:	ds.l	2*12
IncomeMinRun:	ds.l	2
; the station's things
Pass:		ds.b	P_SIZE*MAXP
Servers:	ds.b	SV_SIZE*NSRV
Trains:		ds.b	TR_SIZE*2
Pops:		ds.b	PO_SIZE*NPOP
PlatSpot:	ds.w	NSPOT
PRedraw:	ds.b	MAXP
	even
StandList:	ds.l	MAXP+1
DummyPass:	ds.b	P_SIZE
	even
; sound player
ChState:	ds.b	CHSIZE*4
SongStart:	ds.l	1
SongPos:	ds.l	1
PatPtr:		ds.l	1
VoiceSrc:	ds.l	1
VoiceDst:	ds.l	1
VoiceTab:	ds.l	1
Row:		ds.w	1
Tick:		ds.w	1
SongActive:	ds.w	1
SongSpeed:	ds.w	1
SongSwing:	ds.w	1
SfxTicks:	ds.w	1
SfxNull:	ds.w	1
SfxCur:		ds.w	1
VoiceTicks:	ds.w	1
VoiceNull:	ds.w	1
VoiceLeft:	ds.w	1
VoiceVal:	ds.b	2
FibTabs:	ds.b	512*4

;---------------------------------------------------------------------
; The game: everything here is saved to disk as one block
;---------------------------------------------------------------------
		cnop	0,4
GameState:
Magic:		ds.l	1
Coins:		ds.l	2*NCITY			; 64 bit, a balance per city
Lifetime:	ds.l	2			; all coins ever earned
IncomeMin:	ds.l	2			; coins a minute (for the time away)
Gems:		ds.l	1
TotalPass:	ds.l	1
TasksDone:	ds.l	1
SaveDays:	ds.l	1
SaveMins:	ds.l	1
City:		ds.w	1
CitiesOpen:	ds.w	1
Levels:		ds.w	NCITY*NUPG
Crew:		ds.w	NCITY			; a bit per crew member
Golden:		ds.w	NCITY
MusicOn:	ds.w	1
SfxOn:		ds.w	1
AutoMode:	ds.w	1
Raven:		ds.w	1			; Ravenmoor tickets (+10 % income each)
RavenRuns:	ds.w	1			; times the Ravenmoor line was opened
DailyDay:	ds.l	1			; the day of the daily goal
DailyStart:	ds.l	1			; passengers when it started
DailyDone:	ds.w	1
StronkieRides:	ds.w	1
		ds.w	7			; (room for later)
GameStateV1End:					; (V0.1-V0.3 saves end here)
StateVer:	ds.w	1			; 0: an old save (V0.4 makes it 1)
ExtLevels:	ds.w	NCITY*4			; per city: line 2, kiosk, decor, signs
		ds.w	16			; (room for later)
GameStateEnd:
LoadBuf:	ds.b	GameStateEnd-GameState+16
SheetBuf:	ds.b	PLANESIZE*NPLANES	; (CPU copies only: any memory)

	section	chipbss,bss_c
Screen:		ds.b	PLANESIZE*NPLANES
BgBuf:		ds.b	PLANESIZE*NPLANES
MapBg:		ds.b	PLANESIZE*NPLANES
StationBg:	ds.b	PLANESIZE*NPLANES
SfxBuf:		ds.b	SFXBUFSIZE
VoiceBuf:	ds.b	16

	section	chipbss2,bss_c
MapA:		ds.b	PLANESIZE*NPLANES
MapB:		ds.b	PLANESIZE*NPLANES
