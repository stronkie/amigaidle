;=====================================================================
; draw.s : the station on the screen.
;   MapBg  = the station without trains (drawn once per city / change)
;   BgBuf  = MapBg + the trains
;   Screen = BgBuf + passengers, coin pop-ups and the coin bag
; Moving things are wiped by copying BgBuf back over them.
;=====================================================================

; DrawRects: a0 = table of dc.w x,y,w,h,colour ... ending in -1
DrawRects:
	movem.l	d0-d4/a0,-(sp)
.l:	move.w	(a0)+,d0
	bmi.s	.x
	movem.w	(a0)+,d1-d4
	bsr	FillRect
	bra.s	.l
.x:	movem.l	(sp)+,d0-d4/a0
	rts

; DrawRectsAt: the same, every rectangle moved by d5, d6
DrawRectsAt:
	movem.l	d0-d4/a0,-(sp)
.l:	move.w	(a0)+,d0
	bmi.s	.x
	movem.w	(a0)+,d1-d4
	add.w	d5,d0
	add.w	d6,d1
	bsr	FillRect
	bra.s	.l
.x:	movem.l	(sp)+,d0-d4/a0
	rts

; Disc: d0 x, d1 y (centre), d4 colour - a small round blob (radius 3)
Disc:
	movem.l	d0-d3,-(sp)
	subq.w	#1,d0
	subq.w	#3,d1
	moveq	#3,d2
	moveq	#7,d3
	bsr	FillRect
	subq.w	#1,d0
	addq.w	#1,d1
	moveq	#5,d2
	moveq	#5,d3
	bsr	FillRect
	subq.w	#1,d0
	addq.w	#1,d1
	moveq	#7,d2
	moveq	#3,d3
	bsr	FillRect
	movem.l	(sp)+,d0-d3
	rts

;---------------------------------------------------------------------
; DrawStation: the whole screen of the current city into MapBg, then
; BgBuf (with the trains) and the screen
;---------------------------------------------------------------------
DrawStation:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	#MapBg,DrawTarget
	lea	StaticRects,a0
	bsr	DrawRects
	; the floor tiles
	move.w	#44,d1
	moveq	#0,d6
.ty:	moveq	#6,d0
	move.w	d6,d5
.tx:	btst	#0,d5
	beq.s	.tn
	moveq	#10,d2
	moveq	#10,d3
	moveq	#C_TILE,d4
	bsr	FillRect
.tn:	addq.w	#1,d5
	add.w	#12,d0
	cmp.w	#190,d0
	blo.s	.tx
	addq.w	#1,d6
	add.w	#12,d1
	cmp.w	#150,d1
	blo.s	.ty
	lea	FloorRects,a0			; things standing on the floor
	bsr	DrawRects
	; the sleepers of both tracks
	move.w	#39,d1
.sl:	move.w	#TRK0X+1,d0
	moveq	#28,d2
	moveq	#3,d3
	moveq	#C_SLEEPER,d4
	bsr	FillRect
	move.w	#TRK1X+1,d0
	bsr	FillRect
	addq.w	#6,d1
	cmp.w	#157,d1
	blo.s	.sl
	lea	TrackRects,a0
	bsr	DrawRects
	; the plants
	lea	Plants,a1
.pl:	move.w	(a1)+,d0
	bmi.s	.pe
	move.w	(a1)+,d1
	moveq	#C_DGREEN,d4
	bsr	Disc
	subq.w	#1,d1
	moveq	#C_GRASS,d4
	addq.w	#1,d0
	moveq	#2,d2
	moveq	#2,d3
	moveq	#C_LIME,d4
	bsr	FillRect
	bra.s	.pl
.pe:	; the ticket desks: open ones in wood, closed ones grey
	moveq	#0,d7
.dk:	move.w	d7,d0
	lsl.w	#5,d0
	add.w	#12,d0
	moveq	#46,d1
	moveq	#28,d2
	moveq	#8,d3
	cmp.w	NDesks,d7
	bhs.s	.closed
	moveq	#C_WOOD,d4
	bsr	FillRect
	moveq	#2,d3
	moveq	#C_LWOOD,d4
	bsr	FillRect
	movem.w	d0-d1,-(sp)			; the clerk
	add.w	#14,d0
	moveq	#43,d1
	moveq	#C_DBLUE,d4
	bsr	Disc
	movem.w	(sp)+,d0-d1
	bra.s	.dn
