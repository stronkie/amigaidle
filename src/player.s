;=====================================================================
; player.s : the music player of Ghost Zappers (Amiga V2.3) with swing
; timing and vibrato added, sound effects on channel 3 and the voices
; on channel 2.
;=====================================================================
; sound.s : tiny 3-channel music player + sound effects on channel 3
;=====================================================================
MUSVOL		equ	28
MUSVOL_DUCK	equ	14
SFXVOL_DUCK	equ	28
VOICEVOL	equ	54
CH_VOL		equ	0
CH_DEC		equ	2
CH_FLOOR	equ	4
CH_NEEDLOOP	equ	6
CH_LOOP		equ	8
CH_LOOPLEN	equ	12
CH_PER		equ	14
CH_VIB		equ	16
CH_VPH		equ	18
CH_CHAN		equ	20
CHSIZE		equ	24
PATSIZE		equ	64*8

; V2.4: the music plays in the interrupt - while the game changes the
; sound, SndLock keeps the interrupt out
PlaySong:
	addq.w	#1,SndLock
	bsr	PlaySong0
	subq.w	#1,SndLock
	rts
StopMusic:
	addq.w	#1,SndLock
	bsr	StopMusic0
	subq.w	#1,SndLock
	rts
PlaySfx:
	addq.w	#1,SndLock
	bsr	PlaySfx0
	subq.w	#1,SndLock
	rts
PlayVoice:
	addq.w	#1,SndLock
	bsr	PlayVoice0
	subq.w	#1,SndLock
	rts

; PlaySong: a0 = song (speed, swing, then the pattern order)
PlaySong0:
	movem.l	d0-d1/a0,-(sp)
	bsr	StopMusic
	moveq	#0,d0
	move.b	(a0)+,d0
	subq.w	#1,d0
	move.w	d0,SongSpeed
	moveq	#0,d0
	move.b	(a0)+,d0
	move.w	d0,SongSwing
	move.l	a0,SongStart
	move.l	a0,SongPos
	bsr	NextPattern
	clr.w	Row
	clr.w	Tick
	move.w	#1,SongActive
	movem.l	(sp)+,d0-d1/a0
	rts

StopMusic0:
	clr.w	SongActive
	move.w	#$0005,DMACON(a5)
	move.w	#0,AUD0VOL(a5)
	move.w	#0,AUD2VOL(a5)
	tst.w	SfxStereo
	beq.s	.c1
	tst.w	SfxTicks
	bne.s	.k1
.c1:	move.w	#$0002,DMACON(a5)
	move.w	#0,AUD1VOL(a5)
.k1:
	tst.w	SfxTicks
	bne.s	.s
	move.w	#$0008,DMACON(a5)
	move.w	#0,AUD3VOL(a5)
.s:	clr.w	ChState+CH_VOL
	clr.w	ChState+CHSIZE+CH_VOL
	clr.w	ChState+CHSIZE*2+CH_VOL
	clr.w	ChState+CHSIZE*3+CH_VOL
	rts

NextPattern:
	movem.l	d0-d1/a0,-(sp)
	move.l	SongPos,a0
.again:	moveq	#0,d0
	move.b	(a0)+,d0
	cmp.b	#$fe,d0
	bne.s	.nostop
	clr.w	SongActive
	move.w	#$0007,DMACON(a5)
	bra.s	.x
.nostop:
	cmp.b	#$ff,d0
	bne.s	.pat
	moveq	#0,d1
	move.b	(a0),d1
	move.l	SongStart,a0
	add.w	d1,a0
	bra.s	.again
.pat:	mulu	#PATSIZE,d0
	add.l	#Patterns,d0
	move.l	d0,PatPtr
	move.l	a0,SongPos
.x:	movem.l	(sp)+,d0-d1/a0
	rts

; wait ~4 raster lines so Paula notices DMA switched off
DmaWait:
	movem.l	d0-d1,-(sp)
	moveq	#3,d1
.l:	move.b	VHPOSR(a5),d0
.w:	cmp.b	VHPOSR(a5),d0
	beq.s	.w
	dbf	d1,.l
	movem.l	(sp)+,d0-d1
	rts

