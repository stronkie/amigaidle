;=====================================================================
; game.s : the station simulation - passengers (a small state machine:
; spawn -> ticket desk -> gate -> platform -> board -> gone), the
; servers (desks, gates and train doors with their queues), the two
; trains, the money, the stats of the upgrades.
; Time is counted in frames (50 a second); with 2x speed the
; simulation takes two steps a frame.
;=====================================================================

;---------------------------------------------------------------------
; SetupCity: everything of the current city: palette, stats, servers,
; an empty station with the first trains on their way
;---------------------------------------------------------------------
SetupCity:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	StageOf				; V0.4b: no party for what you had
	move.w	d0,StageNow
	clr.w	StagePending
	bsr	CityPalette
	bsr	CalcCosts
	bsr	RecalcStats
	; no passengers
	lea	Pass,a0
	move.w	#MAXP-1,d0
.p:	clr.w	P_STATE(a0)
	move.w	#-1,P_OX(a0)
	lea	P_SIZE(a0),a0
	dbf	d0,.p
	clr.w	NPass
	; the servers: 4 desks, 2 gates, 2 train doors
	lea	Servers,a0
	moveq	#0,d1
.d:	move.w	d1,d0
	lsl.w	#5,d0				; 32 pixels apart
	add.w	#22,d0
	move.w	d0,SV_X(a0)
	move.w	#DESKY,SV_Y(a0)
	clr.w	SV_DX(a0)
	move.w	#8,SV_DY(a0)
	bsr	.clr
	lea	SV_SIZE(a0),a0
	addq.w	#1,d1
	cmp.w	#4,d1
	bne.s	.d
	moveq	#1,d1
.g:	move.w	#GATEX,SV_X(a0)
	move.w	#80,SV_Y(a0)
	cmp.w	#1,d1
	beq.s	.g1
	move.w	#124,SV_Y(a0)
.g1:	move.w	#-7,SV_DX(a0)
	clr.w	SV_DY(a0)
	bsr	.clr
	lea	SV_SIZE(a0),a0
	dbf	d1,.g
	move.w	#260,SV_X(a0)			; train door 1
	move.w	#90,SV_Y(a0)
	clr.w	SV_DX(a0)
	move.w	#7,SV_DY(a0)
	bsr	.clr
	lea	SV_SIZE(a0),a0
	move.w	#283,SV_X(a0)			; train door 2
	move.w	#90,SV_Y(a0)
	clr.w	SV_DX(a0)
	move.w	#7,SV_DY(a0)
	bsr	.clr
	; the platform spots
	lea	PlatSpot,a0
	moveq	#NSPOT-1,d0
.s:	move.w	#-1,(a0)+
	dbf	d0,.s
	clr.w	NWait
	; the trains: the first one comes soon, the second 15 s later
	lea	Trains,a0
	moveq	#1,d1
.t:	clr.w	TR_STATE(a0)
	move.w	#-200,TR_Y(a0)
	move.w	#-200,TR_OLDY(a0)
	clr.w	TR_FILLED(a0)
	move.w	#4,TR_DIRTY(a0)
	move.w	#40,TR_TIMER(a0)
	tst.w	d1
	bne.s	.t1
	move.w	#40+750,TR_TIMER(a0)
.t1:	lea	TR_SIZE(a0),a0
	dbf	d1,.t
	; pop-ups, the coin bag
	lea	Pops,a0
	moveq	#NPOP-1,d0
.o:	clr.w	PO_LIFE(a0)
	move.w	#-1,PO_OX(a0)
	lea	PO_SIZE(a0),a0
	dbf	d0,.o
	clr.w	BagOn
	bsr	EventInit			; V0.4b
	move.l	#-1,BagOX
	move.l	#-1,BagOX+4
	move.w	#FPS*40,BagTimer
	move.w	#25,SpawnTimer
	clr.w	CoffeeTick
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.clr:	clr.w	SV_N(a0)
	clr.w	SV_ON(a0)
	clr.w	SV_TIMER(a0)
	move.w	#-1,SV_HEAD(a0)
	rts

; CityPalette: the palette with the colours of the current city
CityPalette:
	movem.l	d0/a0-a1,-(sp)
	lea	Palette,a0
	lea	CurPal,a1
	moveq	#31,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	move.w	City,d0
	mulu	#10,d0
	lea	CityCols,a0
	add.w	d0,a0
	lea	CurPal+C_FLOOR*2,a1
	moveq	#4,d0
.cc:	move.w	(a0)+,(a1)+
	dbf	d0,.cc
	bsr	StageColours			; V0.4b: dull at first, polished later
	move.l	#CurPal,PalPtr
	bsr	WritePalette
	movem.l	(sp)+,d0/a0-a1
	rts

;---------------------------------------------------------------------
; V0.4b: the station grows.  Stage 0 HALT (<80 levels in this city),
; 1 STATION HALL (<300), 2 GRAND TERMINAL.
;---------------------------------------------------------------------
STAGE1		equ	80
STAGE2		equ	300

; StageOf -> d0 = the stage of the current city
StageOf:
	movem.l	d1-d2,-(sp)
	moveq	#0,d1
	moveq	#0,d2
.l:	move.w	d2,d0
	bsr	GetLevel
	add.w	d0,d1
	addq.w	#1,d2
	cmp.w	#NUPGX,d2
	bne.s	.l
	moveq	#0,d0
	cmp.w	#STAGE1,d1
	blo.s	.x
	moveq	#1,d0
	cmp.w	#STAGE2,d1
	blo.s	.x
	moveq	#2,d0
.x:	movem.l	(sp)+,d1-d2
	rts

; StageColours: the 5 floor colours in CurPal for the stage
StageColours:
	movem.l	d0-d5/a1,-(sp)
	bsr	StageOf
	cmp.w	#1,d0
	beq.s	.x
	move.w	d0,d4
	lea	CurPal+C_FLOOR*2,a1
	moveq	#4,d3
.c:	move.w	(a1),d0
	moveq	#0,d1				; the new colour
	moveq	#8,d2				; red, green, blue nibble
.n:	move.w	d0,d5
	lsr.w	d2,d5
	and.w	#15,d5
	tst.w	d4
	bne.s	.pol
	add.w	#7,d5				; a halt: dull, greyer, a bit darker
	lsr.w	#1,d5
	bra.s	.put
.pol:	cmp.w	#0,d2				; a terminal: warmer, brighter
	beq.s	.put
	addq.w	#1,d5
	cmp.w	#15,d5
	bls.s	.put
	moveq	#15,d5
.put:	lsl.w	d2,d5
	or.w	d5,d1
	subq.w	#4,d2
	bpl.s	.n
	move.w	d1,(a1)+
	dbf	d3,.c
.x:	movem.l	(sp)+,d0-d5/a1
	rts

; CheckStage: (once a second) grown?  -> StagePending
CheckStage:
	move.l	d0,-(sp)
	bsr	StageOf
	cmp.w	StageNow,d0
	bls.s	.x
	move.w	d0,StageNow
	move.w	d0,StagePending
.x:	move.l	(sp)+,d0
	rts

; StageUp: (the game loop) the celebration: the new look, gems, a message
StageUp:
	movem.l	d0-d1/a0-a1,-(sp)
	move.w	StagePending,d1
	clr.w	StagePending
	bsr	CityPalette
	move.w	#2,StationDirty
	moveq	#3,d0
	lea	TxtStageT1,a0
	lea	TxtStage1,a1
	cmp.w	#2,d1
	bne.s	.g
	moveq	#10,d0
	lea	TxtStageT2,a0
	lea	TxtStage2,a1
.g:	add.l	d0,Gems
	move.w	#1,TopDirty
	move.l	a0,-(sp)
	moveq	#SFX_FANFARE,d0
	bsr	PlaySfx
	move.l	(sp)+,a0
	bsr	MsgBox
	bsr	FullRedraw
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; LevelPtr: a0 -> the levels (8 words) of the current city
LevelPtr:
	move.l	d0,-(sp)
	move.w	City,d0
	lsl.w	#4,d0
	lea	Levels,a0
	add.w	d0,a0
	move.l	(sp)+,d0
	rts

; GetLevel: d0 = upgrade -> d0 = its level in the current city
GetLevel:
	move.l	a0,-(sp)
	bsr	LevelAddr
	move.w	(a0),d0
	move.l	(sp)+,a0
	rts