.closed:
	moveq	#C_GREY,d4
	bsr	FillRect
	addq.w	#4,d0
	addq.w	#3,d1
	moveq	#20,d2
	moveq	#2,d3
	moveq	#C_RED,d4
	bsr	FillRect
.dn:	addq.w	#1,d7
	cmp.w	#4,d7
	bne.s	.dk
	; the coffee bar
	lea	CoffeeOff,a0
	moveq	#U_COFFEE,d0
	bsr	GetLevel
	tst.w	d0
	beq.s	.co
	lea	CoffeeOn,a0
.co:	bsr	DrawRects
	; the landmark of the city on the wall
	move.w	City,d0
	lsl.w	#2,d0
	lea	Landmarks,a0
	move.l	(a0,d0.w),a0
	move.w	#176,d5
	moveq	#25,d6
	bsr	DrawRectsAt
	; the texts
	lea	TxtTickets,a0
	moveq	#28,d0
	moveq	#29,d1
	moveq	#C_WHITE,d2
	bsr	DrawText
	move.w	City,d0
	lsl.w	#2,d0
	lea	CityNames,a0
	move.l	(a0,d0.w),a0
	move.w	#132,d0
	moveq	#29,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextC
	move.w	#150,d0				; the city in the top bar
	moveq	#3,d1
	moveq	#C_WHITE,d2
	bsr	DrawTextS
	lea	TxtPlat1,a0
	move.w	#250,d0
	moveq	#39,d1
	moveq	#C_DBLUE,d2
	bsr	DrawText
	lea	TxtPlat2,a0
	move.w	#262,d0
	bsr	DrawText
	; the coin and gem icons
	moveq	#7,d0
	moveq	#7,d1
	moveq	#C_YELLOW,d4
	bsr	Disc
	lea	GemIcon,a0
	bsr	DrawRects
	; the buttons of the panel and the bottom bar
	lea	TabBtns,a0
	bsr	DrawButtons
	lea	NavBtns,a0
	bsr	DrawButtons
	lea	TopBtns,a0
	bsr	DrawButtons
	; MapBg -> BgBuf, the trains, -> the screen
	lea	MapBg,a0
	lea	BgBuf,a1
	bsr	BlitAll
	lea	Trains,a2
	move.w	#1,TR_DIRTY(a2)
	move.w	#1,TR_DIRTY+TR_SIZE(a2)
	clr.w	ShowMap
	bsr	DrawTrains
	bsr	CopyBgAll
	move.w	#1,ShowMap
	bsr	ToScreen
	; nothing moving is on the screen now
	lea	Pass,a0
	move.w	#MAXP-1,d0
.p:	move.w	#-1,P_OX(a0)
	lea	P_SIZE(a0),a0
	dbf	d0,.p
	lea	Pops,a0
	moveq	#NPOP-1,d0
.o:	move.w	#-1,PO_OX(a0)
	lea	PO_SIZE(a0),a0
	dbf	d0,.o
	move.w	#-1,BagOX
	clr.w	StationDirty
	move.w	#1,TopDirty
	move.w	#1,PanelDirty
	move.w	#1,TopBtnDirty
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; BlitAll: a0 -> a1, a whole screen (blitter, both in chip memory)
BlitAll:
	movem.l	d0/a5,-(sp)
	lea	CUSTOM,a5
	bsr	BlitWait
	move.l	#$09f00000,BLTCON0(a5)
	move.l	#-1,BLTAFWM(a5)
	clr.w	BLTAMOD(a5)
	clr.w	BLTDMOD(a5)
	move.l	a0,BLTAPT(a5)
	move.l	a1,BLTDPT(a5)
	move.w	#(PLANESIZE*NPLANES/128)<<6,BLTSIZE(a5)
	bsr	BlitWait
	movem.l	(sp)+,d0/a5
	rts

; CopyRectSD: a0 source picture, a1 destination, d0 x, d1 y, d2 w, d3 h
; (whole bytes, CPU)
CopyRectSD:
	movem.l	d0-d7/a0-a3,-(sp)
	tst.w	d2
	ble.s	.x
	tst.w	d3
	ble.s	.x
	move.w	d0,d4
	add.w	d2,d4
	addq.w	#7,d4
	lsr.w	#3,d4
	lsr.w	#3,d0
	sub.w	d0,d4				; bytes per row
	subq.w	#1,d4
	mulu	#SCRW,d1
	add.w	d0,d1
	add.l	d1,a0
	add.l	d1,a1
	subq.w	#1,d3
	moveq	#NPLANES-1,d7