; ChanFree: d6 = channel -> eq when the music may use it now
; (channel 2 belongs to a voice while it speaks, channel 3 to a sound effect)
ChanFree:
	cmp.w	#2,d6
	bne.s	.n2
	tst.w	VoiceTicks
	rts
.n2:	cmp.w	#3,d6
	bne.s	.n3
	tst.w	SfxTicks
	rts
.n3:	cmp.w	#1,d6				; V2.0: channel 1 is the right half
	bne.s	.n1				; of a stereo sound effect
	tst.w	SfxStereo
	beq.s	.n1
	tst.w	SfxTicks
	rts
.n1:	cmp.w	d6,d6
	rts

MusicTick:
	movem.l	d0-d7/a0-a4,-(sp)
	tst.w	SongActive
	beq	.x
	subq.w	#1,Tick
	bpl	.env
	move.w	SongSpeed,d0			; swing: long and short rows
	btst	#0,Row+1
	bne.s	.short
	add.w	SongSwing,d0
	bra.s	.st
.short:	sub.w	SongSwing,d0
.st:	move.w	d0,Tick
	move.l	PatPtr,a0
	move.w	Row,d0
	lsl.w	#3,d0
	add.w	d0,a0
	lea	ChState,a1
	lea	AUD0LC(a5),a2
	moveq	#0,d7
	moveq	#0,d6
.ch:	moveq	#0,d0
	move.b	(a0)+,d0
	moveq	#0,d1
	move.b	(a0)+,d1
	tst.b	d0
	beq.s	.nextch
	cmp.b	#255,d0
	bne.s	.play
	clr.w	CH_VOL(a1)
	bra.s	.nextch
.play:	bsr	ChanFree
	bne.s	.nextch
	lea	InstTable,a3
	mulu	#20,d1
	add.w	d1,a3
	moveq	#1,d2
	lsl.w	d6,d2
	move.w	d2,DMACON(a5)
	or.w	d2,d7
	move.l	(a3),(a2)
	move.w	4(a3),4(a2)
	add.w	d0,d0
	lea	PeriodTable,a4
	move.w	(a4,d0.w),6(a2)
	move.w	(a4,d0.w),CH_PER(a1)
	move.w	18(a3),CH_VIB(a1)
	move.w	#-8,CH_VPH(a1)			; the vibrato starts a moment later
	move.l	6(a3),CH_LOOP(a1)
	move.w	10(a3),CH_LOOPLEN(a1)
	move.w	12(a3),CH_VOL(a1)
	move.w	14(a3),CH_DEC(a1)
	move.w	16(a3),CH_FLOOR(a1)
	move.w	#1,CH_NEEDLOOP(a1)
.nextch:
	lea	CHSIZE(a1),a1
	lea	16(a2),a2
	addq.w	#1,d6
	cmp.w	#4,d6
	bne	.ch
	tst.w	d7
	beq.s	.nodma
	bsr	DmaWait
	or.w	#$8000,d7
	move.w	d7,DMACON(a5)
.nodma:	addq.w	#1,Row
	cmp.w	#64,Row
	bne	.vols
	clr.w	Row
	bsr	NextPattern
	bra	.vols
.env:	lea	ChState,a1
	lea	AUD0LC(a5),a2
	moveq	#0,d6
.e:	tst.w	CH_NEEDLOOP(a1)
	beq.s	.nl
	bsr	ChanFree
	bne.s	.nl
	clr.w	CH_NEEDLOOP(a1)
	move.l	CH_LOOP(a1),(a2)
	move.w	CH_LOOPLEN(a1),4(a2)
.nl:	tst.w	CH_VIB(a1)			; vibrato: a triangle of 12 ticks
	beq.s	.nv
	addq.w	#1,CH_VPH(a1)
	move.w	CH_VPH(a1),d0
	bmi.s	.nv
	ext.l	d0
	divu	#12,d0
	swap	d0				; 0..11
	cmp.w	#6,d0
	blo.s	.tu
	sub.w	#12,d0
	neg.w	d0				; 6..1
