;=====================================================================
; travel.s : V0.4 - the world map (ROUTES) and the journey to another
; city: a photo-like train ride in about 300 colours.
;
; The journey: one bitplane picture per layer (title, land, train,
; gravel, grass 1, grass 2 - tools/make_travel.py), 5 planes, every layer
; scrolled on its own by the copper (pointers + BPLCON1 per layer).  The
; screen is cut into sub-bands of 8-26 lines with 16 colours each; the
; sub-bands use colour 0-15 and 16-31 in turn, so the copper loads the
; colours of the next sub-band while the one before is still on screen.
; The pictures live in the chip memory of the station pictures (BgBuf,
; MapBg, StationBg); the station is drawn again afterwards (ArtCity -1).
;=====================================================================

TRV_MEM		equ	0			; offsets in BgBuf
TRV_TITLE	equ	TRV_PHOTOSIZE
TRV_COPA	equ	TRV_TITLE+TRV_TITLESIZE
TRV_COPB	equ	TRV_COPA+3200
TRV_END		equ	TRV_COPB+3200
	ifgt	TRV_END-3*PLANESIZE*NPLANES
	fail	"the journey does not fit in BgBuf+MapBg+StationBg"
	endc

	ifgt	TRV_FILESIZE-2*PLANESIZE*NPLANES
	fail	"Station.trv does not fit in MapA+MapB"
	endc
TRV_CRUISE	equ	250			; frames at full speed
TRV_BRAKE	equ	150			; frames braking
TRV_STOP	equ	TRV_CRUISE+TRV_BRAKE
TRV_HOLD	equ	TRV_STOP+90		; then the screen fades out
TRV_PMAX	equ	65000			; the progress at the end
TRV_OTHERX	equ	250			; the land layer: cities without a panorama

;---------------------------------------------------------------------
; Travel: d0 = destination (0-4 a city, 5 the Ravenmoor line).  Call it
; with the screen faded out; it ends faded out with our normal copper.
;---------------------------------------------------------------------
Travel:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a5
	move.w	d0,TrvDest
	; the pictures: Station.trv from the disk (packed, into MapA/MapB)
	lea	TrvName,a0
	lea	MapA,a1
	move.l	#2*PLANESIZE*NPLANES,d0
	bsr	LoadFile
	cmp.l	#TRV_FILESIZE,d0
	bne	.nofile				; (no journey without it)
	lea	MapA,a0
	lea	BgBuf+TRV_MEM,a1
	bsr	LzUnpack
	move.w	TrvDest,d0
	lsl.w	#2,d0
	lea	Trv_titles,a0
	move.l	(a0,d0.w),a0
	lea	BgBuf+TRV_TITLE,a1
	bsr	LzUnpack
	move.w	#-1,ArtCity			; the station picture is gone
	move.w	TrvDest,d0
	mulu	#TRV_LOOKSIZE,d0
	lea	Trv_looks,a0
	add.l	d0,a0
	move.l	a0,TrvLook
	move.w	#TRV_OTHERX,TrvFinal
	tst.w	TrvDest				; Paris: the panorama with the tower
	bne.s	.nf
	move.w	#TRV_FINALX,TrvFinal
.nf:	clr.w	TrvT
	clr.w	TrvOut
	clr.w	TrvClack
	moveq	#SFX_TOOT,d0
	bsr	PlaySfx
	; the first copper list, then on screen (sprites off)
	lea	BgBuf+TRV_COPA,a0
	move.l	a0,TrvBack
	bsr	TrvFrame
	bsr	Frame
	move.w	#$0020,DMACON(a5)
	move.l	TrvBack,COP1LC(a5)
	lea	BgBuf+TRV_COPB,a0
	move.l	a0,TrvBack
.loop:	bsr	TrvFrame
	bsr	Frame
	move.l	TrvBack,d0
	move.l	d0,COP1LC(a5)
	lea	BgBuf+TRV_COPA,a0
	cmp.l	a0,d0
	bne.s	.sw
	lea	BgBuf+TRV_COPB,a0
