;=====================================================================
; system.s : taking over and giving back the machine, the frame loop,
; copper list, mouse / keyboard, random numbers and disk access.
; (from Stronkie's Rescue Tycoon, the same as in Ghost Zappers: Tycoon V2.4 (tested
; on a stock A500 with Kickstart / Workbench 1.3 and the trapdoor RAM)).
;=====================================================================

SysInit:
	move.l	4.w,a6
	move.l	a6,ExecBase
	sub.l	a1,a1
	jsr	-294(a6)			; FindTask(0)
	move.l	d0,a4
	move.l	a4,OurProc
	move.l	184(a4),OldWinPtr		; pr_WindowPtr
	move.l	#-1,184(a4)			; no DOS requesters: they would be invisible
	tst.w	LoaderMode			; the loader has the WB message
	bne.s	.cli
	tst.l	172(a4)				; pr_CLI
	bne.s	.cli
	lea	92(a4),a0			; started from Workbench: get its message
	jsr	-384(a6)			; WaitPort
	lea	92(a4),a0
	jsr	-372(a6)			; GetMsg
	move.l	d0,WBMsg
.cli:
	lea	GfxName,a1
	jsr	-408(a6)			; OldOpenLibrary
	move.l	d0,GfxBase
	beq	.fail
	lea	DosName,a1
	jsr	-408(a6)
	move.l	d0,DosBase
	beq	.fail
	bsr	OpenTrackdisk
	bsr	BuildCopper
	bsr	TakeSystem
	moveq	#0,d0
	rts
.fail:	moveq	#-1,d0
	rts

SysExit:
	bsr	ReleaseSystem
	bsr	CloseTrackdisk
	move.l	OurProc,d0
	beq.s	.nopr
	move.l	d0,a0
	move.l	OldWinPtr,184(a0)
.nopr:
	move.l	ExecBase,a6
	move.l	DosBase,d0
	beq.s	.nodos
	move.l	d0,a1
	jsr	-414(a6)			; CloseLibrary
.nodos:	move.l	GfxBase,d0
	beq.s	.nogfx
	move.l	d0,a1
	jsr	-414(a6)
.nogfx:	move.l	WBMsg,d0
	beq.s	.nowb
	jsr	-132(a6)			; Forbid
	move.l	d0,a1
	jsr	-378(a6)			; ReplyMsg
.nowb:	rts

;---------------------------------------------------------------------
; TakeSystem: switch off the OS display / interrupts and take over
;---------------------------------------------------------------------
TakeSystem:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	GfxBase,a6
	move.l	34(a6),OldView			; gb_ActiView
	sub.l	a1,a1
	jsr	-222(a6)			; LoadView(NULL)
	jsr	-270(a6)			; WaitTOF
	jsr	-270(a6)
	move.l	ExecBase,a6
	jsr	-132(a6)			; Forbid
	lea	CUSTOM,a5
	move.w	DMACONR(a5),OldDma
	move.w	INTENAR(a5),OldInt
	move.w	ADKCONR(a5),OldAdk
	bsr	WaitVBL
	move.w	#$7fff,INTENA(a5)
	move.w	#$7fff,INTREQ(a5)
	move.w	#$7fff,INTREQ(a5)
	move.w	#$7fff,DMACON(a5)
	move.w	#$00ff,ADKCON(a5)
	move.w	#0,AUD0VOL(a5)
	move.w	#0,AUD1VOL(a5)
	move.w	#0,AUD2VOL(a5)
	move.w	#0,AUD3VOL(a5)
	move.w	#$ff00,POTGO(a5)		; right mouse button readable
	move.w	JOY0DAT(a5),OldJoy0
	move.l	#CopList,COP1LC(a5)
	move.w	d0,COPJMP1(a5)
	move.w	#$83e0,DMACON(a5)		; DMAEN|BPLEN|COPEN|BLTEN|SPREN
	bsr	FilterSave			; V2.0: the filter off (clear sound)
	bsr	VblInstall			; V2.4: the music in the interrupt
	movem.l	(sp)+,d0-d7/a0-a6
	rts

;---------------------------------------------------------------------
; ReleaseSystem: give the machine back to the OS
;---------------------------------------------------------------------
ReleaseSystem:
	tst.w	WHDMode				; WHDLoad gives the machine back itself
	beq.s	.os
	rts