.tu:	subq.w	#3,d0				; -3..3
	muls	CH_VIB(a1),d0
	add.w	CH_PER(a1),d0
	bsr	ChanFree
	bne.s	.nv
	move.w	d0,6(a2)
.nv:	move.w	CH_VOL(a1),d0
	sub.w	CH_DEC(a1),d0
	cmp.w	CH_FLOOR(a1),d0
	bge.s	.vf
	move.w	CH_FLOOR(a1),d0
	cmp.w	CH_VOL(a1),d0
	ble.s	.vf
	move.w	CH_VOL(a1),d0
.vf:	move.w	d0,CH_VOL(a1)
	lea	CHSIZE(a1),a1
	lea	16(a2),a2
	addq.w	#1,d6
	cmp.w	#4,d6
	bne.s	.e
.vols:	lea	ChState,a1
	lea	AUD0LC(a5),a2
	moveq	#MUSVOL,d5			; music volume 0..64
	tst.w	VoiceTicks
	beq.s	.vq
	moveq	#MUSVOL_DUCK,d5			; quieter while somebody speaks
.vq:	moveq	#0,d6
.v:	move.w	CH_VOL(a1),d0
	mulu	d5,d0
	lsr.w	#6,d0
	tst.w	MusicOn
	bne.s	.von
	moveq	#0,d0
.von:	bsr	ChanFree
	bne.s	.vs
	move.w	d0,8(a2)
.vs:	lea	CHSIZE(a1),a1
	lea	16(a2),a2
	addq.w	#1,d6
	cmp.w	#4,d6
	bne.s	.v
.x:	movem.l	(sp)+,d0-d7/a0-a4
	rts

;---------------------------------------------------------------------
; Sound effects (channel 3): sampled.  PlaySfx d0 = effect number
; SfxTable entry: dc.l sample / dc.w words, period, loop ticks (0 = one shot), volume, pad
;---------------------------------------------------------------------
; SfxHold: keep a looping effect (engine) going without restarting it
SfxHold:
	cmp.w	SfxCur,d0
	bne	PlaySfx
	tst.w	SfxTicks
	beq	PlaySfx
	move.w	#3,SfxTicks
	rts

PlaySfx0:
	move.w	d0,SfxCur
	movem.l	d0-d2/a0,-(sp)
	move.w	SfxPanNext,d2			; V2.0: -1 = channel 3 only (left)
	move.w	#-1,SfxPanNext
	lea	SfxTable,a0
	mulu	#14,d0
	add.w	d0,a0
	move.w	#$0008,DMACON(a5)
	tst.w	SfxStereo			; the right half of the last one
	beq.s	.nr
	clr.w	SfxStereo
	move.w	#$0002,DMACON(a5)
	move.w	#0,AUD1VOL(a5)
.nr:
	move.l	(a0)+,d1
	tst.w	8(a0)				; kept in slow RAM: copy to chip first
	beq.s	.chip
	movem.l	d0/a1-a2,-(sp)
	move.l	d1,a1
	lea	SfxBuf,a2
	move.w	(a0),d0
	lsr.w	#1,d0
	subq.w	#1,d0
.cp:	move.l	(a1)+,(a2)+
	dbf	d0,.cp
	movem.l	(sp)+,d0/a1-a2
	move.l	#SfxBuf,d1
.chip:	move.l	d1,AUD3LC(a5)
	move.w	(a0),AUD3LEN(a5)
	move.w	2(a0),AUD3PER(a5)
	tst.w	d2
	bmi.s	.mono
	move.w	#$0002,DMACON(a5)		; stereo: channel 1 plays it too
	move.l	d1,AUD1LC(a5)
	move.w	(a0),AUD1LEN(a5)
	move.w	2(a0),AUD1PER(a5)
	move.w	#1,SfxStereo
	move.w	d2,SfxPan
.mono:	move.w	6(a0),d1
	tst.w	VoiceTicks
	beq.s	.fv
	moveq	#SFXVOL_DUCK,d1
.fv:	move.w	d1,SfxVol
	bsr	SfxVolumes
	move.w	4(a0),d0			; loop ticks
	beq.s	.one
	move.w	d0,SfxTicks
	clr.w	SfxNull
	bra.s	.go
