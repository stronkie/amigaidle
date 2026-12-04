;=====================================================================
; save.s : the saved game (Station.sav next to the program), the date
; for the money earned while away (50 % of the income, at most 2 hours)
;=====================================================================
SAVEMAGIC	equ	'SST1'

; GetDate: DateNow = DateStamp (days, minutes, ticks) -> d0 = 1 ok.
; Not under WHDLoad (no clock there).
GetDate:
	movem.l	d1-d7/a0-a6,-(sp)
	moveq	#0,d0
	tst.w	WHDMode
	bne.s	.x
	bsr	OSOn
	move.l	DosBase,a6
	move.l	#DateNow,d1
	jsr	-192(a6)			; DateStamp
	bsr	OSOff
	moveq	#1,d0
.x:	movem.l	(sp)+,d1-d7/a0-a6
	rts

; LoadSave: read Station.sav -> HaveSave (the game is in LoadBuf)
LoadSave:
	movem.l	d0-d1/a0-a1,-(sp)
	clr.w	HaveSave
	lea	SaveName,a0
	lea	LoadBuf,a1
	move.l	#GameStateEnd-GameState+16,d0
	bsr	LoadFile
	cmp.l	#GameStateEnd-GameState,d0
	beq.s	.sz
	cmp.l	#GameStateV1End-GameState,d0	; V0.4: a save of V0.1-V0.3
	bne.s	.x
	lea	LoadBuf+(GameStateV1End-GameState),a0
	move.w	#(GameStateEnd-GameStateV1End)/2-1,d0
.z:	clr.w	(a0)+				; (StateVer 0: made new below)
	dbf	d0,.z
.sz:
	cmp.l	#SAVEMAGIC,LoadBuf
	bne.s	.x
	move.w	#1,HaveSave
	; the settings of the saved game now (the title music)
	lea	LoadBuf+(MusicOn-GameState),a0
	move.w	(a0),MusicOn
	lea	LoadBuf+(SfxOn-GameState),a0
	move.w	(a0),SfxOn
.x:	movem.l	(sp)+,d0-d1/a0-a1
	rts

; ContinueGame: the saved game, plus what the station earned meanwhile
ContinueGame:
	movem.l	d0-d2/a0-a1,-(sp)
	lea	LoadBuf,a0
	lea	GameState,a1
	move.w	#(GameStateEnd-GameState)/2-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	tst.w	StateVer			; V0.4: an old save keeps platform 2
	bne.s	.v
	move.w	#1,StateVer			; in every city it had opened
	lea	ExtLevels,a0
	move.w	CitiesOpen,d0
	subq.w	#1,d0
.ol:	move.w	#1,(a0)
	addq.l	#8,a0
	dbf	d0,.ol
.v:	bsr	ResetRun
	; the income counter starts where it was
	lea	BagTmp,a0
	lea	IncomeMin,a1
	bsr	B_Copy
	moveq	#12,d0
	bsr	B_DivW
	lea	Buckets,a0
	lea	BagTmp,a1
	moveq	#11,d0
.b:	bsr	B_Copy
	addq.l	#8,a0
	dbf	d0,.b
	; away?
	clr.w	WelcomeBack
	bsr	GetDate
	tst.w	d0
	beq.s	.x
	move.l	SaveDays,d0
	cmp.l	#3000,d0			; the clock was never set
	blo.s	.x
	move.l	DateNow,d1
	sub.l	d0,d1				; days
	bmi.s	.x
	cmp.l	#2,d1
	bhs.s	.max
	mulu	#1440,d1
	add.l	DateNow+4,d1
	sub.l	SaveMins,d1
	ble.s	.x
	cmp.l	#120,d1
	bls.s	.ok
.max:	moveq	#120,d1
.ok:	move.w	d1,AwayMins
	lea	AwayEarn,a0
	lea	IncomeMin,a1
	bsr	B_Copy
	move.w	d1,d0
	bsr	B_MulW
	moveq	#2,d0
	bsr	B_DivW
	bsr	B_IsZero
	beq.s	.x
	lea	AwayEarn,a1
	bsr	Earn
	move.w	#1,WelcomeBack
.x:	movem.l	(sp)+,d0-d2/a0-a1
	rts

; SaveGame: (not in the demo)
SaveGame:
	ifeq	DEMO
	movem.l	d0-d1/a0-a1,-(sp)
	tst.w	InGame
	beq.s	.x
	clr.l	SaveDays
	clr.l	SaveMins
	bsr	GetDate
	tst.w	d0
	beq.s	.nd
	move.l	DateNow,SaveDays
	move.l	DateNow+4,SaveMins
.nd:	move.l	#SAVEMAGIC,Magic
	lea	SaveName,a0
	lea	GameState,a1
	move.l	#GameStateEnd-GameState,d0
	bsr	SaveFile
	tst.w	d0
	beq.s	.x
	move.w	#1,HaveSave
	lea	GameState,a0			; (CONTINUE takes it from LoadBuf)
	lea	LoadBuf,a1
	move.w	#(GameStateEnd-GameState)/2-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	move.w	#FPS*2,SavedTimer
	move.w	#1,TopDirty
.x:	movem.l	(sp)+,d0-d1/a0-a1
	endc
	rts