.os:	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a5
	bsr	VblRemove			; V2.4
	bsr	BlitWait
	bsr	FilterRestore
	bsr	WaitVBL
	move.w	#$7fff,DMACON(a5)
	move.w	#$7fff,INTENA(a5)
	move.w	#$7fff,INTREQ(a5)
	move.w	#0,AUD0VOL(a5)
	move.w	#0,AUD1VOL(a5)
	move.w	#0,AUD2VOL(a5)
	move.w	#0,AUD3VOL(a5)
	move.l	GfxBase,a6
	move.l	38(a6),COP1LC(a5)		; gb_copinit
	move.w	d0,COPJMP1(a5)
	move.w	OldAdk,d0
	or.w	#$8000,d0
	move.w	#$7fff,ADKCON(a5)
	move.w	d0,ADKCON(a5)
	move.w	OldDma,d0
	or.w	#$8000,d0
	move.w	d0,DMACON(a5)
	bsr	CiaReplay			; timer interrupts the keyboard poll took
	move.w	#$7fff,INTREQ(a5)
	move.w	OldInt,d0
	or.w	#$c000,d0
	move.w	d0,INTENA(a5)
	move.l	OldView,a1
	jsr	-222(a6)			; LoadView(old)
	jsr	-270(a6)
	jsr	-270(a6)
	move.l	ExecBase,a6
	jsr	-138(a6)			; Permit
	lea	IntName,a1			; let Intuition rebuild its screens
	jsr	-408(a6)			; OldOpenLibrary
	tst.l	d0
	beq.s	.noint
	move.l	d0,a6
	jsr	-390(a6)			; RethinkDisplay
	move.l	a6,a1
	move.l	ExecBase,a6
	jsr	-414(a6)			; CloseLibrary
.noint:
	movem.l	(sp)+,d0-d7/a0-a6
	rts

;---------------------------------------------------------------------
; BuildCopper: bitplane and sprite pointers into the copper list
;---------------------------------------------------------------------
BuildCopper:
	movem.l	d0-d1/a0,-(sp)
	move.l	#Palette,PalPtr
	move.l	#CopCols+2,CurCols
	lea	CopBpl+2,a0
	move.l	#Screen,d0
	moveq	#NPLANES-1,d1
.p:	swap	d0
	move.w	d0,(a0)
	swap	d0
	move.w	d0,4(a0)
	addq.l	#8,a0
	add.l	#PLANESIZE,d0
	dbf	d1,.p
	lea	Screen,a0
	bsr	SetMapView
	lea	CopUi+2,a0
	move.l	#Screen+160*SCRW,d0
	moveq	#NPLANES-1,d1
.u:	swap	d0
	move.w	d0,(a0)
	swap	d0
	move.w	d0,4(a0)
	addq.l	#8,a0
	add.l	#PLANESIZE,d0
	dbf	d1,.u
	lea	CopSpr+2,a0
	lea	SprTable,a1
	moveq	#7,d1
.s:	move.l	(a1)+,d0
	swap	d0
	move.w	d0,(a0)
	swap	d0
	move.w	d0,4(a0)
	addq.l	#8,a0
	dbf	d1,.s
	move.w	#16,FadeLevel
	bsr	WritePalette
	movem.l	(sp)+,d0-d1/a0
	rts

; WritePalette: Palette faded by FadeLevel (0..16) -> copper colours
WritePalette:
	movem.l	d0-d4/a0-a1,-(sp)
	move.l	PalPtr,a0
	move.l	CurCols,a1
	move.w	FadeLevel,d4
	moveq	#31,d3
.c:	move.w	(a0)+,d0
	cmp.w	#16,d4
	beq.s	.full
	move.w	d0,d1				; red
	lsr.w	#8,d1
	mulu	d4,d1
	lsr.w	#4,d1
	lsl.w	#8,d1
	move.w	d0,d2				; green
	lsr.w	#4,d2
	and.w	#15,d2
	mulu	d4,d2
	lsr.w	#4,d2
	lsl.w	#4,d2
	or.w	d2,d1
	and.w	#15,d0				; blue
	mulu	d4,d0
	lsr.w	#4,d0
	or.w	d1,d0
.full:	move.w	d0,(a1)
	addq.l	#4,a1
	dbf	d3,.c
	movem.l	(sp)+,d0-d4/a0-a1
	rts

; FadeCol: d0 colour, d4 level 0..16 -> d0
FadeCol:
	movem.l	d1-d2,-(sp)
	move.w	d0,d1
	lsr.w	#8,d1
	mulu	d4,d1
	lsr.w	#4,d1
	lsl.w	#8,d1
	move.w	d0,d2
	lsr.w	#4,d2
	and.w	#15,d2
	mulu	d4,d2
	lsr.w	#4,d2
	lsl.w	#4,d2
	or.w	d2,d1
	and.w	#15,d0
	mulu	d4,d0
	lsr.w	#4,d0
	or.w	d1,d0
	movem.l	(sp)+,d1-d2
	rts

FadeIn:
	move.l	d0,-(sp)
	moveq	#0,d0
