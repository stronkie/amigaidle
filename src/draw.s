;=====================================================================
; draw.s : the station on the screen (V0.2).
;   StationBg = the station picture of the city (unpacked, untouched)
;   SheetBuf  = the sprite sheet: train pieces, closed desks, posters
;   MapBg     = the station with closed desks / coffee / poster patched
;   BgBuf     = MapBg + the trains
;   MapA/MapB = what is shown on the station lines (double buffered):
;               BgBuf + passengers, coin pop-ups, the coin bag
;   Screen    = the top bar and the panel (and full screen menus)
; A copper split shows Screen on lines 0-23 and 160-255 and the front
; map buffer on lines 24-159 (SetMapView).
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

; BlitLines: a0 -> a1, lines d0..d1-1 of every plane (blitter)
BlitLines:
	movem.l	d0-d3/a0-a1/a5,-(sp)
	lea	CUSTOM,a5
	move.w	d1,d2
	sub.w	d0,d2				; lines
	ble.s	.x
	mulu	#SCRW,d0
	add.l	d0,a0
	add.l	d0,a1
	moveq	#NPLANES-1,d3
.p:	bsr	BlitWait
	move.l	#$09f00000,BLTCON0(a5)
	move.l	#-1,BLTAFWM(a5)
	clr.w	BLTAMOD(a5)
	clr.w	BLTDMOD(a5)
	move.l	a0,BLTAPT(a5)
	move.l	a1,BLTDPT(a5)
	move.w	d2,d0
	lsl.w	#6,d0
	or.w	#SCRW/2,d0
	move.w	d0,BLTSIZE(a5)
	add.l	#PLANESIZE,a0
	add.l	#PLANESIZE,a1
	dbf	d3,.p
	bsr	BlitWait
.x:	movem.l	(sp)+,d0-d3/a0-a1/a5
	rts

; CopyRectSD: a0 source picture, a1 destination, d0 x, d1 y, d2 w, d3 h
; (whole bytes, CPU, the same place in both)
CopyRectSD:
	move.l	d4,-(sp)
	move.w	d1,d4
	bsr.s	CopyRectXY
	move.l	(sp)+,d4
	rts

; CopyRectXY: a0 source, a1 destination, d0 x, d1 source y, d2 w, d3 h,
; d4 destination y (the same x in both, whole bytes)
CopyRectXY:
	movem.l	d0-d7/a0-a3,-(sp)
	tst.w	d2
	ble.s	.x
	tst.w	d3
	ble.s	.x
	move.w	d0,d5
	add.w	d2,d5
	addq.w	#7,d5
	lsr.w	#3,d5
	lsr.w	#3,d0
	sub.w	d0,d5				; bytes per row
	subq.w	#1,d5
	mulu	#SCRW,d1
	add.w	d0,d1
	add.l	d1,a0
	mulu	#SCRW,d4
	add.w	d0,d4
	add.l	d4,a1
	subq.w	#1,d3
	moveq	#NPLANES-1,d7
.pl:	move.l	a0,a2
	move.l	a1,a3
	move.w	d3,d6
.row:	move.w	d5,d4
	moveq	#0,d0
.b:	move.b	(a2,d0.w),(a3,d0.w)
	addq.w	#1,d0
	dbf	d4,.b
	lea	SCRW(a2),a2
	lea	SCRW(a3),a3
	dbf	d6,.row
	add.l	#PLANESIZE,a0
	add.l	#PLANESIZE,a1
	dbf	d7,.pl
.x:	movem.l	(sp)+,d0-d7/a0-a3
	rts

;---------------------------------------------------------------------
; DrawStation: the whole screen of the current city
;---------------------------------------------------------------------
DrawStation:
	movem.l	d0-d7/a0-a6,-(sp)
	addq.w	#1,ScreenGen
	clr.w	ShowMap
	tst.w	HaveArt
	bne.s	.art
	move.w	#1,HaveArt
	move.w	#-1,ArtCity
	lea	SheetPic,a0
	lea	SheetBuf,a1
	bsr	LzUnpack
.art:	move.w	City,d0
	cmp.w	ArtCity,d0
	beq.s	.same
	move.w	d0,ArtCity
	lea	StationPics,a0
	lsl.w	#2,d0
	move.l	(a0,d0.w),a0
	lea	StationBg,a1
	bsr	LzUnpack
.same:	lea	StationBg,a0
	lea	MapBg,a1
	bsr	BlitAll
	bsr	Patches
	lea	MapBg,a0
	lea	BgBuf,a1
	bsr	BlitAll
	lea	Trains,a2
	move.w	#7,TR_DIRTY(a2)
	move.w	#7,TR_DIRTY+TR_SIZE(a2)
	bsr	TrainsToBg
	lea	BgBuf,a0
	lea	MapA,a1
	bsr	BlitAll
	lea	MapB,a1
	bsr	BlitAll
	lea	Trains,a2
	clr.w	TR_DIRTY(a2)
	clr.w	TR_DIRTY+TR_SIZE(a2)
	; the top bar and the panel
	lea	StationBg,a0
	lea	Screen,a1
	bsr	BlitAll
	bsr	ToScreen
	move.w	City,d0
	lsl.w	#2,d0
	lea	CityNames,a0
	move.l	(a0,d0.w),a0
	move.w	#178,d0
	moveq	#3,d1
	moveq	#C_WHITE,d2
	bsr	DrawTextCS
	lea	TabBtns,a0
	bsr	DrawButtons
	bsr	DrawNav
	; the city on the departures board
	move.l	#MapBg,DrawTarget
	move.w	City,d0
	lsl.w	#2,d0
	lea	CityNames,a0
	move.l	(a0,d0.w),a0
	moveq	#99,d0
	moveq	#27,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextC
	bsr	ToScreen
	lea	MapBg,a0			; (and into the other pictures)
	lea	BgBuf,a1
	moveq	#26,d0
	moveq	#35,d1
	bsr	BlitLines
	lea	MapA,a1
	bsr	BlitLines
	lea	MapB,a1
	bsr	BlitLines
	; nothing moving is on the screen now
	bsr	ForgetMoving
	lea	MapA,a0
	move.l	a0,MapFront
	lea	MapB,a0
	move.l	a0,MapBack
	clr.w	BackIdx
	addq.w	#1,BackIdx			; (MapB = buffer 1)
	move.w	#1,ShowPending			; show MapA at the next frame
	move.l	#MapA,MapNext
	clr.w	StationDirty
	move.b	#$ff,TopCoinOld			; the top bar fields all again
	move.b	#$ff,TopGemOld
	move.b	#$ff,TopIncOld
	move.l	#-1,TopStatOld
	move.w	#1,TopDirty
	move.w	#1,PanelDirty
	move.w	#1,TopBtnDirty
	move.w	#1,ShowMap
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ForgetMoving: no passenger, pop-up or bag is drawn in the map buffers
ForgetMoving:
	movem.l	d0/a0,-(sp)
	lea	Pass,a0
	moveq	#MAXP-1,d0
