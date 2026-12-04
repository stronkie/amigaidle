;=====================================================================
;
;   S T R O N K I E   S T A T I O N   T Y C O O N   -   loader
;
;   Shows the loading picture while the game ("Station.game") loads,
;   waits for fire (joystick, left mouse button or space bar is not
;   needed: the picture says PRESS FIRE), then starts the game.
;
;   The OS keeps running while we load: the picture is shown with our
;   own copper list, put in gb_LOFlist so the graphics vblank keeps it.
;
;   (c) 2026 Stronkie Soft - Mark Stronks
;=====================================================================
CUSTOM		equ	$dff000
	ifnd	ENHANCED
ENHANCED	equ	0
	endc
PICMINFREE	equ	1000000			; Enhanced: free memory needed for the picture
PICPLANE	equ	40*256
PICSIZE		equ	PICPLANE*5
COPSIZE		equ	400
PALSIZE		equ	64
CHIPSIZE	equ	PICSIZE+PALSIZE+COPSIZE+16

	section	code,code
Start:
	movem.l	d1-d7/a0-a6,-(sp)
	lea	CUSTOM,a5
	move.l	4.w,a6
	sub.l	a1,a1
	jsr	-294(a6)			; FindTask(0)
	move.l	d0,a4
	tst.l	172(a4)				; pr_CLI
	bne.s	.cli
	lea	92(a4),a0			; from Workbench: take its message
	jsr	-384(a6)			; WaitPort
	lea	92(a4),a0
	jsr	-372(a6)			; GetMsg
	move.l	d0,WBMsg
.cli:	lea	GfxName,a1
	jsr	-408(a6)			; OldOpenLibrary
	move.l	d0,GfxBase
	beq	.exit
	lea	DosName,a1
	jsr	-408(a6)
	move.l	d0,DosBase
	beq	.exit
	ifne	ENHANCED
	; the Enhanced edition is big: with little memory free, no picture
	; (it would still be in memory while the game loads)
	moveq	#0,d1
	jsr	-216(a6)			; AvailMem(MEMF_ANY)
	cmp.l	#PICMINFREE,d0
	blo	.load
	endc
	; chip memory for the picture, the copper list and a blank sprite
	move.l	#CHIPSIZE,d0
	move.l	#$10002,d1			; MEMF_CHIP|MEMF_CLEAR
	jsr	-198(a6)			; AllocMem
	move.l	d0,ChipMem
	beq	.load				; no memory: just load the game
	bsr	ShowPicture
.load:	; load the game
	move.l	DosBase,a6
	move.l	#GameName,d1
	jsr	-150(a6)			; LoadSeg
	move.l	d0,GameSeg
	beq	.nogame
	tst.l	ChipMem
	beq.s	.run
	bsr	WaitFire
	bsr	HidePicture
.run:	; start the game: a0 -> "GZTL", the game skips the WB message
	move.l	GameSeg,d0
	lsl.l	#2,d0
	move.l	d0,a1
	addq.l	#4,a1
	lea	LoaderArg,a0
	moveq	#LoaderArgEnd-LoaderArg,d0
	jsr	(a1)
	move.l	DosBase,a6
	move.l	GameSeg,d1
	jsr	-156(a6)			; UnLoadSeg
	bra.s	.exit
.nogame:	; could not load: flash and leave
	tst.l	ChipMem
	beq.s	.exit
	bsr	HidePicture
.exit:	move.l	4.w,a6
	move.l	DosBase,d0
	beq.s	.nd
	move.l	d0,a1
	jsr	-414(a6)			; CloseLibrary
.nd:	move.l	GfxBase,d0
	beq.s	.ng
	move.l	d0,a1
	jsr	-414(a6)
.ng:	move.l	WBMsg,d0
	beq.s	.nw
	jsr	-132(a6)			; Forbid
	move.l	d0,a1
	jsr	-378(a6)			; ReplyMsg
.nw:	movem.l	(sp)+,d1-d7/a0-a6
	moveq	#0,d0
	rts

;---------------------------------------------------------------------
; ShowPicture: copy the picture to chip memory, build a copper list,
; switch the OS display off and fade the picture in
;---------------------------------------------------------------------
ShowPicture:
	movem.l	d0-d7/a0-a6,-(sp)
	; the picture comes from its own file, straight into chip memory:
	; nothing of it stays in memory while the game runs
	move.l	DosBase,a6
	move.l	#PicName,d1
	move.l	#1005,d2			; MODE_OLDFILE
	jsr	-30(a6)				; Open
	move.l	d0,d7
	beq	.nopic
	move.l	d7,d1
	move.l	ChipMem,d2
	move.l	#PICSIZE+PALSIZE,d3
	jsr	-42(a6)				; Read
	move.l	d0,d6
	move.l	d7,d1
	jsr	-36(a6)				; Close
	cmp.l	#PICSIZE+PALSIZE,d6
	bne	.nopic
	move.l	4.w,a6
	move.l	ChipMem,a1
	add.l	#PICSIZE+PALSIZE,a1
	; a1 = blank sprite (4 zero longs, cleared by AllocMem), then the copper list
	move.l	a1,d5
	lea	16(a1),a1
	move.l	a1,CopList
	move.l	#$008e2c81,(a1)+		; DIWSTRT
	move.l	#$00902cc1,(a1)+		; DIWSTOP
	move.l	#$00920038,(a1)+		; DDFSTRT
	move.l	#$009400d0,(a1)+		; DDFSTOP
	move.l	#$01005200,(a1)+		; BPLCON0: 5 planes
	move.l	#$01020000,(a1)+
	move.l	#$01040000,(a1)+
	move.l	#$01080000,(a1)+
	move.l	#$010a0000,(a1)+
	move.l	ChipMem,d0			; bitplane pointers
	move.w	#$e0,d1
	moveq	#4,d2