.pl:	move.l	a0,a2
	move.l	a1,a3
	move.w	d3,d6
.row:	move.w	d4,d5
	moveq	#0,d0
.b:	move.b	(a2,d0.w),(a3,d0.w)
	addq.w	#1,d0
	dbf	d5,.b
	lea	SCRW(a2),a2
	lea	SCRW(a3),a3
	dbf	d6,.row
	add.l	#PLANESIZE,a0
	add.l	#PLANESIZE,a1
	dbf	d7,.pl
.x:	movem.l	(sp)+,d0-d7/a0-a3
	rts

;---------------------------------------------------------------------
; The trains (into BgBuf, then the screen)
;---------------------------------------------------------------------
DrawTrains:
	movem.l	d0-d7/a0-a2,-(sp)
	moveq	#0,d7
	lea	Trains,a2
.l:	tst.w	TR_DIRTY(a2)
	beq.s	.n
	clr.w	TR_DIRTY(a2)
	bsr	DrawTrain
.n:	lea	TR_SIZE(a2),a2
	addq.w	#1,d7
	cmp.w	#2,d7
	bne.s	.l
	movem.l	(sp)+,d0-d7/a0-a2
	rts

; DrawTrain: a2 = train, d7 = its number
DrawTrain:
	movem.l	d0-d7/a0-a2,-(sp)
	move.w	#TRK0X,d5
	tst.w	d7
	beq.s	.t
	move.w	#TRK1X,d5
.t:	move.l	DrawTarget,-(sp)
	bsr	ToBg
	lea	MapBg,a0
	lea	BgBuf,a1
	move.w	d5,d0
	move.w	#TRCLIP,d1
	moveq	#TRKW,d2
	move.w	#MAPB-TRCLIP,d3
	bsr	CopyRectSD
	tst.w	TR_STATE(a2)
	beq	.shown
	move.w	TR_Y(a2),d6			; the top
	move.w	TR_ROWS(a2),d3
	mulu	#7,d3
	add.w	#11,d3				; the height
	; the body
	move.w	d5,d0
	addq.w	#2,d0
	move.w	d6,d1
	addq.w	#2,d1
	moveq	#26,d2
	subq.w	#2,d3
	moveq	#C_WHITE,d4
	bsr	ClipFill
	moveq	#1,d2				; the sides
	moveq	#C_SHADOW,d4
	bsr	ClipFill
	add.w	#25,d0
	bsr	ClipFill
	sub.w	#25,d0
	add.w	d3,d1				; the bottom
	subq.w	#2,d1
	moveq	#26,d2
	move.w	d3,-(sp)
	moveq	#2,d3
	bsr	ClipFill
	move.w	(sp)+,d3
	; the nose with its window
	move.w	d5,d0
	addq.w	#4,d0
	move.w	d6,d1
	moveq	#22,d2
	moveq	#2,d3
	moveq	#C_WHITE,d4
	bsr	ClipFill
	addq.w	#2,d0
	addq.w	#2,d1
	moveq	#18,d2
	moveq	#3,d3
	moveq	#C_DBLUE,d4
	bsr	ClipFill
	; the seats: green when taken
	moveq	#0,d7
.s:	cmp.w	TR_SEATS(a2),d7
	bhs.s	.se
	move.w	d7,d1
	and.l	#$ffff,d1
	divu	#3,d1
	move.w	d1,d0				; the row
	swap	d1
	mulu	#7,d1
	add.w	d5,d1
	addq.w	#4,d1
	mulu	#7,d0
	add.w	d6,d0
	addq.w	#8,d0
	exg	d0,d1
	moveq	#6,d2
	moveq	#6,d3
	moveq	#C_LGREY,d4
	cmp.w	TR_FILLED(a2),d7
	bhs.s	.e
	moveq	#C_GREEN,d4
.e:	bsr	ClipFill
	addq.w	#1,d7
	bra.s	.s
.se:
.shown:	move.l	(sp)+,DrawTarget
	tst.w	ShowMap
	beq.s	.x
	move.w	d5,d0
	move.w	#TRCLIP,d1
	moveq	#TRKW,d2
	move.w	#MAPB-TRCLIP,d3
	bsr	CopyBgRect
