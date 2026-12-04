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
	bsr	RunSim
	tst.w	StationDirty
	beq.s	.ns
	bsr	DrawStation
.ns:	bsr	DrawMoving
	move.l	FrameCount,d0
	and.w	#7,d0
	bne.s	.nt
	tst.w	TopDirty
	beq.s	.nt
	bsr	DrawTop
.nt:	tst.w	TopBtnDirty
	beq.s	.nb
	bsr	TopButtons
.nb:	move.l	FrameCount,d0
	divu	#50,d0
	swap	d0
	tst.w	d0
	bne.s	.np
	move.w	#1,PanelDirty
.np:	tst.w	PanelDirty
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
.x:	movem.l	(sp)+,d0-d7/a0-a6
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
	cmp.w	AutoTimer,d0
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
.nk:	; the coin bag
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
	cmp.w	#3,d0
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
	move.w	Tab,d1
	mulu	#3,d1
	add.w	d0,d1
	lea	TabUpg,a0
	move.b	(a0,d1.w),d0
	ext.w	d0
	bmi.s	.none
	bsr	BuyUpgrade
	bra.s	.none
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
	bsr	RoutesMenu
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
	clr.w	ShowMap
	bsr	ToScreen
	moveq	#4,d0
	moveq	#26,d1
	move.w	#312,d2
	move.w	#210,d3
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
	movem.l	d0-d4,-(sp)
	moveq	#6,d0
	moveq	#42,d1
	move.w	#308,d2
	move.w	#170,d3
	moveq	#C_PANEL,d4
	bsr	FillRect
	movem.l	(sp)+,d0-d4
	rts

; MenuFrame: one frame while a menu is open (the station goes on)
MenuFrame:
	bsr	Frame
	bsr	PollInput
	bsr	RunSim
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
	mulu	#30,d1
	add.w	#48,d1
	move.w	d7,d0
	lsl.w	#3,d0
	lea	ShopTab,a2
	add.w	d0,a2
	move.l	(a2)+,a0			; the name
	moveq	#14,d0
	bsr	MTextW
	move.l	(a2)+,a0			; what it does
	add.w	#10,d1
	moveq	#14,d0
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
	subq.w	#2,d1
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
	mulu	#30,d1
	add.w	#48,d1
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
	bsr	MenuWait
	tst.w	d0
	bmi.s	.x
	; go to that city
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
	rts
.x:	rts

;---------------------------------------------------------------------
; CREW: hire people for good (one of each per city)
;---------------------------------------------------------------------
CrewMenu:
	lea	TxtCrewT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	moveq	#0,d7
.r:	move.w	d7,d1
	mulu	#38,d1
	add.w	#48,d1
	move.w	d7,d0
	mulu	#12,d0
	lea	CrewTab,a2
	add.w	d0,a2
	move.l	(a2)+,a0
	moveq	#14,d0
	bsr	MTextW
	move.l	(a2)+,a0
	add.w	#10,d1
	moveq	#14,d0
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
	lea	MenuBtns,a0
	move.w	#-1,(a0)
	moveq	#0,d7				; rows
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
	moveq	#12,d0
	bsr	MTextW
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
	moveq	#12,d0
	add.w	#10,d1
	bsr	MText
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
	moveq	#14,d0
	moveq	#60,d1
	bsr	MText
.w:	bsr	MenuWait
	tst.w	d0
	bmi.s	.x
	add.w	d0,d0
	lea	TaskRow,a0
	move.w	(a0,d0.w),d6
	move.w	d6,d0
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
	bra	.draw
.x:	move.w	#1,TopBtnDirty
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
.lb:	move.l	(a2)+,a0
	move.w	d7,d1
	mulu	#22,d1
	add.w	#52,d1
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
	lea	TxtUpgT,a0
	bsr	MenuOpen
.draw:	bsr	MenuClear
	moveq	#0,d7
.r:	move.w	d7,d1
	mulu	#21,d1
	add.w	#44,d1
	move.w	d7,d0
	bsr	UpgInfo
	move.l	UG_NAME(a1),a0
	moveq	#12,d0
	bsr	MTextW
	; level and stat
	lea	StrBuf,a1
	lea	TxtLv,a0
	bsr	StrCat
	move.w	d7,d0
	bsr	GetLevel
	move.w	d0,d4
	ext.l	d0
	move.l	a1,a0
	bsr	FmtNum
	move.l	a0,a1
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.w	d7,d0
	move.w	d4,d1
	bsr	StatStr
	lea	StrBuf,a0
	moveq	#12,d0
	move.w	d7,d1
	mulu	#21,d1
	add.w	#54,d1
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
	tst.w	d2
	beq.s	.cant
	moveq	#2,d2
	bra.s	.b
.cant:	moveq	#0,d2
	bra.s	.b
.max:	lea	TxtMax,a1
	moveq	#1,d2
.b:	move.w	d7,d0
	move.w	d7,d1
	mulu	#21,d1
	add.w	#44,d1
	bsr	RowButton
	addq.w	#1,d7
	cmp.w	#NUPG,d7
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
	clr.w	ShowMap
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
	clr.w	ShowMap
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
