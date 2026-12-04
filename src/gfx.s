;=====================================================================
; gfx.s : drawing into the 5 bitplane screen with the CPU.
; Screen = 5 planes of 40 x 256 bytes one after the other.
; BgBuf has the same layout and keeps the picture of the current screen,
; so anything drawn on top can be wiped again (CopyBgRect).
;=====================================================================

; ClearScreen: all planes to colour 0
ClearScreen:
	movem.l	d0-d7/a0-a1,-(sp)
	lea	Screen+PLANESIZE*NPLANES,a0
	bra.s	ClearCommon
ClearBg:
	movem.l	d0-d7/a0-a1,-(sp)
	lea	BgBuf+PLANESIZE*NPLANES,a0
ClearCommon:
	moveq	#0,d0
	moveq	#0,d1
	moveq	#0,d2
	moveq	#0,d3
	moveq	#0,d4
	moveq	#0,d5
	moveq	#0,d6
	moveq	#0,d7
	move.w	#PLANESIZE*NPLANES/32-1,d0
	move.l	d1,a1
.l:	movem.l	d1-d7/a1,-(a0)
	dbf	d0,.l
	movem.l	(sp)+,d0-d7/a0-a1
	rts

; CopyBgAll: the whole background picture to the screen
CopyBgAll:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	#BgBuf,d0			; V2.3: in chip memory: the blitter
	cmp.l	#$200000,d0
	bhs.s	.cpu
	lea	CUSTOM,a5
	bsr	BlitWait
	move.l	#$09f00000,BLTCON0(a5)		; A -> D
	move.l	#-1,BLTAFWM(a5)
	clr.w	BLTAMOD(a5)
	clr.w	BLTDMOD(a5)
	move.l	#BgBuf,BLTAPT(a5)
	move.l	#Screen,BLTDPT(a5)
	move.w	#(PLANESIZE*NPLANES/128)<<6,BLTSIZE(a5)	; 64 words wide
	bsr	BlitWait
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.cpu:
	lea	BgBuf,a0
	lea	Screen,a1
	move.w	#PLANESIZE*NPLANES/48-1,d0
.l:	movem.l	(a0)+,d1-d7/a2-a4/a6
	movem.l	d1-d7/a2-a4/a6,(a1)
	lea	44(a1),a1
	move.l	(a0)+,(a1)+
	dbf	d0,.l
	; 51200 = 1066*48 + 32: the rest
	moveq	#7,d0
.r:	move.l	(a0)+,(a1)+
	dbf	d0,.r
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; CopyBgRect: d0 x, d1 y, d2 w, d3 h (pixels; widened to whole bytes)
CopyBgRect:
	movem.l	d0-d7/a0-a4/a6,-(sp)		; V2.4: the counts once, longs
	tst.w	d2				; in the middle
	ble	.x
	tst.w	d3
	ble	.x
	move.w	d0,d4
	add.w	d2,d4
	addq.w	#7,d4
	lsr.w	#3,d4				; end byte (excl)
	lsr.w	#3,d0				; first byte
	sub.w	d0,d4				; bytes per row
	moveq	#0,d1
	btst	#0,d0
	beq.s	.e
	moveq	#1,d1				; an odd first byte
	subq.w	#1,d4
.e:	move.w	d4,d2
	lsr.w	#2,d2
	subq.w	#1,d2				; longs - 1 (-1: none)
	and.w	#3,d4
	subq.w	#1,d4				; bytes after - 1 (-1: none)
	move.w	d0,d6
	move.l	4(sp),d0			; y (d1 on entry)
	mulu	#SCRW,d0
	add.w	d6,d0
	lea	BgBuf,a0
	lea	Screen,a1
	add.l	d0,a0
	add.l	d0,a1
	move.l	12(sp),d5			; height (d3 on entry)
	subq.w	#1,d5
	moveq	#NPLANES-1,d7
.pl:	move.l	a0,a2
	move.l	a1,a3
	move.w	d5,d6
.row:	move.l	a2,a4
	move.l	a3,a6
	tst.b	d1
	beq.s	.ev
	move.b	(a4)+,(a6)+
.ev:	move.w	d2,d0
	bmi.s	.nl
.lg:	move.l	(a4)+,(a6)+
	dbf	d0,.lg
.nl:	move.w	d4,d0
	bmi.s	.rd