.x:	movem.l	(sp)+,d0-d7/a0-a2
	rts

; ClipFill: FillRect cut to the lines TRCLIP .. MAPB-1
ClipFill:
	movem.l	d1/d3,-(sp)
	cmp.w	#TRCLIP,d1
	bge.s	.t
	sub.w	#TRCLIP,d1
	add.w	d1,d3
	move.w	#TRCLIP,d1
.t:	move.w	d1,-(sp)
	add.w	d3,(sp)
	cmp.w	#MAPB,(sp)
	ble.s	.b
	move.w	#MAPB,d3
	sub.w	d1,d3
.b:	addq.l	#2,sp
	tst.w	d3
	ble.s	.x
	bsr	FillRect
.x:	movem.l	(sp)+,d1/d3
	rts

;---------------------------------------------------------------------
; DrawMoving: wipe and draw the passengers, the pop-ups, the coin bag
; (and redraw trains that moved)
;---------------------------------------------------------------------
DrawMoving:
	movem.l	d0-d7/a0-a6,-(sp)
	; 1. wipe everything of the last frame
	lea	Pass,a2
	moveq	#MAXP-1,d7
.e:	move.w	P_OX(a2),d0
	bmi.s	.en
	move.w	P_OY(a2),d1
	bsr	EraseDot
	move.w	#-1,P_OX(a2)
.en:	lea	P_SIZE(a2),a2
	dbf	d7,.e
	lea	Pops,a2
	moveq	#NPOP-1,d7
.eo:	move.w	PO_OX(a2),d0
	bmi.s	.eon
	move.w	PO_OY(a2),d1
	move.w	PO_W(a2),d2
	addq.w	#1,d2
	moveq	#9,d3
	bsr	CopyBgRect
	move.w	#-1,PO_OX(a2)
.eon:	lea	PO_SIZE(a2),a2
	dbf	d7,.eo
	move.w	BagOX,d0
	bmi.s	.eb
	move.w	BagOY,d1
	subq.w	#6,d0
	subq.w	#6,d1
	moveq	#13,d2
	moveq	#13,d3
	bsr	CopyBgRect
	move.w	#-1,BagOX
.eb:	; 2. the trains
	bsr	DrawTrains
	; 3. the coin bag (blinks before it goes)
	tst.w	BagOn
	beq.s	.nb
	cmp.w	#FPS*3,BagTimer
	bhi.s	.db
	btst	#3,FrameCount+3
	bne.s	.nb
.db:	move.w	BagX,d0
	move.w	BagY,d1
	move.w	d0,BagOX
	move.w	d1,BagOY
	moveq	#C_ORANGE,d4
	addq.w	#1,d1
	bsr	Disc
	subq.w	#1,d1
	moveq	#C_YELLOW,d4
	bsr	Disc
	subq.w	#1,d0
	subq.w	#5,d1
	moveq	#3,d2
	moveq	#2,d3
	moveq	#C_WOOD,d4
	bsr	FillRect
.nb:	; 4. the passengers
	lea	Pass,a2
	moveq	#MAXP-1,d7
.p:	tst.w	P_STATE(a2)
	beq.s	.pn
	move.w	P_X(a2),d0
	lsr.w	#4,d0
	move.w	P_Y(a2),d1
	lsr.w	#4,d1
	move.w	d0,P_OX(a2)
	move.w	d1,P_OY(a2)
	move.w	P_COL(a2),d2
	bsr	DrawDot
.pn:	lea	P_SIZE(a2),a2
	dbf	d7,.p
	; 5. the pop-ups float up
	lea	Pops,a2
	moveq	#NPOP-1,d7
.o:	tst.w	PO_LIFE(a2)
	beq.s	.on
	subq.w	#1,PO_LIFE(a2)
	beq.s	.on
	btst	#0,PO_LIFE+1(a2)
	beq.s	.oy
	cmp.w	#MAPY+2,PO_Y(a2)
	bls.s	.oy
	subq.w	#1,PO_Y(a2)
.oy:	move.w	PO_X(a2),d0
	move.w	PO_Y(a2),d1
	cmp.w	#MAPB-10,d1
	bls.s	.ok
	move.w	#MAPB-10,d1
.ok:	move.w	d0,PO_OX(a2)
	move.w	d1,PO_OY(a2)
	lea	PO_TEXT(a2),a0
	moveq	#C_YELLOW,d2
	bsr	DrawTextS