.p:	move.w	#-1,P_OX(a0)
	move.w	#-1,P_OX1(a0)
	lea	P_SIZE(a0),a0
	dbf	d0,.p
	lea	Pops,a0
	moveq	#NPOP-1,d0
.o:	move.w	#-1,PO_OX(a0)
	move.w	#-1,PO_OX1(a0)
	lea	PO_SIZE(a0),a0
	dbf	d0,.o
	move.w	#-1,BagOX			; (both buffers)
	move.w	#-1,BagOX+4
	move.w	#-1,WarnOX
	move.w	#-1,WarnOX+4
	move.w	#-1,SteamOX
	move.w	#-1,SteamOX+4
	clr.l	ToastShown
	clr.l	ToastShown+4
	movem.l	(sp)+,d0/a0
	rts

; Patches: the open desks, the coffee bar when bought, the city poster
; (from the sprite sheet into MapBg; colour 0 in the sheet is see-through)
Patches:
	movem.l	d0-d7/a0-a2,-(sp)
	lea	SheetBuf,a0
	lea	MapBg,a1
	moveq	#0,d7
.d:	cmp.w	NDesks,d7
	bhs.s	.cof0
	move.w	d7,d0
	lsl.w	#5,d0
	addq.w	#8-1,d0				; x = 8 + 32k - 1
	moveq	#50,d1
	moveq	#31,d2
	moveq	#18,d3
	moveq	#40,d4
	bsr	CopyMasked
	addq.w	#1,d7
	cmp.w	#4,d7
	bne.s	.d
.cof0:	moveq	#U_COFFEE,d0
	bsr	GetLevel
	tst.w	d0
	beq.s	.cof
	lea	SheetBuf,a0
	move.w	#135,d0
	moveq	#70,d1
	moveq	#39,d2
	moveq	#20,d3
	moveq	#43,d4
	bsr	CopyMasked
.cof:	lea	SheetBuf,a0
	move.w	#144,d0
	move.w	City,d1
	mulu	#18,d1
	add.w	#100,d1
	moveq	#24,d2
	moveq	#16,d3
	moveq	#25,d4
	bsr	CopyRectXY
	; V0.4b: the station grows (under everything else)
	bsr	StageOf
	tst.w	d0
	beq.s	.nst
	move.w	d0,d7
	moveq	#13,d0				; STATION HALL: canopy, lamps
	bsr	ShopPatch
	moveq	#14,d0
	bsr	ShopPatch
	cmp.w	#2,d7
	blo.s	.nst
	moveq	#15,d0				; GRAND TERMINAL: carpet, chandeliers, ring
.gt:	bsr	ShopPatch
	addq.w	#1,d0
	cmp.w	#19,d0
	bne.s	.gt
.nst:	; V0.4: the things bought in SHOPS, and the barrier over track 2
	moveq	#U_LINE,d0
	bsr	GetLevel
	tst.w	d0
	bne.s	.nbar
	moveq	#0,d0
	bsr	ShopPatch
.nbar:	moveq	#U_KIOSK,d0
	moveq	#1,d6				; patches 1..
	bsr	.items
	moveq	#U_DECOR,d0
	moveq	#4,d6
	bsr	.items
	moveq	#U_SIGNS,d0
	moveq	#9,d6
	bsr	.items
	bra.s	.crowd
.items:	bsr	GetLevel
	move.w	d0,d7
	beq.s	.ix
	subq.w	#1,d7
.il:	move.w	d6,d0
	bsr	ShopPatch
	addq.w	#1,d6
	dbf	d7,.il
.ix:	rts
.crowd:	; people sitting and standing around: more when more come
	moveq	#U_SPAWN,d0
	bsr	GetLevel
	ext.l	d0
	divu	#15,d0
	addq.w	#2,d0
	move.w	d0,d7				; how many
	move.w	City,d0
	lsl.w	#2,d0
	lea	CrowdTab,a2
	move.l	(a2,d0.w),a2
	lea	MapBg,a1
.cr:	move.w	(a2)+,d0
	bmi.s	.crx
	move.w	(a2)+,d1
	move.w	(a2)+,a0
	cmp.w	#-2,d0				; (the coffee bar's customers)
	beq.s	.cr
	bsr	SprDraw
	subq.w	#1,d7
	bne.s	.cr
.crx:	movem.l	(sp)+,d0-d7/a0-a2
	rts

; ShopPatch: d0 = item of ShopPatches -> into MapBg (see-through)
ShopPatch:
	movem.l	d0-d4/a0-a2,-(sp)
	lea	ShopPatches,a2
	mulu	#10,d0
	add.w	d0,a2
	movem.w	(a2),d0-d4			; x, sheet y, w, h, station y
	lea	SheetBuf,a0
	lea	MapBg,a1
	bsr	CopyMasked
	movem.l	(sp)+,d0-d4/a0-a2
	rts

; CopyMasked: like CopyRectXY, but colour 0 of the source is see-through
CopyMasked:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	d0,d5
	add.w	d2,d5
	addq.w	#7,d5
	lsr.w	#3,d5
	lsr.w	#3,d0
	sub.w	d0,d5
	subq.w	#1,d5				; bytes per row - 1
	mulu	#SCRW,d1
	add.w	d0,d1
	add.l	d1,a0
	mulu	#SCRW,d4
	add.w	d0,d4
	add.l	d4,a1
	subq.w	#1,d3
	move.l	#PLANESIZE,d7
.row:	move.w	d5,d6
	move.l	a0,a2
	move.l	a1,a3
.b:	move.l	a2,a4
	move.b	(a4),d0				; the mask: any plane set
	add.l	d7,a4
	or.b	(a4),d0
	add.l	d7,a4
	or.b	(a4),d0
	add.l	d7,a4
	or.b	(a4),d0
	add.l	d7,a4
	or.b	(a4),d0
	beq.s	.nb
	not.b	d0
	move.l	a2,a4
	move.l	a3,d4
	moveq	#NPLANES-1,d2