.one:	move.w	(a0),d0				; duration in frames = words*period/35469
	mulu	2(a0),d0
	divu	#35469,d0
	addq.w	#2,d0
	move.w	d0,SfxTicks
	move.w	#1,SfxNull
.go:	bsr	DmaWait
	move.w	#$8008,d0
	tst.w	SfxStereo
	beq.s	.d1
	or.w	#$0002,d0
.d1:	move.w	d0,DMACON(a5)
	movem.l	(sp)+,d0-d2/a0
	rts

; SfxVolumes: SfxVol and SfxPan -> the volumes of channel 3 (and 1)
; pan 0 = left .. 32 = middle .. 64 = right
SfxVolumes:
	movem.l	d0-d2,-(sp)
	move.w	SfxVol,d0
	tst.w	SfxStereo
	bne.s	.st
	move.w	d0,AUD3VOL(a5)
	bra.s	.x
.st:	moveq	#64,d1				; left: (64-pan)/48, at most all of it
	sub.w	SfxPan,d1
	mulu	d0,d1
	divu	#48,d1
	cmp.w	d0,d1
	bls.s	.l
	move.w	d0,d1
.l:	move.w	d1,AUD3VOL(a5)
	move.w	SfxPan,d2			; right: pan/48
	mulu	d0,d2
	divu	#48,d2
	cmp.w	d0,d2
	bls.s	.r
	move.w	d0,d2
.r:	move.w	d2,AUD1VOL(a5)
.x:	movem.l	(sp)+,d0-d2
	rts

; PlaySfxAt: d0 effect, d1 x on the screen (0..319) - left or right
PlaySfxAt:
	move.l	d1,-(sp)
	bsr	PanOf
	move.w	d1,SfxPanNext
	move.l	(sp)+,d1
	bra	PlaySfx

; SfxHoldAt: a looping effect that follows d1 (x on the screen)
SfxHoldAt:
	cmp.w	SfxCur,d0
	bne.s	PlaySfxAt
	tst.w	SfxTicks
	beq.s	PlaySfxAt
	tst.w	SfxStereo
	beq.s	PlaySfxAt
	move.w	#3,SfxTicks
	move.l	d1,-(sp)
	bsr	PanOf
	move.w	d1,SfxPan
	move.l	(sp)+,d1
	bra	SfxVolumes

; PanOf: d1 x (0..319, outside is clipped) -> d1 pan 0..64
PanOf:
	tst.w	d1
	bpl.s	.a
	moveq	#0,d1
.a:	cmp.w	#319,d1
	ble.s	.b
	move.w	#319,d1
.b:	ext.l	d1
	divu	#5,d1
	rts

SfxTick:
	tst.w	SfxNull
	beq.s	.n
	clr.w	SfxNull
	move.l	#smp_null,AUD3LC(a5)		; one shot: loop silence afterwards
	move.w	#2,AUD3LEN(a5)
	tst.w	SfxStereo
	beq.s	.n
	move.l	#smp_null,AUD1LC(a5)
	move.w	#2,AUD1LEN(a5)
.n:	tst.w	SfxTicks
	beq.s	.v
	subq.w	#1,SfxTicks
	bne.s	.v
	move.w	#0,AUD3VOL(a5)
	move.w	#$0008,DMACON(a5)
	tst.w	SfxStereo
	beq.s	.v
	clr.w	SfxStereo
	move.w	#0,AUD1VOL(a5)
	move.w	#$0002,DMACON(a5)
.v:	bsr	VoiceTick
	rts

;---------------------------------------------------------------------
; Voices and long effects (channel 2, music voice 2 steps aside).
; Data is 4-bit Fibonacci-delta packed in slow RAM; it is decoded into
; the chip buffer VoiceBuf a little ahead of Paula, every frame.
; PlayVoice d0 = V_xxx
;---------------------------------------------------------------------
InitVoice:
	movem.l	d0-d4/a0-a2,-(sp)
	lea	FibTabs,a0
	lea	FibDelta,a2
	moveq	#3,d4
.t:	lea	256(a0),a1
	moveq	#0,d0