.l:	move.w	d0,FadeLevel
	bsr	WritePalette
	bsr	Frame
	addq.w	#2,d0
	cmp.w	#16,d0
	ble.s	.l
	move.w	#16,FadeLevel
	bsr	WritePalette
	move.l	(sp)+,d0
	rts

FadeOut:
	move.l	d0,-(sp)
	moveq	#16,d0
.l:	move.w	d0,FadeLevel
	bsr	WritePalette
	bsr	Frame
	subq.w	#2,d0
	bpl.s	.l
	clr.w	FadeLevel
	bsr	WritePalette
	move.l	(sp)+,d0
	rts

;---------------------------------------------------------------------
; Wait for the vertical blank (raster line 300)
;---------------------------------------------------------------------
WaitVBL:
	move.l	d0,-(sp)
.l1:	move.l	VPOSR(a5),d0
	and.l	#$1ff00,d0
	cmp.l	#$12c00,d0
	bne.s	.l1
.l2:	move.l	VPOSR(a5),d0
	and.l	#$1ff00,d0
	cmp.l	#$12c00,d0
	beq.s	.l2
	move.l	(sp)+,d0
	rts

;---------------------------------------------------------------------
; Frame: wait for the next frame, move the sprites, play the sound,
; read mouse and keyboard
;---------------------------------------------------------------------
Frame:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	WaitVBL
	jsr	ShowBack			; (when the interrupt didn't yet)
	bsr	UpdatePointer
	addq.l	#1,FrameCount
	tst.w	VblOn				; V2.4: (the interrupt plays them)
	bne.s	.ni
	addq.l	#1,VblCount
	jsr	ShowBack
	jsr	MusicTick
	jsr	SfxTick
.ni:	bsr	ReadInput
	tst.w	WhdQuitReq			; V0.3: HELP / F10 under WHDLoad
	bne.s	WhdQuitNow
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; WhdQuitNow: the game is saved, then back to WHDLoad
WhdQuitNow:
	clr.w	WhdQuitReq
	tst.w	InGame
	beq.s	.q
	bsr	SaveGame
.q:	move.l	WHDQuit,a0
	jmp	(a0)

;---------------------------------------------------------------------
; V2.4: the music and the sound effects play in the vertical blank
; interrupt (level 3): when a frame takes longer, the music goes on
;---------------------------------------------------------------------
VblInstall:
	tst.w	VblOn
	bne.s	.x
	movem.l	d0-d1/a0-a1/a5-a6,-(sp)
	sub.l	a0,a0				; 68000: the vectors start at 0
	tst.w	WHDMode				; (WHDLoad passes them on from there)
	bne.s	.v
	move.l	ExecBase,a6
	btst	#0,297(a6)			; AttnFlags: a 68010 or better?
	beq.s	.v
	lea	GetVbr(pc),a5
	jsr	-30(a6)				; Supervisor
	move.l	d0,a0
.v:	move.l	a0,VbrBase
	move.l	$6c(a0),OldVbl
	move.l	#VblIrq,$6c(a0)
	lea	CUSTOM,a5
	move.w	#$0020,INTREQ(a5)
	move.w	#$0020,INTREQ(a5)
	move.w	#1,VblOn
	move.w	#$c020,INTENA(a5)		; master + vertical blank
	movem.l	(sp)+,d0-d1/a0-a1/a5-a6
.x:	rts

GetVbr:	dc.l	$4e7a0801			; movec vbr,d0
	rte

VblRemove:
	tst.w	VblOn
	beq.s	.x
	movem.l	a0/a5,-(sp)
	lea	CUSTOM,a5
	move.w	#$0020,INTENA(a5)
	move.w	#$0020,INTREQ(a5)
	clr.w	VblOn
	move.l	VbrBase,a0
	move.l	OldVbl,$6c(a0)
	movem.l	(sp)+,a0/a5
.x:	rts

VblIrq:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a5
	btst	#5,INTREQR+1(a5)
	beq.s	.x
	move.w	#$0020,INTREQ(a5)
	move.w	#$0020,INTREQ(a5)
	addq.l	#1,VblCount			; Station Tycoon: the game's clock
	jsr	ShowBack			; the map buffer drawn last
	tst.w	SndLock				; the game is changing the sound
	bne.s	.x
	jsr	MusicTick
	jsr	SfxTick
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rte

; SetMapView: a0 = the picture shown on the station lines 24-159
; (Screen, MapA or MapB); call it in the vertical blank
SetMapView:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	a0,MapShown
	move.l	a0,d0
	add.l	#24*SCRW,d0
	lea	CopMap+2,a1
	moveq	#NPLANES-1,d1
.p:	swap	d0
	move.w	d0,(a1)
	swap	d0
	move.w	d0,4(a1)
	addq.l	#8,a1
	add.l	#PLANESIZE,d0
	dbf	d1,.p
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; Wait d0 frames
Wait:
	move.l	d0,-(sp)
	subq.w	#1,d0
	bmi.s	.x
.l:	bsr	Frame
	dbf	d0,.l
.x:	move.l	(sp)+,d0
	rts

;---------------------------------------------------------------------
; Sprite control words: d0 = x, d1 = y (screen), d2 = height -> d0.l
;---------------------------------------------------------------------
SprCtl:
	movem.l	d1-d4,-(sp)
	add.w	#128,d0				; hstart
	add.w	#$2c,d1				; vstart
	move.w	d1,d3
	add.w	d2,d3				; vstop
	moveq	#0,d4
	move.w	d1,d4
	lsl.w	#8,d4
	move.w	d0,d2
	lsr.w	#1,d2
	move.b	d2,d4				; pos word
	swap	d4
	move.w	d3,d2
	lsl.w	#8,d2				; vstop low
	btst	#8,d1
	beq.s	.n1
	bset	#2,d2
.n1:	btst	#8,d3
	beq.s	.n2
	bset	#1,d2
.n2:	btst	#0,d0
	beq.s	.n3
	bset	#0,d2
.n3:	move.w	d2,d4
	move.l	d4,d0
	movem.l	(sp)+,d1-d4
	rts

UpdatePointer:
	move.w	MouseX,d0
	move.w	MouseY,d1
	moveq	#POINTERH,d2
	lea	SprPointer,a0
	tst.w	Busy
	beq.s	.n
	moveq	#BUSYH,d2
	lea	SprBusy,a0
.n:	bsr	SprCtl
	move.l	d0,(a0)
	move.l	a0,d0				; pointer sprite in the copper list
	swap	d0
	move.w	d0,CopSpr+2
	swap	d0
	move.w	d0,CopSpr+6
	rts

;---------------------------------------------------------------------
; Input: mouse (port 1), joystick fire, keyboard
;---------------------------------------------------------------------
ReadInput:
	movem.l	d0-d3/a0,-(sp)
	bsr	ReadKeyboard
	move.w	JOY0DAT(a5),d0
	move.w	OldJoy0,d1
	move.w	d0,OldJoy0
	move.b	d0,d2				; x counter
	sub.b	d1,d2
	ext.w	d2
	move.w	d0,d3
	lsr.w	#8,d3
	lsr.w	#8,d1
	sub.b	d1,d3
	ext.w	d3
	tst.w	MouseLock
	bne.s	.lock
	add.w	d2,MouseX
	add.w	d3,MouseY
	bsr	JoyPointer
.lock:	move.w	MouseX,d0
	bpl.s	.x1
	moveq	#0,d0
.x1:	cmp.w	#319,d0
	ble.s	.x2
	move.w	#319,d0
.x2:	move.w	d0,MouseX
	move.w	MouseY,d0
	bpl.s	.y1
	moveq	#0,d0
.y1:	cmp.w	#255,d0
	ble.s	.y2
	move.w	#255,d0
.y2:	move.w	d0,MouseY
	; buttons: bit 0 left (or joystick fire), bit 1 right
	moveq	#0,d1
	btst	#6,CIAA_PRA
	bne.s	.nl
	bset	#0,d1
.nl:	btst	#7,CIAA_PRA			; fire on a joystick in port 2
	bne.s	.nf
	bset	#0,d1
.nf:	btst	#10-8,POTGOR(a5)		; bit 10 = right mouse button
	bne.s	.nr
	bset	#1,d1
.nr:	move.w	Buttons,d0
	move.w	d1,Buttons
	not.w	d0
	and.w	d1,d0
	or.w	d0,Clicks			; new presses, cleared by the reader
	movem.l	(sp)+,d0-d3/a0
	rts

; JoyPointer: a joystick in port 2 moves the pointer too (fire = click)
JoyPointer:
	movem.l	d0-d2,-(sp)
	move.w	JOY1DAT(a5),d0
	moveq	#0,d1				; dx
	moveq	#0,d2				; dy
	btst	#1,d0
	beq.s	.nr
	moveq	#1,d1
.nr:	btst	#9,d0
	beq.s	.nl
	moveq	#-1,d1
.nl:	move.w	d0,-(sp)
	lsr.w	#1,d0
	eor.w	d0,(sp)
	move.w	(sp)+,d0
	btst	#0,d0
	beq.s	.nd
	moveq	#1,d2
.nd:	btst	#8,d0
	beq.s	.nu
	moveq	#-1,d2
.nu:	move.w	d1,d0
	or.w	d2,d0
	bne.s	.mv
	move.w	#2,JoyAcc
	bra.s	.x
.mv:	move.w	JoyAcc,d0
	cmp.w	#10,d0
	bhs.s	.f
	addq.w	#1,JoyAcc
.f:	lsr.w	#1,d0
	muls	d0,d1
	muls	d0,d2
	add.w	d1,MouseX
	add.w	d2,MouseY
.x:	movem.l	(sp)+,d0-d2
	rts

; Keyboard: polled CIA-A serial port with manual handshake (from GZ)
ReadKeyboard:
	movem.l	d0-d1/a0,-(sp)
	move.b	CIAA_ICR,d0
	or.b	d0,IcrLost			; flags the OS may still be waiting for
	btst	#3,d0
	beq.s	.none
	move.b	CIAA_SDR,d0
	bset	#6,CIAA_CRA			; handshake (SP output low)
	move.b	VHPOSR(a5),d1
.w1:	cmp.b	VHPOSR(a5),d1
	beq.s	.w1
	move.b	VHPOSR(a5),d1
.w2:	cmp.b	VHPOSR(a5),d1
	beq.s	.w2
	move.b	VHPOSR(a5),d1
.w3:	cmp.b	VHPOSR(a5),d1
	beq.s	.w3
	bclr	#6,CIAA_CRA
	not.b	d0
	ror.b	#1,d0
	moveq	#0,d1
	move.b	d0,d1
	and.w	#$7f,d1
	lea	KeyMap,a0
	tst.b	d0
	bmi.s	.up
	st	(a0,d1.w)
	move.b	d1,LastKey
	cmp.b	#$5f,d1				; HELP (V0.3) or F10 under WHDLoad: quit
	beq.s	.q
	cmp.b	#$59,d1
	bne.s	.nq
.q:	tst.w	WHDMode
	beq.s	.nq
	move.w	#1,WhdQuitReq			; V0.3: Frame quits (after the high scores)
.nq:
	bra.s	.none
.up:	clr.b	(a0,d1.w)
.none:	movem.l	(sp)+,d0-d1/a0
	rts

; GetKey: raw code of the last key press in d0 (or -1), clears it
GetKey:
	moveq	#0,d0
	move.b	LastKey,d0
	move.b	#$ff,LastKey
	cmp.b	#$ff,d0
	bne.s	.r
	moveq	#-1,d0
.r:	rts

; RawToAscii: d0 raw -> d0 ascii (0 if none)
RawToAscii:
	cmp.w	#$40,d0
	beq.s	.sp
	bhi.s	.z
	move.l	a0,-(sp)
	lea	RawAscii,a0
	move.b	(a0,d0.w),d0
	ext.w	d0
	move.l	(sp)+,a0
	rts
.sp:	moveq	#' ',d0
	rts
.z:	moveq	#0,d0
	rts

; TakeClick: d0 = 1 left click, 2 right click, 0 none (clears them)
TakeClick:
	moveq	#0,d0
	btst	#0,Clicks+1
	beq.s	.r
	moveq	#1,d0
	bra.s	.x
.r:	btst	#1,Clicks+1
	beq.s	.x
	moveq	#2,d0
.x:	clr.w	Clicks
	rts

; FlushInput: forget clicks and keys
FlushInput:
	clr.w	Clicks
	move.b	#$ff,LastKey
	rts

;---------------------------------------------------------------------
; Random number (xorshift32) -> d0
;---------------------------------------------------------------------
Random:
	move.l	d1,-(sp)
	move.l	RandSeed,d0
	move.l	d0,d1
	lsl.l	#8,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,d1
	swap	d1
	lsr.w	#1,d1
	and.l	#$7fff,d1
	eor.l	d1,d0
	move.l	d0,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,RandSeed
	move.l	(sp)+,d1
	rts

; RandRange: d0 = max (exclusive, 1..32767) -> d0 = 0..max-1
RandRange:
	move.l	d1,-(sp)
	move.w	d0,d1
	bne.s	.ok
	moveq	#1,d1
.ok:	bsr	Random
	and.l	#$7fff,d0
	divu	d1,d0
	swap	d0
	and.l	#$ffff,d0
	move.l	(sp)+,d1
	rts

; Chance: d0 = percent -> Z clear (ne) when the roll succeeds
Chance:
	move.l	d1,-(sp)
	move.w	d0,d1
	moveq	#100,d0
	bsr	RandRange
	cmp.w	d1,d0
	blo.s	.yes
	moveq	#0,d0
	move.l	(sp)+,d1
	tst.w	d0
	rts
.yes:	moveq	#1,d0
	move.l	(sp)+,d1
	tst.w	d0
	rts

;---------------------------------------------------------------------
; Disk: the OS runs only while a file is read or written
;---------------------------------------------------------------------
; LoadFile: a0 = name, a1 = buffer, d0 = max size -> d0 = bytes read (0 failed)
LoadFile:
	movem.l	d1-d7/a0-a6,-(sp)
	move.l	a0,d4
	move.l	a1,d5
	move.l	d0,d6
	bsr	OSOn
	move.l	d4,a0
	bsr	ProgPath
	move.l	a0,d1
	move.l	DosBase,a6
	move.l	#1005,d2			; MODE_OLDFILE
	jsr	-30(a6)				; Open
	move.l	d0,d7
	beq.s	.fail
	move.l	d7,d1
	move.l	d5,d2
	move.l	d6,d3
	jsr	-42(a6)				; Read
	move.l	d0,d4
	move.l	d7,d1
	jsr	-36(a6)				; Close
	move.l	d4,d0
	bpl.s	.x
.fail:	moveq	#0,d0
.x:	move.l	d0,-(sp)
	bsr	OSOff
	move.l	(sp)+,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

; SaveFile: a0 = name, a1 = data, d0 = size -> d0 = 1 ok, 0 failed
SaveFile:
	movem.l	d1-d7/a0-a6,-(sp)
	move.l	a0,d4
	move.l	a1,d5
	move.l	d0,d6
	bsr	OSOn
	move.l	d4,a0
	bsr	ProgPath
	move.l	a0,d1
	move.l	DosBase,a6
	move.l	#1006,d2			; MODE_NEWFILE
	jsr	-30(a6)
	move.l	d0,d7
	beq.s	.fail
	move.l	d7,d1
	move.l	d5,d2
	move.l	d6,d3
	jsr	-48(a6)				; Write
	move.l	d0,d4
	move.l	d7,d1
	jsr	-36(a6)				; Close
	moveq	#120,d1				; 2.4 s: the file system writes the
	jsr	-198(a6)			; bitmap a moment after Close (Delay)
	moveq	#0,d0
	cmp.l	d6,d4
	bne.s	.x
	moveq	#1,d0
	bra.s	.x
.fail:	moveq	#0,d0
.x:	move.l	d0,-(sp)
	bsr	OSOff
	move.l	(sp)+,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

;-------------------------------------------------------------------
; OSOn / OSOff: let the system run (for the disk) while our own picture
; stays on the screen.  The graphics library rewrites the copper pointer
; every frame from gb_LOFlist, so that points at our list meanwhile.
;-------------------------------------------------------------------
OSOn:
	movem.l	d0/a0/a6,-(sp)
	bsr	BlitWait			; our lines are done
	move.w	#1,Busy
	bsr	UpdatePointer
	move.w	#0,AUD0VOL(a5)			; quiet while the disk works
	move.w	#0,AUD1VOL(a5)
	move.w	#0,AUD2VOL(a5)
	move.w	#0,AUD3VOL(a5)
	move.w	#$000f,DMACON(a5)
	bsr	VblRemove			; V2.4: the OS gets its interrupts back
	tst.w	WHDMode				; WHDLoad: no OS, files come from the slave
	bne.s	.whd
	move.l	GfxBase,a0
	move.l	50(a0),OldLOF			; gb_LOFlist
	move.l	54(a0),OldSHF			; gb_SHFlist
	move.l	#CopList,50(a0)
	move.l	#CopList,54(a0)
	move.l	#CopList,COP1LC(a5)		; V0.3: our screen stays on
	bsr	CiaReplay
	move.w	#$7fff,INTREQ(a5)
	move.w	OldInt,d0
	or.w	#$c000,d0
	move.w	d0,INTENA(a5)
	move.w	OldDma,d0			; the DMA the OS had: disk AND blitter
	and.w	#$07f0,d0			; (Kickstart 1.3's trackdisk decodes the
	or.w	#$83b0,d0			; MFM with the blitter: without blitter
						; V0.3: and always our screen (copper,
						; bitplanes, sprites): a loader that
						; had the display off made it go black
						; while the disk worked
	move.w	d0,DMACON(a5)			; DMA a save or load hangs for ever)
	move.l	ExecBase,a6
	jsr	-138(a6)			; Permit