.p:	exg	d4,a3
	move.b	(a3),d1
	and.b	d0,d1
	or.b	(a4),d1
	move.b	d1,(a3)
	add.l	d7,a3
	exg	d4,a3
	add.l	d7,a4
	dbf	d2,.p
.nb:	addq.l	#1,a2
	addq.l	#1,a3
	dbf	d6,.b
	lea	SCRW(a0),a0
	lea	SCRW(a1),a1
	dbf	d3,.row
	movem.l	(sp)+,d0-d7/a0-a4
	rts

; RedrawDesks: a desk or the coffee bar changed - only that part again
RedrawDesks:
	movem.l	d0-d4/a0-a1,-(sp)
	clr.w	StationDirty
	lea	StationBg,a0
	lea	MapBg,a1
	moveq	#40,d0
	moveq	#64,d1
	bsr	BlitLines
	bsr	Patches
	lea	MapBg,a0
	lea	BgBuf,a1
	bsr	BlitLines
	lea	BgBuf,a0			; and the map buffers: all moving
	lea	MapA,a1				; things are drawn again
	bsr	BlitAll
	lea	MapB,a1
	bsr	BlitAll
	bsr	ForgetMoving
	movem.l	(sp)+,d0-d4/a0-a1
	rts

;---------------------------------------------------------------------
; The trains: built from pieces of the sprite sheet into BgBuf, then
; copied into each map buffer once
;---------------------------------------------------------------------
TrainsToBg:
	movem.l	d7/a2,-(sp)
	moveq	#0,d7
	lea	Trains,a2
.l:	btst	#2,TR_DIRTY+1(a2)
	beq.s	.n
	bclr	#2,TR_DIRTY+1(a2)
	or.w	#3,TR_DIRTY(a2)			; both map buffers need it
	bsr	TrainBg
.n:	lea	TR_SIZE(a2),a2
	addq.w	#1,d7
	cmp.w	#2,d7
	bne.s	.l
	movem.l	(sp)+,d7/a2
	rts

; TrainX: d7 = train -> d0 its byte offset in a line
TrainX:
	moveq	#TRK0X/8,d0
	tst.w	d7
	beq.s	.x
	moveq	#TRK1X/8,d0
.x:	rts

; TrainBg: a2 = train, d7 its number: the track and the train into BgBuf
TrainBg:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	TrainX
	move.w	d0,d6				; byte offset
	; the empty track from MapBg
	lea	MapBg+TRCLIP*SCRW,a0
	lea	BgBuf+TRCLIP*SCRW,a1
	add.w	d6,a0
	add.w	d6,a1
	move.l	a0,a3
	add.l	#PLANESIZE*4,a3
	move.l	a1,a4
	add.l	#PLANESIZE*4,a4
	move.w	#MAPB-TRCLIP-1,d0
.t:	move.l	(a0),(a1)
	move.l	PLANESIZE(a0),PLANESIZE(a1)
	move.l	PLANESIZE*2(a0),PLANESIZE*2(a1)
	move.l	PLANESIZE*3(a0),PLANESIZE*3(a1)
	move.l	(a3),(a4)
	lea	SCRW(a0),a0
	lea	SCRW(a1),a1
	lea	SCRW(a3),a3
	lea	SCRW(a4),a4
	dbf	d0,.t
	tst.w	TR_STATE(a2)
	beq	.x
	; the pieces: nose, seat rows (0-3 seats taken), tail
	move.w	TR_Y(a2),d4			; destination line
	moveq	#0,d1				; sheet line
	moveq	#NOSEH,d2
	bsr	.piece
	add.w	#NOSEH,d4
	moveq	#0,d5				; the row
	move.w	TR_FILLED(a2),d3
.r:	cmp.w	TR_ROWS(a2),d5
	bhs.s	.tail
	moveq	#3,d1				; taken in this row: filled - 3 r
	move.w	d3,d0
	sub.w	d5,d0
	sub.w	d5,d0
	sub.w	d5,d0
	bpl.s	.r1
	moveq	#0,d0
.r1:	cmp.w	d1,d0
	bls.s	.r2
	move.w	d1,d0
.r2:	mulu	#ROWH,d0
	add.w	#NOSEH,d0
	move.w	d0,d1
	moveq	#ROWH,d2
	bsr	.piece
	addq.w	#ROWH,d4
	addq.w	#1,d5
	bra.s	.r
.tail:	move.w	#NOSEH+4*ROWH,d1
	moveq	#TAILH,d2
	bsr	.piece
.x:	movem.l	(sp)+,d0-d7/a0-a4
	rts
; .piece: sheet lines d1.., d2 lines, to destination line d4 (clipped)
.piece:	movem.l	d0-d4/a0-a4,-(sp)
	subq.w	#1,d2
.pl:	cmp.w	#TRCLIP,d4
	blt.s	.pn
	cmp.w	#MAPB,d4
	bge.s	.pe
	move.w	d1,d0
	mulu	#SCRW,d0
	lea	SheetBuf+TRK0X/8,a0
	add.l	d0,a0
	move.w	d4,d0
	mulu	#SCRW,d0
	lea	BgBuf,a1
	add.l	d0,a1
	add.w	d6,a1
	move.l	(a0),(a1)
	move.l	PLANESIZE(a0),PLANESIZE(a1)
	move.l	PLANESIZE*2(a0),PLANESIZE*2(a1)
	move.l	PLANESIZE*3(a0),PLANESIZE*3(a1)
	move.l	a0,a3
	add.l	#PLANESIZE*4,a3
	move.l	a1,a4
	add.l	#PLANESIZE*4,a4
	move.l	(a3),(a4)
.pn:	addq.w	#1,d1
	addq.w	#1,d4
	dbf	d2,.pl
.pe:	movem.l	(sp)+,d0-d4/a0-a4
	rts

; TrackToMap: d7 = train: its track lines BgBuf -> a1 (a map buffer)
TrackToMap:
	movem.l	d0/a0-a4,-(sp)
	bsr	TrainX
	lea	BgBuf+TRCLIP*SCRW,a0
	add.w	d0,a0
	add.l	#TRCLIP*SCRW,a1
	add.w	d0,a1
	move.l	a0,a3
	add.l	#PLANESIZE*4,a3
	move.l	a1,a4
	add.l	#PLANESIZE*4,a4
	move.w	#MAPB-TRCLIP-1,d0