.sw:	move.l	a0,TrvBack
	bsr	PollInput
	; sounds: the rail joints, the arrival chime
	bsr	TrvSounds
	; skip it: a click or a key
	tst.w	TrvOut
	bne.s	.out
	cmp.w	#20,TrvT
	blo.s	.adv
	tst.w	Click
	bne.s	.skip
	tst.w	Key
	bpl.s	.skip
	cmp.w	#TRV_HOLD,TrvT
	blo.s	.adv
.skip:	move.w	#1,TrvOut
	move.w	#16,TrvFade
	bra.s	.adv
.out:	subq.w	#2,TrvFade
	bmi.s	.done
.adv:	addq.w	#1,TrvT
	bra	.loop
.nofile:
	move.w	#-1,ArtCity
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.done:	; back to the game's copper, black
	clr.w	FadeLevel
	bsr	WritePalette
	bsr	WaitVBL
	move.l	#CopList,COP1LC(a5)
	bsr	WaitVBL
	move.w	#$8020,DMACON(a5)
	bsr	FlushInput
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; TrvSounds: clack-clack over the rail joints, a chime when it stops
TrvSounds:
	movem.l	d0-d1,-(sp)
	move.w	TrvT,d0
	cmp.w	#TRV_STOP,d0
	bne.s	.n1
	moveq	#SFX_CHIME,d0
	bsr	PlaySfx
	bra.s	.x
.n1:	bhi.s	.x
	move.w	TrvGravel,d0			; a joint every 320 pixels of rail
	lsr.w	#7,d0
	lsr.w	#1,d0
	cmp.w	TrvClack,d0
	beq.s	.x
	move.w	d0,TrvClack
	moveq	#SFX_TICK,d0
	bsr	PlaySfx
.x:	movem.l	(sp)+,d0-d1
	rts

;---------------------------------------------------------------------
; TrvFrame: the positions of this frame -> a copper list at TrvBack
;---------------------------------------------------------------------
TrvFrame:
	movem.l	d0-d7/a0-a6,-(sp)
	; the fade
	tst.w	TrvOut
	bne.s	.fd
	move.w	TrvT,d0
	cmp.w	#16,d0
	bls.s	.f1
	moveq	#16,d0
.f1:	move.w	d0,TrvFade
.fd:	; the progress P (0..TRV_PMAX): full speed, then braking
	moveq	#0,d0
	move.w	TrvT,d0
	cmp.w	#TRV_CRUISE,d0
	bhs.s	.brk
	mulu	#200,d0
	bra.s	.pd
.brk:	sub.w	#TRV_CRUISE,d0
	cmp.w	#TRV_BRAKE,d0
	bls.s	.b1
	move.w	#TRV_BRAKE,d0
.b1:	neg.w	d0
	add.w	#TRV_BRAKE,d0			; frames left
	mulu	d0,d0
	add.l	d0,d0				; 2 x left^2 / 3
	divu	#3,d0
	and.l	#$ffff,d0
	neg.l	d0
	add.l	#TRV_PMAX,d0
.pd:	move.l	d0,d7				; d7 = P
	; the layers: x of every layer
	lea	TrvX,a1
	clr.w	(a1)				; title
	move.l	d7,d0				; land: P x final / PMAX
	move.w	TrvFinal,d1
	bsr	.mul
	divu	#TRV_PMAX,d0
	move.w	d0,2(a1)
	clr.w	4(a1)				; train
	move.l	d7,d0				; gravel 6, grass 7 and 8 pixels a frame
	mulu	#3,d0
	bsr	.d100
	move.w	d0,TrvGravel
	bsr	.m640
	move.w	d0,6(a1)
	move.l	d7,d0
	mulu	#7,d0
	bsr	.d200
	bsr	.m640
	move.w	d0,8(a1)
	move.l	d7,d0
	divu	#25,d0
	and.l	#$ffff,d0
	bsr	.m640
	move.w	d0,10(a1)
	bsr	TrvCopper
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.mul:	; d0.l (< 65536) x d1.w -> d0.l
	mulu	d1,d0
	rts