; LevelAddr: d0 = upgrade -> a0 = where its level is (V0.4: 8-11 are
; in ExtLevels)
LevelAddr:
	move.l	d0,-(sp)
	cmp.w	#NUPG,d0
	bhs.s	.ext
	bsr	LevelPtr
	add.w	d0,d0
	add.w	d0,a0
	move.l	(sp)+,d0
	rts
.ext:	sub.w	#NUPG,d0
	add.w	d0,d0
	move.l	d0,-(sp)
	move.w	City,d0
	lsl.w	#3,d0				; 4 words per city
	lea	ExtLevels,a0
	add.w	d0,a0
	move.l	(sp)+,d0
	add.w	d0,a0
	move.l	(sp)+,d0
	rts

; CityMult -> d0.l the price / value multiplier of the current city
CityMultL:
	move.w	City,d0
	lsl.w	#2,d0
	move.l	CityMult(pc,d0.w),d0
	rts
CityMult:	dc.l	1,50,2500,125000,6250000

; PowTime: d0 = level, d1 = base frames, d2 = minimum -> d0 frames
PowTime:
	cmp.w	#255,d0
	bls.s	.ok
	move.w	#255,d0
.ok:	add.w	d0,d0
	lea	Pow95,a0
	move.w	(a0,d0.w),d0
	mulu	d1,d0
	swap	d0
	cmp.w	d2,d0
	bge.s	.x
	move.w	d2,d0
.x:	rts

; HasCrew: d0 = crew member -> ne when hired in this city
HasCrew:
	move.l	d1,-(sp)
	move.w	City,d1
	add.w	d1,d1
	lea	Crew,a0
	move.w	(a0,d1.w),d1
	btst	d0,d1
	movem.l	(sp)+,d1			; (keeps the flags)
	rts

;---------------------------------------------------------------------
; RecalcStats: times, speed, seats, desks and the coins per passenger
; from the levels, the crew and the boosts
;---------------------------------------------------------------------
RecalcStats:
	movem.l	d0-d3/a0-a1,-(sp)
	moveq	#U_GATE,d0
	bsr	GetLevel
	move.w	d0,d3
	moveq	#100,d1
	moveq	#8,d2
	bsr	PowTime
	move.w	d0,GateT
	add.w	#12,d3				; walking speed (1/16 px a frame)
	cmp.w	#40,d3
	ble.s	.w
	moveq	#40,d3
.w:	move.w	d3,WalkSpd
	moveq	#U_TICKET,d0
	bsr	GetLevel
	moveq	#110,d1
	moveq	#8,d2
	bsr	PowTime
	move.w	d0,d3
	moveq	#1,d0				; the ticket clerk: -25 %
	bsr	HasCrew
	beq.s	.nc
	mulu	#3,d3
	lsr.w	#2,d3
.nc:	move.w	d3,TicketT
	moveq	#U_SPAWN,d0
	bsr	GetLevel
	moveq	#100,d1
	moveq	#6,d2
	bsr	PowTime
	move.w	d0,SpawnT
	moveq	#U_SEATING,d0
	bsr	GetLevel
	moveq	#75,d1
	moveq	#4,d2
	bsr	PowTime
	move.w	d0,d3
	moveq	#2,d0				; the conductor: -25 %
	bsr	HasCrew
	beq.s	.nd
	mulu	#3,d3
	lsr.w	#2,d3
.nd:	move.w	d3,SeatT
	moveq	#U_SEATS,d0
	bsr	GetLevel
	mulu	#3,d0
	add.w	#12,d0
	move.w	d0,Seats
	moveq	#U_DESKS,d0
	bsr	GetLevel
	addq.w	#1,d0
	move.w	d0,NDesks
	; the coins per passenger
	moveq	#U_REVENUE,d0
	bsr	GetLevel
	lea	PassValue,a0
	bsr	RevValue
	bsr	Boosts
	; V0.4: decoration and signs: +5 % fares a level
	moveq	#U_DECOR,d0
	bsr	GetLevel
	move.w	d0,d3
	moveq	#U_SIGNS,d0
	bsr	GetLevel
	add.w	d0,d3
	mulu	#5,d3
	bsr	StageOf				; V0.4b: +10% fares a stage
	mulu	#10,d0
	add.w	d0,d3
	tst.w	d3
	beq.s	.nd2
	add.w	#100,d3
	move.w	d3,d0
	lea	PassValue,a0
	bsr	B_Pct
.nd2:	; the coffee machine (and V0.4: the kiosks): coins a second
	moveq	#U_COFFEE,d0
	bsr	GetLevel
	lea	CoffeeVal,a0
	bsr	CoffeeValue
	moveq	#U_KIOSK,d0
	bsr	GetLevel
	lea	KioskTmp,a0
	bsr	KioskValue
	lea	CoffeeVal,a0
	lea	KioskTmp,a1
	bsr	B_Add
	bsr	B_IsZero
	beq.s	.x
	bsr	Boosts
.x:	movem.l	(sp)+,d0-d3/a0-a1
	rts

; RevValue: d0 = revenue level -> (a0) = 100 x city x (100+10 L)% x 2^(L/10)
RevValue:
	movem.l	d0-d2,-(sp)
	move.w	d0,d2
	bsr	CityMultL
	bsr	B_Set
	moveq	#100,d0
	bsr	B_MulW
	move.w	d2,d0
	mulu	#10,d0
	add.w	#100,d0
	bsr	B_Pct
	moveq	#0,d0
	move.w	d2,d0
	divu	#10,d0
	bsr	B_Shl
	movem.l	(sp)+,d0-d2
	rts

; CoffeeValue: d0 = coffee level -> (a0) = L x 10 x city x 2^(L/10) (a second)
CoffeeValue:
	movem.l	d0-d2,-(sp)
	move.w	d0,d2
	bsr	CityMultL
	bsr	B_Set
	move.w	d2,d0
	mulu	#10,d0
	bsr	B_MulW
	moveq	#0,d0
	move.w	d2,d0
	divu	#10,d0
	bsr	B_Shl
	movem.l	(sp)+,d0-d2
	rts

; KioskValue: d0 = kiosk level -> (a0) = coins a second (0 / 40 / 120 /
; 300 x city)
KioskValue:
	movem.l	d0-d1,-(sp)
	add.w	d0,d0
	move.w	.pay(pc,d0.w),d1
	bsr	CityMultL
	bsr	B_Set
	move.w	d1,d0
	bsr	B_MulW
	movem.l	(sp)+,d0-d1
	rts
.pay:	dc.w	0,40,120,300,300

; Boosts: (a0) x the station master (x1.5), the golden ticket (x2) and
; the income boost (x2)
Boosts:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	a0,a1
	moveq	#3,d0
	bsr	HasCrew
	beq.s	.nm
	move.l	a1,a0
	move.w	#150,d0
	bsr	B_Pct
.nm:	move.l	a1,a0
	move.w	City,d0
	add.w	d0,d0
	lea	Golden,a0
	tst.w	(a0,d0.w)
	move.l	a1,a0
	beq.s	.ng
	moveq	#1,d0
	bsr	B_Shl
.ng:	tst.w	IncTimer
	beq.s	.nb
	moveq	#1,d0
	bsr	B_Shl
.nb:	move.w	Raven,d0			; Ravenmoor tickets: +10 % each
	beq.s	.x
	cmp.w	#3000,d0
	bls.s	.r
	move.w	#3000,d0
.r:	mulu	#10,d0
	add.w	#100,d0
	move.l	a1,a0
	bsr	B_Pct
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts

;---------------------------------------------------------------------
; Upgrade prices: base x city x growth^level.  CostCache keeps the price
; of the next level of every upgrade of the current city.
;---------------------------------------------------------------------
; UpgInfo: d0 = upgrade -> a1 = its UpgTab entry
UpgInfo:
	move.l	d0,-(sp)
	mulu	#UG_SIZE,d0
	lea	UpgTab,a1
	add.w	d0,a1
	move.l	(sp)+,d0
	rts

; MaxLevel: d0 = upgrade -> d1 = its highest level (lower in the demo)
MaxLevel:
	move.l	a1,-(sp)
	bsr	UpgInfo
	move.w	UG_MAX(a1),d1
	ifne	DEMO
	cmp.w	#DEMOMAX,d1
	bls.s	.x
	move.w	#DEMOMAX,d1