.t:	move.l	(a0),(a1)
	move.l	PLANESIZE(a0),PLANESIZE(a1)
	move.l	PLANESIZE*2(a0),PLANESIZE*2(a1)
	move.l	PLANESIZE*3(a0),PLANESIZE*3(a1)
	move.l	(a3),(a4)
	lea	SCRW(a0),a0
	lea	SCRW(a1),a1
	lea	SCRW(a3),a3
	lea	SCRW(a4),a4
	dbf	d0,.t
	movem.l	(sp)+,d0/a0-a4
	rts

;---------------------------------------------------------------------
; Sprites: people and the coin bag, 7 x 9, pre-shifted (sprites.s).
; d0 x (centre), d1 y (the feet), a0 = the look (0-7, 8 = bag), a1 = buffer
;---------------------------------------------------------------------
SprAddr:
	; -> a3 = the top line in the buffer (a1), d0 = shift
	subq.w	#3,d0
	subq.w	#7,d1
	mulu	#SCRW,d1
	move.w	d0,d2
	lsr.w	#4,d2
	add.w	d2,d2
	add.w	d2,d1
	move.l	a1,a3
	add.l	d1,a3
	and.w	#15,d0
	rts

SprDraw:
	movem.l	d0-d3/a0-a4,-(sp)
	move.l	a0,d3
	mulu	#SPRSIZE,d3
	lea	Sprites,a0
	add.l	d3,a0
	bsr	SprAddr
	move.w	d0,d2
	mulu	#SPRH*SPRROW,d0
	add.l	d0,a0				; the shift
	move.l	a3,a4
	add.l	#PLANESIZE*4,a4
	cmp.w	#9,d2				; 7 pixels in one word: word writes
	bls.s	.w
	moveq	#SPRH-1,d2
.r:	move.l	(a0)+,d1			; the mask (inverted)
	move.l	(a3),d3
	and.l	d1,d3
	or.l	(a0)+,d3
	move.l	d3,(a3)
	move.l	PLANESIZE(a3),d3
	and.l	d1,d3
	or.l	(a0)+,d3
	move.l	d3,PLANESIZE(a3)
	move.l	PLANESIZE*2(a3),d3
	and.l	d1,d3
	or.l	(a0)+,d3
	move.l	d3,PLANESIZE*2(a3)
	move.l	PLANESIZE*3(a3),d3
	and.l	d1,d3
	or.l	(a0)+,d3
	move.l	d3,PLANESIZE*3(a3)
	move.l	(a4),d3
	and.l	d1,d3
	or.l	(a0)+,d3
	move.l	d3,(a4)
	lea	SCRW(a3),a3
	lea	SCRW(a4),a4
	dbf	d2,.r
	movem.l	(sp)+,d0-d3/a0-a4
	rts
.w:	moveq	#SPRH-1,d2
.wr:	move.w	(a0),d1
	move.w	(a3),d3
	and.w	d1,d3
	or.w	4(a0),d3
	move.w	d3,(a3)
	move.w	PLANESIZE(a3),d3
	and.w	d1,d3
	or.w	8(a0),d3
	move.w	d3,PLANESIZE(a3)
	move.w	PLANESIZE*2(a3),d3
	and.w	d1,d3
	or.w	12(a0),d3
	move.w	d3,PLANESIZE*2(a3)
	move.w	PLANESIZE*3(a3),d3
	and.w	d1,d3
	or.w	16(a0),d3
	move.w	d3,PLANESIZE*3(a3)
	move.w	(a4),d3
	and.w	d1,d3
	or.w	20(a0),d3
	move.w	d3,(a4)
	lea	SPRROW(a0),a0
	lea	SCRW(a3),a3
	lea	SCRW(a4),a4
	dbf	d2,.wr
	movem.l	(sp)+,d0-d3/a0-a4
	rts

; SprErase: d0 x, d1 y, a1 = buffer: BgBuf back under the sprite
SprErase:
	movem.l	d0-d2/a0/a2-a4,-(sp)
	bsr	SprAddr
	move.l	a3,d0
	sub.l	a1,d0
	lea	BgBuf,a2
	add.l	d0,a2
	move.l	a3,a4
	add.l	#PLANESIZE*4,a4
	move.l	a2,a0
	add.l	#PLANESIZE*4,a0
	moveq	#SPRH-1,d2
	cmp.w	#9,d0
	bls.s	.w
.r:	move.l	(a2),(a3)
	move.l	PLANESIZE(a2),PLANESIZE(a3)
	move.l	PLANESIZE*2(a2),PLANESIZE*2(a3)
	move.l	PLANESIZE*3(a2),PLANESIZE*3(a3)
	move.l	(a0),(a4)
	lea	SCRW(a2),a2
	lea	SCRW(a3),a3
	lea	SCRW(a0),a0
	lea	SCRW(a4),a4
	dbf	d2,.r
	movem.l	(sp)+,d0-d2/a0/a2-a4
	rts
.w:	move.w	(a2),(a3)
	move.w	PLANESIZE(a2),PLANESIZE(a3)
	move.w	PLANESIZE*2(a2),PLANESIZE*2(a3)
	move.w	PLANESIZE*3(a2),PLANESIZE*3(a3)
	move.w	(a0),(a4)
	lea	SCRW(a2),a2
	lea	SCRW(a3),a3
	lea	SCRW(a0),a0
	lea	SCRW(a4),a4
	dbf	d2,.w
	movem.l	(sp)+,d0-d2/a0/a2-a4
	rts

;---------------------------------------------------------------------
; RenderMap: everything that moves, into the back map buffer
;---------------------------------------------------------------------
RenderMap:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	MapBack,a1
	move.w	BackIdx,d6
	add.w	d6,d6
	add.w	d6,d6				; 0 / 4: the offset of this buffer's
						; old position (P_OX / P_OX1 ...)
	; 1. who moved?  0 = stands where this buffer shows it, 1 = draw,
	;    2 = wipe the old place and draw (people standing in a queue
	;    are not drawn again: that is most of them)
	lea	Pass,a2
	lea	PRedraw,a3
	moveq	#MAXP-1,d7
.m:	moveq	#0,d2
	move.w	P_OX(a2,d6.w),d0
	bpl.s	.m1
	tst.w	P_STATE(a2)			; not drawn: draw it if it is there
	beq.s	.ms
	moveq	#1,d2
	bra.s	.ms
