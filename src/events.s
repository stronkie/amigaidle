;=====================================================================
; events.s : V0.4b - things happen in the station.  Every 1-2 minutes
; (while the station is on screen) one of these:
;   RUSH HOUR    three times as many passengers for 30 seconds
;   SCHOOL TRIP  a class in yellow shirts walks in at once
;   BROKEN GATE  a gate stops: click it to repair it (a reward)
;   SIGNAL FAIL  no train comes or goes: click the signal
;   PICKPOCKET   runs through the hall: click him to catch him
;   LOST CASE    a suitcase stands in the hall: click it to return it
;=====================================================================

EV_RUSH		equ	1
EV_SCHOOL	equ	2
EV_GATE		equ	3
EV_SIGNAL	equ	4
EV_SIGX		equ	258			; the signal's "FIX!" (island platform)
EV_SIGY		equ	44

; EventInit: after a city change or a new game: the first one in 75 s
EventInit:
	clr.w	EvKind
	move.w	#FPS*75,EvNext
	rts

; EventStep: every frame of game time (SimStep)
EventStep:
	movem.l	d0-d2/a0-a1,-(sp)
	tst.w	EvKind
	beq.s	.wait
	subq.w	#1,EvTimer
	bne	.x
	; over: a broken gate / signal is fixed by the crew (no reward)
	move.w	EvKind,d0
	clr.w	EvKind
	cmp.w	#EV_GATE,d0
	blo	.x
	lea	TxtEvCrewFix,a0
	bsr	ShowToast
	bra	.x
.wait:	tst.w	ShowMap				; only while you watch
	beq	.x
	subq.w	#1,EvNext
	bgt	.x
	moveq	#50,d0				; the next one in 60-110 s
	bsr	RandRange
	add.w	#60,d0
	mulu	#FPS,d0
	move.w	d0,EvNext
	moveq	#6,d0
	bsr	RandRange
	add.w	d0,d0
	move.w	.go(pc,d0.w),d0
	jmp	.go(pc,d0.w)
.go:	dc.w	.rush-.go,.school-.go,.gate-.go,.signal-.go,.thief-.go,.case-.go
.rush:	move.w	#EV_RUSH,EvKind
	move.w	#FPS*30,EvTimer
	lea	TxtEvRush,a0
	moveq	#SFX_PA,d0
	bra	.start
.school:
	move.w	#EV_SCHOOL,EvKind
	move.w	#FPS*4,EvTimer
	lea	TxtEvSchool,a0
	moveq	#SFX_WHISTLE,d0
	bra	.start
.gate:	move.w	#EV_GATE,EvKind
	move.w	#FPS*25,EvTimer
	moveq	#2,d0
	bsr	RandRange
	addq.w	#4,d0
	move.w	d0,EvGate
	bsr	ServerPtr
	move.w	SV_X(a1),d0
	sub.w	#12,d0
	move.w	d0,EvX
	move.w	SV_Y(a1),d0
	sub.w	#12,d0
	move.w	d0,EvY
	lea	TxtEvGate,a0
	moveq	#SFX_BUZZ,d0
	bra	.start
.signal:
	move.w	#EV_SIGNAL,EvKind
	move.w	#FPS*25,EvTimer
	move.w	#EV_SIGX,EvX
	move.w	#EV_SIGY,EvY
	lea	TxtEvSignal,a0
	moveq	#SFX_BUZZ,d0
	bra	.start
.thief:	tst.w	BagOn
	bne	.x
	move.w	#2,BagKind
	move.w	#14,BagX			; in at the left wall
	moveq	#60,d0
	bsr	RandRange
	add.w	#76,d0
	move.w	d0,BagY
	move.w	#1,BagDX
	move.w	#FPS*30,BagTimer
	move.w	#1,BagOn
	lea	TxtEvThief,a0
	moveq	#SFX_WHOOSH,d0
	bra.s	.start
.case:	tst.w	BagOn
	bne.s	.x
	move.w	#3,BagKind
	moveq	#120,d0
	bsr	RandRange
	add.w	#30,d0
	move.w	d0,BagX
	moveq	#50,d0
	bsr	RandRange
	add.w	#80,d0
	move.w	d0,BagY
	move.w	#FPS*15,BagTimer
	move.w	#1,BagOn
	lea	TxtEvCase,a0
	moveq	#SFX_SELECT,d0
.start:	bsr	ShowToast
	tst.w	SfxOn
	beq.s	.x
	bsr	PlaySfx
.x:	movem.l	(sp)+,d0-d2/a0-a1
	rts

; EvSpawnTime: d0 = the normal time between passengers -> d0 now
EvSpawnTime:
	cmp.w	#EV_RUSH,EvKind
	bne.s	.s
	ext.l	d0
	divu	#3,d0
	bra.s	.min
.s:	cmp.w	#EV_SCHOOL,EvKind
	bne.s	.x
	moveq	#4,d0
.min:	cmp.w	#2,d0
	bhs.s	.x
	moveq	#2,d0
.x:	rts

; EvClick: a click on the map - the broken gate or signal? (d0 = 1: yes)
EvClick:
	movem.l	d1-d3/a0-a1,-(sp)
	moveq	#0,d0
	cmp.w	#EV_GATE,EvKind
	blo	.x
	move.w	EvX,d0
	move.w	EvY,d1
	subq.w	#6,d0
	subq.w	#6,d1
	moveq	#40,d2
	moveq	#28,d3
	bsr	MouseIn
	beq.s	.no
	; repaired: a minute of income
	clr.w	EvKind
	lea	EvVal,a0			; a minute of income, at least 30 fares
	lea	IncomeMin,a1
	bsr	B_Copy
	lea	BagTmp,a0
	lea	PassValue,a1
	bsr	B_Copy
	moveq	#30,d0
	bsr	B_MulW
	lea	EvVal,a1
	bsr	B_Cmp
	ble.s	.big
	lea	EvVal,a0
	lea	BagTmp,a1
	bsr	B_Copy
.big:	lea	EvVal,a1
	bsr	Earn
	move.w	EvX,d0
	add.w	#10,d0
	move.w	EvY,d1
	bsr	AddPopup
	lea	TxtEvFixed,a0
	bsr	ShowToast
	moveq	#SFX_BUY,d0
	bsr	PlaySfx
	moveq	#1,d0
	bra.s	.x
.no:	moveq	#0,d0
.x:	movem.l	(sp)+,d1-d3/a0-a1
	rts

; EvWarn: (FindBottleneck) the "FIX!" of a broken gate or signal -> d0 = 1
EvWarn:
	moveq	#0,d0
	cmp.w	#EV_GATE,EvKind
	blo.s	.x
	move.w	EvX,WarnX
	move.w	EvY,WarnY
	move.l	#TxtFix,WarnText
	move.w	#24,WarnW
	move.w	#1,WarnOn
	move.l	#TxtEvGateM,WarnMsg
	cmp.w	#EV_GATE,EvKind
	beq.s	.g
	move.l	#TxtEvSignalM,WarnMsg
.g:	moveq	#1,d0
.x:	rts