.whd:	movem.l	(sp)+,d0/a0/a6
	rts

OSOff:
	movem.l	d0/a0/a6,-(sp)
	tst.w	WHDMode
	bne.s	.whd
	bsr	MotorOff			; no drive light left burning
	move.l	GfxBase,a6
	jsr	-228(a6)			; WaitBlit: the OS may still be blitting
	move.l	ExecBase,a6
	jsr	-132(a6)			; Forbid
	move.w	#$7fff,INTENA(a5)
	move.w	#$7fff,INTREQ(a5)
	move.w	#$7fff,INTREQ(a5)
	move.l	GfxBase,a0
	move.l	OldLOF,50(a0)
	move.l	OldSHF,54(a0)
	move.l	#CopList,COP1LC(a5)
	move.w	#$83e0,DMACON(a5)
.whd:	bsr	VblInstall			; V2.4
	clr.w	Busy
	move.w	JOY0DAT(a5),OldJoy0
	movem.l	(sp)+,d0/a0/a6
	rts

;-------------------------------------------------------------------
; CiaReplay: the keyboard poll reads the CIA-A interrupt flags, which
; also clears the timer flags.  A one-shot timer of the OS (timer.device)
; that ran out meanwhile would then wait for ever.  Such a timer has
; stopped by now: run it once more for a moment so its interrupt comes.
;-------------------------------------------------------------------
CiaReplay:
	movem.l	d0-d1,-(sp)
	move.b	IcrLost,d0
	clr.b	IcrLost
	btst	#0,d0				; timer A ran out?
	beq.s	.tb
	move.b	$bfee01,d1
	and.b	#$09,d1				; one-shot and stopped
	cmp.b	#$08,d1
	bne.s	.tb
	move.b	#4,$bfe401			; TALO
	move.b	#0,$bfe501			; TAHI: one-shot starts by itself