.m1:	moveq	#2,d2
	tst.w	P_STATE(a2)
	beq.s	.ms				; gone: wipe
	move.w	P_X(a2),d1
	lsr.w	#4,d1
	cmp.w	d1,d0
	bne.s	.ms
	move.w	P_Y(a2),d1
	lsr.w	#4,d1
	cmp.w	P_OY(a2,d6.w),d1
	bne.s	.ms
	moveq	#0,d2				; the same place
.ms:	move.b	d2,(a3)+
	lea	P_SIZE(a2),a2
	dbf	d7,.m
	; the list of those standing (NearRect only looks at them)
	move.l	#-1,DummyPass+P_OX		; (a passenger never drawn)
	move.l	#-1,DummyPass+P_OX1
	lea	Pass,a2
	lea	PRedraw,a3
	lea	StandList,a4
	moveq	#MAXP-1,d7
.sl:	tst.b	(a3)+
	bne.s	.sn
	tst.w	P_OX(a2,d6.w)
	bmi.s	.sn
	move.l	a2,(a4)+
.sn:	lea	P_SIZE(a2),a2
	dbf	d7,.sl
	clr.l	(a4)
	; wipe the old places (and redraw those standing next to them)
	lea	Pass,a2
	lea	PRedraw,a3
	moveq	#MAXP-1,d7
.e:	cmp.b	#2,(a3)+
	bne.s	.en
	move.w	P_OX(a2,d6.w),d0
	move.w	P_OY(a2,d6.w),d1
	bsr	SprErase
	move.w	#-1,P_OX(a2,d6.w)
	bsr	NearSprite
.en:	lea	P_SIZE(a2),a2
	dbf	d7,.e
	lea	BagOX,a2			; the bag (x.w y.w per buffer)
	move.w	BackIdx,d0
	lsl.w	#2,d0
	add.w	d0,a2
	move.w	(a2),d0
	bmi.s	.eb
	move.w	2(a2),d1
	bsr	SprErase
	move.w	#-1,(a2)
	bsr	NearSprite
.eb:	move.l	a1,a0				; text things: wipe their boxes
	lea	BgBuf,a0
	lea	Pops,a2
	moveq	#NPOP-1,d7
	move.w	BackIdx,d5
	beq.s	.eo
	moveq	#PO_OX1-PO_OX,d5
.eo:	move.w	PO_OX(a2,d5.w),d0
	bmi.s	.eon
	move.w	PO_OY(a2,d5.w),d1
	tst.w	PO_LIFE(a2)			; still there, same place: leave it
	beq.s	.eo1
	cmp.w	PO_X(a2),d0
	bne.s	.eo1
	cmp.w	PO_Y(a2),d1
	beq.s	.eon
.eo1:
	move.w	PO_W(a2),d2
	addq.w	#2,d2
	moveq	#9,d3
	bsr	CopyRectSD
	move.w	#-1,PO_OX(a2,d5.w)
	bsr	NearRect
.eon:	lea	PO_SIZE(a2),a2
	dbf	d7,.eo
	lea	WarnOX,a2
	bsr	.wipebox
	lea	SteamOX,a2
	bsr	.wipebox
	; the message box: only when it changed
	lea	ToastShown,a2
	move.w	BackIdx,d0
	lsl.w	#2,d0
	add.w	d0,a2
	move.l	ToastText,d0
	tst.w	ToastTimer
	bne.s	.tt
	moveq	#0,d0
.tt:	cmp.l	(a2),d0
	beq.s	.tsame
	move.l	d0,(a2)
	movem.l	d0/a1,-(sp)
	lea	BgBuf,a0
	moveq	#TOASTX,d0
	move.w	#TOASTY,d1
	move.w	#TOASTW,d2
	moveq	#11,d3
	bsr	CopyRectSD
	bsr	NearRect
	movem.l	(sp)+,d0/a1
	tst.l	d0
	beq.s	.tsame
	move.l	DrawTarget,-(sp)
	move.l	a1,DrawTarget
	move.l	d0,-(sp)
	moveq	#TOASTX,d0
	move.w	#TOASTY,d1
	move.w	#TOASTW,d2
	moveq	#11,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	move.l	(sp)+,a0
	move.w	#TOASTX+TOASTW/2,d0
	move.w	#TOASTY+2,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextC
	move.l	(sp)+,DrawTarget
.tsame:
	; 2. the trains
	bsr	TrainsToBg
	lea	Trains,a2
	moveq	#0,d7
	move.w	BackIdx,d5
.t:	btst	d5,TR_DIRTY+1(a2)
	beq.s	.tn
	bclr	d5,TR_DIRTY+1(a2)
	bsr	TrackToMap
.tn:	lea	TR_SIZE(a2),a2
	addq.w	#1,d7
	cmp.w	#2,d7
	bne.s	.t
	; 3. the coffee steam
	moveq	#U_COFFEE,d0
	bsr	GetLevel
	tst.w	d0
	beq.s	.ns
	move.l	FrameCount,d0
	lsr.w	#3,d0
	and.w	#3,d0
	move.w	#160,d0				; x
	move.l	FrameCount,d1
	lsr.w	#3,d1
	and.w	#3,d1
	neg.w	d1
	add.w	#53,d1				; y (rises)
	lea	SteamOX,a2
	bsr	.setbox
	moveq	#1,d2
	moveq	#2,d3
	moveq	#C_WHITE,d4
	move.l	DrawTarget,-(sp)
	move.l	a1,DrawTarget
	bsr	FillRect
	addq.w	#2,d0
	subq.w	#2,d1
	bsr	FillRect
	move.l	(sp)+,DrawTarget
.ns:	; 4. the coin bag (blinks before it goes)
	tst.w	BagOn
	beq.s	.nb
	cmp.w	#FPS*3,BagTimer
	bhi.s	.db
	btst	#3,FrameCount+3
	bne.s	.nb
.db:	move.w	BagX,d0
	move.w	BagY,d1
	lea	BagOX,a2
	move.w	BackIdx,d2
	lsl.w	#2,d2
	add.w	d2,a2
	move.w	d0,(a2)
	move.w	d1,2(a2)
	move.w	BagKind,d2			; bag, ghost, pickpocket, suitcase
	add.w	d2,d2
	move.w	.bspr(pc,d2.w),a0
	bra.s	.bk
.bspr:	dc.w	SPR_BAG,SPR_GHOST,SPR_THIEF,SPR_CASE
.bk:	bsr	SprDraw
.nb:	; 5. the passengers that moved or were wiped
	lea	Pass,a2
	lea	PRedraw,a3
	moveq	#MAXP-1,d7