.b:	move.b	(a4)+,(a6)+
	dbf	d0,.b
.rd:	lea	SCRW(a2),a2
	lea	SCRW(a3),a3
	dbf	d6,.row
	add.l	#PLANESIZE,a0
	add.l	#PLANESIZE,a1
	dbf	d7,.pl
.x:	movem.l	(sp)+,d0-d7/a0-a4/a6
	rts

; UnpackBg: a0 = packed full screen picture -> BgBuf
UnpackBg:
	move.l	a1,-(sp)
	lea	BgBuf,a1
	bsr	LzUnpack
	move.l	(sp)+,a1
	rts

;---------------------------------------------------------------------
; FillRect: d0 x, d1 y, d2 w, d3 h, d4 colour (pixel exact)
;---------------------------------------------------------------------
FillRect:
	movem.l	d0-d7/a0-a3/a5,-(sp)		; V2.3: the blitter fills it
	tst.w	d2
	ble	.x
	tst.w	d3
	ble	.x
	lea	CUSTOM,a5
	move.w	d0,d5
	add.w	d2,d5
	subq.w	#1,d5				; last x
	move.w	d0,d6
	and.w	#15,d6
	moveq	#-1,d7
	lsr.w	d6,d7				; first word mask
	move.w	d5,d6
	and.w	#15,d6
	move.w	#$8000,d2
	asr.w	d6,d2				; last word mask
	lsr.w	#4,d0				; first word
	lsr.w	#4,d5				; last word
	sub.w	d0,d5
	addq.w	#1,d5				; words
	mulu	#SCRW,d1
	add.w	d0,d0
	add.w	d0,d1
	move.l	DrawTarget,a0
	add.l	d1,a0
	move.w	#SCRW,d0			; modulo
	sub.w	d5,d0
	sub.w	d5,d0
	lsl.w	#6,d3
	or.w	d5,d3				; the size
	bsr	BlitWait
	move.w	d7,BLTAFWM(a5)
	move.w	d2,BLTALWM(a5)
	move.w	#$ffff,BLTADAT(a5)
	clr.w	BLTCON1(a5)
	move.w	d0,BLTCMOD(a5)
	move.w	d0,BLTDMOD(a5)
	moveq	#0,d6				; plane
.pl:	move.w	#$03fa,d1			; C, D: D = A or C (set)
	btst	d6,d4
	bne.s	.s
	move.w	#$030a,d1			; D = C and not A (clear)
.s:	bsr	BlitWait
	move.w	d1,BLTCON0(a5)
	move.l	a0,BLTCPT(a5)
	move.l	a0,BLTDPT(a5)
	move.w	d3,BLTSIZE(a5)
	add.l	#PLANESIZE,a0
	addq.w	#1,d6
	cmp.w	#NPLANES,d6
	bne.s	.pl
	bsr	BlitWait
.x:	movem.l	(sp)+,d0-d7/a0-a3/a5
	rts

; DrawBox: outline d0 x, d1 y, d2 w, d3 h, d4 colour
DrawBox:
	movem.l	d0-d3,-(sp)
	movem.l	d0-d3,-(sp)
	moveq	#1,d3
	bsr	FillRect			; top
	movem.l	(sp),d0-d3
	add.w	d3,d1
	subq.w	#1,d1
	moveq	#1,d3
	bsr	FillRect			; bottom
	movem.l	(sp),d0-d3
	moveq	#1,d2
	bsr	FillRect			; left
	movem.l	(sp)+,d0-d3
	add.w	d2,d0
	subq.w	#1,d0
	moveq	#1,d2
	bsr	FillRect			; right
	movem.l	(sp)+,d0-d3
	rts

; DrawPanel: raised panel d0 x, d1 y, d2 w, d3 h (body C_PANEL)
DrawPanel:
	move.l	d4,-(sp)
	moveq	#C_PANEL,d4
	bsr	DrawPanelCol
	move.l	(sp)+,d4
	rts

; DrawPanelCol: raised panel with body colour d4
DrawPanelCol:
	movem.l	d0-d5,-(sp)
	bsr	FillRect
	move.w	d4,d5
	moveq	#C_PANELL,d4
	cmp.w	#C_PANELL,d5
	bne.s	.l
	moveq	#C_LGREY,d4