.tb:	btst	#1,d0				; timer B
	beq.s	.x
	move.b	$bfef01,d1
	and.b	#$09,d1
	cmp.b	#$08,d1
	bne.s	.x
	move.b	#4,$bfe601			; TBLO
	move.b	#0,$bfe701			; TBHI
.x:	movem.l	(sp)+,d0-d1
	rts

;-------------------------------------------------------------------
; trackdisk.device unit 0, only used to switch the drive motor off:
; with the interrupts off the system's own motor timer cannot do it.
;-------------------------------------------------------------------
OpenTrackdisk:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	clr.w	TDOpen
	move.l	ExecBase,a6
	moveq	#-1,d0
	jsr	-330(a6)			; AllocSignal(-1)
	tst.b	d0
	bmi.s	.x
	lea	TDPort,a0
	move.b	d0,15(a0)			; mp_SigBit
	move.b	#4,8(a0)			; NT_MSGPORT
	clr.b	14(a0)				; PA_SIGNAL
	move.l	a0,-(sp)
	sub.l	a1,a1
	jsr	-294(a6)			; FindTask(0)
	move.l	(sp)+,a0
	move.l	d0,16(a0)			; mp_SigTask
	lea	24(a0),a1			; empty message list
	move.l	a1,20(a0)
	clr.l	24(a0)
	lea	20(a0),a1
	move.l	a1,28(a0)
	lea	TDReq,a1
	move.b	#5,8(a1)			; NT_MESSAGE
	move.l	a0,14(a1)			; mn_ReplyPort
	move.w	#48,18(a1)			; mn_Length
	lea	TDName,a0
	moveq	#0,d0				; unit 0
	moveq	#0,d1
	jsr	-444(a6)			; OpenDevice
	tst.l	d0
	bne.s	.fs
	move.w	#1,TDOpen
	bra.s	.x