.p:	tst.b	(a3)+
	beq.s	.pn
	tst.w	P_STATE(a2)
	beq.s	.pn
	move.w	P_X(a2),d0
	lsr.w	#4,d0
	move.w	P_Y(a2),d1
	lsr.w	#4,d1
	move.w	d0,P_OX(a2,d6.w)
	move.w	d1,P_OY(a2,d6.w)
	move.w	P_COL(a2),a0
	bsr	SprDraw
.pn:	lea	P_SIZE(a2),a2
	dbf	d7,.p
	; 6. pop-ups and the warning
	move.l	DrawTarget,-(sp)
	move.l	a1,DrawTarget
	lea	Pops,a2
	moveq	#NPOP-1,d7
	move.w	BackIdx,d5
	beq.s	.o
	moveq	#PO_OX1-PO_OX,d5
.o:	tst.w	PO_LIFE(a2)
	beq.s	.on
	move.w	PO_X(a2),d0
	move.w	PO_Y(a2),d1
	cmp.w	PO_OX(a2,d5.w),d0		; drawn there already
	bne.s	.o1
	cmp.w	PO_OY(a2,d5.w),d1
	beq.s	.on
.o1:
	move.w	d0,PO_OX(a2,d5.w)
	move.w	d1,PO_OY(a2,d5.w)
	lea	PO_TEXT(a2),a0
	moveq	#C_RED,d2			; (no shadow: half the work)
	bsr	DrawText
.on:	lea	PO_SIZE(a2),a2
	dbf	d7,.o
	tst.w	WarnOn
	beq.s	.nw
	btst	#4,FrameCount+3
	bne.s	.nw
	move.w	WarnX,d0
	move.w	WarnY,d1
	lea	WarnOX,a2
	move.w	WarnW,d2
	bsr	.setboxw
	move.l	WarnText,a0
	moveq	#C_RED,d2
	bsr	DrawTextS
.nw:	; V0.4b: the message box stays on top of the people walking by
	tst.w	ToastTimer
	beq.s	.nt
	move.l	FrameCount,d0
	and.w	#7,d0
	bne.s	.nt
	moveq	#TOASTX,d0
	move.w	#TOASTY,d1
	move.w	#TOASTW,d2
	moveq	#11,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	move.l	ToastText,a0
	move.w	#TOASTX+TOASTW/2,d0
	move.w	#TOASTY+2,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextC
.nt:	move.l	(sp)+,DrawTarget
	movem.l	(sp)+,d0-d7/a0-a6
	rts
; a text box (x.w, y.w per buffer at a2, then w at 8(a2))
.setbox:
	moveq	#4,d2
.setboxw:
	movem.l	d2/a2,-(sp)
	move.w	BackIdx,d2
	lsl.w	#2,d2
	add.w	d2,a2
	move.w	d0,(a2)
	move.w	d1,2(a2)
	movem.l	(sp)+,d2/a2
	move.w	d2,8(a2)
	rts
.wipebox:
	movem.l	d0-d3/a0/a2,-(sp)
	move.w	8(a2),d2
	move.w	BackIdx,d0
	lsl.w	#2,d0
	add.w	d0,a2
	move.w	(a2),d0
	bmi.s	.wx
	move.w	2(a2),d1
	subq.w	#2,d1
	addq.w	#2,d2
	moveq	#11,d3
	lea	BgBuf,a0
	bsr	CopyRectSD
	move.w	#-1,(a2)
	bsr	NearRect
.wx:	movem.l	(sp)+,d0-d3/a0/a2
	rts

; NearSprite: d0 x, d1 y of a sprite just wiped (32 pixels wide from
; (x-3) & -16): everybody standing there must be drawn again
NearSprite:
	movem.l	d0-d3,-(sp)
	subq.w	#3,d0
	and.w	#-16,d0
	subq.w	#7,d1
	moveq	#32,d2
	moveq	#SPRH,d3
	bsr.s	NearExact
	movem.l	(sp)+,d0-d3
	rts

; NearRect: d0 x, d1 y, d2 w, d3 h were wiped in this buffer (d6 = its
; P_OX offset): passengers that stand (PRedraw 0) and touch it -> 1
NearRect:
	movem.l	d0-d7/a2-a3,-(sp)
	subq.w	#8,d0				; (byte copies: a bit wider)
	add.w	#16,d2
	bra.s	NearDo
NearExact:					; (the same, no wider)
	movem.l	d0-d7/a2-a3,-(sp)
NearDo:	add.w	d0,d2				; right
	add.w	d1,d3				; bottom
	lea	StandList,a3
.l:	move.l	(a3)+,d4
	beq.s	.pop
	move.l	d4,a2
	move.w	P_OX(a2,d6.w),d4
	bmi.s	.l
	move.w	d4,d5
	subq.w	#3,d4				; the sprite: x-3 .. x+4
	addq.w	#4,d5
	cmp.w	d2,d4
	bge.s	.l
	cmp.w	d0,d5
	ble.s	.l
	move.w	P_OY(a2,d6.w),d4
	move.w	d4,d5
	subq.w	#7,d4				; y-7 .. y+2
	addq.w	#2,d5
	cmp.w	d3,d4
	bge.s	.l
	cmp.w	d1,d5
	ble.s	.l
	move.l	a2,d4				; its PRedraw byte -> 1
	sub.l	#Pass,d4
	lsr.w	#5,d4
	lea	PRedraw,a2
	move.b	#1,(a2,d4.w)
	move.l	#DummyPass,-4(a3)		; (once is enough: off the list)
	bra.s	.l
.pop:	; the pop-ups there are drawn again too
	lea	Pops,a2
	moveq	#NPOP-1,d7
	move.w	d6,d4
	lsl.w	#2,d4				; 0 / 16: PO_OX / PO_OX1
.o:	tst.w	PO_LIFE(a2)
	beq.s	.on
	move.w	PO_OX(a2,d4.w),d5
	bmi.s	.on
	cmp.w	d2,d5
	bge.s	.on
	add.w	PO_W(a2),d5
	addq.w	#2,d5
	cmp.w	d0,d5
	ble.s	.on
	move.w	PO_OY(a2,d4.w),d5
	cmp.w	d3,d5
	bge.s	.on
	add.w	#9,d5
	cmp.w	d1,d5
	ble.s	.on
	move.w	#-1,PO_OX(a2,d4.w)