.l:	movem.l	d0-d3,-(sp)
	moveq	#1,d3
	bsr	FillRect			; top light
	movem.l	(sp),d0-d3
	moveq	#1,d2
	bsr	FillRect			; left light
	movem.l	(sp),d0-d3
	moveq	#C_NAVY,d4
	add.w	d3,d1
	subq.w	#1,d1
	moveq	#1,d3
	bsr	FillRect			; bottom dark
	movem.l	(sp)+,d0-d3
	add.w	d2,d0
	subq.w	#1,d0
	moveq	#1,d2
	bsr	FillRect			; right dark
	movem.l	(sp)+,d0-d5
	rts

; DrawInset: sunken field d0 x, d1 y, d2 w, d3 h with body colour d4
DrawInset:
	movem.l	d0-d4,-(sp)
	bsr	FillRect
	movem.l	d0-d3,-(sp)
	moveq	#C_NAVY,d4
	moveq	#1,d3
	bsr	FillRect
	movem.l	(sp),d0-d3
	moveq	#1,d2
	bsr	FillRect
	movem.l	(sp),d0-d3
	moveq	#C_PANELL,d4
	add.w	d3,d1
	subq.w	#1,d1
	moveq	#1,d3
	bsr	FillRect
	movem.l	(sp)+,d0-d3
	add.w	d2,d0
	subq.w	#1,d0
	moveq	#1,d2
	bsr	FillRect
	movem.l	(sp)+,d0-d4
	rts

;---------------------------------------------------------------------
; DrawChar: d0 x, d1 y, d2 colour, d3 character
;---------------------------------------------------------------------
DrawChar:
	movem.l	d0-d7/a0-a2,-(sp)		; V2.4: faster - the rows once, then
	sub.w	#32,d3				; plane by plane, empty rows skipped
	and.w	#$7f,d3
	cmp.w	#96,d3
	blo.s	.ok
	sub.w	#32,d3				; (lowercase repeats)
.ok:	lsl.w	#3,d3
	lea	Font,a0
	add.w	d3,a0
	move.w	d0,d4
	and.w	#7,d4				; shift
	lsr.w	#3,d0
	mulu	#SCRW,d1
	add.w	d0,d1
	move.l	DrawTarget,a1
	add.l	d1,a1
	lea	CharRows,a2			; offset.w, left byte, right byte
	moveq	#0,d1				; offset
	moveq	#-1,d6				; rows - 1
	moveq	#7,d7
.mk:	moveq	#0,d5
	move.b	(a0)+,d5
	beq.s	.mn
	lsl.w	#8,d5
	lsr.w	d4,d5
	move.w	d1,(a2)+
	move.w	d5,d0
	lsr.w	#8,d0
	move.b	d0,(a2)+
	move.b	d5,(a2)+
	addq.w	#1,d6
.mn:	add.w	#SCRW,d1
	dbf	d7,.mk
	tst.w	d6
	bmi.s	.x				; a space
	moveq	#0,d3				; plane
.pl:	lea	CharRows,a2
	move.w	d6,d7
	btst	d3,d2
	beq.s	.cl
.st:	move.w	(a2)+,d0
	move.b	(a2)+,d1
	or.b	d1,(a1,d0.w)
	move.b	(a2)+,d1
	or.b	d1,1(a1,d0.w)
	dbf	d7,.st
	bra.s	.pn
.cl:	move.w	(a2)+,d0
	move.b	(a2)+,d1
	not.b	d1
	and.b	d1,(a1,d0.w)
	move.b	(a2)+,d1
	not.b	d1
	and.b	d1,1(a1,d0.w)
	dbf	d7,.cl
.pn:	add.l	#PLANESIZE,a1
	addq.w	#1,d3
	cmp.w	#NPLANES,d3
	bne.s	.pl
.x:	movem.l	(sp)+,d0-d7/a0-a2
	rts

;---------------------------------------------------------------------
; DrawText: a0 string, d0 x, d1 y, d2 colour.  Codes: 0 end,
; 10 new line (10 rows lower), 1 c = colour c for the rest.
; Returns d0 = x after the last character.
;---------------------------------------------------------------------
DrawText:
	movem.l	d1-d4/a0,-(sp)
	move.w	d0,d4
.l:	moveq	#0,d3
	move.b	(a0)+,d3
	beq.s	.x
	cmp.b	#10,d3
	bne.s	.n1
	move.w	d4,d0
	add.w	#10,d1
	bra.s	.l