.bp:	move.w	d1,(a1)+
	swap	d0
	move.w	d0,(a1)+
	addq.w	#2,d1
	move.w	d1,(a1)+
	swap	d0
	move.w	d0,(a1)+
	addq.w	#2,d1
	add.l	#PICPLANE,d0
	dbf	d2,.bp
	move.w	#$120,d1			; all sprites blank
	moveq	#7,d2
.sp:	move.w	d1,(a1)+
	swap	d5
	move.w	d5,(a1)+
	addq.w	#2,d1
	move.w	d1,(a1)+
	swap	d5
	move.w	d5,(a1)+
	addq.w	#2,d1
	dbf	d2,.sp
	move.l	a1,CopCols			; colours, all black for now
	move.w	#$180,d1
	moveq	#31,d2
.co:	move.w	d1,(a1)+
	clr.w	(a1)+
	addq.w	#2,d1
	dbf	d2,.co
	move.l	#$fffffffe,(a1)+
	; the OS display off, ours on (the vblank reloads gb_LOFlist)
	move.l	GfxBase,a6
	move.l	34(a6),OldView			; gb_ActiView
	sub.l	a1,a1
	jsr	-222(a6)			; LoadView(0)
	jsr	-270(a6)			; WaitTOF
	jsr	-270(a6)
	move.l	$32(a6),OldLOF			; gb_LOFlist
	move.l	$36(a6),OldSHF			; gb_SHFlist
	move.l	CopList,d0
	move.l	d0,$32(a6)
	move.l	d0,$36(a6)
	move.l	d0,CUSTOM+$80			; COP1LC
	jsr	-270(a6)
	; fade in
	moveq	#0,d7
.fi:	move.w	d7,d0
	bsr	SetFade
	jsr	-270(a6)
	addq.w	#1,d7
	cmp.w	#17,d7
	bne.s	.fi
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.nopic:	; no picture file: give the memory back, just load the game
	move.l	4.w,a6
	move.l	ChipMem,a1
	move.l	#CHIPSIZE,d0
	jsr	-210(a6)			; FreeMem
	clr.l	ChipMem
	movem.l	(sp)+,d0-d7/a0-a6
	rts

;---------------------------------------------------------------------
; HidePicture: fade out, give the display back to the OS, free the memory
;---------------------------------------------------------------------
HidePicture:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	GfxBase,a6
	moveq	#16,d7
.fo:	move.w	d7,d0
	bsr	SetFade
	jsr	-270(a6)
	subq.w	#1,d7
	bpl.s	.fo
	move.l	OldLOF,$32(a6)
	move.l	OldSHF,$36(a6)
	move.l	OldView,a1
	jsr	-222(a6)			; LoadView(old)
	jsr	-270(a6)
	jsr	-270(a6)
	move.l	4.w,a6
	move.l	ChipMem,a1
	move.l	#CHIPSIZE,d0
	jsr	-210(a6)			; FreeMem
	clr.l	ChipMem
	movem.l	(sp)+,d0-d7/a0-a6
	rts

;---------------------------------------------------------------------
; SetFade: d0 = 0..16 -> the colours of the copper list
;---------------------------------------------------------------------
SetFade:
	movem.l	d0-d5/a0-a1,-(sp)
	move.l	ChipMem,a0
	add.l	#PICSIZE,a0			; the palette after the planes
	move.l	CopCols,a1
	moveq	#31,d5
.c:	move.w	(a0)+,d1
	moveq	#0,d4
	move.w	d1,d2			; blue
	and.w	#$f,d2
	mulu	d0,d2
	lsr.w	#4,d2
	or.w	d2,d4
	move.w	d1,d2			; green
	lsr.w	#4,d2
	and.w	#$f,d2
	mulu	d0,d2
	lsr.w	#4,d2
	lsl.w	#4,d2
	or.w	d2,d4
	move.w	d1,d2			; red
	lsr.w	#8,d2
	and.w	#$f,d2
	mulu	d0,d2
	lsr.w	#4,d2
	lsl.w	#8,d2
	or.w	d2,d4
	move.w	d4,2(a1)
	addq.l	#4,a1
	dbf	d5,.c
	movem.l	(sp)+,d0-d5/a0-a1
	rts

;---------------------------------------------------------------------
; WaitFire: joystick fire (port 2) or the left mouse button.  The
; button must first be up, so a click during loading does not count.
;---------------------------------------------------------------------
WaitFire:
	movem.l	d0-d1/a6,-(sp)
	move.l	GfxBase,a6
.up:	jsr	-270(a6)
	move.b	$bfe001,d0
	not.b	d0
	and.b	#$c0,d0
	bne.s	.up
.dn:	jsr	-270(a6)
	move.b	$bfe001,d0
	not.b	d0
	and.b	#$c0,d0
	beq.s	.dn
	movem.l	(sp)+,d0-d1/a6
	rts

GfxName:	dc.b	'graphics.library',0
DosName:	dc.b	'dos.library',0
GameName:	dc.b	'Station.game',0
PicName:	dc.b	'Station.pic',0
	even
LoaderArg:	dc.b	'SSTL',10
LoaderArgEnd:
	even

	section	vars,bss
WBMsg:		ds.l	1
GfxBase:	ds.l	1
DosBase:	ds.l	1
ChipMem:	ds.l	1
CopList:	ds.l	1
CopCols:	ds.l	1
OldView:	ds.l	1
OldLOF:		ds.l	1
OldSHF:		ds.l	1
GameSeg:	ds.l	1