.fs:	moveq	#0,d0
	move.b	TDPort+15,d0
	jsr	-336(a6)			; FreeSignal
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

CloseTrackdisk:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	tst.w	TDOpen
	beq.s	.x
	clr.w	TDOpen
	move.l	ExecBase,a6
	lea	TDReq,a1
	jsr	-450(a6)			; CloseDevice
	moveq	#0,d0
	move.b	TDPort+15,d0
	jsr	-336(a6)			; FreeSignal
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; MotorOff: TD_MOTOR, length 0 (call while the system runs)
MotorOff:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	tst.w	TDOpen
	beq.s	.x
	lea	TDReq,a1
	move.w	#9,28(a1)			; TD_MOTOR
	clr.l	36(a1)				; io_Length 0 = off
	move.l	ExecBase,a6
	jsr	-456(a6)			; DoIO
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

;-------------------------------------------------------------------
; ProgPath: a0 = file name -> a0 = name to open.  On Kickstart 2.0+ the
; file is found next to the program (PROGDIR:), wherever it was started
; from.  On 1.3 the current directory is used.
;-------------------------------------------------------------------
ProgPath:
	movem.l	d0/a1-a2,-(sp)
	move.l	DosBase,a1
	cmp.w	#36,20(a1)			; lib_Version
	blo.s	.x
	lea	PathBuf,a1
	lea	ProgDir,a2