.on:	lea	PO_SIZE(a2),a2
	dbf	d7,.o
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; DotAddr: d0 x, d1 y (centre) -> d0 byte offset, d3 shift
DotAddr:
	subq.w	#2,d0
	subq.w	#2,d1
	move.w	d0,d3
	and.w	#7,d3
	lsr.w	#3,d0
	mulu	#SCRW,d1
	add.w	d1,d0
	rts

; DrawDot: d0 x, d1 y (centre), d2 colour - a round 5 x 5 passenger
DrawDot:
	movem.l	d0-d7/a0-a2,-(sp)
	bsr	DotAddr
	lea	Screen,a0
	add.w	d0,a0
	; the shifted rows
	lea	DotRows,a1
	lea	DotPat,a2
	moveq	#4,d4
.mk:	moveq	#0,d5
	move.b	(a2)+,d5
	lsl.w	#8,d5
	lsr.w	d3,d5
	move.w	d5,(a1)+
	dbf	d4,.mk
	moveq	#0,d6				; the plane
.pl:	lea	DotRows,a1
	move.l	a0,a2
	moveq	#4,d4
	btst	d6,d2
	beq.s	.cl
.st:	move.w	(a1)+,d5
	move.w	d5,d7
	lsr.w	#8,d7
	or.b	d7,(a2)
	or.b	d5,1(a2)
	lea	SCRW(a2),a2
	dbf	d4,.st
	bra.s	.pn
.cl:	move.w	(a1)+,d5
	not.w	d5
	move.w	d5,d7
	lsr.w	#8,d7
	and.b	d7,(a2)
	and.b	d5,1(a2)
	lea	SCRW(a2),a2
	dbf	d4,.cl
.pn:	lea	PLANESIZE(a0),a0
	addq.w	#1,d6
	cmp.w	#NPLANES,d6
	bne.s	.pl
	movem.l	(sp)+,d0-d7/a0-a2
	rts

; EraseDot: d0 x, d1 y (centre): the background back
EraseDot:
	movem.l	d0-d4/a0-a1,-(sp)
	bsr	DotAddr
	lea	Screen,a0
	lea	BgBuf,a1
	add.w	d0,a0
	add.w	d0,a1
	moveq	#NPLANES-1,d4
.pl:	moveq	#0,d0
	moveq	#4,d2
.r:	move.b	(a1,d0.w),(a0,d0.w)
	move.b	1(a1,d0.w),1(a0,d0.w)
	add.w	#SCRW,d0
	dbf	d2,.r
	lea	PLANESIZE(a0),a0
	lea	PLANESIZE(a1),a1
	dbf	d4,.pl
	movem.l	(sp)+,d0-d4/a0-a1
	rts

;---------------------------------------------------------------------
; The top bar: coins, gems, income a minute (on the screen)
;---------------------------------------------------------------------
DrawTop:
	movem.l	d0-d4/a0-a1,-(sp)
	clr.w	TopDirty
	bsr	ToScreen
	moveq	#14,d0
	moveq	#3,d1
	moveq	#78,d2
	moveq	#8,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	bsr	CoinsPtr
	lea	StrBuf,a1
	bsr	B_Fmt
	lea	StrBuf,a0
	moveq	#15,d0
	moveq	#C_YELLOW,d2
	bsr	DrawText
	move.w	#108,d0				; the gems
	moveq	#34,d2
	bsr	FillRect
	lea	StrBuf,a0
	move.l	Gems,d0
	bsr	FmtNum
	lea	StrBuf,a0
	move.w	#108,d0
	moveq	#C_CYAN,d2
	bsr	DrawText
	move.w	#214,d0				; the income
	moveq	#104,d2
	bsr	FillRect
	lea	IncomeMin,a0
	lea	StrBuf,a1
	bsr	B_Fmt
	lea	TxtPerMin,a0
	bsr	StrCat
	lea	StrBuf,a0
	move.w	#316,d0
	moveq	#C_LIME,d2
	bsr	DrawTextR
	; DEV
	move.w	#154,d0
	moveq	#14,d1
	moveq	#72,d2
	moveq	#8,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	tst.w	DevMode
	beq.s	.nd
	lea	TxtDev,a0
	move.w	#190,d0
	moveq	#C_RED,d2
	bsr	DrawTextC
