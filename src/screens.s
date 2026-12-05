;=====================================================================
; screens.s : the main loop of the station, the input, and the menus
; (shop, routes, crew, tasks, settings, the upgrade list).  The station
; keeps running while a menu is open.
;=====================================================================

;---------------------------------------------------------------------
; PlayGame: the station of the current city until the player quits
;---------------------------------------------------------------------
PlayGame:
	move.w	#1,InGame
	move.l	VblCount,LastVbl
	bsr	DailyCheck
	clr.w	FadeLevel
	bsr	WritePalette
	bsr	SetupCity
	bsr	FullRedraw
	bsr	FadeIn
	bsr	CityMusic
	tst.w	WelcomeBack
	beq.s	.loop
	clr.w	WelcomeBack
	bsr	WelcomeMsg
.loop:	bsr	Frame
	bsr	PollInput
	bsr	UiTick
	bsr	RunFrames			; the game time since the last frame
	tst.w	ShowMap
	beq.s	.nm
	tst.w	StationDirty
	beq.s	.ns
	cmp.w	#2,StationDirty
	beq.s	.full
	bsr	RedrawDesks
	bra.s	.ns
.full:	bsr	DrawStation
.ns:	bsr	RenderMap
	bsr	FlipMap
	tst.w	StagePending			; V0.4b: the station has grown
	beq.s	.nm
	bsr	StageUp
.nm:	tst.w	TopDirty
	beq.s	.nt
	move.l	FrameCount,d0
	and.w	#3,d0
	bne.s	.nt
	bsr	DrawTop
.nt:	tst.w	TopBtnDirty
	beq.s	.nb
	bsr	TopButtons
.nb:	bsr	CardTick			; one card a frame: can it be bought?
	bsr	AmbTick				; V0.4: the sounds of the station
	addq.w	#1,AvailTick
	cmp.w	#10,AvailTick
	blo.s	.na
	clr.w	AvailTick
	bsr	CheckAvail			; purple tabs / UPGRADE button
.na:
	tst.w	PanelDirty
	beq.s	.nq
	bsr	DrawCards
.nq:	tst.w	NewCity
	beq.s	.nc
	clr.w	NewCity
	bsr	NewCityMsg
.nc:
	ifne	DEMO
	tst.w	DemoShown
	bne.s	.nd
	lea	Lifetime,a0
	lea	DemoGoal,a1
	bsr	B_Cmp
	blt.s	.nd
	move.w	#1,DemoShown
	bsr	DemoEndScreen
	bsr	FullRedraw
.nd:
	endc
	bsr	HandleInput
	tst.w	d0
	bne.s	.quit
	bsr	AutoSave
	bra	.loop
.quit:	bsr	SaveGame
	clr.w	InGame
	bsr	StopMusic
	bsr	FadeOut
	rts