.c1:	move.b	(a2)+,(a1)+
	bne.s	.c1
	subq.l	#1,a1
.c2:	move.b	(a0)+,(a1)+
	bne.s	.c2
	lea	PathBuf,a0
.x:	movem.l	(sp)+,d0/a1-a2
	rts

; LzUnpack: a0 = packed stream (dc.l size first), a1 = destination
LzUnpack:
	movem.l	d0-d2/a0-a3,-(sp)
	move.l	(a0)+,d2
	lea	(a1,d2.l),a2
	moveq	#0,d1
.loop:	cmp.l	a2,a1
	bhs.s	.done
	moveq	#0,d0
	move.b	(a0)+,d0
	bmi.s	.match
.lit:	move.b	(a0)+,(a1)+
	dbf	d0,.lit
	bra.s	.loop
.match:	and.w	#$7f,d0
	addq.w	#2,d0
	move.b	(a0)+,d1
	lsl.w	#8,d1
	move.b	(a0)+,d1
	move.l	a1,a3
	sub.l	d1,a3
.cp:	move.b	(a3)+,(a1)+
	dbf	d0,.cp
	bra.s	.loop
.done:	movem.l	(sp)+,d0-d2/a0-a3
	rts

;---------------------------------------------------------------------
; Blitter
;---------------------------------------------------------------------
BlitWait:
	tst.b	DMACONR(a5)			; (an early Agnus needs a moment)