.nd:	movem.l	(sp)+,d0-d4/a0-a1
	rts

; StrCat: a0 text to the end of the text at StrBuf... a1 = its 0
StrCat:
.l:	move.b	(a0)+,(a1)+
	bne.s	.l
	subq.l	#1,a1
	rts

; FmtTime: d0 = frames -> "m:ss" at a1, a1 -> the 0
FmtTime:
	movem.l	d0-d1/a0,-(sp)
	and.l	#$ffff,d0
	divu	#FPS,d0
	and.l	#$ffff,d0
	divu	#60,d0
	move.l	d0,d1
	and.l	#$ffff,d0
	move.l	a1,a0
	bsr	FmtNum
	move.b	#':',(a0)+
	swap	d1
	move.w	d1,d0
	bsr	FmtDec2
	move.l	a0,a1
	movem.l	(sp)+,d0-d1/a0
	rts

; TopButtons: the texts of the boost buttons (timers), then draw them
TopButtons:
	movem.l	d0-d1/a0-a1,-(sp)
	clr.w	TopBtnDirty
	bsr	ToScreen
	lea	SpeedTxt,a1
	tst.w	SpeedTimer
	beq.s	.s0
	lea	TxtX2,a0
	bsr	StrCat
	move.w	SpeedTimer,d0
	bsr	FmtTime
	moveq	#2,d1
	bra.s	.s1
.s0:	lea	TxtSpeed,a0
	tst.w	FreeCool
	bne.s	.s2
	lea	TxtSpeedFree,a0
.s2:	bsr	StrCat
	moveq	#0,d1
.s1:	lea	TopBtns,a0
	moveq	#0,d0
	bsr	SetBtnFlag
	lea	IncTxt,a1
	tst.w	IncTimer
	beq.s	.i0
	lea	TxtX2,a0
	bsr	StrCat
	move.w	IncTimer,d0
	bsr	FmtTime
	moveq	#2,d1
	bra.s	.i1
.i0:	lea	TxtIncome,a0
	bsr	StrCat
	moveq	#0,d1
.i1:	lea	TopBtns,a0
	moveq	#1,d0
	bsr	SetBtnFlag
	moveq	#0,d1
	tst.w	TasksReady
	beq.s	.t0
	moveq	#2,d1
.t0:	moveq	#2,d0
	bsr	SetBtnFlag
	bsr	DrawButtons
	movem.l	(sp)+,d0-d1/a0-a1
	rts

;---------------------------------------------------------------------
; The upgrade panel: three cards of the open tab
;---------------------------------------------------------------------
DrawCards:
	movem.l	d0-d7/a0-a6,-(sp)
	clr.w	PanelDirty
	bsr	ToScreen
	; the tabs: the open one lit
	lea	TabBtns,a0
	moveq	#0,d0
.tb:	moveq	#0,d1
	cmp.w	Tab,d0
	bne.s	.tl
	moveq	#2,d1
.tl:	bsr	SetBtnFlag
	addq.w	#1,d0
	cmp.w	#3,d0
	bne.s	.tb
	moveq	#3,d0				; the buy mode
	move.w	BuyMode,d1
	lsl.w	#2,d1
	lea	BuyTexts,a1
	move.l	(a1,d1.w),a1
	bsr	SetBtnText
	bsr	DrawButtons
	; the cards
	moveq	#0,d7
.c:	move.w	Tab,d0
	mulu	#3,d0
	add.w	d7,d0
	move.w	d0,d6
	lea	TabUpg,a0
	move.b	(a0,d6.w),d0
	ext.w	d0
	bsr	DrawCard
	addq.w	#1,d7
	cmp.w	#3,d7
	bne.s	.c
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; CardX: d7 = card -> d5 its x
CardX:
	move.w	d7,d5
	mulu	#106,d5
	addq.w	#4,d5
	rts