.d100:	; d0.l / 100 (the result fits a word)
	divu	#100,d0
	and.l	#$ffff,d0
	rts
.d200:	divu	#200,d0
	and.l	#$ffff,d0
	rts
.m640:	and.l	#$ffff,d0
	divu	#640,d0
	swap	d0
	and.l	#$ffff,d0
	rts

; mulu with a long d0: P < 65536 so mulu.w is enough
;---------------------------------------------------------------------
; TrvCopper: the copper list of this frame -> TrvBack
;---------------------------------------------------------------------
TrvCopper:
	move.l	TrvBack,a0
	move.l	TrvLook,a2			; the colours of the sub-bands
	move.w	TrvFade,d4
	move.l	#$01005200,(a0)+		; 5 planes
	move.l	#$01040000,(a0)+
	move.l	#$008e2c81,(a0)+
	move.l	#$00902cc1,(a0)+
	move.l	#$00920030,(a0)+		; one word more: smooth scrolling
	move.l	#$009400d0,(a0)+
	moveq	#0,d0				; layer 0: the title
	bsr	TrvLayer
	; the colours of sub-band 0 (bank 0) and 1 (bank 1)
	move.w	#$0180,d1
	move.l	a2,a3
	bsr	TrvCols
	move.w	#$01a0,d1
	lea	32(a2),a3
	bsr	TrvCols
	; the sub-bands 1..n-1
	lea	Trv_subs+4,a4
	moveq	#1,d6				; the sub-band
	moveq	#0,d5				; the layer
	sf	d3				; PAL line 256 passed?
.sb:	move.w	(a4),d2				; its first line
	add.w	#$2c-1,d2			; wait at the end of the line before
	cmp.w	#$100,d2
	blo.s	.w
	tst.b	d3
	bne.s	.w
	st	d3
	move.l	#$ffdffffe,(a0)+
.w:	move.b	d2,(a0)+
	move.b	#$df,(a0)+
	move.w	#$fffe,(a0)+
	; a new layer here?
	move.w	d5,d0
	addq.w	#1,d0
	cmp.w	#TRV_NLAYERS,d0
	bhs.s	.nl
	mulu	#12,d0
	lea	Trv_layers,a1
	move.w	(a4),d2
	cmp.w	(a1,d0.w),d2
	bne.s	.nl
	addq.w	#1,d5
	move.w	d5,d0
	bsr	TrvLayer
.nl:	; the colours of the next sub-band, in the other bank
	move.w	d6,d0
	addq.w	#1,d0
	cmp.w	#TRV_NSUBS,d0
	bhs.s	.nc
	move.w	#$0180,d1
	btst	#0,d0
	beq.s	.b0
	move.w	#$01a0,d1
.b0:	lsl.w	#5,d0
	lea	(a2,d0.w),a3
	bsr	TrvCols
.nc:	addq.l	#4,a4
	addq.w	#1,d6
	cmp.w	#TRV_NSUBS,d6
	bne	.sb
	move.l	#$fffffffe,(a0)+
	rts

; TrvCols: a3 = 16 colours -> moves to d1.. (faded by d4); a0 advances
TrvCols:
	movem.l	d0-d2/a3,-(sp)
	moveq	#15,d2
.c:	move.w	(a3)+,d0
	cmp.w	#16,d4
	beq.s	.f
	bsr	FadeCol
.f:	move.w	d1,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d1
	dbf	d2,.c
	movem.l	(sp)+,d0-d2/a3
	rts

; TrvLayer: d0 = layer -> moves for its 5 plane pointers, modulos, scroll
TrvLayer:
	movem.l	d0-d7/a1,-(sp)
	move.w	d0,d7
	mulu	#12,d0
	lea	Trv_layers,a1
	add.w	d0,a1
	move.w	2(a1),d2			; lines
	move.w	4(a1),d3			; bytes a row
	lea	BgBuf+TRV_TITLE,a3		; the title, or in the photo block
	move.l	6(a1),d0
	bmi.s	.t
	lea	BgBuf+TRV_MEM,a3
	add.l	d0,a3