.w:	btst	#6,DMACONR(a5)			; bit 14: BBUSY
	bne.s	.w
	rts

;---------------------------------------------------------------------
; Paula: the audio filter (on an A500 it goes with the power light)
;---------------------------------------------------------------------
Filter:
	tst.w	d0
	beq.s	.off
	bclr	#1,CIAA_PRA
	rts
.off:	bset	#1,CIAA_PRA
	rts
FilterSave:
	move.b	CIAA_PRA,d0
	and.b	#2,d0
	move.b	d0,OldFilter
	moveq	#0,d0
	bra.s	Filter
FilterRestore:
	tst.b	OldFilter
	beq.s	.on
	bset	#1,CIAA_PRA
	rts
.on:	bclr	#1,CIAA_PRA
	rts
Alarm:	rts

	section	sysdata,data
GfxName:	dc.b	'graphics.library',0
DosName:	dc.b	'dos.library',0
IntName:	dc.b	'intuition.library',0
TDName:		dc.b	'trackdisk.device',0
ProgDir:	dc.b	'PROGDIR:',0
	even
; raw key -> ascii (0 = none), codes $00-$3f
RawAscii:
	dc.b	'`1234567890-=',0,0,'0'		; 00-0f
	dc.b	'QWERTYUIOP[]',0,'123'		; 10-1f
	dc.b	"ASDFGHJKL;'",0,0,'456'		; 20-2f
	dc.b	0,'ZXCVBNM,./',0,0,'789'		; 30-3f
	even
SprTable:	dc.l	SprPointer,SprNull,SprNull,SprNull,SprNull,SprNull,SprNull,SprNull

	section	copper,data_c
CopList:
	dc.w	$008e,$2c81,$0090,$2cc1,$0092,$0038,$0094,$00d0
	dc.w	$0100,$5200,$0102,$0000,$0104,$0024,$0108,$0000,$010a,$0000
CopBpl:	dc.w	$00e0,0,$00e2,0,$00e4,0,$00e6,0,$00e8,0,$00ea,0,$00ec,0,$00ee,0,$00f0,0,$00f2,0
CopSpr:	dc.w	$0120,0,$0122,0,$0124,0,$0126,0,$0128,0,$012a,0,$012c,0,$012e,0
	dc.w	$0130,0,$0132,0,$0134,0,$0136,0,$0138,0,$013a,0,$013c,0,$013e,0
CopCols:
	dc.w	$0180,0,$0182,0,$0184,0,$0186,0,$0188,0,$018a,0,$018c,0,$018e,0
	dc.w	$0190,0,$0192,0,$0194,0,$0196,0,$0198,0,$019a,0,$019c,0,$019e,0
	dc.w	$01a0,0,$01a2,0,$01a4,0,$01a6,0,$01a8,0,$01aa,0,$01ac,0,$01ae,0
	dc.w	$01b0,0,$01b2,0,$01b4,0,$01b6,0,$01b8,0,$01ba,0,$01bc,0,$01be,0
; Station Tycoon: the station (lines 24-159) can show another picture than
; the top bar and the panel - the map is double buffered (SetMapView)
	dc.w	$43e1,$fffe
CopMap:	dc.w	$00e0,0,$00e2,0,$00e4,0,$00e6,0,$00e8,0,$00ea,0,$00ec,0,$00ee,0,$00f0,0,$00f2,0
	dc.w	$cbe1,$fffe
CopUi:	dc.w	$00e0,0,$00e2,0,$00e4,0,$00e6,0,$00e8,0,$00ea,0,$00ec,0,$00ee,0,$00f0,0,$00f2,0
	dc.w	$ffff,$fffe
SprNull:	dc.l	0,0

	section	code,code
