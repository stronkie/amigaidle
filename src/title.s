;=====================================================================
; title.s : the title screen, new game / continue, help, credits,
; the end of the demo
;=====================================================================

TitleScreen:
.top:	bsr	StopMusic
	bsr	MapOff
	move.l	#Palette,PalPtr
	clr.w	FadeLevel
	bsr	WritePalette
	bsr	ToBg
	lea	TitlePic,a0
	bsr	UnpackBg
	lea	TxtCredit,a0
	move.w	#160,d0
	move.w	#138,d1
	moveq	#C_DBLUE,d2
	bsr	DrawTextC
	ifne	DEMO
	lea	TxtFreeDemo,a0
	move.w	#160,d0
	move.w	#150,d1
	moveq	#C_RED,d2
	bsr	DrawTextC
	endc
	lea	TxtVersion,a0
	move.w	#160,d0
	move.w	#245,d1
	moveq	#C_NAVY,d2
	bsr	DrawTextC
	; CONTINUE only with a saved game
	lea	TitleBtns,a0
	moveq	#0,d0
	moveq	#1,d1
	tst.w	HaveSave
	beq.s	.ns
	moveq	#0,d1
.ns:	bsr	SetBtnFlag
	bsr	DrawButtons
	bsr	ToScreen
	bsr	CopyBgAll
	bsr	FadeIn
	tst.w	MusicOn
	beq.s	.nm
	lea	SongTitle,a0
	bsr	PlaySong
.nm:	bsr	FlushInput
.l:	bsr	Frame
	bsr	PollInput
	cmp.w	#KEY_M,Key
	bne.s	.km
	not.w	MusicOn
	and.w	#1,MusicOn
	bra	.top
.km:	lea	TitleBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.l
	bne.s	.n1
	; CONTINUE
	bsr	FadeOut
	bsr	ContinueGame
	bsr	PlayGame
	bra	.top
.n1:	cmp.w	#1,d0
	bne.s	.n2
	; NEW GAME (sure, when there is a saved game?)
	tst.w	HaveSave
	beq.s	.new
	lea	TxtNewT,a0
	lea	TxtNewQ,a1
	bsr	Confirm
	tst.w	d0
	beq	.top
.new:	bsr	FadeOut
	bsr	NewGame
	bsr	PlayGame
	bra	.top
.n2:	cmp.w	#2,d0
	bne.s	.n3
	bsr	HelpScreen
	bra	.top
.n3:	cmp.w	#3,d0
	bne.s	.n4
	bsr	Credits
	bra	.top
.n4:	; QUIT
	bsr	StopMusic
	bsr	FadeOut
	tst.w	WHDMode
	beq.s	.x
	move.l	WHDQuit,a0
	jmp	(a0)
.x:	rts

;---------------------------------------------------------------------
; NewGame: a fresh start in Paris
;---------------------------------------------------------------------
NewGame:
	movem.l	d0-d2/a0,-(sp)
	move.w	MusicOn,d1
	move.w	SfxOn,d2
	lea	GameState,a0
	move.w	#(GameStateEnd-GameState)/2-1,d0
.c:	clr.w	(a0)+
	dbf	d0,.c
	move.l	#SAVEMAGIC,Magic
	move.w	#1,StateVer			; V0.4: one line at the start
	move.w	#1,CitiesOpen
	move.l	#10,Gems
	clr.w	City
	bsr	ResetRun
	move.w	#1,HaveSave
	move.w	d1,MusicOn
	move.w	d2,SfxOn
	move.w	#1,AutoMode			; autosave every minute
	movem.l	(sp)+,d0-d2/a0
	rts

; ResetRun: what is not saved: boosts, income counter, timers
ResetRun:
	movem.l	d0/a0,-(sp)
	clr.w	SpeedTimer
	clr.w	IncTimer
	clr.w	FreeCool
	clr.w	AutoTimer
	clr.w	BIdx
	clr.w	BTimer
	clr.w	DemoShown
	clr.w	Tab
	clr.w	TasksReady
	lea	Buckets,a0
	moveq	#12*2-1,d0
.b:	clr.l	(a0)+
	dbf	d0,.b
	movem.l	(sp)+,d0/a0
	rts

;---------------------------------------------------------------------
; HelpScreen: how to play (3 pages)
;---------------------------------------------------------------------
HelpScreen:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	MapOff
	moveq	#0,d7
.pg:	bsr	ToScreen
	moveq	#4,d0
	moveq	#8,d1
	move.w	#312,d2
	move.w	#240,d3
	bsr	Popup
	move.w	d7,d0
	lsl.w	#2,d0
	lea	HelpPages,a0
	move.l	(a0,d0.w),a0
	moveq	#12,d0
	moveq	#14,d1
	moveq	#C_NAVY,d2
	bsr	DrawText
	lea	HelpBtns,a0
	bsr	DrawButtons
	bsr	FlushInput
.l:	bsr	Frame
	bsr	PollInput
	tst.w	InGame
	beq.s	.ng
	bsr	RunSim				; (the station goes on)
.ng:	lea	HelpBtns,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.l
	bne.s	.x
	addq.w	#1,d7				; NEXT
	cmp.w	#3,d7
	blo.s	.pg
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

;---------------------------------------------------------------------
; Credits
;---------------------------------------------------------------------
Credits:
	bsr	ToScreen
	moveq	#4,d0
	moveq	#8,d1
	move.w	#312,d2
	move.w	#240,d3
	bsr	Popup
	lea	TxtCredits,a0
	moveq	#12,d0
	moveq	#16,d1
	moveq	#C_NAVY,d2
	bsr	DrawText
	lea	TxtVersion,a0
	move.w	#160,d0
	move.w	#200,d1
	moveq	#C_DBLUE,d2
	bsr	DrawTextC
	lea	OkButtons,a0
	move.w	#220,BT_Y(a0)
	bsr	DrawButtons
	bsr	FlushInput
.l:	bsr	Frame
	bsr	PollInput
	cmp.w	#KEY_ESC,Key
	beq.s	.x
	lea	OkButtons,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.l
.x:	rts

;---------------------------------------------------------------------
; DemoEndScreen: what the full game has
;---------------------------------------------------------------------
DemoEndScreen:
	ifne	DEMO
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	MapOff
	lea	TxtDemoEndT,a0
	lea	TxtDemoEnd,a1
	bsr	MsgBox
	movem.l	(sp)+,d0-d7/a0-a6
	endc
	rts