; RunFrames: one simulation step (RunSim) for every frame since the last
; time (at most 4, so a slow moment doesn't make the station jump)
RunFrames:
	movem.l	d0-d1,-(sp)
	move.l	VblCount,d0
	move.l	d0,d1
	sub.l	LastVbl,d0
	move.l	d1,LastVbl
	tst.l	d0
	bgt.s	.p
	moveq	#1,d0
.p:	cmp.l	#4,d0
	bls.s	.l
	moveq	#4,d0
.l:	subq.w	#1,d0
.r:	bsr	RunSim
	bsr	AnimPops
	tst.w	ToastTimer
	beq.s	.t
	subq.w	#1,ToastTimer
.t:	dbf	d0,.r
	movem.l	(sp)+,d0-d1
	rts

; FullRedraw: the station, the top bar and the panel again
FullRedraw:
	bsr	DrawStation
	bsr	DrawTop
	bsr	TopButtons
	bsr	DrawCards
	rts

; CityMusic: the music of the current city (when the music is on)
CityMusic:
	movem.l	d0/a0,-(sp)
	bsr	StopMusic
	tst.w	MusicOn
	beq.s	.x
	moveq	#0,d0
	move.w	City,d0
	divu	#NWORKSONGS,d0
	swap	d0
	lsl.w	#2,d0
	lea	WorkSongs,a0
	move.l	(a0,d0.w),a0
	bsr	PlaySong
.x:	movem.l	(sp)+,d0/a0
	rts

;---------------------------------------------------------------------
; RunSim: the simulation steps of this frame and the timers
;---------------------------------------------------------------------
RunSim:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	SimStep
	tst.w	SpeedTimer
	beq.s	.n2
	bsr	SimStep
.n2:	; timers in real time
	tst.w	SpeedTimer
	beq.s	.t1
	subq.w	#1,SpeedTimer
.t1:	tst.w	IncTimer
	beq.s	.t2
	subq.w	#1,IncTimer
	bne.s	.t2
	bsr	RecalcStats			; the income boost has ended
	move.w	#1,PanelDirty
.t2:	tst.w	FreeCool
	beq.s	.t3
	subq.w	#1,FreeCool
	bne.s	.t3
	move.w	#1,TopBtnDirty
.t3:	tst.w	SavedTimer
	beq.s	.t4
	subq.w	#1,SavedTimer
	bne.s	.t4
	move.w	#1,TopDirty
.t4:	; once a second
	addq.w	#1,SecTick
	cmp.w	#FPS,SecTick
	blo.s	.x
	clr.w	SecTick
	move.w	SpeedTimer,d0
	or.w	IncTimer,d0
	beq.s	.nt
	move.w	#1,TopBtnDirty
.nt:	bsr	CheckTasks
	bsr	CheckCities
	bsr	CheckStage			; V0.4b: has the station grown?
	bsr	FindBottleneck
	move.w	#1,TopDirty
	bsr	GoalTicker
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; GoalTicker: (once a second) every 40 s the next goal on the news line
GoalTicker:
	movem.l	d0-d2/a0-a2,-(sp)
	addq.w	#1,GoalTick
	cmp.w	#40,GoalTick
	blo.s	.x
	clr.w	GoalTick
	tst.w	ToastTimer
	bne.s	.x
	lea	TaskTab,a2
	moveq	#0,d2
.l:	move.l	TasksDone,d0
	btst	d2,d0
	beq.s	.got
	lea	TK_SIZE(a2),a2
	addq.w	#1,d2
	cmp.w	#NTASK,d2
	bne.s	.l
	bra.s	.x
.got:	lea	GoalBuf,a1
	lea	TxtGoal,a0
.c1:	move.b	(a0)+,(a1)+
	bne.s	.c1
	subq.l	#1,a1
	move.l	TK_TEXT(a2),a0
.c2:	move.b	(a0)+,(a1)+
	bne.s	.c2
	lea	GoalBuf,a0
	bsr	ShowToast
.x:	movem.l	(sp)+,d0-d2/a0-a2
	rts

; AutoSave: every 10 s / 1 min / 5 min (Settings), not while 0 = off
AutoSave:
	ifeq	DEMO
	move.w	AutoMode,d0
	cmp.w	#3,d0
	beq.s	.x
	addq.w	#1,AutoTimer
	add.w	d0,d0
	lea	AutoFrames,a0
	move.w	(a0,d0.w),d0
	tst.w	WHDMode				; V0.3: under WHDLoad a save swaps to
	beq.s	.nw				; the OS (a black screen): every 5
	cmp.w	#FPS*300,d0			; minutes at most (and on quitting)
	bhs.s	.nw
	move.w	#FPS*300,d0
.nw:	cmp.w	AutoTimer,d0
	bhi.s	.x
	clr.w	AutoTimer
	bsr	SaveGame
	endc
.x:	rts

;---------------------------------------------------------------------
; HandleInput -> d0 = 1: back to the title
;---------------------------------------------------------------------
HandleInput:
	; developer mode: CTRL + left ALT + D
	lea	KeyMap,a0
	cmp.w	#KEY_D,Key
	bne.s	.nd
	tst.b	KEY_CTRL(a0)
	beq.s	.nd
	tst.b	KEY_LALT(a0)
	beq.s	.nd
	not.w	DevMode
	move.w	#1,TopDirty
	move.w	#-1,Key
	moveq	#SFX_PICKUP,d0
	bsr	PlaySfx
.nd:	tst.w	DevMode
	beq.s	.nk
	bsr	DevKeys
.nk:	; V0.4b: a broken gate / signal clicked
	cmp.w	#1,Click
	bne.s	.nev
	bsr	EvClick
	tst.w	d0
	beq.s	.nev
	clr.w	Click
.nev:	; the coin bag
	cmp.w	#1,Click
	bne.s	.nbag
	tst.w	BagOn
	beq.s	.nbag
	move.w	BagX,d0
	move.w	BagY,d1
	subq.w	#8,d0
	subq.w	#8,d1
	moveq	#17,d2
	moveq	#17,d3
	bsr	MouseIn
	beq.s	.nbag
	bsr	CollectBag
	clr.w	Click
.nbag:	; music on / off, save
	cmp.w	#KEY_M,Key
	bne.s	.nm
	bsr	ToggleMusic
.nm:	cmp.w	#KEY_S,Key
	bne.s	.ns
	bsr	SaveGame
.ns:	cmp.w	#KEY_HELP,Key
	bne.s	.nh
	tst.w	WHDMode				; (HELP quits WHDLoad)
	bne.s	.nh
	bsr	HelpScreen
	bsr	FullRedraw
.nh:	; the top buttons
	lea	TopBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.nt
	bne.s	.t1
	bsr	BuySpeed
	bra	.none
.t1:	cmp.w	#1,d0
	bne.s	.t2
	bsr	BuyIncome
	bra	.none
.t2:	cmp.w	#2,d0
	bne.s	.t3
	bsr	TasksMenu
	bra	.redraw
.t3:	bsr	SettingsMenu
	tst.w	d0
	bne	.quit
	bra	.redraw
.nt:	; the tabs and the buy mode
	lea	TabBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.ntb
	cmp.w	#4,d0
	beq.s	.bm
	move.w	d0,Tab
	move.w	#1,PanelDirty
	bra	.none
.bm:	addq.w	#1,BuyMode
	cmp.w	#3,BuyMode
	blo.s	.bm1
	clr.w	BuyMode
.bm1:	move.w	#1,PanelDirty
	bra	.none
.ntb:	; the price buttons of the cards
	lea	CardBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.nc
	move.w	d0,d7			; the card
	move.w	Tab,d1
	mulu	#3,d1
	add.w	d0,d1
	lea	TabUpg,a0
	move.b	(a0,d1.w),d0
	ext.w	d0
	bmi.s	.none
	move.w	d0,d6
	bsr	BuyUpgrade
	bsr	ToScreen
	move.w	d6,d0
	bsr	DrawCard			; only this card now (CardTick does
	bra.s	.none			; the others when the coins change)
.nc:	; the bottom bar
	lea	NavBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.none
	bne.s	.n1
	bsr	ShopMenu
	bra.s	.redraw
.n1:	cmp.w	#1,d0
	bne.s	.n2
	bsr	WorldMenu			; V0.4: the world map
	bra.s	.redraw
.n2:	cmp.w	#2,d0
	beq.s	.none				; HOME: we are here
	cmp.w	#3,d0
	bne.s	.n4
	bsr	UpgradeMenu
	bra.s	.redraw
.n4:	bsr	CrewMenu
.redraw:
	bsr	FullRedraw
.none:	moveq	#0,d0
	rts
.quit:	moveq	#1,d0
	rts

; ToggleMusic
ToggleMusic:
	not.w	MusicOn
	and.w	#1,MusicOn
	bra	CityMusic

;---------------------------------------------------------------------
; The boosts: 2x speed for 30 s (free every 5 minutes, else a gem),
; 2x income for 2 minutes (3 gems)
;---------------------------------------------------------------------
BuySpeed:
	tst.w	FreeCool
	beq.s	.free
	moveq	#1,d0
	bsr	PayGems
	beq.s	.x
	bra.s	.go
.free:	move.w	#FPS*300,FreeCool
.go:	move.w	#FPS*30,d0
	bsr	AddSpeed
.x:	rts

; AddSpeed: d0 frames more 2x speed (at most 30 minutes)
AddSpeed:
	add.w	SpeedTimer,d0
	bcs.s	.max
	cmp.w	#FPS*1260,d0			; (21 minutes: a word)
	bls.s	.ok
.max:	move.w	#FPS*1260,d0
.ok:	move.w	d0,SpeedTimer
	move.w	#1,TopBtnDirty
	move.w	#1,TopDirty
	moveq	#SFX_PICKUP,d0
	bra	PlaySfx

BuyIncome:
	moveq	#3,d0
	bsr	PayGems
	beq.s	.x
	move.w	#FPS*120,d0
	bsr	AddIncome
.x:	rts

; AddIncome: d0 frames more 2x income
AddIncome:
	add.w	IncTimer,d0
	bcs.s	.max
	cmp.w	#FPS*1260,d0
	bls.s	.ok
.max:	move.w	#FPS*1260,d0
.ok:	move.w	d0,IncTimer
	bsr	RecalcStats
	move.w	#1,TopBtnDirty
	move.w	#1,PanelDirty
	moveq	#SFX_PICKUP,d0
	bra	PlaySfx

; PayGems: d0 = gems -> ne when paid (else a buzz)
PayGems:
	ext.l	d0
	cmp.l	Gems,d0
	bhi.s	.no
	sub.l	d0,Gems
	move.w	#1,TopDirty
	moveq	#1,d0
	rts
.no:	moveq	#SFX_BUZZ,d0
	bsr	PlaySfx
	moveq	#0,d0
	rts

;---------------------------------------------------------------------
; Developer mode keys (DEV on the top bar): F6 coins, F7 gems,
; F8 open all cities, F9 one hour later.  No F10 (it quits WHDLoad).
;---------------------------------------------------------------------
DevKeys:
	move.w	Key,d0
	cmp.w	#$55,d0				; F6: coins x10 + 1M
	bne.s	.n1
	bsr	CoinsPtr
	moveq	#10,d0
	bsr	B_MulW
	move.l	#1000000,d0
	bsr	B_AddL
	bra.s	.done
.n1:	cmp.w	#$56,d0				; F7: +100 gems
	bne.s	.n2
	add.l	#100,Gems
	bra.s	.done
.n2:	cmp.w	#$57,d0				; F8: all cities open
	bne.s	.n3
	ifeq	DEMO
	move.w	#NCITY,CitiesOpen
	endc
	bra.s	.done
.n3:	cmp.w	#$58,d0				; F9: an hour of income
	bne.s	.x
	lea	DevTmp,a0
	lea	IncomeMin,a1
	bsr	B_Copy
	moveq	#60,d0
	bsr	B_MulW
	lea	DevTmp,a1
	bsr	Earn
.done:	move.w	#1,TopDirty
	move.w	#1,PanelDirty
	move.w	#-1,Key
	moveq	#SFX_BUY,d0
	bsr	PlaySfx
.x:	rts

;---------------------------------------------------------------------
; Menus
;---------------------------------------------------------------------
; MenuOpen: a0 = title - the station stops drawing, a panel over it
MenuOpen:
	movem.l	d0-d4/a0,-(sp)
	bsr	MapOff
	bsr	ToScreen
	moveq	#4,d0
	moveq	#26,d1
	move.w	#312,d2
	move.w	#210,d3
	move.w	#1,PopTitle			; V0.4b: a station sign
	move.w	#C_DBLUE,PopBody
	bsr	Popup
	move.w	#160,d0
	moveq	#31,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextCS
	bsr	FlushInput
	movem.l	(sp)+,d0-d4/a0
	rts

; MenuClear: the inside of the menu panel
MenuClear:
	; V0.4b: dark blue, with a little railway track along the bottom
	movem.l	d0-d4,-(sp)
	moveq	#7,d0
	moveq	#46,d1
	move.w	#306,d2
	move.w	#186,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	moveq	#8,d0				; sleepers
.sl:	move.w	#226,d1
	moveq	#3,d2
	moveq	#7,d3
	moveq	#C_BROWN,d4
	bsr	FillRect
	addq.w	#8,d0
	cmp.w	#308,d0
	blo.s	.sl
	moveq	#7,d0				; rails
	move.w	#227,d1
	move.w	#306,d2
	moveq	#1,d3
	moveq	#C_LGREY,d4
	bsr	FillRect
	addq.w	#4,d1
	bsr	FillRect
	movem.l	(sp)+,d0-d4
	rts

; MenuFrame: one frame while a menu is open (the station goes on)
MenuFrame:
	bsr	Frame
	bsr	PollInput
	bsr	UiTick
	bsr	RunFrames
	move.l	FrameCount,d0
	and.w	#7,d0
	bne.s	.x
	tst.w	TopDirty
	beq.s	.x
	bsr	DrawTop
.x:	cmp.w	#KEY_M,Key
	bne.s	.m
	bsr	ToggleMusic
.m:	rts

; Text helpers: a0 text, d0 x, d1 y
MText:	movem.l	d2,-(sp)
	moveq	#C_NAVY,d2
	bsr	DrawText
	movem.l	(sp)+,d2
	rts
MTextW:	movem.l	d2,-(sp)
	moveq	#C_WHITE,d2
	bsr	DrawTextS
	movem.l	(sp)+,d2
	rts

; RowButton: d0 = row, d1 = y, a1 = text, d2 = flags -> the button of a
; menu list (x 212, 96 wide) in MenuBtns, drawn
RowButton:
	movem.l	d0-d3/a0,-(sp)
	lea	MenuBtns,a0
	move.w	d0,d3
	mulu	#BT_SIZE,d3
	add.w	d3,a0
	move.w	#212,BT_X(a0)
	move.w	d1,BT_Y(a0)
	move.w	#96,BT_W(a0)
	move.w	#18,BT_H(a0)
	move.w	d0,BT_ID(a0)
	move.w	d0,d3
	add.w	#KEY_1,d3
	move.w	d3,BT_KEY(a0)
	move.w	d2,BT_FLAGS(a0)
	move.l	a1,BT_TEXT(a0)
	move.w	#-1,BT_SIZE(a0)
	bsr	DrawButton
	movem.l	(sp)+,d0-d3/a0
	rts

; MenuWait: the menu loop: d0 = id of the row button pressed, or -1 for
; BACK (ESC, right click)
MenuWait:
	lea	BackBtn,a0
	bsr	DrawButtons
.l:	bsr	MenuFrame
	lea	BackBtn,a0
	bsr	HitButtons
	tst.w	d0
	bpl.s	.back
	lea	MenuBtns,a0
	bsr	HitButtons
	tst.w	d0
	bpl.s	.x
	bra.s	.l
.back:	moveq	#-1,d0
.x:	rts

;---------------------------------------------------------------------
; SHOP: things for gems
;---------------------------------------------------------------------
ShopMenu:
	lea	TxtShopT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	moveq	#0,d7
.r:	move.w	d7,d1
	mulu	#33,d1
	add.w	#52,d1
	bsr	ShopTicket			; V0.4b: a railway ticket
	move.w	d7,d0
	lsl.w	#3,d0
	lea	ShopTab,a2
	add.w	d0,a2
	move.l	(a2)+,a0			; the name
	moveq	#44,d0
	moveq	#C_DBLUE,d2
	bsr	DrawText
	move.l	(a2)+,a0			; what it does
	add.w	#10,d1
	moveq	#44,d0
	bsr	MText
	sub.w	#10,d1
	; the button: the price
	lea	ShopPrice,a1
	move.w	d7,d0
	lsl.w	#2,d0
	move.l	(a1,d0.w),a1
	moveq	#2,d2
	tst.w	d7
	bne.s	.nf
	tst.w	FreeCool			; the free one: wait
	beq.s	.b
	lea	ShopFreeTxt,a1
	move.l	a1,-(sp)
	move.w	FreeCool,d0
	bsr	FmtTime
	move.l	(sp)+,a1
	moveq	#1,d2
	bra.s	.b
.nf:	cmp.w	#4,d7				; the golden ticket: once per city
	bne.s	.b
	move.w	City,d0
	add.w	d0,d0
	lea	Golden,a0
	tst.w	(a0,d0.w)
	beq.s	.b
	lea	TxtOwned,a1
	moveq	#1,d2
.b:	move.w	d7,d0
	subq.w	#1,d1
	bsr	RowButton
	addq.w	#1,d7
	cmp.w	#5,d7
	bne	.r
	move.w	#FPS,ShopTick
.w:	; wait (the free timer counts down on the button)
	lea	BackBtn,a0
	bsr	DrawButtons
.l:	bsr	MenuFrame
	subq.w	#1,ShopTick
	bne.s	.nt
	tst.w	FreeCool
	bne	.draw
	move.w	#FPS,ShopTick
.nt:	lea	BackBtn,a0
	bsr	HitButtons
	tst.w	d0
	bpl	.x
	lea	MenuBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.l
	bne.s	.s1
	bsr	BuySpeed			; free 30 s
	bra	.draw
.s1:	cmp.w	#1,d0
	bne.s	.s2
	moveq	#8,d0
	bsr	PayGems
	beq	.draw
	move.w	#FPS*300,d0
	bsr	AddSpeed
	bra	.draw
.s2:	cmp.w	#2,d0
	bne.s	.s3
	moveq	#10,d0
	bsr	PayGems
	beq	.draw
	move.w	#FPS*600,d0
	bsr	AddIncome
	bra	.draw
.s3:	cmp.w	#3,d0
	bne.s	.s4
	moveq	#5,d0
	bsr	PayGems
	beq	.draw
	bsr	CoinPack
	bra	.draw
.s4:	moveq	#50,d0				; the golden ticket
	bsr	PayGems
	beq	.draw
	move.w	City,d0
	add.w	d0,d0
	lea	Golden,a0
	move.w	#1,(a0,d0.w)
	bsr	RecalcStats
	moveq	#SFX_BUY,d0
	bsr	PlaySfx
	bra	.draw
.x:	rts

; ShopTicket: (d7 = row, d1 = text y) the row as a railway ticket
ShopTicket:
	movem.l	d0-d5,-(sp)
	move.w	d1,d5
	moveq	#10,d0
	subq.w	#4,d1
	move.w	#300,d2
	moveq	#27,d3
	moveq	#C_WHITE,d4
	bsr	MenuCard
	addq.w	#1,d0				; the purple edge
	addq.w	#1,d1
	moveq	#5,d2
	moveq	#25,d3
	moveq	#C_PURPLE,d4
	bsr	FillRect
	move.w	#204,d0				; the perforation
	moveq	#6,d3
.pf:	moveq	#1,d2
	moveq	#2,d3
	moveq	#C_LGREY,d4
	bsr	FillRect
	addq.w	#4,d1
	move.w	d5,d2
	add.w	#21,d2
	cmp.w	d2,d1
	blo.s	.pf
	move.w	#202,d0				; the notches
	move.w	d5,d1
	subq.w	#4,d1
	moveq	#5,d2
	moveq	#3,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	add.w	#25,d1
	bsr	FillRect
	moveq	#18,d0				; the icon
	move.w	d5,d1
	subq.w	#1,d1
	move.b	.ic(pc,d7.w),d4
	ext.w	d4
	move.w	d4,d5
	bsr	CardIcon
	movem.l	(sp)+,d0-d5
	rts
.ic:	dc.b	0,0,1,2,3,0

; CoinPack: 30 minutes of income (at least 100 passengers)
CoinPack:
	lea	DevTmp,a0
	lea	IncomeMin,a1
	bsr	B_Copy
	moveq	#30,d0
	bsr	B_MulW
	lea	BagTmp,a0
	lea	PassValue,a1
	bsr	B_Copy
	moveq	#100,d0
	bsr	B_MulW
	lea	DevTmp,a1
	bsr	B_Cmp
	ble.s	.k
	lea	DevTmp,a0
	lea	BagTmp,a1
	bsr	B_Copy
.k:	lea	DevTmp,a1
	bsr	Earn
	moveq	#SFX_BUY,d0
	bra	PlaySfx

;---------------------------------------------------------------------
; ROUTES: the cities
;---------------------------------------------------------------------
RoutesMenu:
	lea	TxtRoutesT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	moveq	#0,d7
.r:	move.w	d7,d1
	mulu	#28,d1
	add.w	#46,d1
	move.w	d7,d0
	lsl.w	#2,d0
	lea	CityNames,a0
	move.l	(a0,d0.w),a0
	moveq	#14,d0
	bsr	MTextW
	add.w	#10,d1
	moveq	#14,d0
	cmp.w	CitiesOpen,d7
	bhs.s	.locked
	; open: its coins
	lea	StrBuf,a1
	lea	TxtCoinsC,a0
	bsr	StrCat
	move.w	d7,d2
	lsl.w	#3,d2
	lea	Coins,a0
	add.w	d2,a0
	bsr	B_Fmt
	lea	StrBuf,a0
	bsr	MText
	lea	TxtGo,a1
	moveq	#2,d2
	cmp.w	City,d7
	bne.s	.b
	lea	TxtHere,a1
	moveq	#1,d2
	bra.s	.b
.locked:
	ifne	DEMO
	lea	TxtFullOnly,a0
	bsr	MText
	endc
	ifeq	DEMO
	lea	StrBuf,a1
	lea	TxtOpensAt,a0
	bsr	StrCat
	move.w	d7,d2
	lsl.w	#3,d2
	lea	CityUnlock,a0
	add.w	d2,a0
	bsr	B_Fmt
	lea	TxtEarned,a0
	bsr	StrCat
	lea	StrBuf,a0
	bsr	MText
	endc
	lea	TxtLocked,a1
	moveq	#1,d2
.b:	move.w	d7,d0
	sub.w	#12,d1
	bsr	RowButton
	addq.w	#1,d7
	cmp.w	#NCITY,d7
	bne	.r
	ifeq	DEMO
	bsr	RavenRow
	endc
	bsr	MenuWait
	tst.w	d0
	bmi.s	.x
	cmp.w	#NCITY,d0
	bne.s	.city
	bsr	RavenOpen			; the Ravenmoor line
	tst.w	d0
	beq	.draw
	rts
.city:	; go to that city
	cmp.w	City,d0
	beq	.draw
	move.w	d0,City
	bsr	SaveGame
	bsr	FadeOut
	bsr	SetupCity
	clr.w	FadeLevel
	bsr	WritePalette
	bsr	FullRedraw
	bsr	FadeIn
	bsr	CityMusic
	bsr	ArriveMsg			; V0.3: click OK to start
	rts
.x:	rts

; ArriveMsg: (V0.3) "WELCOME TO LONDON" - waits for OK
ArriveMsg:
	movem.l	d0-d1/a0-a1,-(sp)
	lea	MileBuf,a0
	lea	TxtArrive1,a1
.c1:	move.b	(a1)+,(a0)+
	bne.s	.c1
	subq.l	#1,a0
	move.w	City,d0
	lsl.w	#2,d0
	lea	CityNames,a1
	move.l	(a1,d0.w),a1
.c2:	move.b	(a1)+,(a0)+
	bne.s	.c2
	subq.l	#1,a0
	lea	TxtArrive2,a1
.c3:	move.b	(a1)+,(a0)+
	bne.s	.c3
	lea	TxtArriveT,a0
	lea	MileBuf,a1
	bsr	MsgBox
	bsr	FullRedraw
	movem.l	(sp)+,d0-d1/a0-a1
	rts

;---------------------------------------------------------------------
; The Ravenmoor line: start again from Paris with Ravenmoor tickets -
; every ticket gives +10 % income for good.  Tickets = the square root
; of (coins earned / 100M).
;---------------------------------------------------------------------
RavenGain:					; -> d0 = tickets the line gives now
	movem.l	d1-d3/a0-a1,-(sp)
	moveq	#0,d1				; lo
	move.w	#10000,d2			; hi (always too many)
.l:	move.w	d2,d3
	sub.w	d1,d3
	cmp.w	#1,d3
	bls.s	.x
	move.w	d1,d3
	add.w	d2,d3
	lsr.w	#1,d3				; mid
	moveq	#0,d0
	move.w	d3,d0
	mulu	d3,d0
	lea	RavenTmp,a0
	bsr	B_Set
	move.l	#100000000,d0
	bsr	B_MulL
	lea	Lifetime,a1
	bsr	B_Cmp				; mid^2 x 100M ? lifetime
	bgt.s	.hi
	move.w	d3,d1
	bra.s	.l
.hi:	move.w	d3,d2
	bra.s	.l
.x:	moveq	#0,d0
	move.w	d1,d0
	movem.l	(sp)+,d1-d3/a0-a1
	rts

; RavenRow: the sixth row of ROUTES (row NCITY)
RavenRow:
	movem.l	d0-d7/a0-a2,-(sp)
	lea	TxtRaven,a0
	moveq	#14,d0
	move.w	#46+NCITY*28,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextS
	lea	StrBuf,a0
	lea	TxtRavenHave,a1
.c1:	move.b	(a1)+,(a0)+
	bne.s	.c1
	subq.l	#1,a0
	moveq	#0,d0
	move.w	Raven,d0
	bsr	FmtNum
	lea	TxtRavenNow,a1
.c2:	move.b	(a1)+,(a0)+
	bne.s	.c2
	subq.l	#1,a0
	bsr	RavenGain
	move.w	d0,d5
	bsr	FmtNum
	clr.b	(a0)
	lea	StrBuf,a0
	moveq	#14,d0
	move.w	#46+NCITY*28+10,d1
	bsr	MText
	lea	TxtRavenGo,a1
	moveq	#2,d2
	tst.w	d5
	bne.s	.b
	lea	TxtRaven1B,a1
	moveq	#1,d2
.b:	moveq	#NCITY,d0
	move.w	#46+NCITY*28-2,d1
	bsr	RowButton
	movem.l	(sp)+,d0-d7/a0-a2
	rts

; RavenOpen -> d0 = 1 when the line was opened (the menu closes)
RavenOpen:
	movem.l	d1-d7/a0-a6,-(sp)
	bsr	RavenGain
	tst.w	d0
	beq	.no
	move.w	d0,d7
	lea	TxtRavenT,a0
	lea	TxtRavenAsk,a1
	bsr	Confirm
	tst.w	d0
	beq	.no
	add.w	d7,Raven
	addq.w	#1,RavenRuns
	; everything starts again (gems, tasks, Golden tickets stay)
	lea	Coins,a0
	move.w	#NCITY*2+2*2-1,d0		; coins of every city, lifetime, income/min
.c:	clr.l	(a0)+
	dbf	d0,.c
	lea	Levels,a0
	move.w	#NCITY*NUPG+NCITY-1,d0		; the levels and the crew
.lv:	clr.w	(a0)+
	dbf	d0,.lv
	lea	ExtLevels,a0			; V0.4: lines and shops too
	moveq	#NCITY*4-1,d0
.ex:	clr.w	(a0)+
	dbf	d0,.ex
	lea	Buckets,a0
	moveq	#2*12-1,d0
.bk:	clr.l	(a0)+
	dbf	d0,.bk
	move.w	#1,CitiesOpen
	clr.w	City
	clr.w	NewCity
	bsr	SaveGame
	bsr	FadeOut
	moveq	#NCITY,d0			; V0.4: the journey to Ravenmoor
	bsr	Travel
	bsr	SetupCity
	clr.w	FadeLevel
	bsr	WritePalette
	bsr	FullRedraw
	bsr	FadeIn
	bsr	CityMusic
	moveq	#SFX_FANFARE,d0
	bsr	PlaySfx
	lea	TxtRavenT,a0			; V0.3: a message to click away
	lea	TxtRavenMsg,a1
	bsr	MsgBox
	bsr	FullRedraw
	moveq	#1,d0
	bra.s	.x
.no:	moveq	#0,d0
.x:	movem.l	(sp)+,d1-d7/a0-a6
	rts

;---------------------------------------------------------------------
; CREW: hire people for good (one of each per city)
;---------------------------------------------------------------------
CrewMenu:
	lea	TxtCrewT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	moveq	#0,d7
.r:	move.w	d7,d1
	mulu	#40,d1
	add.w	#56,d1
	movem.l	d0-d5,-(sp)			; V0.4b: a card with a portrait
	moveq	#10,d0
	subq.w	#6,d1
	move.w	#300,d2
	moveq	#32,d3
	moveq	#C_LBLUE,d4
	bsr	MenuCard
	moveq	#16,d0
	addq.w	#5,d1
	moveq	#5,d5
	add.w	d7,d5
	bsr	CardIcon
	movem.l	(sp)+,d0-d5
	move.w	d7,d0
	mulu	#12,d0
	lea	CrewTab,a2
	add.w	d0,a2
	move.l	(a2)+,a0
	moveq	#44,d0
	bsr	MTextW
	move.l	(a2)+,a0
	add.w	#10,d1
	moveq	#44,d0
	bsr	MText
	sub.w	#10,d1
	move.w	d7,d0
	bsr	HasCrew
	beq.s	.cost
	lea	TxtHired,a1
	moveq	#1,d2
	bra.s	.b
.cost:	lea	CrewCost,a0
	move.l	(a2),d0
	bsr	B_Set
	bsr	CityMultL
	bsr	B_MulL
	lea	CrewTxt,a1
	move.w	d7,d0
	lsl.w	#4,d0
	add.w	d0,a1
	move.l	a1,-(sp)
	bsr	B_Fmt
	move.l	(sp)+,a1
	moveq	#0,d2
	movem.l	a0-a1,-(sp)
	lea	CoinsTmp,a1
	bsr	CurCoins
	lea	CrewCost,a0
	bsr	B_Cmp
	movem.l	(sp)+,a0-a1			; (movem keeps the flags)
	bgt.s	.b
	moveq	#2,d2
.b:	move.w	d7,d0
	bsr	RowButton
	addq.w	#1,d7
	cmp.w	#NCREW,d7
	bne	.r
	bsr	MenuWait
	tst.w	d0
	bmi.s	.x
	; hire
	move.w	d0,d7
	bsr	HasCrew
	bne	.draw
	mulu	#12,d0
	lea	CrewTab+8,a2
	add.w	d0,a2
	lea	CrewCost,a0
	move.l	(a2),d0
	bsr	B_Set
	bsr	CityMultL
	bsr	B_MulL
	lea	CoinsTmp,a1
	bsr	CurCoins
	exg	a0,a1
	bsr	B_Cmp				; coins ? cost
	blt.s	.no
	bsr	CoinsPtr
	lea	CrewCost,a1
	bsr	B_Sub
	move.w	City,d0
	add.w	d0,d0
	lea	Crew,a0
	move.w	(a0,d0.w),d1
	bset	d7,d1
	move.w	d1,(a0,d0.w)
	bsr	RecalcStats
	moveq	#SFX_BUY,d0
	bsr	PlaySfx
	bra	.draw
.no:	moveq	#SFX_BUZZ,d0
	bsr	PlaySfx
	bra	.draw
.x:	rts

;---------------------------------------------------------------------
; TASKS: goals that give gems
;---------------------------------------------------------------------
TasksMenu:
	lea	TxtTasksT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	bsr	TaskBoard			; V0.4b: a departures board
	lea	MenuBtns,a0
	move.w	#-1,(a0)
	moveq	#0,d7				; rows
	bsr	TasksCount			; "12/30 DONE" in the corner
	bsr	DailyRow			; the goal of today first
	moveq	#0,d6				; the task
	lea	TaskTab,a2
.t:	cmp.w	#NTASK,d6
	bhs	.e
	cmp.w	#5,d7
	bhs	.e
	move.l	TasksDone,d0
	btst	d6,d0
	bne	.n
	move.w	d7,d1
	mulu	#32,d1
	add.w	#48,d1
	move.l	TK_TEXT(a2),a0
	moveq	#16,d0
	moveq	#C_YELLOW,d2
	bsr	DrawText
	bsr	TaskDone			; -> d0, TaskCur
	move.w	d0,d5
	lea	StrBuf,a1
	lea	TaskCur,a0
	bsr	B_Fmt
	move.b	#'/',(a1)+
	lea	TK_TARGET(a2),a0
	bsr	B_Fmt
	lea	TxtTaskGems1,a0
	bsr	StrCat
	move.l	a1,a0
	moveq	#0,d0
	move.w	TK_GEMS(a2),d0
	bsr	FmtNum
	move.l	a0,a1
	lea	TxtTaskGems2,a0
	bsr	StrCat
	lea	StrBuf,a0
	moveq	#16,d0
	add.w	#10,d1
	moveq	#C_ORANGE,d2
	bsr	DrawText
	sub.w	#12,d1
	lea	TxtClaim,a1
	moveq	#2,d2
	tst.w	d5
	bne.s	.b
	lea	TxtNotYet,a1
	moveq	#1,d2
.b:	move.w	d7,d0
	bsr	RowButton
	move.w	d6,d0				; which task this row is
	move.w	d7,d1
	add.w	d1,d1
	lea	TaskRow,a0
	move.w	d0,(a0,d1.w)
	addq.w	#1,d7
.n:	lea	TK_SIZE(a2),a2
	addq.w	#1,d6
	bra	.t
.e:	tst.w	d7
	bne.s	.w
	lea	TxtAllTasks,a0
	moveq	#16,d0
	moveq	#60,d1
	moveq	#C_ORANGE,d2
	bsr	DrawText
.w:	bsr	MenuWait
	tst.w	d0
	bmi.s	.x
	add.w	d0,d0
	lea	TaskRow,a0
	move.w	(a0,d0.w),d6
	bpl.s	.task
	bsr	DailyClaim
	bra	.draw
.task:	move.w	d6,d0
	mulu	#TK_SIZE,d0
	lea	TaskTab,a2
	add.w	d0,a2
	bsr	TaskDone
	tst.w	d0
	beq	.draw
	move.l	TasksDone,d0
	bset	d6,d0
	move.l	d0,TasksDone
	moveq	#0,d0
	move.w	TK_GEMS(a2),d0
	add.l	d0,Gems
	move.w	#1,TopDirty
	moveq	#SFX_PICKUP,d0
	bsr	PlaySfx
	bsr	CheckTasks
	bsr	CountDone			; every 10th done: a fanfare
	bsr	Fanfare
	bra	.draw
.x:	move.w	#1,TopBtnDirty
	rts

; TaskBoard: (V0.4b) the tasks on a black departures board
TaskBoard:
	movem.l	d0-d4,-(sp)
	moveq	#10,d0
	moveq	#44,d1
	move.w	#300,d2
	move.w	#168,d3
	moveq	#C_BLACK,d4
	bsr	MenuCard
	moveq	#12,d0				; the rows apart
	moveq	#76,d1
.l:	move.w	#296,d2
	moveq	#1,d3
	moveq	#C_DGREY,d4
	bsr	FillRect
	add.w	#32,d1
	cmp.w	#208,d1
	blo.s	.l
	move.w	#204,d0				; the "platform" column
	moveq	#46,d1
	moveq	#1,d2
	move.w	#164,d3
	bsr	FillRect
	movem.l	(sp)+,d0-d4
	rts

; TasksCount: how many tasks (achievements) are done, top right
TasksCount:
	movem.l	d0-d3/a0-a1,-(sp)
	bsr	CountDone
	lea	StrBuf,a0
	bsr	FmtNum
	move.b	#'/',(a0)+
	moveq	#NTASK,d0
	bsr	FmtNum
	lea	TxtDoneCnt,a1
.cp:	move.b	(a1)+,(a0)+
	bne.s	.cp
	lea	StrBuf,a0
	move.w	#250,d0
	moveq	#31,d1
	moveq	#C_WHITE,d2
	bsr	DrawTextS
	movem.l	(sp)+,d0-d3/a0-a1
	rts

; CountDone -> d0.l tasks done
CountDone:
	movem.l	d1-d2,-(sp)
	move.l	TasksDone,d1
	moveq	#0,d0
	moveq	#NTASK-1,d2
.c:	btst	d2,d1
	beq.s	.n
	addq.l	#1,d0
.n:	dbf	d2,.c
	movem.l	(sp)+,d1-d2
	rts

; DailyTarget -> d0.l passengers to seat today
DailyTarget:
	moveq	#0,d0
	move.w	CitiesOpen,d0
	mulu	#100,d0
	add.l	#300,d0
	rts

; DailyRow: (d7 = row 0) the daily goal with its button, d7 + 1
DailyRow:
	movem.l	d0-d6/a0-a2,-(sp)
	tst.l	DailyDay
	beq	.x
	tst.w	DailyDone
	bne	.x
	lea	TxtDaily,a0
	moveq	#16,d0
	moveq	#48,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextS
	lea	StrBuf,a0
	move.l	TotalPass,d0
	sub.l	DailyStart,d0
	move.l	d0,d5
	bsr	DailyTarget
	cmp.l	d0,d5
	bls.s	.c
	move.l	d0,d5
.c:	move.l	d0,d6
	move.l	d5,d0
	bsr	FmtNum
	move.b	#'/',(a0)+
	move.l	d6,d0
	bsr	FmtNum
	lea	TxtDailyG,a1
.cp:	move.b	(a1)+,(a0)+
	bne.s	.cp
	lea	StrBuf,a0
	moveq	#16,d0
	moveq	#58,d1
	moveq	#C_ORANGE,d2
	bsr	DrawText
	lea	TxtClaim,a1
	moveq	#2,d2
	cmp.l	d6,d5
	bhs.s	.b
	lea	TxtNotYet,a1
	moveq	#1,d2
.b:	moveq	#0,d0
	moveq	#46,d1
	bsr	RowButton
	move.w	#-1,TaskRow
	movem.l	(sp)+,d0-d6/a0-a2
	addq.w	#1,d7
	rts
.x:	movem.l	(sp)+,d0-d6/a0-a2
	rts

; DailyClaim: the daily goal's gems
DailyClaim:
	movem.l	d0-d1,-(sp)
	move.l	TotalPass,d1
	sub.l	DailyStart,d1
	bsr	DailyTarget
	cmp.l	d0,d1
	blo.s	.x
	move.w	#1,DailyDone
	addq.l	#5,Gems
	move.w	#1,TopDirty
	moveq	#SFX_FANFARE,d0
	bsr	PlaySfx
.x:	movem.l	(sp)+,d0-d1
	rts

; DailyCheck: a new day -> a new daily goal (when the Amiga knows the date)
DailyCheck:
	movem.l	d0-d1/a0-a1,-(sp)
	tst.w	WHDMode
	bne.s	.x
	bsr	GetDate
	tst.l	d0
	beq.s	.x
	move.l	DateNow,d0
	beq.s	.x
	cmp.l	DailyDay,d0
	beq.s	.x
	move.l	d0,DailyDay
	move.l	TotalPass,DailyStart
	clr.w	DailyDone
	lea	TxtDailyNew,a0
	bsr	ShowToast
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts

; Fanfare: d0 = a count - every 10th: the city tune plays a moment
Fanfare:
	movem.l	d0-d1/a0,-(sp)
	and.l	#$ffff,d0
	beq.s	.x
	divu	#10,d0
	swap	d0
	tst.w	d0
	bne.s	.x
	moveq	#SFX_FANFARE,d0
	bsr	PlaySfx
.x:	movem.l	(sp)+,d0-d1/a0
	rts

;---------------------------------------------------------------------
; SETTINGS -> d0 = 1: quit to the title
;---------------------------------------------------------------------
SettingsMenu:
	lea	TxtSetT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	lea	SetBtns,a0
	moveq	#0,d0				; music
	lea	TxtOff,a1
	tst.w	MusicOn
	beq.s	.m
	lea	TxtOn,a1
.m:	move.l	a1,SetMusicP
	lea	TxtOff,a1
	tst.w	SfxOn
	beq.s	.s
	lea	TxtOn,a1
.s:	move.l	a1,SetSfxP
	move.w	AutoMode,d0
	lsl.w	#2,d0
	lea	AutoTexts,a1
	move.l	(a1,d0.w),SetAutoP
	; the labels
	lea	SetLabels,a2
	moveq	#0,d7
.lb:	move.w	d7,d1
	mulu	#22,d1
	add.w	#45,d1
	movem.l	d0-d4,-(sp)			; V0.4b: a card
	moveq	#10,d0
	move.w	#300,d2
	moveq	#19,d3
	moveq	#C_LBLUE,d4
	bsr	MenuCard
	movem.l	(sp)+,d0-d4
	move.l	(a2)+,a0
	addq.w	#7,d1
	moveq	#16,d0
	bsr	MTextW
	move.l	(a2)+,a0			; the value (or 0)
	move.l	a0,d0
	beq.s	.nv
	move.l	(a0),a0
	moveq	#120,d0
	bsr	MText
.nv:	addq.w	#1,d7
	cmp.w	#6,d7
	bne.s	.lb
	lea	SetBtns,a0
	bsr	DrawButtons
.l:	bsr	MenuFrame
	lea	SetBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.l
	cmp.w	#9,d0
	beq.s	.back
	tst.w	d0
	bne.s	.n1
	bsr	ToggleMusic
	bra	.draw
.n1:	cmp.w	#1,d0
	bne.s	.n2
	not.w	SfxOn
	and.w	#1,SfxOn
	bra	.draw
.n2:	cmp.w	#2,d0
	bne.s	.n3
	addq.w	#1,AutoMode
	and.w	#3,AutoMode
	clr.w	AutoTimer
	bra	.draw
.n3:	cmp.w	#3,d0
	bne.s	.n4
	bsr	SaveGame
	bra	.draw
.n4:	cmp.w	#4,d0
	bne.s	.n5
	bsr	HelpScreen
	lea	TxtSetT,a0
	bsr	MenuOpen
	bra	.draw
.n5:	moveq	#1,d0				; quit to the title
	rts
.back:	moveq	#0,d0
	rts

;---------------------------------------------------------------------
; UPGRADE: all eight upgrades of the city in one list
;---------------------------------------------------------------------
UpgradeMenu:
	; V0.4b: all twelve upgrades of the city as cards, two columns
	lea	TxtUpgT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	moveq	#0,d7
.r:	move.w	d7,d0				; the card: x d5, y d6
	and.w	#1,d0
	mulu	#150,d0
	add.w	#10,d0
	move.w	d0,d5
	move.w	d7,d6
	lsr.w	#1,d6
	mulu	#27,d6
	add.w	#47,d6
	move.w	d5,d0
	move.w	d6,d1
	move.w	#146,d2
	moveq	#25,d3
	moveq	#C_LBLUE,d4
	bsr	MenuCard
	movem.l	d5,-(sp)
	addq.w	#3,d0
	addq.w	#2,d1
	move.w	d7,d5
	bsr	CardIcon2
	movem.l	(sp)+,d5
	move.w	d7,d0				; the name
	bsr	UpgInfo
	move.l	UG_NAME(a1),a0
	move.w	d5,d0
	add.w	#27,d0
	move.w	d6,d1
	addq.w	#3,d1
	bsr	MTextW
	lea	StrBuf,a1			; LV n
	lea	TxtLv,a0
	bsr	StrCat
	move.w	d7,d0
	bsr	GetLevel
	move.w	d0,d4
	ext.l	d0
	move.l	a1,a0
	bsr	FmtNum
	clr.b	(a0)
	lea	StrBuf,a0
	move.w	d5,d0
	add.w	#27,d0
	move.w	d6,d1
	add.w	#14,d1
	bsr	MText
	; the price
	move.w	d7,d0
	bsr	MaxLevel
	cmp.w	d1,d4
	bhs.s	.max
	move.w	d7,d0
	bsr	BuyCount
	move.w	d1,d2
	lea	CostTxt+48,a1
	move.w	d7,d0
	lsl.w	#4,d0
	add.w	d0,a1
	move.l	a1,-(sp)
	lea	BuySum,a0
	bsr	B_Fmt
	move.l	(sp)+,a1
	moveq	#0,d4
	tst.w	d2
	beq.s	.b
	moveq	#2,d4
	bra.s	.b
.max:	lea	TxtMax,a1
	moveq	#1,d4
.b:	move.w	d7,d0
	move.w	d5,d1
	add.w	#100,d1
	move.w	d6,d2
	addq.w	#5,d2
	moveq	#44,d3
	bsr	CardBtn
	addq.w	#1,d7
	cmp.w	#NUPGX,d7
	bne	.r
	bsr	MenuWait
	tst.w	d0
	bmi.s	.x
	bsr	BuyUpgrade
	bra	.draw
.x:	rts

;---------------------------------------------------------------------
; Messages
;---------------------------------------------------------------------
NewCityMsg:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	MapOff
	lea	SongCity,a0
	tst.w	MusicOn
	beq.s	.nm
	bsr	PlaySong
.nm:	move.w	CitiesOpen,d0
	subq.w	#1,d0
	lsl.w	#2,d0
	lea	CityNames,a0
	move.l	(a0,d0.w),a1
	lea	StrBuf,a0
	bsr	StrCopy
	lea	TxtCityOpen,a1
	bsr	StrCopy
	lea	TxtNewCityT,a0
	lea	StrBuf,a1
	bsr	MsgBox
	bsr	CityMusic
	bsr	FullRedraw
	movem.l	(sp)+,d0-d7/a0-a6
	rts

WelcomeMsg:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	MapOff
	lea	StrBuf,a0
	lea	TxtAway1,a1
	bsr	StrCopy
	move.w	AwayMins,d0
	ext.l	d0
	divu	#60,d0
	move.l	d0,d1
	and.l	#$ffff,d0
	bsr	FmtNum
	move.b	#':',(a0)+
	swap	d1
	move.w	d1,d0
	bsr	FmtDec2
	lea	TxtAway2,a1
	bsr	StrCopy
	move.l	a0,a1
	lea	AwayEarn,a0
	bsr	B_Fmt
	move.l	a1,a0
	lea	TxtAway3,a1
	bsr	StrCopy
	lea	TxtWelcomeT,a0
	lea	StrBuf,a1
	bsr	MsgBox
	bsr	FullRedraw
	movem.l	(sp)+,d0-d7/a0-a6
	rts