.n1:	cmp.b	#1,d3
	bne.s	.n2
	tst.w	NoColCodes
	bne.s	.skip
	move.b	(a0)+,d2
	ext.w	d2
	bra.s	.l
.skip:	addq.l	#1,a0
	bra.s	.l
.n2:	bsr	DrawChar
	bsr	CharAdv				; proportional font
	bra.s	.l
.x:	movem.l	(sp)+,d1-d4/a0
	rts

; CharAdv: d3 = character -> d0 += its width + 1
CharAdv:
	move.l	d3,-(sp)
	sub.w	#32,d3
	and.w	#$7f,d3
	cmp.w	#96,d3
	blo.s	.ok
	moveq	#31,d3
.ok:	move.l	a0,-(sp)
	lea	FontW,a0
	move.b	(a0,d3.w),d3
	ext.w	d3
	add.w	d3,d0
	addq.w	#1,d0
	move.l	(sp)+,a0
	move.l	(sp)+,d3
	rts

; DrawTextS: text with a black shadow one pixel down/right
DrawTextS:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	a0,a1
	addq.w	#1,d0
	addq.w	#1,d1
	moveq	#C_BLACK,d2
	move.w	#1,NoColCodes
	bsr	DrawText
	clr.w	NoColCodes
	movem.l	(sp)+,d0-d2/a0-a1
	bra	DrawText

; TextWidth: a0 string -> d0 width in pixels of its first line
TextWidth:
	move.l	a0,-(sp)
	moveq	#0,d0
.l:	tst.b	(a0)
	beq.s	.x
	cmp.b	#10,(a0)
	beq.s	.x
	cmp.b	#1,(a0)
	bne.s	.c
	addq.l	#2,a0
	bra.s	.l
.c:	move.l	d3,-(sp)
	moveq	#0,d3
	move.b	(a0)+,d3
	bsr	CharAdv
	move.l	(sp)+,d3
	bra.s	.l
.x:	tst.w	d0
	beq.s	.z
	subq.w	#1,d0				; (no gap after the last one)
.z:	move.l	(sp)+,a0
	rts

; DrawTextC: centred on x = d0
DrawTextC:
	movem.l	d0/d3,-(sp)
	move.w	d0,d3
	bsr	TextWidth
	lsr.w	#1,d0
	sub.w	d0,d3
	move.w	d3,d0
	bsr	DrawText
	movem.l	(sp)+,d0/d3
	rts

DrawTextCS:
	movem.l	d0/d3,-(sp)
	move.w	d0,d3
	bsr	TextWidth
	lsr.w	#1,d0
	sub.w	d0,d3
	move.w	d3,d0
	bsr	DrawTextS
	movem.l	(sp)+,d0/d3
	rts

; DrawTextR: right aligned, ending at x = d0
DrawTextR:
	movem.l	d0/d3,-(sp)
	move.w	d0,d3
	bsr	TextWidth
	sub.w	d0,d3
	move.w	d3,d0
	bsr	DrawText
	movem.l	(sp)+,d0/d3
	rts

;---------------------------------------------------------------------
; DrawImage: a0 image (dc.w bytes, rows, mask flag + planes [+ mask]),
; d0 x (multiple of 8), d1 y
;---------------------------------------------------------------------
DrawImage:
	move.l	a1,-(sp)
	move.l	DrawTarget,a1
	bsr.s	DrawImageTo
	move.l	(sp)+,a1
	rts

; DrawImageTo: the same, a1 the picture to draw in (V2.2)
DrawImageTo:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	(a0)+,d2			; bytes per row
	move.w	(a0)+,d3			; rows
	move.w	(a0)+,d4			; mask?
	move.w	d2,d5
	mulu	d3,d5				; bytes per plane
	lsr.w	#3,d0
	mulu	#SCRW,d1
	add.w	d0,d1
	add.l	d1,a1
	lea	(a0),a3
	moveq	#NPLANES,d0
	mulu	d5,d0
	lea	(a0,d0.l),a4			; mask
	moveq	#NPLANES-1,d7
.pl:	move.l	a1,a2
	move.l	a4,-(sp)
	move.w	d3,d6
	subq.w	#1,d6
.row:	move.l	a2,a0
	move.w	d2,d1
	subq.w	#1,d1
	tst.w	d4
	beq.s	.cp