.x:
	endc
	move.l	(sp)+,a1
	rts

; CostOf: d0 = upgrade, d1 = level -> (a0) = the price of that level
CostOf:
	movem.l	d0-d3/a1,-(sp)
	move.w	d1,d3
	bsr	UpgInfo
	move.w	UG_GROW(a1),d2
	move.l	UG_BASE(a1),d0
	bsr	B_Set
	bsr	CityMultL
	bsr	B_MulL
	bra.s	.n
.l:	move.w	d2,d0
	bsr	B_Pct
.n:	dbf	d3,.l
	movem.l	(sp)+,d0-d3/a1
	rts

; CalcCosts: CostCache for every upgrade of the current city
CalcCosts:
	movem.l	d0-d2/a0,-(sp)
	moveq	#0,d2
.l:	lea	CostCache,a0
	move.w	d2,d0
	lsl.w	#3,d0
	add.w	d0,a0
	move.w	d2,d0
	bsr	GetLevel
	move.w	d0,d1
	move.w	d2,d0
	bsr	CostOf
	addq.w	#1,d2
	cmp.w	#NUPGX,d2
	bne.s	.l
	movem.l	(sp)+,d0-d2/a0
	rts

; BuyCount: d0 = upgrade -> d1 = levels to buy now (BuyMode x1 / x10 /
; max), BuySum = their price (0 levels: the price of one, can't afford)
BuyCount:
	movem.l	d0/d2-d5/a0-a1,-(sp)
	move.w	d0,d5
	bsr	MaxLevel
	move.w	d1,d4				; the top
	move.w	d5,d0
	bsr	GetLevel
	move.w	d0,d3				; the level now
	lea	BuyTmp,a0
	lea	CostCache,a1
	move.w	d5,d0
	lsl.w	#3,d0
	add.w	d0,a1
	bsr	B_Copy				; the price of the next one
	lea	BuySum,a0
	bsr	B_Clr
	moveq	#0,d2				; bought
	move.w	BuyMode,d1			; 0: 1, 1: 10, 2: max (100)
	moveq	#1,d0
	tst.w	d1
	beq.s	.n
	moveq	#10,d0
	cmp.w	#1,d1
	beq.s	.n
	moveq	#100,d0
.n:	move.w	d0,-(sp)
.l:	cmp.w	d4,d3
	bhs.s	.e				; at the top
	cmp.w	(sp),d2
	bhs.s	.e
	; can we pay one more?
	lea	BuySum,a0
	lea	BuyTmp,a1
	bsr	B_Add
	lea	CoinsTmp,a1
	bsr	CurCoins
	lea	BuySum,a0
	bsr	B_Cmp
	bgt.s	.no
	addq.w	#1,d2
	addq.w	#1,d3
	move.w	d5,d0
	bsr	UpgInfo
	move.w	UG_GROW(a1),d0
	lea	BuyTmp,a0
	bsr	B_Pct
	bra.s	.l
.no:	lea	BuyTmp,a1			; (take the last one off again)
	lea	BuySum,a0
	bsr	B_Sub
.e:	addq.l	#2,sp
	move.w	d2,d1
	bne.s	.x
	lea	BuySum,a0			; none: show the price of one
	lea	CostCache,a1
	move.w	d5,d0
	lsl.w	#3,d0
	add.w	d0,a1
	bsr	B_Copy
.x:	movem.l	(sp)+,d0/d2-d5/a0-a1
	rts

; CurCoins: (a1) = a copy of the coins of the current city
CurCoins:
	movem.l	d0/a0,-(sp)
	bsr	CoinsPtr
	move.l	(a0),(a1)
	move.l	4(a0),4(a1)
	movem.l	(sp)+,d0/a0
	rts

; CoinsPtr: a0 -> the coins of the current city
CoinsPtr:
	move.l	d0,-(sp)
	move.w	City,d0
	lsl.w	#3,d0
	lea	Coins,a0
	add.w	d0,a0
	move.l	(sp)+,d0
	rts

; BuyUpgrade: d0 = upgrade -> d0 = levels bought (0: not enough coins / top)
BuyUpgrade:
	movem.l	d1-d3/a0-a1,-(sp)
	move.w	d0,d3
	bsr	BuyCount
	tst.w	d1
	beq	.no
	bsr	CoinsPtr
	lea	BuySum,a1
	bsr	B_Sub
	move.w	d3,d0
	bsr	LevelAddr
	add.w	d1,(a0)
	move.w	d1,-(sp)
	lea	CostCache,a0			; the next price: BuyCount left it in
	move.w	d3,d0				; BuyTmp (no full CalcCosts: smooth)
	lsl.w	#3,d0
	add.w	d0,a0
	lea	BuyTmp,a1
	bsr	B_Copy
	bsr	RecalcStats
	moveq	#SFX_BUY,d0
	bsr	PlaySfx
	move.w	(sp),d1
	bsr	BuyFeedback
	cmp.w	#U_SPAWN,d3			; more people in the hall?
	bne.s	.nsp
	move.w	d3,d0
	bsr	GetLevel
	move.w	d0,d2
	sub.w	(sp),d2				; the level before
	ext.l	d0
	divu	#15,d0
	ext.l	d2
	divu	#15,d2
	cmp.w	d0,d2
	beq.s	.nsp
	move.w	#2,StationDirty
.nsp:	cmp.w	#U_LINE,d3			; V0.4: things you can see
	blo.s	.nex
	move.w	#2,StationDirty
.nex:	cmp.w	#U_DESKS,d3			; a new desk: the station changes
	beq.s	.st
	cmp.w	#U_COFFEE,d3
	bne.s	.ns
.st:	move.w	#1,StationDirty
.ns:	move.w	(sp)+,d0
	move.w	#1,TopDirty
	bra.s	.x
.no:	moveq	#SFX_BUZZ,d0
	bsr	PlaySfx
	moveq	#0,d0
.x:	movem.l	(sp)+,d1-d3/a0-a1
	rts

;---------------------------------------------------------------------
; Earn: (a1) coins earned -> the city's coins, the lifetime total, the
; income counter
;---------------------------------------------------------------------
Earn:
	movem.l	d0/a0,-(sp)
	bsr	CoinsPtr
	bsr	B_Add
	lea	Lifetime,a0
	bsr	B_Add
	move.w	BIdx,d0
	lsl.w	#3,d0
	lea	Buckets,a0
	add.w	d0,a0
	bsr	B_Add
	move.w	#1,TopDirty
	movem.l	(sp)+,d0/a0
	rts

;---------------------------------------------------------------------
; SimStep: one step of the station (a frame of game time)
;---------------------------------------------------------------------
SimStep:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.w	CoinCool
	beq.s	.cc
	subq.w	#1,CoinCool
.cc:	tst.w	PopCool
	beq.s	.pc
	subq.w	#1,PopCool
.pc:	bsr	Spawn
	bsr	Servers_
	bsr	TrainsStep
	bsr	Board
	bsr	MovePass
	; the coffee machine pays every second
	addq.w	#1,CoffeeTick
	cmp.w	#FPS,CoffeeTick
	blo.s	.nc
	clr.w	CoffeeTick
	lea	CoffeeVal,a0
	bsr	B_IsZero
	beq.s	.nc
	lea	CoffeeVal,a1
	bsr	Earn
.nc:	; the income counter: 12 buckets of 5 seconds
	addq.w	#1,BTimer
	cmp.w	#FPS*5,BTimer
	blo.s	.nb
	clr.w	BTimer
	addq.w	#1,BIdx
	cmp.w	#12,BIdx
	blo.s	.b1
	clr.w	BIdx
.b1:	move.w	BIdx,d0
	lsl.w	#3,d0
	lea	Buckets,a0
	add.w	d0,a0
	bsr	B_Clr
	bsr	SumIncome
.nb:	; the coin bag
	bsr	BagStep
	bsr	EventStep			; V0.4b: things happen
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; SumIncome: IncomeMin = the 12 buckets
SumIncome:
	movem.l	d0/a0-a1,-(sp)
	lea	IncomeMin,a0
	bsr	B_Clr
	lea	Buckets,a1
	moveq	#11,d0
.l:	bsr	B_Add
	addq.l	#8,a1
	dbf	d0,.l
	move.w	#1,TopDirty
	movem.l	(sp)+,d0/a0-a1
	rts

;---------------------------------------------------------------------
; Spawn: a new passenger walks in through the entrance
;---------------------------------------------------------------------
Spawn:
	subq.w	#1,SpawnTimer
	bgt.s	.x
	move.w	SpawnT,d0			; (rush hour, school trip: faster)
	bsr	EvSpawnTime
	move.w	d0,SpawnTimer
	cmp.w	#MAXP,NPass
	bhs.s	.x
	bsr	BestDesk
	tst.w	d0
	bmi.s	.x
	move.w	d0,d2
	; a free passenger
	lea	Pass,a0
	moveq	#MAXP-1,d1
.f:	tst.w	P_STATE(a0)
	beq.s	.got
	lea	P_SIZE(a0),a0
	dbf	d1,.f
	bra.s	.x
.got:	addq.w	#1,NPass
	moveq	#24,d0
	bsr	RandRange
	add.w	#17,d0
	lsl.w	#4,d0
	move.w	d0,P_X(a0)
	move.w	#158*16,P_Y(a0)
	moveq	#8,d0
	bsr	RandRange
	move.w	d0,P_COL(a0)			; the look (sprite 0-7)
	cmp.w	#EV_SCHOOL,EvKind		; a school class: yellow shirts
	bne.s	.ns
	move.w	#5,P_COL(a0)
.ns:
	bsr	SpecialGuest
	move.w	d2,d0
	bsr	JoinQueue
.x:	rts

; BestDesk -> d0 = the open desk with the shortest queue (-1: all full)
BestDesk:
	movem.l	d1-d3/a0,-(sp)
	moveq	#-1,d0
	move.w	#QMAX,d3			; the best length so far (must be less)
	lea	Servers,a0
	moveq	#0,d1
.l:	cmp.w	NDesks,d1
	bhs.s	.x
	move.w	SV_N(a0),d2
	cmp.w	d3,d2
	bhs.s	.n
	move.w	d2,d3
	move.w	d1,d0
.n:	lea	SV_SIZE(a0),a0
	addq.w	#1,d1
	bra.s	.l
.x:	movem.l	(sp)+,d1-d3/a0
	rts

; ServerPtr: d0 = server -> a1
ServerPtr:
	move.l	d0,-(sp)
	lsl.w	#4,d0
	lea	Servers,a1
	add.w	d0,a1
	move.l	(sp)+,d0
	rts

; JoinQueue: a0 = passenger, d0 = server: to the end of its queue
JoinQueue:
	movem.l	d0-d1/a1,-(sp)
	move.w	#PS_QUEUE,P_STATE(a0)
	move.w	d0,P_SRV(a0)
	bsr	ServerPtr
	move.w	SV_N(a1),d1
	move.w	d1,P_POS(a0)
	addq.w	#1,SV_N(a1)
	tst.w	d1
	bne.s	.n
	move.l	a0,d0
	sub.l	#Pass,d0
	divu	#P_SIZE,d0
	move.w	d0,SV_HEAD(a1)
.n:	bsr	QueueTarget
	movem.l	(sp)+,d0-d1/a1
	rts

; QueueTarget: a0 = passenger, a1 = its server: walk to its place
QueueTarget:
	movem.l	d0-d1,-(sp)
	move.w	P_POS(a0),d0
	move.w	d0,d1
	muls	SV_DX(a1),d0
	add.w	SV_X(a1),d0
	move.w	d0,P_TX(a0)
	muls	SV_DY(a1),d1
	add.w	SV_Y(a1),d1
	move.w	d1,P_TY(a0)
	movem.l	(sp)+,d0-d1
	rts

; Arrived: a0 = passenger -> eq when it stands on its target
Arrived:
	move.l	d0,-(sp)
	move.w	P_TX(a0),d0
	lsl.w	#4,d0
	cmp.w	P_X(a0),d0
	bne.s	.x
	move.w	P_TY(a0),d0
	lsl.w	#4,d0
	cmp.w	P_Y(a0),d0
.x:	movem.l	(sp)+,d0			; (keeps the flags)
	rts

; PassPtr: d0 = passenger number -> a0
PassPtr:
	move.l	d0,-(sp)
	and.l	#$ffff,d0
	lsl.l	#5,d0				; (P_SIZE = 32)
	lea	Pass,a0
	add.l	d0,a0
	move.l	(sp)+,d0
	rts

;---------------------------------------------------------------------
; Servers_: every desk, gate and door serves the first of its queue
;---------------------------------------------------------------------
Servers_:
	moveq	#0,d7
	lea	Servers,a1
.l:	cmp.w	#EV_GATE,EvKind			; V0.4b: a broken gate stops
	bne.s	.ok
	cmp.w	EvGate,d7
	beq.s	.n
.ok:	move.w	SV_HEAD(a1),d0
	bmi.s	.n
	bsr	PassPtr
	tst.w	SV_ON(a1)
	bne.s	.on
	bsr	Arrived
	bne.s	.n
	move.w	#1,SV_ON(a1)
	move.w	d7,d0
	bsr	ServiceTime
	move.w	d0,SV_TIMER(a1)
.on:	tst.w	SV_TIMER(a1)
	beq.s	.done
	subq.w	#1,SV_TIMER(a1)
	bne.s	.n
.done:	move.w	d7,d0
	bsr	ServiceDone			; a0 = the passenger -> d0 = 1 ok
	tst.w	d0
	beq.s	.n				; can't go on yet: try again next step
	move.w	d7,d0
	bsr	LeaveQueue
.n:	lea	SV_SIZE(a1),a1
	addq.w	#1,d7
	cmp.w	#NSRV,d7
	bne.s	.l
	rts

; ServiceTime: d0 = server -> d0 frames
ServiceTime:
	cmp.w	#4,d0
	bhs.s	.g
	move.w	TicketT,d0
	rts
.g:	cmp.w	#6,d0
	bhs.s	.d
	move.w	GateT,d0
	rts
.d:	move.w	SeatT,d0
	rts

; ServiceDone: d0 = server, a0 = its first passenger -> d0 = 1 when the
; passenger could go on
ServiceDone:
	movem.l	d1-d7/a0-a6,-(sp)
	cmp.w	#4,d0
	bhs.s	.gate
	; ticket bought: to the gate with the shortest queue
	bsr	BestGate
	tst.w	d0
	bmi.s	.no
	bsr	JoinQueue
	bra	.ok
.gate:	cmp.w	#6,d0
	bhs.s	.door
	; through the gate: a spot on the platform, over the bridge
	move.w	d0,d2
	lea	PlatSpot,a1
	moveq	#0,d1
.s:	tst.w	(a1)
	bmi.s	.free
	addq.l	#2,a1
	addq.w	#1,d1
	cmp.w	#NSPOT,d1
	bne.s	.s
	bra.s	.no
.free:	move.l	a0,d0
	sub.l	#Pass,d0
	divu	#P_SIZE,d0
	move.w	d0,(a1)
	move.w	d1,P_SPOT(a0)
	addq.w	#1,NWait
	move.w	#PS_PATH,P_STATE(a0)
	move.w	#-1,P_SRV(a0)
	lea	PathGate1,a1
	cmp.w	#4,d2
	beq.s	.p1
	lea	PathGate2,a1
.p1:	move.w	(a1)+,P_TX(a0)
	move.w	(a1)+,P_TY(a0)
	move.l	a1,P_WP(a0)
	bra.s	.ok
.door:	; on the train: a seat, coins
	sub.w	#6,d0
	bsr	TakeSeat
	bra.s	.ok
.no:	moveq	#0,d0
	bra.s	.x
.ok:	moveq	#1,d0
.x:	movem.l	(sp)+,d1-d7/a0-a6
	rts

; BestGate -> d0 = 4 or 5, the gate with the shortest queue (-1: full)
BestGate:
	movem.l	d1/a1,-(sp)
	moveq	#4,d0
	bsr	ServerPtr
	move.w	SV_N(a1),d1
	cmp.w	SV_N+SV_SIZE(a1),d1
	bls.s	.g
	moveq	#5,d0
	move.w	SV_N+SV_SIZE(a1),d1
.g:	cmp.w	#QMAX,d1
	blo.s	.x
	moveq	#-1,d0
.x:	movem.l	(sp)+,d1/a1
	rts

; LeaveQueue: d0 = server: the first one has gone, the rest move up
LeaveQueue:
	movem.l	d0-d3/a0-a1,-(sp)
	move.w	d0,d2
	bsr	ServerPtr
	subq.w	#1,SV_N(a1)
	clr.w	SV_ON(a1)
	clr.w	SV_TIMER(a1)
	move.w	#-1,SV_HEAD(a1)
	lea	Pass,a0
	moveq	#0,d3
.l:	cmp.w	#PS_QUEUE,P_STATE(a0)
	bne.s	.n
	cmp.w	P_SRV(a0),d2
	bne.s	.n
	subq.w	#1,P_POS(a0)
	bne.s	.t
	move.w	d3,SV_HEAD(a1)
.t:	bsr	QueueTarget
.n:	lea	P_SIZE(a0),a0
	addq.w	#1,d3
	cmp.w	#MAXP,d3
	bne.s	.l
	movem.l	(sp)+,d0-d3/a0-a1
	rts

;---------------------------------------------------------------------
; TakeSeat: d0 = train, a0 = the passenger: it sits down and pays
;---------------------------------------------------------------------
TakeSeat:
	movem.l	d0-d4/a0-a2,-(sp)
	move.w	d0,d4
	clr.w	P_STATE(a0)
	subq.w	#1,NPass
	cmp.w	#SPR_STRONKIE,P_COL(a0)
	bne.s	.ns
	bsr	StronkieBoards
.ns:
	addq.l	#1,TotalPass
	lea	Trains,a2
	mulu	#TR_SIZE,d0
	add.w	d0,a2
	move.w	TR_FILLED(a2),d3		; the seat
	addq.w	#1,TR_FILLED(a2)
	or.w	#4,TR_DIRTY(a2)			; the train with one more seat taken
	move.w	#TRK0X+16,d0			; the coins pop up on its nose
	tst.w	d4
	beq.s	.t0
	move.w	#TRK1X+16,d0
.t0:	move.w	#DOCKY+1,d1
	; the coins
	lea	PassValue,a1
	bsr	Earn
	bsr	AddPopup
	bsr	CoinSfx
.x:	movem.l	(sp)+,d0-d4/a0-a2
	rts

; SeatXY: d0 = train, d1 = seat -> d0, d1 its top left pixel
SeatXY:
	movem.l	d2/a0,-(sp)
	lea	Trains,a0
	move.w	d0,d2
	mulu	#TR_SIZE,d2
	add.w	d2,a0
	move.w	#TRK0X,d2
	tst.w	d0
	beq.s	.t
	move.w	#TRK1X,d2
.t:	and.l	#$ffff,d1
	divu	#3,d1				; row : column
	move.w	d1,d0				; row
	swap	d1				; column
	mulu	#ROWH,d1
	add.w	d2,d1
	addq.w	#6,d1				; x
	mulu	#ROWH,d0
	add.w	TR_Y(a0),d0
	add.w	#NOSEH+1,d0			; y
	exg	d0,d1
	movem.l	(sp)+,d2/a0
	rts

;---------------------------------------------------------------------
; TrainsStep: arrive, board, leave
;---------------------------------------------------------------------
TrainsStep:
	moveq	#0,d7
	lea	Trains,a2
.l:	move.w	TR_STATE(a2),d0
	add.w	d0,d0
	move.w	.tab(pc,d0.w),d0
	jsr	.tab(pc,d0.w)
	lea	TR_SIZE(a2),a2
	addq.w	#1,d7
	cmp.w	#2,d7
	bne.s	.l
	rts
.tab:	dc.w	TrAway-.tab,TrArrive-.tab,TrBoard-.tab,TrLeave-.tab

TrAway:	tst.w	d7				; V0.4: platform 2 needs the second line
	beq.s	.l1
	moveq	#U_LINE,d0
	bsr	GetLevel
	tst.w	d0
	bne.s	.l1
	move.w	#FPS*2,TR_TIMER(a2)		; (comes 2 s after it is bought)
	rts
.l1:	cmp.w	#EV_SIGNAL,EvKind		; V0.4b: no train while the signal is red
	beq.s	.x
	subq.w	#1,TR_TIMER(a2)
	bgt.s	.x
	; a new train: as many seats as the station has now
	move.w	Seats,d0
	move.w	d0,TR_SEATS(a2)
	ext.l	d0
	divu	#3,d0
	move.w	d0,TR_ROWS(a2)
	mulu	#ROWH,d0
	add.w	#NOSEH+TAILH,d0			; the height
	move.w	#TRCLIP-2,d1
	sub.w	d0,d1
	move.w	d1,TR_Y(a2)
	lsl.w	#4,d1
	move.w	d1,TR_YF(a2)
	clr.w	TR_FILLED(a2)
	move.w	#1,TR_STATE(a2)
	or.w	#4,TR_DIRTY(a2)
.x:	rts

TrArrive:
	move.w	#DOCKY*16,d0
	sub.w	TR_YF(a2),d0
	asr.w	#3,d0
	cmp.w	#6,d0
	bge.s	.m
	moveq	#6,d0
.m:	add.w	d0,TR_YF(a2)
	cmp.w	#DOCKY*16,TR_YF(a2)
	blt.s	.mv
	move.w	#DOCKY*16,TR_YF(a2)
	move.w	#2,TR_STATE(a2)
	move.w	#FPS*30,TR_TIMER(a2)
	; the door of this train: half way down
	move.w	TR_ROWS(a2),d0
	mulu	#ROWH,d0
	lsr.w	#1,d0
	add.w	#DOCKY+NOSEH,d0
	move.w	d7,d1
	addq.w	#6,d1
	lsl.w	#4,d1
	lea	Servers,a0
	move.w	d0,SV_Y(a0,d1.w)
	moveq	#SFX_BRAKE,d0			; V0.4: the brakes squeal
	bsr	TrainSfx
.mv:	move.w	TR_YF(a2),d0
	asr.w	#4,d0
	cmp.w	TR_Y(a2),d0
	beq.s	.x
	move.w	d0,TR_Y(a2)
	or.w	#4,TR_DIRTY(a2)
.x:	rts

TrBoard:
	tst.w	TR_TIMER(a2)
	beq.s	.t0
	subq.w	#1,TR_TIMER(a2)
.t0:	move.w	d7,d0
	addq.w	#6,d0
	bsr	ServerPtr
	tst.w	SV_N(a1)
	bne.s	.x				; someone is still getting on
	move.w	TR_FILLED(a2),d0
	cmp.w	TR_SEATS(a2),d0
	bhs.s	.go				; full
	tst.w	TR_TIMER(a2)
	bne.s	.x
.go:	cmp.w	#EV_SIGNAL,EvKind		; V0.4b: the signal is red
	beq.s	.x
	move.w	#3,TR_STATE(a2)
	move.w	#4,TR_VEL(a2)
	moveq	#SFX_WHISTLE,d0			; V0.4: the whistle, the doors, off
	bsr	TrainSfx
	moveq	#SFX_DOORS,d0
	bsr	AmbQueue
	moveq	#SFX_TOOT,d0
	bsr	AmbQueue
.x:	rts

TrLeave:
	move.w	TR_VEL(a2),d0
	add.w	d0,TR_YF(a2)
	cmp.w	#64,d0
	bge.s	.v
	addq.w	#1,TR_VEL(a2)
.v:	move.w	TR_YF(a2),d0
	asr.w	#4,d0
	move.w	d0,TR_Y(a2)
	or.w	#4,TR_DIRTY(a2)
	cmp.w	#MAPB,d0
	blt.s	.x
	clr.w	TR_STATE(a2)
	move.w	#FPS,TR_TIMER(a2)		; the next one in 1 s
.x:	rts

; TrainSfx: d0 = sound, only when the station is on the screen
TrainSfx:
	tst.w	ShowMap
	beq.s	.x
	tst.w	SfxOn
	beq.s	.x
	bsr	PlaySfx
.x:	rts

;---------------------------------------------------------------------
; V0.4: the sounds of the station - the crowd murmurs (louder with more
; people), now and then an announcement, the train sounds one after the
; other.  All on the effects channel, only while it is free.
;---------------------------------------------------------------------
; AmbQueue: d0 = an effect to play when the channel is free (2 at most)
AmbQueue:
	tst.w	ShowMap
	beq.s	.x
	cmp.w	#2,AmbQN
	bhs.s	.x
	move.l	a0,-(sp)
	lea	AmbQ,a0
	add.w	AmbQN,a0
	add.w	AmbQN,a0
	move.w	d0,(a0)
	addq.w	#1,AmbQN
	move.l	(sp)+,a0
.x:	rts

; AmbTick: every frame while the station is on screen
AmbTick:
	movem.l	d0-d1/a0/a5,-(sp)
	tst.w	AmbPA
	beq.s	.p
	subq.w	#1,AmbPA
.p:	tst.w	SfxOn
	beq	.x
	tst.w	ShowMap
	beq	.x
	tst.w	SfxTicks			; the channel is busy
	bne.s	.x
	tst.w	AmbQN
	beq.s	.nq
	move.w	AmbQ,d0				; the next train sound
	move.w	AmbQ+2,AmbQ
	subq.w	#1,AmbQN
	bsr	PlaySfx
	bra.s	.x
.nq:	tst.w	AmbPA
	bne.s	.mur
	move.w	#FPS*30,d0			; an announcement every 40-70 s
	bsr	RandRange
	add.w	#FPS*40,d0
	move.w	d0,AmbPA
	moveq	#SFX_PA,d0
	bsr	PlaySfx
	bra.s	.x
.mur:	move.w	NPass,d1			; the crowd
	beq.s	.x
	moveq	#SFX_MURMUR,d0
	bsr	PlaySfx
	addq.w	#1,SndLock
	lsr.w	#2,d1
	addq.w	#4,d1
	cmp.w	#14,d1
	bls.s	.v
	moveq	#14,d1
.v:	move.w	d1,SfxVol
	lea	CUSTOM,a5
	bsr	SfxVolumes
	subq.w	#1,SndLock
.x:	movem.l	(sp)+,d0-d1/a0/a5
	rts

;---------------------------------------------------------------------
; Board: a boarding train calls the waiting passengers to its door
; (the first one who came, two at a time)
;---------------------------------------------------------------------
Board:
	moveq	#0,d7
	lea	Trains,a2
.l:	cmp.w	#2,TR_STATE(a2)
	bne.s	.n
	cmp.w	#FPS,TR_TIMER(a2)		; leaving soon: nobody more
	blo.s	.n
	move.w	d7,d0
	addq.w	#6,d0
	bsr	ServerPtr
	move.w	SV_N(a1),d1
	cmp.w	#2,d1
	bhs.s	.n
	add.w	TR_FILLED(a2),d1
	cmp.w	TR_SEATS(a2),d1
	bhs.s	.n
	bsr	FirstWaiting			; -> a0 or 0
	move.l	a0,d1
	beq.s	.n
	move.w	P_SPOT(a0),d1
	add.w	d1,d1
	lea	PlatSpot,a3
	move.w	#-1,(a3,d1.w)
	subq.w	#1,NWait
	move.w	d7,d0
	addq.w	#6,d0
	bsr	JoinQueue
.n:	lea	TR_SIZE(a2),a2
	addq.w	#1,d7
	cmp.w	#2,d7
	bne.s	.l
	rts

; FirstWaiting -> a0 = the waiting passenger who came first (0: none)
FirstWaiting:
	movem.l	d0-d2/a1,-(sp)
	sub.l	a0,a0
	move.w	#$7fff,d2
	lea	Pass,a1
	moveq	#MAXP-1,d1
.l:	cmp.w	#PS_WAIT,P_STATE(a1)
	bne.s	.n
	move.w	P_ORDER(a1),d0
	sub.w	OrderNow,d0			; (oldest = most negative)
	cmp.w	d2,d0
	bge.s	.n
	move.w	d0,d2
	move.l	a1,a0
.n:	lea	P_SIZE(a1),a1
	dbf	d1,.l
	movem.l	(sp)+,d0-d2/a1
	rts

;---------------------------------------------------------------------
; MovePass: everybody walks to their target (x first, then y)
;---------------------------------------------------------------------
MovePass:
	lea	Pass,a0
	moveq	#MAXP-1,d7
	move.w	WalkSpd,d6
.l:	move.w	P_STATE(a0),d5
	beq	.n
	move.w	P_TX(a0),d0
	lsl.w	#4,d0
	sub.w	P_X(a0),d0
	beq.s	.y
	bpl.s	.xp
	neg.w	d0
	cmp.w	d6,d0
	ble.s	.xm
	move.w	d6,d0
.xm:	sub.w	d0,P_X(a0)
	bra	.n
.xp:	cmp.w	d6,d0
	ble.s	.xa
	move.w	d6,d0
.xa:	add.w	d0,P_X(a0)
	bra	.n
.y:	move.w	P_TY(a0),d0
	lsl.w	#4,d0
	sub.w	P_Y(a0),d0
	beq.s	.at
	bpl.s	.yp
	neg.w	d0
	cmp.w	d6,d0
	ble.s	.ym
	move.w	d6,d0
.ym:	sub.w	d0,P_Y(a0)
	bra.s	.n
.yp:	cmp.w	d6,d0
	ble.s	.ya
	move.w	d6,d0
.ya:	add.w	d0,P_Y(a0)
	bra.s	.n
.at:	; on the target: the path goes on
	cmp.w	#PS_PATH,d5
	bne.s	.n
	move.l	P_WP(a0),d0
	beq.s	.spot
	move.l	d0,a1
	move.w	(a1)+,d0
	bmi.s	.last
	move.w	d0,P_TX(a0)
	move.w	(a1)+,P_TY(a0)
	move.l	a1,P_WP(a0)
	bra.s	.n
.last:	clr.l	P_WP(a0)			; and now to its own spot
	move.w	P_SPOT(a0),d0
	moveq	#0,d1
	lsr.w	#1,d0				; row, column in X
	addx.w	d1,d1
	lsl.w	#3,d1
	add.w	#268,d1
	move.w	d1,P_TX(a0)
	lsl.w	#3,d0
	add.w	#48,d0
	move.w	d0,P_TY(a0)
	bra.s	.n
.spot:	move.w	#PS_WAIT,P_STATE(a0)
	move.w	OrderNow,P_ORDER(a0)
	addq.w	#1,OrderNow
.n:	lea	P_SIZE(a0),a0
	dbf	d7,.l
	rts

;---------------------------------------------------------------------
; The coin bag: now and then a bag of coins lies on the floor - click it
;---------------------------------------------------------------------
BagStep:
	tst.w	BagOn
	bne.s	.on
	subq.w	#1,BagTimer
	bgt	.x
	move.w	#140,d0				; somewhere on the floor
	bsr	RandRange
	add.w	#24,d0
	move.w	d0,BagX
	moveq	#70,d0
	bsr	RandRange
	add.w	#64,d0
	move.w	d0,BagY
	move.w	#1,BagOn
	move.w	#FPS*10,BagTimer
	clr.w	BagKind
	moveq	#3,d0				; one in three: a ghost from Ghost Zappers
	bsr	RandRange
	tst.w	d0
	bne	.x
	move.w	#1,BagKind
	move.w	#1,BagDX
	lea	TxtGhostIn,a0
	bsr	ShowToast
	rts
.on:	subq.w	#1,BagTimer
	beq	.gone
	tst.w	BagKind
	beq	.bag
	cmp.w	#3,BagKind			; V0.4b: the lost suitcase waits
	beq	.x
	cmp.w	#2,BagKind			; V0.4b: the pickpocket runs
	bne.s	.ghost
	addq.w	#2,BagX
	move.w	BagTimer,d0
	lsr.w	#3,d0
	and.w	#7,d0
	move.l	a0,-(sp)
	lea	.bob(pc),a0
	move.b	(a0,d0.w),d0
	move.l	(sp)+,a0
	ext.w	d0
	add.w	d0,BagY
	cmp.w	#176,BagX
	blo	.x
	clr.w	BagOn				; got away
	move.w	#FPS*45,BagTimer
	lea	TxtEvAway,a0
	bsr	ShowToast
	rts
.ghost:	; the ghost floats around the hall
	move.w	BagTimer,d0
	and.w	#1,d0
	bne	.x
	move.w	BagDX,d0
	add.w	d0,BagX
	cmp.w	#20,BagX
	bgt.s	.g1
	move.w	#1,BagDX
.g1:	cmp.w	#172,BagX
	blt.s	.g2
	move.w	#-1,BagDX
.g2:	move.w	BagTimer,d0
	lsr.w	#4,d0
	and.w	#7,d0
	move.b	.bob(pc,d0.w),d0
	ext.w	d0
	add.w	d0,BagY
	cmp.w	#62,BagY
	bge.s	.g3
	move.w	#62,BagY
.g3:	cmp.w	#150,BagY
	ble.s	.x
	move.w	#150,BagY
	rts
.bob:	dc.b	0,-1,0,-1,0,1,0,1
.bag:
	tst.w	BagKind				; (ghosts need you to zap them)
	bne.s	.x
	moveq	#0,d0				; the porter picks it up after 2 s
	bsr	HasCrew
	beq.s	.x
	cmp.w	#FPS*8,BagTimer
	bhi.s	.x
	bsr	CollectBag
	rts
.gone:	clr.w	BagOn
	move.w	#FPS*45,d0
	bsr	RandRange
	add.w	#FPS*45,d0
	move.w	d0,BagTimer
.x:	rts

; CollectBag: the bag is worth half a minute of income (at least 20 passengers)
CollectBag:
	movem.l	d0-d1/a0-a1,-(sp)
	clr.w	BagOn
	move.w	#FPS*60,BagTimer
	lea	BagVal,a0
	lea	IncomeMin,a1
	bsr	B_Copy
	moveq	#1,d0
	bsr	B_Shl				; (x2 then /4 = a half)
	moveq	#4,d0
	bsr	B_DivW
	lea	BagTmp,a0
	lea	PassValue,a1
	bsr	B_Copy
	moveq	#20,d0
	bsr	B_MulW
	lea	BagVal,a1
	bsr	B_Cmp
	ble.s	.k
	lea	BagVal,a0			; take the bigger one
	lea	BagTmp,a1
	bsr	B_Copy
.k:	move.w	BagKind,d0
	beq.s	.kb
	cmp.w	#3,d0				; V0.4b: the suitcase: a gem now and then
	bne.s	.k2
	lea	TxtEvCaseOk,a0
	bsr	ShowToast
	moveq	#3,d0
	bsr	RandRange
	tst.w	d0
	bne.s	.kb
	addq.l	#1,Gems
	lea	TxtEvCaseGem,a0
	bsr	ShowToast
	bra.s	.kb
.k2:	lea	BagVal,a0			; a zapped ghost / caught thief: twice
	moveq	#1,d0
	bsr	B_Shl
	lea	TxtZapped,a0
	cmp.w	#2,BagKind
	bne.s	.k3
	lea	TxtEvCaught,a0
.k3:	bsr	ShowToast
.kb:	lea	BagVal,a1
	bsr	Earn
	move.w	BagX,d0
	move.w	BagY,d1
	sub.w	#10,d1
	bsr	AddPopup
	moveq	#SFX_PICKUP,d0
	tst.w	BagKind
	beq.s	.ps
	moveq	#SFX_WHOOSH,d0
.ps:	bsr	PlaySfx
	movem.l	(sp)+,d0-d1/a0-a1
	rts

;---------------------------------------------------------------------
; AddPopup: d0 x, d1 y, (a1) coins -> a "+940" floats up
;---------------------------------------------------------------------
AddPopup:					; d0 = the centre x, d1 y, (a1) coins
	movem.l	d0-d3/a0-a2,-(sp)
	tst.w	ShowMap
	beq	.x
	tst.w	PopCool				; not more than 2-3 a second
	bne	.x
	move.w	#20,PopCool
	; one already there (the same train)? then it shows the new coins
	lea	Pops,a2
	moveq	#NPOP-1,d2
.k:	tst.w	PO_LIFE(a2)
	beq.s	.kn
	cmp.w	PO_KEY(a2),d0
	bne.s	.kn
	move.w	PO_Y(a2),d3			; (a pixel up / down: drawn again)
	cmp.w	d3,d1
	bne.s	.got
	subq.w	#1,d1
	bra.s	.got
.kn:	lea	PO_SIZE(a2),a2
	dbf	d2,.k
	lea	Pops,a2
	moveq	#NPOP-1,d2
.f:	tst.w	PO_LIFE(a2)
	beq.s	.got
	lea	PO_SIZE(a2),a2
	dbf	d2,.f
	; all in use: take the oldest
	lea	Pops,a2
	move.w	#999,d3
	lea	Pops,a0
	moveq	#NPOP-1,d2
.o:	cmp.w	PO_LIFE(a0),d3
	bls.s	.on
	move.w	PO_LIFE(a0),d3
	move.l	a0,a2
.on:	lea	PO_SIZE(a0),a0
	dbf	d2,.o
.got:	move.w	#50,PO_LIFE(a2)
	move.w	d0,PO_KEY(a2)
	move.w	d1,PO_Y(a2)
	move.l	a1,a0
	lea	PO_TEXT(a2),a1
	move.b	#'+',(a1)+
	bsr	B_Fmt
	lea	PO_TEXT(a2),a0
	bsr	TextWidth
	move.w	d0,PO_W(a2)
	lsr.w	#1,d0
	move.w	PO_KEY(a2),d1
	sub.w	d0,d1				; centred
	bpl.s	.x0
	moveq	#0,d1
.x0:	move.w	d1,PO_X(a2)
	add.w	PO_W(a2),d1			; keep it on the station
	cmp.w	#318,d1
	bls.s	.x
	move.w	#318,d1
	sub.w	PO_W(a2),d1
	move.w	d1,PO_X(a2)
.x:	movem.l	(sp)+,d0-d3/a0-a2
	rts

;---------------------------------------------------------------------
; Tasks: goals that give gems
;---------------------------------------------------------------------
; TaskValue: a2 = task -> (TaskCur) its progress, d0 = 1 when done
TaskDone:
	movem.l	d1-d3/a0-a1,-(sp)
	lea	TaskCur,a0
	move.w	TK_TYPE(a2),d0
	bne.s	.n0
	move.l	TotalPass,d0
	bsr	B_Set
	bra.s	.cmp
.n0:	cmp.w	#T_EARN,d0
	bne.s	.n1
	lea	Lifetime,a1
	bsr	B_Copy
	bra.s	.cmp
.n1:	cmp.w	#T_LEVEL,d0
	bne.s	.n2
	; the highest level of that upgrade in any city
	moveq	#0,d1
	lea	Levels,a1
	move.w	TK_PARAM(a2),d2
	add.w	d2,d2
	moveq	#NCITY-1,d3
.lv:	cmp.w	(a1,d2.w),d1
	bhs.s	.lv1
	move.w	(a1,d2.w),d1
.lv1:	lea	NUPG*2(a1),a1
	dbf	d3,.lv
	moveq	#0,d0
	move.w	d1,d0
	bsr	B_Set
	bra.s	.cmp
.n2:	cmp.w	#T_CREW,d0
	bne.s	.n3
	bsr	CrewCount
	bsr	B_Set
	bra.s	.cmp
.n3:	moveq	#0,d0
	move.w	CitiesOpen,d0
	bsr	B_Set
.cmp:	lea	TK_TARGET(a2),a1
	bsr	B_Cmp
	blt.s	.no
	moveq	#1,d0
	bra.s	.x
.no:	moveq	#0,d0
.x:	movem.l	(sp)+,d1-d3/a0-a1
	rts

; CrewCount -> d0.l crew hired in all cities
CrewCount:
	movem.l	d1-d3/a0,-(sp)
	moveq	#0,d0
	lea	Crew,a0
	moveq	#NCITY-1,d1
.c:	move.w	(a0)+,d2
	moveq	#NCREW-1,d3
.b:	btst	d3,d2
	beq.s	.n
	addq.l	#1,d0
.n:	dbf	d3,.b
	dbf	d1,.c
	movem.l	(sp)+,d1-d3/a0
	rts

; CheckTasks: TasksReady = tasks that can be claimed
CheckTasks:
	movem.l	d0-d2/a2,-(sp)
	moveq	#0,d1
	moveq	#0,d2
	lea	TaskTab,a2
.l:	move.l	TasksDone,d0
	btst	d2,d0
	bne.s	.n
	bsr	TaskDone
	add.w	d0,d1
.n:	lea	TK_SIZE(a2),a2
	addq.w	#1,d2
	cmp.w	#NTASK,d2
	bne.s	.l
	cmp.w	TasksReady,d1
	beq.s	.x
	move.w	d1,TasksReady
	move.w	#1,TopDirty
	move.w	#1,TopBtnDirty
.x:	movem.l	(sp)+,d0-d2/a2
	rts

;---------------------------------------------------------------------
; Cities
;---------------------------------------------------------------------
; CheckCities: a new city opens when the lifetime coins are high enough
CheckCities:
	movem.l	d0/a0-a1,-(sp)
	ifeq	DEMO
	move.w	CitiesOpen,d0
	cmp.w	#NCITY,d0
	bhs.s	.x
	lsl.w	#3,d0
	lea	CityUnlock,a1
	add.w	d0,a1
	lea	Lifetime,a0
	bsr	B_Cmp
	blt.s	.x
	addq.w	#1,CitiesOpen
	move.w	#1,NewCity			; the main loop tells the player
	endc
.x:	movem.l	(sp)+,d0/a0-a1
	rts

;---------------------------------------------------------------------
; The Stronkie universe: Stronkie himself takes the train now and then
;---------------------------------------------------------------------
; SpecialGuest: a0 = a new passenger - sometimes it is Stronkie
SpecialGuest:
	move.l	d0,-(sp)
	tst.w	StronkieOn
	bne.s	.x
	moveq	#60,d0
	bsr	RandRange
	tst.w	d0
	bne.s	.x
	move.w	#SPR_STRONKIE,P_COL(a0)
	move.w	#1,StronkieOn
	move.l	a0,-(sp)
	lea	TxtStronkieIn,a0
	bsr	ShowToast
	move.l	(sp)+,a0
.x:	move.l	(sp)+,d0
	rts

; StronkieBoards: he pays ten fares and leaves a gem
StronkieBoards:
	movem.l	d0/a0-a1,-(sp)
	clr.w	StronkieOn
	addq.l	#1,Gems
	addq.w	#1,StronkieRides
	lea	BagTmp,a0
	lea	PassValue,a1
	bsr	B_Copy
	moveq	#9,d0
	bsr	B_MulW
	lea	BagTmp,a1
	bsr	Earn
	lea	TxtStronkieGem,a0
	bsr	ShowToast
	moveq	#SFX_CHIME,d0
	bsr	PlaySfx
	movem.l	(sp)+,d0/a0-a1
	rts

; ShowToast: a0 = a message shown on the station for 3 seconds
ShowToast:
	move.l	a0,ToastText
	move.w	#FPS*5,ToastTimer		; (V0.3: 5 seconds to read it)
	rts

; CoinSfx: the coin sound, not more than 6 times a second
CoinSfx:
	tst.w	SfxOn
	beq.s	.x
	tst.w	ShowMap
	beq.s	.x
	tst.w	CoinCool
	bne.s	.x
	move.w	#8,CoinCool
	move.l	d0,-(sp)
	moveq	#SFX_COIN,d0
	bsr	PlaySfx
	move.l	(sp)+,d0
.x:	rts

;---------------------------------------------------------------------
; FindBottleneck: (once a second) the slowest part of the station:
; WarnOn, WarnX/Y (a "!" on the map), WarnMsg (the top bar)
;---------------------------------------------------------------------
FindBottleneck:
	movem.l	d0-d3/a0-a1,-(sp)
	clr.w	WarnOn
	clr.l	WarnMsg
	bsr	EvWarn				; V0.4b: a broken gate / signal first
	tst.w	d0
	bne	.x
	; the trains: the platform full of waiting people
	move.w	NWait,d0
	cmp.w	#NSPOT-3,d0
	blo.s	.ng
	lea	TxtSlowTrain,a0
	move.w	#272,d0
	moveq	#42,d1
	bra.s	.set
.ng:	; the gates: both queues long
	lea	Servers+4*SV_SIZE,a1
	move.w	SV_N(a1),d0
	add.w	SV_N+SV_SIZE(a1),d0
	cmp.w	#2*QMAX-4,d0
	blo.s	.nd
	lea	TxtSlowGate,a0
	move.w	#172,d0
	moveq	#70,d1
	bra.s	.set
.nd:	; the desks: every open desk with a long queue
	lea	Servers,a1
	moveq	#0,d2
	move.w	NDesks,d3
	subq.w	#1,d3
.d:	add.w	SV_N(a1),d2
	lea	SV_SIZE(a1),a1
	dbf	d3,.d
	move.w	NDesks,d0
	mulu	#QMAX-3,d0
	cmp.w	d0,d2
	blo.s	.x
	lea	TxtSlowDesk,a0
	move.w	NDesks,d0
	lsl.w	#4,d0
	add.w	#8,d0
	moveq	#68,d1
.set:	move.w	d0,WarnX
	move.w	d1,WarnY
	move.l	a0,WarnMsg
	move.w	#1,WarnOn
	move.l	#TxtBang,WarnText
	move.w	#4,WarnW
.x:	movem.l	(sp)+,d0-d3/a0-a1
	rts

;---------------------------------------------------------------------
; BuyFeedback: d3 = upgrade, d1 = levels bought: "LV 12" pops up where
; it happens, every 10th level a fanfare and a message
;---------------------------------------------------------------------
BuyFeedback:
	movem.l	d0-d4/a0-a2,-(sp)
	move.w	d1,d4
	move.w	d3,d0
	bsr	GetLevel
	move.w	d0,d2				; the new level
	lea	NumTmp,a0
	move.b	#'L',(a0)+
	move.b	#'V',(a0)+
	move.b	#' ',(a0)+
	ext.l	d0
	bsr	FmtNum
	clr.b	(a0)
	move.w	d3,d0
	add.w	d0,d0
	add.w	d0,d0
	lea	UpgSpots,a1
	move.w	(a1,d0.w),d0
	move.w	d3,d1
	add.w	d1,d1
	add.w	d1,d1
	move.w	2(a1,d1.w),d1
	cmp.w	#U_DESKS,d3
	bne.s	.nd
	move.w	d2,d0				; the new desk
	subq.w	#1,d0
	lsl.w	#5,d0
	add.w	#16,d0
.nd:	lea	NumTmp,a0
	bsr	AddTextPop
	; a tenth level passed?
	move.w	d2,d0
	sub.w	d4,d0				; the level before
	ext.l	d0
	divu	#10,d0
	move.w	d2,d1
	ext.l	d1
	divu	#10,d1
	cmp.w	d0,d1
	beq.s	.x
	; the message: NAME LV 20!  (seat revenue: income x2)
	lea	MileBuf,a1
	move.w	d3,d0
	bsr	UpgInfo
	move.l	a1,a2
	move.l	UG_NAME(a2),a0
	lea	MileBuf,a1
.c:	move.b	(a0)+,(a1)+
	bne.s	.c
	subq.l	#1,a1
	lea	NumTmp+2,a0
.c2:	move.b	(a0)+,(a1)+
	bne.s	.c2
	subq.l	#1,a1
	move.b	#'!',(a1)+
	clr.b	(a1)
	cmp.w	#U_REVENUE,d3
	bne.s	.m
	lea	TxtMileX2,a0
.c3:	move.b	(a0)+,(a1)+
	bne.s	.c3
.m:	lea	MileBuf,a0
	bsr	ShowToast
	moveq	#SFX_FANFARE,d0
	bsr	PlaySfx
.x:	movem.l	(sp)+,d0-d4/a0-a2
	rts

; AddTextPop: d0 x, d1 y, a0 text (up to 9 letters) -> it floats up
AddTextPop:
	movem.l	d0-d3/a0-a2,-(sp)
	tst.w	ShowMap
	beq.s	.x
	lea	Pops,a2
	moveq	#NPOP-1,d2
.f:	tst.w	PO_LIFE(a2)
	beq.s	.got
	lea	PO_SIZE(a2),a2
	dbf	d2,.f
	lea	Pops,a2				; all busy: the first one
.got:	move.w	#72,PO_LIFE(a2)
	move.w	#-1,PO_KEY(a2)
	move.w	d0,PO_X(a2)
	move.w	d1,PO_Y(a2)
	lea	PO_TEXT(a2),a1
	moveq	#8,d2
.c:	move.b	(a0)+,(a1)+
	dbeq	d2,.c
	clr.b	(a1)
	lea	PO_TEXT(a2),a0
	bsr	TextWidth
	move.w	d0,PO_W(a2)
	lsr.w	#1,d0
	sub.w	d0,PO_X(a2)
	bpl.s	.x
	clr.w	PO_X(a2)
.x:	movem.l	(sp)+,d0-d3/a0-a2
	rts