.l:	move.w	d0,d1
	lsr.w	#4,d1
	move.b	(a2,d1.w),d2
	move.b	d2,(a0)+
	move.w	d0,d1
	and.w	#15,d1
	add.b	(a2,d1.w),d2
	move.b	d2,(a1)+
	addq.w	#1,d0
	cmp.w	#256,d0
	bne.s	.l
	lea	256(a0),a0
	lea	16(a2),a2
	dbf	d4,.t
	move.l	#FibTabs,VoiceTab
	movem.l	(sp)+,d0-d4/a0-a2
	rts

PlayVoice0:
	movem.l	d0-d3/a0-a1,-(sp)
	lea	VoiceTable,a0
	lsl.w	#3,d0
	add.w	d0,a0
	move.l	(a0)+,a1
	move.w	(a0)+,d2			; words
	move.w	#$0004,DMACON(a5)
	move.w	#0,AUD2VOL(a5)
	move.b	(a1)+,VoiceVal
	moveq	#0,d0
	move.b	(a1)+,d0			; step table of this sound
	and.w	#3,d0
	lsl.w	#8,d0
	add.w	d0,d0
	add.l	#FibTabs,d0
	move.l	d0,VoiceTab
	move.l	a1,VoiceSrc
	move.l	#VoiceBuf,VoiceDst
	move.w	d2,VoiceLeft			; packed bytes left (= words)
	move.w	#600,d0
	bsr	VoiceDecode			; first 1200 samples
	move.l	#VoiceBuf,AUD2LC(a5)
	move.w	d2,AUD2LEN(a5)
	move.w	(a0),AUD2PER(a5)
	move.w	#VOICEVOL,AUD2VOL(a5)
	move.w	(a0),d0				; duration
	mulu	d2,d0
	divu	#35469,d0
	addq.w	#3,d0
	move.w	d0,VoiceTicks
	move.w	#1,VoiceNull
	bsr	DmaWait
	move.w	#$8004,DMACON(a5)
	movem.l	(sp)+,d0-d3/a0-a1
	rts

; VoiceDecode: decode up to d0 packed bytes
VoiceDecode:
	movem.l	d0-d4/a0-a3,-(sp)
	move.w	VoiceLeft,d1
	beq.s	.x
	cmp.w	d1,d0
	ble.s	.ok
	move.w	d1,d0
.ok:	sub.w	d0,VoiceLeft
	move.l	VoiceSrc,a0
	move.l	VoiceDst,a1
	move.l	VoiceTab,a2
	lea	256(a2),a3
	move.b	VoiceVal,d2
	subq.w	#1,d0
	moveq	#0,d1
.l:	move.b	(a0)+,d1
	move.b	d2,d3
	add.b	(a2,d1.w),d3
	move.b	d3,(a1)+
	add.b	(a3,d1.w),d2
	move.b	d2,(a1)+
	dbf	d0,.l
	move.b	d2,VoiceVal
	move.l	a0,VoiceSrc
	move.l	a1,VoiceDst
.x:	movem.l	(sp)+,d0-d4/a0-a3
	rts

VoiceTick:
	tst.w	VoiceTicks
	beq.s	.x
	move.w	#500,d0
	bsr	VoiceDecode
	tst.w	VoiceNull
	beq.s	.n
	clr.w	VoiceNull
	move.l	#smp_null,AUD2LC(a5)
	move.w	#2,AUD2LEN(a5)
.n:	subq.w	#1,VoiceTicks
	bne.s	.x
	move.w	#0,AUD2VOL(a5)
	move.w	#$0004,DMACON(a5)
.x:	rts

FibDelta:	dc.b	-34,-21,-13,-8,-5,-3,-2,-1,0,1,2,3,5,8,13,21	; x1
		dc.b	-51,-32,-20,-12,-8,-4,-3,-2,0,2,3,4,8,12,20,32	; x1.5
		dc.b	-68,-42,-26,-16,-10,-6,-4,-2,0,2,4,6,10,16,26,42	; x2
		dc.b	-102,-63,-39,-24,-15,-9,-6,-3,0,3,6,9,15,24,39,63	; x3