.t:	add.w	d7,d7
	lea	TrvX,a1
	move.w	(a1,d7.w),d0			; x
	; pointer offset ((x + 15) >> 4) x 2 - 2, delay (-x) & 15
	move.w	d0,d1
	neg.w	d1
	and.w	#15,d1				; delay
	add.w	#15,d0
	lsr.w	#4,d0
	add.w	d0,d0
	subq.w	#2,d0
	ext.l	d0
	add.l	d0,a3
	move.w	d2,d5
	mulu	d3,d5				; plane size
	moveq	#4,d6
	move.w	#$00e0,d0
.p:	move.l	a3,d2
	swap	d2
	move.w	d0,(a0)+
	move.w	d2,(a0)+
	swap	d2
	addq.w	#2,d0
	move.w	d0,(a0)+
	move.w	d2,(a0)+
	addq.w	#2,d0
	add.l	d5,a3
	dbf	d6,.p
	sub.w	#42,d3				; modulo: the row minus the fetch
	move.w	#$0108,(a0)+
	move.w	d3,(a0)+
	move.w	#$010a,(a0)+
	move.w	d3,(a0)+
	move.w	d1,d0
	lsl.w	#4,d0
	or.w	d1,d0
	move.w	#$0102,(a0)+
	move.w	d0,(a0)+
	movem.l	(sp)+,d0-d7/a1
	rts

;=====================================================================
; ROUTES: the world map
;=====================================================================
WM_INFOY	equ	218

WorldMenu:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	MapOff
	bsr	FadeOut
.draw:	bsr	WmDraw
	bsr	FadeIn
	move.w	#-2,WmHover
.l:	bsr	Frame
	bsr	PollInput
	bsr	UiTick
	bsr	RunFrames
	bsr	WmMarkers			; (the current city blinks)
	bsr	WmFind				; d0 = city under the pointer or -1
	cmp.w	WmHover,d0
	beq.s	.same
	move.w	d0,WmHover
	bsr	WmInfo
.same:	lea	WmBtns,a0
	bsr	HitButtons
	tst.w	d0
	bpl	.back
	cmp.w	#KEY_M,Key
	bne.s	.m
	bsr	ToggleMusic
.m:	move.w	Key,d0				; keys 1-6: a city / Ravenmoor
	sub.w	#KEY_1,d0
	bmi.s	.ck
	cmp.w	#NCITY,d0
	bhi.s	.ck
	ifne	DEMO
	cmp.w	#NCITY,d0
	beq.s	.ck
	endc
	move.w	d0,WmHover
	bsr	WmInfo
	bra.s	.go
.ck:	cmp.w	#1,Click
	bne	.l
	move.w	WmHover,d0
	bmi	.l
.go:	move.w	WmHover,d0
	cmp.w	#NCITY,d0
	beq.s	.raven
	cmp.w	CitiesOpen,d0
	bhs.s	.locked
	cmp.w	City,d0
	beq	.l
	; go there: the little train on the map, then the journey
	move.w	d0,d7
	bsr	WmTrain
	move.w	d7,City
	bsr	SaveGame
	bsr	FadeOut
	move.w	d7,d0
	bsr	Travel
	bsr	SetupCity
	clr.w	FadeLevel
	bsr	WritePalette
	bsr	FullRedraw
	bsr	FadeIn
	bsr	CityMusic
	bsr	ArriveMsg
	bra.s	.x
.locked:
	moveq	#SFX_BUZZ,d0
	bsr	PlaySfx
	bra	.l
.raven:
	ifeq	DEMO
	bsr	RavenOpen
	tst.w	d0
	bne.s	.x
	bsr	FadeOut
	bra	.draw
	endc
	bra	.l
.back:	bsr	FadeOut
	bsr	FullRedraw
	bsr	FadeIn
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; WmDraw: the map, the names, the info box, BACK
WmDraw:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	ToScreen
	lea	WorldPic,a0
	lea	Screen,a1
	bsr	LzUnpack
	lea	TxtWmTitle,a0
	move.w	#160,d0
	moveq	#5,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextCS
	; the names
	moveq	#0,d7