; DrawCard: d7 = card 0..2, d0 = upgrade (-1: the next city)
DrawCard:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d0,d6
	bsr	CardX
	move.w	d5,d0
	move.w	#CARDY,d1
	moveq	#100,d2
	moveq	#CARDH,d3
	moveq	#C_PANELL,d4
	bsr	DrawPanelCol
	tst.w	d6
	bmi	NextCityCard
	; the name
	move.w	d6,d0
	bsr	UpgInfo
	move.l	UG_NAME(a1),a0
	move.w	d5,d0
	add.w	#50,d0
	move.w	#CARDY+4,d1
	moveq	#C_NAVY,d2
	bsr	DrawTextC
	; the level
	lea	StrBuf,a1
	lea	TxtLv,a0
	bsr	StrCat
	move.w	d6,d0
	bsr	GetLevel
	move.w	d0,d4				; the level
	move.l	a1,a0
	ext.l	d0
	bsr	FmtNum
	move.l	a0,a1
	move.w	d6,d0
	bsr	MaxLevel
	clr.w	d3				; 1: at the top
	cmp.w	d1,d4
	blo.s	.nm
	moveq	#1,d3
	lea	TxtMaxed,a0
	bsr	StrCat
.nm:	lea	StrBuf,a0
	move.w	d5,d0
	add.w	#50,d0
	move.w	#CARDY+15,d1
	moveq	#C_DBLUE,d2
	bsr	DrawTextC
	; the stat: now > after buying
	lea	StrBuf,a1
	move.w	d6,d0
	move.w	d4,d1
	bsr	StatStr
	tst.w	d3
	bne.s	.st
	move.w	d6,d0
	bsr	BuyCount			; -> d1 levels, BuySum
	move.w	d1,d2
	bne.s	.c1
	moveq	#1,d1
.c1:	move.b	#'>',(a1)+
	add.w	d4,d1
	move.w	d6,d0
	bsr	StatStr
.st:	lea	StrBuf,a0
	move.w	d5,d0
	add.w	#50,d0
	move.w	#CARDY+27,d1
	move.w	d2,-(sp)
	moveq	#C_BLACK,d2
	bsr	DrawTextC
	move.w	(sp)+,d2
	; the price button
	bsr	CardBtnPtr
	clr.w	BT_FLAGS(a0)
	move.w	d7,d0
	lsl.w	#4,d0
	lea	CostTxt,a1
	add.w	d0,a1
	tst.w	d3
	beq.s	.pr
	move.w	#1,BT_FLAGS(a0)			; at the top: MAX
	lea	TxtMax,a0
	bsr	StrCat
	bra.s	.dr
.pr:	tst.w	d2
	beq.s	.cant
	move.w	#2,BT_FLAGS(a0)			; can buy: green
	cmp.w	#1,d2
	beq.s	.one
	move.b	#'X',(a1)+
	move.w	d2,d0
	ext.l	d0
	move.l	a1,a0
	bsr	FmtNum
	move.b	#' ',(a0)+
	move.l	a0,a1
.one:
.cant:	lea	BuySum,a0
	bsr	B_Fmt
.dr:	bsr	CardBtnPtr
	bsr	DrawButton
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; CardBtnPtr: d7 = card -> a0 its price button
CardBtnPtr:
	move.l	d7,-(sp)
	mulu	#BT_SIZE,d7
	lea	CardBtns,a0
	add.w	d7,a0
	move.l	(sp)+,d7
	rts

; the third card of ROOMS: how far to the next city
NextCityCard:
	bsr	CardBtnPtr
	move.w	#1,BT_FLAGS(a0)
	lea	TxtNextCity,a0
	move.w	d5,d0
	add.w	#50,d0
	move.w	#CARDY+4,d1
	moveq	#C_NAVY,d2
	bsr	DrawTextC
	move.w	CitiesOpen,d4
	ifne	DEMO
	lea	TxtFullOnly,a0
	moveq	#99,d4
	endc
	cmp.w	#NCITY,d4
	blo.s	.more
	ifeq	DEMO
	lea	TxtAllOpen,a0
	endc
	move.w	#CARDY+27,d1
	moveq	#C_DBLUE,d2
	bsr	DrawTextC
	bra.s	.x