.on:	lea	PO_SIZE(a2),a2
	dbf	d7,.o
	movem.l	(sp)+,d0-d7/a2-a3
	rts

; AnimPops: once a frame of game time - pop-ups float up and fade
AnimPops:
	movem.l	d0-d1/a2,-(sp)
	lea	Pops,a2
	moveq	#NPOP-1,d0
.o:	tst.w	PO_LIFE(a2)
	beq.s	.n
	subq.w	#1,PO_LIFE(a2)			; (they stay where they appear)
.n:	lea	PO_SIZE(a2),a2
	dbf	d0,.o
	movem.l	(sp)+,d0-d1/a2
	rts

; ShowBack: (in the vertical blank) show the buffer just drawn, swap
ShowBack:
	tst.w	ShowPending
	beq.s	.x
	clr.w	ShowPending
	move.l	a0,-(sp)
	move.l	MapNext,a0
	bsr	SetMapView
	move.l	(sp)+,a0
.x:	rts

; FlipMap: the back buffer is done: it is shown at the next frame
FlipMap:
	move.l	MapBack,MapNext
	move.w	#1,ShowPending
	move.l	MapFront,-(sp)
	move.l	MapBack,MapFront
	move.l	(sp)+,MapBack
	eor.w	#1,BackIdx
	rts

; MapOff: a full screen picture over the station (menus, messages): the
; last finished map into Screen and the split off.  V0.3: a flip still
; waiting for the vertical blank is cancelled first (it could show the
; station over a message box)
MapOff:
	movem.l	d0-d1/a0-a1,-(sp)
	clr.w	ShowPending
	tst.w	ShowMap
	beq.s	.v
	clr.w	ShowMap
	addq.w	#1,ScreenGen
	move.l	MapFront,a0
	lea	Screen,a1
	cmp.l	a0,a1
	beq.s	.v
	moveq	#MAPY,d0
	move.w	#MAPB,d1
	bsr	BlitLines
.v:	lea	Screen,a1
	cmp.l	MapShown,a1
	beq.s	.x
	bsr	WaitVBL
	lea	Screen,a0
	bsr	SetMapView
	clr.w	ShowPending
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts

;---------------------------------------------------------------------
; The top bar: coins, gems, income a minute - only what changed
;---------------------------------------------------------------------
DrawTop:
	movem.l	d0-d4/a0-a2,-(sp)
	clr.w	TopDirty
	bsr	ToScreen
	bsr	CoinsPtr
	lea	TopCoinStr,a1
	lea	TopCoinOld,a2
	bsr	B_Fmt
	lea	TopCoinStr,a1
	moveq	#14,d0
	moveq	#76,d2
	bsr	.field
	lea	TopGemStr,a0
	move.l	Gems,d0
	bsr	FmtNum
	lea	TopGemStr,a1
	lea	TopGemOld,a2
	moveq	#105,d0
	moveq	#38,d2
	bsr	.field
	lea	IncomeMin,a0
	lea	TopIncStr,a1
	bsr	B_Fmt
	lea	TxtPerMin,a0
	bsr	StrCat
	lea	TopIncStr,a1
	lea	TopIncOld,a2
	move.w	#222,d0
	moveq	#94,d2
	bsr	.field
	; the status line: DEV, SAVED or a tip
	lea	TxtNothing,a0
	moveq	#C_RED,d2
	tst.w	DevMode
	beq.s	.nd
	lea	TxtDev,a0
.nd:	tst.l	WarnMsg
	beq.s	.nw
	move.l	WarnMsg,a0
	moveq	#C_ORANGE,d2
.nw:	tst.w	SavedTimer
	beq.s	.nt
	lea	TxtSaved,a0
	moveq	#C_LIME,d2
.nt:	cmp.l	TopStatOld,a0
	beq.s	.x
	move.l	a0,TopStatOld
	movem.l	d2/a0,-(sp)
	move.w	#154,d0
	moveq	#14,d1
	moveq	#72,d2
	moveq	#8,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	movem.l	(sp)+,d2/a0
	move.w	#190,d0
	moveq	#14,d1
	bsr	DrawTextC
.x:	movem.l	(sp)+,d0-d4/a0-a2
	rts
; .field: the text at a1 into the field at d0 (width d2) when it is not
; the same as a2 (the text shown)
.field:	movem.l	d0-d4/a0-a2,-(sp)
	move.l	a1,a0
.c:	move.b	(a0)+,d3
	cmp.b	(a2)+,d3
	bne.s	.diff
	tst.b	d3
	bne.s	.c
	bra.s	.fx
.diff:	move.l	a1,a0
	move.l	4*8+4*4(sp),a2			; (the a2 we got)
	movem.l	(sp),d0-d4/a0-a2
.cp:	move.b	(a1)+,(a2)+
	bne.s	.cp
	movem.l	(sp),d0-d4/a0-a2
	moveq	#3,d1
	moveq	#7,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	move.l	a1,a0
	moveq	#C_YELLOW,d2
	cmp.l	#TopGemStr,a1
	bne.s	.c1
	moveq	#C_PINK,d2
.c1:	cmp.l	#TopIncStr,a1
	bne.s	.c2
	moveq	#C_LIME,d2
.c2:	moveq	#3,d1
	bsr	DrawText
.fx:	movem.l	(sp)+,d0-d4/a0-a2
	rts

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


DrawCards:
	movem.l	d0-d7/a0-a6,-(sp)
	clr.w	PanelDirty
	bsr	ToScreen
	; the tabs: the open one lit
	lea	TabBtns,a0
	moveq	#0,d0
.tb:	moveq	#0,d1
	btst	d0,AvailMask+1
	beq.s	.ta
	moveq	#8,d1				; purple: something to buy there
.ta:	cmp.w	Tab,d0
	bne.s	.tl
	moveq	#2,d1
.tl:	bsr	SetBtnFlag
	addq.w	#1,d0
	cmp.w	#4,d0
	bne.s	.tb
	moveq	#4,d0				; the buy mode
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
	; the icon
	move.w	d6,d0
	bpl.s	.ic
	moveq	#12,d0				; (the next city: a pin)
.ic:	lsl.w	#2,d0
	lea	IconTab,a0
	move.l	(a0,d0.w),a0
	move.w	d5,d0
	addq.w	#4,d0
	move.w	#CARDY+3,d1
	bsr	DrawIcon
	tst.w	d6
	bmi	NextCityCard
	; the name
	move.w	d6,d0
	bsr	UpgInfo
	move.l	UG_NAME(a1),a0
	move.w	d5,d0
	add.w	#15,d0
	move.w	#CARDY+4,d1
	moveq	#C_NAVY,d2
	bsr	DrawText
	; the level, top right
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
	lea	StrBuf,a1
	lea	TxtMax,a0
	bsr	StrCat