.n:	ifne	DEMO
	cmp.w	#NCITY,d7
	beq.s	.nx
	endc
	bsr	WmPos
	move.w	d7,d2
	lsl.w	#2,d2
	lea	WmNames,a0
	move.l	(a0,d2.w),a0
	subq.w	#3,d1
	cmp.w	#4,d7				; Tokyo: the name left of the dot
	bne.s	.r
	subq.w	#6,d0
	moveq	#C_WHITE,d2
	movem.l	d0-d1,-(sp)
	addq.w	#1,d0
	addq.w	#1,d1
	moveq	#C_BLACK,d2
	bsr	DrawTextR
	movem.l	(sp)+,d0-d1
	moveq	#C_WHITE,d2
	bsr	DrawTextR
	bra.s	.nn
.r:	addq.w	#6,d0
	moveq	#C_WHITE,d2
	cmp.w	#NCITY,d7
	bne.s	.r1
	moveq	#C_PINK,d2
.r1:	bsr	DrawTextS
.nn:	addq.w	#1,d7
	cmp.w	#NCITY+1,d7
	bne.s	.n
.nx:	clr.w	WmBlink
	bsr	WmMarkers
	; the info box
	moveq	#4,d0
	move.w	#WM_INFOY,d1
	move.w	#312,d2
	moveq	#34,d3
	moveq	#C_BLACK,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	moveq	#C_PANEL,d4
	bsr	DrawPanelCol
	lea	WmBtns,a0
	bsr	DrawButtons
	move.w	#-2,WmHover
	bsr	FlushInput
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; WmPos: d7 = city -> d0 x, d1 y on the map
WmPos:
	move.w	d7,d0
	lsl.w	#2,d0
	lea	CityMapXY,a0
	move.w	2(a0,d0.w),d1
	move.w	(a0,d0.w),d0
	rts

; WmMarkers: the dots of the cities (the current one blinks)
WmMarkers:
	movem.l	d0-d7/a0,-(sp)
	addq.w	#1,WmBlink
	moveq	#0,d7
.m:	ifne	DEMO
	cmp.w	#NCITY,d7
	beq.s	.x
	endc
	bsr	WmPos
	subq.w	#3,d0
	subq.w	#3,d1
	moveq	#7,d2
	moveq	#7,d3
	moveq	#C_BLACK,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	moveq	#5,d2
	moveq	#5,d3
	moveq	#C_RED,d4			; still closed
	cmp.w	CitiesOpen,d7
	bhs.s	.c
	moveq	#C_LIME,d4			; open
	cmp.w	City,d7
	bne.s	.c
	moveq	#C_YELLOW,d4			; you are here
	btst	#4,WmBlink+1
	beq.s	.c
	moveq	#C_WHITE,d4
.c:	cmp.w	#NCITY,d7
	bne.s	.d
	moveq	#C_PURPLE,d4
.d:	bsr	FillRect
	addq.w	#1,d7
	cmp.w	#NCITY+1,d7
	bne.s	.m
.x:	movem.l	(sp)+,d0-d7/a0
	rts

; WmFind -> d0 = the city under the pointer (NCITY: Ravenmoor), or -1
WmFind:
	movem.l	d1-d7/a0,-(sp)
	moveq	#0,d7
.f:	ifne	DEMO
	cmp.w	#NCITY,d7
	beq.s	.no
	endc
	bsr	WmPos
	sub.w	#7,d1
	moveq	#15,d3
	moveq	#60,d2
	sub.w	#6,d0
	cmp.w	#4,d7
	bne.s	.h
	sub.w	#48,d0				; Tokyo: the name on the left
.h:	bsr	MouseIn
	bne.s	.yes
	addq.w	#1,d7
	cmp.w	#NCITY+1,d7
	bne.s	.f
.no:	moveq	#-1,d0
	bra.s	.x
.yes:	move.w	d7,d0
.x:	movem.l	(sp)+,d1-d7/a0
	rts

; WmInfo: d0 = city (or -1: your city) -> the info box
WmInfo:
	movem.l	d0-d7/a0-a2,-(sp)
	move.w	d0,d7
	bpl.s	.c
	move.w	City,d7