.more:	move.w	d4,d1
	lsl.w	#2,d1
	lea	CityNames,a0
	move.l	(a0,d1.w),a0
	move.w	#CARDY+15,d1
	moveq	#C_DBLUE,d2
	bsr	DrawTextC
	lea	CityUnlock,a1
	move.w	d4,d1
	lsl.w	#3,d1
	add.w	d1,a1
	move.l	a1,-(sp)
	move.l	a1,a0
	lea	StrBuf,a1
	bsr	B_Fmt
	lea	TxtEarned,a0
	bsr	StrCat
	lea	StrBuf,a0
	move.w	#CARDY+27,d1
	moveq	#C_BLACK,d2
	bsr	DrawTextC
	move.l	(sp)+,a1
	lea	Lifetime,a0
	bsr	Percent
	move.w	d0,d6
	move.w	d5,d0
	addq.w	#6,d0
	move.w	#CARDY+40,d1
	moveq	#88,d2
	moveq	#10,d3
	moveq	#C_GREEN,d4
	move.w	d6,d5
	bsr	DrawBar
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; Percent: (a0) value, (a1) target -> d0 = 0..100
Percent:
	movem.l	d1-d4/a0-a1,-(sp)
	move.l	(a0),d1
	move.l	4(a0),d2			; value
	move.l	(a1),d3
	move.l	4(a1),d4			; target
	; both down until the target fits in 15 bits
.s:	tst.l	d3
	bne.s	.sh
	cmp.l	#$7fff,d4
	bls.s	.ok
.sh:	lsr.l	#1,d3
	roxr.l	#1,d4
	lsr.l	#1,d1
	roxr.l	#1,d2
	bra.s	.s
.ok:	tst.w	d4
	beq.s	.full
	tst.l	d1
	bne.s	.full
	cmp.l	d4,d2
	bhs.s	.full
	mulu	#100,d2				; (d2 < d4 < 32768)
	divu	d4,d2
	moveq	#0,d0
	move.w	d2,d0
	bra.s	.x
.full:	moveq	#100,d0
.x:	movem.l	(sp)+,d1-d4/a0-a1
	rts

;---------------------------------------------------------------------
; StatStr: d0 = upgrade, d1 = level -> its stat as text at a1 (a1 -> 0)
;---------------------------------------------------------------------
StatStr:
	movem.l	d0-d4/a0,-(sp)
	move.w	d0,d4
	move.w	d1,d0				; the level
	cmp.w	#U_GATE,d4
	bne.s	.n1
	moveq	#100,d1
	moveq	#8,d2
	bsr	PowTime
	bra	.time
.n1:	cmp.w	#U_TICKET,d4
	bne.s	.n2
	move.w	#150,d1
	moveq	#8,d2
	bsr	PowTime
	move.w	d0,d3
	moveq	#1,d0
	bsr	HasCrew
	beq.s	.t1
	mulu	#3,d3
	lsr.w	#2,d3
.t1:	move.w	d3,d0
	bra	.time
.n2:	cmp.w	#U_SPAWN,d4
	bne.s	.n3
	moveq	#100,d1
	moveq	#6,d2
	bsr	PowTime
	bra	.time
.n3:	cmp.w	#U_SEATING,d4
	bne.s	.n4
	moveq	#75,d1
	moveq	#4,d2
	bsr	PowTime
	move.w	d0,d3
	moveq	#2,d0
	bsr	HasCrew
	beq.s	.t3
	mulu	#3,d3
	lsr.w	#2,d3
.t3:	move.w	d3,d0
	bra.s	.time
.n4:	cmp.w	#U_SEATS,d4
	bne.s	.n5
	mulu	#3,d0
	add.w	#12,d0
	bra.s	.num
.n5:	cmp.w	#U_DESKS,d4
	bne.s	.n6
	addq.w	#1,d0
	bra.s	.num
.n6:	lea	StatTmp,a0
	cmp.w	#U_REVENUE,d4
	bne.s	.n7
	bsr	RevValue
	bsr	Boosts
	bra.s	.big
.n7:	bsr	CoffeeValue			; the coffee bar
	tst.w	d0
	beq.s	.big
	bsr	Boosts
	bsr.s	.big0
	bra.s	.x
.big:	bsr.s	.big0
	bra.s	.x
.big0:	lea	StatTmp,a0
	bra	B_Fmt
.num:	ext.l	d0
	move.l	a1,a0
	bsr	FmtNum
	move.l	a0,a1
	bra.s	.x
.time:	; frames -> seconds with two decimals
	add.w	d0,d0				; hundredths
	ext.l	d0
	divu	#100,d0
	move.l	d0,d1
	and.l	#$ffff,d0
	move.l	a1,a0
	bsr	FmtNum
	move.b	#'.',(a0)+
	swap	d1
	move.w	d1,d0
	bsr	FmtDec2
	move.b	#'S',(a0)+
	clr.b	(a0)
	move.l	a0,a1
.x:	move.l	a1,d0				; (a1 comes back)
	movem.l	(sp)+,d0-d4/a0
	rts