.nm:	lea	StrBuf,a0
	bsr	TextWidth
	neg.w	d0
	add.w	d5,d0
	add.w	#96,d0
	move.w	#CARDY+4,d1
	moveq	#C_DBLUE,d2
	bsr	DrawText
	; the hint
	move.w	d6,d0
	lsl.w	#2,d0
	lea	UpgHints,a0
	move.l	(a0,d0.w),a0
	move.w	d5,d0
	add.w	#50,d0
	move.w	#CARDY+15,d1
	moveq	#C_DGREEN,d2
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
	bsr	.last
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

; .last: d2 = what can be bought now -> CardLast (CardTick compares it)
.last:	move.l	a0,-(sp)
	lea	CardLast,a0
	add.w	d7,a0
	add.w	d7,a0
	move.w	d2,(a0)
	move.l	(sp)+,a0
	rts

; DrawIcon: a0 = icon (rectangles), d0 x, d1 y
DrawIcon:
	movem.l	d0-d6/a0,-(sp)
	move.w	d0,d5
	move.w	d1,d6
.l:	move.w	(a0)+,d0
	bmi.s	.x
	movem.w	(a0)+,d1-d4
	add.w	d5,d0
	add.w	d6,d1
	bsr	FillRect
	bra.s	.l
.x:	movem.l	(sp)+,d0-d6/a0
	rts

; CardTick: every 8th frame one card is checked: did what can be bought
; change?  Then only that card is drawn again (no full panel redraws)
CardTick:
	movem.l	d0-d7/a0-a6,-(sp)
	addq.w	#1,CardTickN
	move.w	CardTickN,d0
	move.w	d0,d1
	and.w	#7,d1
	bne.s	.x
	lsr.w	#3,d0
	and.l	#$ffff,d0
	divu	#3,d0
	swap	d0
	move.w	d0,d7				; the card
	move.w	Tab,d0
	mulu	#3,d0
	add.w	d7,d0
	lea	TabUpg,a0
	move.b	(a0,d0.w),d0
	ext.w	d0
	bmi.s	.city
	move.w	d0,d6
	bsr	MaxLevel
	move.w	d1,d2
	move.w	d6,d0
	bsr	GetLevel
	cmp.w	d2,d0
	bhs.s	.x				; maxed: nothing changes
	move.w	d6,d0
	bsr	BuyCount
	lea	CardLast,a0
	add.w	d7,a0
	add.w	d7,a0
	cmp.w	(a0),d1
	beq.s	.x
	bsr	ToScreen
	move.w	d6,d0
	bsr	DrawCard
	bra.s	.x
.city:	lea	CardLast,a0			; the next city: its bar now and then
	add.w	d7,a0
	add.w	d7,a0
	addq.w	#1,(a0)
	cmp.w	#12,(a0)
	blo.s	.x
	clr.w	(a0)
	bsr	ToScreen
	moveq	#-1,d0
	bsr	DrawCard
.x:	movem.l	(sp)+,d0-d7/a0-a6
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
	moveq	#110,d1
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
	bra	.time
.n4:	cmp.w	#U_SEATS,d4
	bne.s	.n5
	mulu	#3,d0
	add.w	#12,d0
	bra.s	.num
.n5:	cmp.w	#U_DESKS,d4
	beq.s	.n5a
	cmp.w	#U_LINE,d4			; V0.4: lines 1 / 2
	bne.s	.n5b
.n5a:	addq.w	#1,d0
	bra.s	.num
.n5b:	cmp.w	#U_DECOR,d4			; decoration, signs: +5 % a level
	beq.s	.pct
	cmp.w	#U_SIGNS,d4
	beq.s	.pct
	cmp.w	#U_KIOSK,d4
	bne.s	.n6
	lea	StatTmp,a0
	bsr	KioskValue
	bra.s	.big
.pct:	mulu	#5,d0
	ext.l	d0
	move.l	a1,a0
	move.b	#'+',(a0)+
	bsr	FmtNum
	move.b	#'%',(a0)+
	clr.b	(a0)
	move.l	a0,a1
	bra.s	.x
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

;---------------------------------------------------------------------
; V0.3: CheckAvail - which tabs have an upgrade you can buy now (bits
; 0-2 of AvailMask, bit 3: any).  When it changes, the tabs and the
; UPGRADE button turn purple / back.
;---------------------------------------------------------------------
CheckAvail:
	movem.l	d0-d7/a0-a2,-(sp)
	moveq	#0,d7				; the mask
	lea	TabUpg,a2
	moveq	#0,d6				; slot 0..8
.l:	move.b	(a2,d6.w),d0
	ext.w	d0
	bmi.s	.n
	move.w	d0,d5
	bsr	MaxLevel			; -> d1
	move.w	d5,d0
	bsr	GetLevel
	cmp.w	d1,d0
	bhs.s	.n				; at the top
	lea	CoinsTmp,a1
	bsr	CurCoins
	lea	CostCache,a1
	move.w	d5,d0
	lsl.w	#3,d0
	add.w	d0,a1
	lea	CoinsTmp,a0
	bsr	B_Cmp				; coins ? price
	blt.s	.n
	moveq	#0,d0
	move.w	d6,d0
	divu	#3,d0				; the tab
	bset	d0,d7
	bset	#4,d7
.n:	addq.w	#1,d6
	cmp.w	#12,d6
	bne.s	.l
	cmp.w	AvailMask,d7
	beq.s	.x
	move.w	d7,AvailMask
	tst.w	ShowMap				; (menus redraw it themselves)
	beq.s	.x
	bsr	DrawNav
	move.w	#1,PanelDirty
.x:	movem.l	(sp)+,d0-d7/a0-a2
	rts

; DrawNav: the bottom bar, UPGRADE purple when something can be bought
DrawNav:
	movem.l	d0-d1/a0,-(sp)
	bsr	ToScreen
	lea	NavBtns,a0
	moveq	#3,d0
	moveq	#0,d1
	btst	#4,AvailMask+1
	beq.s	.f
	moveq	#8,d1
.f:	bsr	SetBtnFlag
	bsr	DrawButtons
	movem.l	(sp)+,d0-d1/a0
	rts