.m:	move.b	(a4)+,d0
	not.b	d0
	and.b	d0,(a0)
	move.b	(a3)+,d0
	or.b	d0,(a0)+
	dbf	d1,.m
	bra.s	.rn
.cp:	move.b	(a3)+,(a0)+
	dbf	d1,.cp
.rn:
	lea	SCRW(a2),a2
	dbf	d6,.row
	move.l	(sp)+,a4
	add.l	#PLANESIZE,a1
	dbf	d7,.pl
	movem.l	(sp)+,d0-d7/a0-a4
	rts

;---------------------------------------------------------------------
; DrawBob: a0 image WITH mask, d0 x (any), d1 y - into DrawTarget.
; The image is shifted with the CPU, byte by byte (no odd word access).
;---------------------------------------------------------------------
DrawBob:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	(a0)+,d2			; bytes per row
	move.w	(a0)+,d3			; rows
	addq.l	#2,a0				; (mask flag)
	move.w	d2,d5
	mulu	d3,d5				; bytes per plane
	move.w	d0,d4
	and.w	#7,d4				; shift
	lsr.w	#3,d0
	mulu	#SCRW,d1
	add.w	d0,d1
	move.l	DrawTarget,a1
	add.l	d1,a1				; first byte
	moveq	#NPLANES,d0
	mulu	d5,d0
	lea	(a0,d0.l),a4			; the mask
	moveq	#NPLANES-1,d7
.pl:	move.l	a1,a2
	move.l	a4,a3				; mask of this plane: from the start
	move.w	d3,d6
	subq.w	#1,d6
.row:	move.l	a2,-(sp)
	move.w	d2,d1
	subq.w	#1,d1
	moveq	#0,d0				; carry of the mask (low byte)
	swap	d7
	clr.w	d7				; carry of the data
.b:	moveq	#0,d5
	move.b	(a3)+,d5			; mask byte
	lsl.w	#8,d5
	lsr.w	d4,d5				; hi: this byte, lo: the next
	move.w	d5,-(sp)
	lsr.w	#8,d5
	or.b	d0,d5				; + the carry
	not.b	d5
	and.b	d5,(a2)
	moveq	#0,d5
	move.b	(a0)+,d5			; data byte
	lsl.w	#8,d5
	lsr.w	d4,d5
	move.w	d5,d0
	lsr.w	#8,d0
	or.b	d7,d0
	or.b	d0,(a2)+
	move.b	d5,d7				; data carry
	move.w	(sp)+,d0
	and.w	#$ff,d0				; mask carry
	dbf	d1,.b
	not.b	d0				; the last byte: the carries
	and.b	d0,(a2)
	or.b	d7,(a2)
	swap	d7
	move.l	(sp)+,a2
	lea	SCRW(a2),a2
	dbf	d6,.row
	add.l	#PLANESIZE,a1
	dbf	d7,.pl
	movem.l	(sp)+,d0-d7/a0-a4
	rts

;---------------------------------------------------------------------
; CopyBgLines: d0 first line, d1 lines - BgBuf to Screen (blitter)
;---------------------------------------------------------------------
CopyBgLines:
	movem.l	d0-d3/a0-a1/a5,-(sp)
	lea	CUSTOM,a5
	mulu	#SCRW,d0
	lea	BgBuf,a0
	lea	Screen,a1
	add.l	d0,a0
	add.l	d0,a1
	lsl.w	#6,d1
	or.w	#SCRW/2,d1			; size: lines x 20 words
	moveq	#NPLANES-1,d3
	bsr	BlitWait
	move.l	#$09f00000,BLTCON0(a5)
	move.l	#-1,BLTAFWM(a5)
	clr.w	BLTAMOD(a5)
	clr.w	BLTDMOD(a5)
.pl:	bsr	BlitWait
	move.l	a0,BLTAPT(a5)
	move.l	a1,BLTDPT(a5)
	move.w	d1,BLTSIZE(a5)
	add.l	#PLANESIZE,a0
	add.l	#PLANESIZE,a1
	dbf	d3,.pl
	bsr	BlitWait
	movem.l	(sp)+,d0-d3/a0-a1/a5
	rts

; ToBg / ToScreen: where the drawing routines draw
ToBg:	move.l	#BgBuf,DrawTarget
	rts
ToScreen:
	move.l	#Screen,DrawTarget
	rts