.c:	moveq	#6,d0
	move.w	#WM_INFOY+2,d1
	move.w	#196,d2
	moveq	#30,d3
	moveq	#C_PANEL,d4
	bsr	FillRect
	move.w	d7,d2
	lsl.w	#2,d2
	lea	WmNames,a0
	move.l	(a0,d2.w),a0
	moveq	#10,d0
	move.w	#WM_INFOY+5,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextS
	move.w	#WM_INFOY+16,d1
	cmp.w	#NCITY,d7
	beq	.raven
	cmp.w	City,d7
	bne.s	.o
	lea	StrBuf,a1			; V0.4b: "YOUR STATION: A HALT"
	lea	TxtWmHere,a0
	bsr	StrCat
	bsr	StageOf
	lsl.w	#2,d0
	lea	StageNames,a0
	move.l	(a0,d0.w),a0
	bsr	StrCat
	lea	StrBuf,a0
	bra.s	.t
.o:	cmp.w	CitiesOpen,d7
	bhs.s	.lk
	lea	TxtWmGo,a0
	bra.s	.t
.lk:	ifne	DEMO
	lea	TxtFullOnly,a0
	bra.s	.t
	endc
	ifeq	DEMO
	lea	StrBuf,a1
	clr.b	(a1)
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
	endc
.t:	moveq	#10,d0
	moveq	#C_NAVY,d2
	bsr	DrawText
	bra.s	.x
.raven:	ifeq	DEMO
	lea	StrBuf,a0
	lea	TxtRavenHave,a1
	bsr	StrCopy
	moveq	#0,d0
	move.w	Raven,d0
	bsr	FmtNum
	lea	TxtRavenNow,a1
	bsr	StrCopy
	bsr	RavenGain
	bsr	FmtNum
	clr.b	(a0)
	lea	StrBuf,a0
	moveq	#10,d0
	move.w	#WM_INFOY+16,d1
	moveq	#C_NAVY,d2
	bsr	DrawText
	endc
.x:	movem.l	(sp)+,d0-d7/a0-a2
	rts

; WmTrain: d7 = destination - a little train runs over the map to it
WmTrain:
	movem.l	d0-d7/a0-a2,-(sp)
	lea	Screen,a0
	lea	BgBuf,a1
	bsr	BlitAll				; to wipe the train again
	move.w	d7,d6				; destination
	move.w	City,d7
	bsr	WmPos
	move.w	d0,a1				; from
	move.w	d1,a2
	move.w	d6,d7
	bsr	WmPos
	sub.w	a1,d0				; dx
	sub.w	a2,d1				; dy
	move.w	d0,d6
	move.w	d1,d7
	moveq	#SFX_TOOT,d0
	bsr	PlaySfx
	moveq	#0,d5				; frame
	move.w	#-1,WmOldY
.f:	; x = from + dx * f / 50
	move.w	d6,d0
	muls	d5,d0
	divs	#50,d0
	add.w	a1,d0
	move.w	d7,d1
	muls	d5,d1
	divs	#50,d1
	add.w	a2,d1
	movem.w	d0-d1,-(sp)
	move.w	WmOldY,d0			; wipe the old one
	bmi.s	.nw
	moveq	#7,d1
	bsr	CopyBgLines
.nw:	movem.w	(sp)+,d0-d1
	subq.w	#3,d1
	move.w	d1,WmOldY
	subq.w	#4,d0
	moveq	#9,d2
	moveq	#5,d3
	moveq	#C_BLACK,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	moveq	#7,d2
	moveq	#3,d3
	moveq	#C_WHITE,d4
	bsr	FillRect
	moveq	#7,d2
	moveq	#1,d3
	addq.w	#1,d1
	moveq	#C_PURPLE,d4
	bsr	FillRect
	bsr	Frame
	bsr	RunFrames
	addq.w	#1,d5
	cmp.w	#51,d5
	bne.s	.f
	moveq	#25,d0
	bsr	Wait
	movem.l	(sp)+,d0-d7/a0-a2
	rts
