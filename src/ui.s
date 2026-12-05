;=====================================================================
; ui.s : numbers to text, buttons, message boxes (from Ghost Zappers: Tycoon)
;=====================================================================

; Div10: d0.l (unsigned) -> d0.l = d0/10, d1.w = remainder
Div10:
	move.l	d2,-(sp)
	moveq	#0,d1
	swap	d0
	move.w	d0,d1
	divu	#10,d1				; rem : quot high
	move.w	d1,d2
	swap	d0
	move.w	d0,d1
	divu	#10,d1				; rem : quot low
	swap	d0
	move.w	d2,d0
	swap	d0
	move.w	d1,d0
	swap	d1
	move.l	(sp)+,d2
	rts

; FmtNum: d0.l signed -> text at a0 with thousands commas; a0 -> the 0
FmtNum:
	movem.l	d0-d3/a1,-(sp)
	tst.l	d0
	bpl.s	.pos
	move.b	#'-',(a0)+
	neg.l	d0
.pos:	lea	NumTmp+16,a1
	clr.b	-(a1)
	moveq	#0,d3				; digits so far
.l:	cmp.w	#3,d3
	bne.s	.nc
	move.b	#',',-(a1)
	moveq	#0,d3
.nc:	bsr	Div10
	add.b	#'0',d1
	move.b	d1,-(a1)
	addq.w	#1,d3
	tst.l	d0
	bne.s	.l
.cp:	move.b	(a1)+,(a0)+
	bne.s	.cp
	subq.l	#1,a0
	movem.l	(sp)+,d0-d3/a1
	rts

; FmtMoney: d0.l -> "$1,234" or "-$1,234" at a0; a0 -> the 0
FmtMoney:
	move.l	d0,-(sp)
	tst.l	d0
	bpl.s	.p
	move.b	#'-',(a0)+
	neg.l	d0
.p:	move.b	#'$',(a0)+
	bsr	FmtNum
	move.l	(sp)+,d0
	rts

; FmtDec2: d0.w 0..99 -> two digits at a0
FmtDec2:
	movem.l	d0-d1,-(sp)
	and.l	#$ffff,d0
	divu	#10,d0
	add.b	#'0',d0
	move.b	d0,(a0)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a0)+
	clr.b	(a0)
	movem.l	(sp)+,d0-d1
	rts

; StrCopy: a1 -> a0 (a0 ends on the 0)
StrCopy:
.l:	move.b	(a1)+,(a0)+
	bne.s	.l
	subq.l	#1,a0
	rts

; StrAppendNum etc. build strings in StrBuf
; StrStart: a0 = StrBuf
StrStart:
	lea	StrBuf,a0
	clr.b	(a0)
	rts

;---------------------------------------------------------------------
; Input polling for screens: Click (0 / 1 left / 2 right), Key (raw or -1)
;---------------------------------------------------------------------
PollInput:
	move.l	d0,-(sp)
	bsr	TakeClick
	move.w	d0,Click
	bsr	GetKey
	move.w	d0,Key
	move.l	(sp)+,d0
	rts

; MouseIn: d0 x, d1 y, d2 w, d3 h -> ne when the pointer is inside
MouseIn:
	move.l	d4,-(sp)
	move.w	MouseX,d4
	sub.w	d0,d4
	bmi.s	.no
	cmp.w	d2,d4
	bge.s	.no
	move.w	MouseY,d4
	sub.w	d1,d4
	bmi.s	.no
	cmp.w	d3,d4
	bge.s	.no
	move.l	(sp)+,d4
	move.w	#0,ccr				; ne: inside
	rts
.no:	move.l	(sp)+,d4
	move.w	#4,ccr				; eq: outside
	rts

;---------------------------------------------------------------------
; Buttons.  Table of entries:  dc.w x,y,w,h,id,key,flags  dc.l text
; ending with dc.w -1.   flags: bit 0 disabled, bit 1 lit
;---------------------------------------------------------------------
BT_X		equ	0
BT_Y		equ	2
BT_W		equ	4
BT_H		equ	6
BT_ID		equ	8
BT_KEY		equ	10
BT_FLAGS	equ	12
BT_TEXT		equ	14
BT_SIZE		equ	18

DrawButtons:
	movem.l	a0,-(sp)
.l:	cmp.w	#-1,(a0)
	beq.s	.x
	bsr	DrawButton
	lea	BT_SIZE(a0),a0
	bra.s	.l
.x:	movem.l	(sp)+,a0
	rts

DrawButton:
	; Station Tycoon: rounded, with a light top edge and a darker bottom
	movem.l	d0-d7/a0-a1,-(sp)
	move.l	a0,a1
	movem.w	(a1),d0-d3
	lea	BtnColsN,a0			; body, light, dark, text
	btst	#3,BT_FLAGS+1(a1)		; V0.3: purple = something to buy
	beq.s	.npu
	lea	BtnColsP,a0
.npu:	btst	#1,BT_FLAGS+1(a1)
	beq.s	.nl
	lea	BtnColsL,a0
.nl:	btst	#0,BT_FLAGS+1(a1)
	beq.s	.ne
	lea	BtnColsD,a0
.ne:	cmp.l	FocusBtn,a1
	bne.s	.nf
	btst	#0,BT_FLAGS+1(a1)
	bne.s	.nf
	lea	BtnColsF,a0
.nf:	moveq	#0,d6				; 1: pressed
	btst	#2,BT_FLAGS+1(a1)
	beq.s	.np
	moveq	#1,d6
.np:	movem.w	d0-d3,-(sp)
	; the outline
	moveq	#C_NAVY,d4
	addq.w	#2,d0
	subq.w	#4,d2
	bsr	FillRect
	subq.w	#2,d0
	addq.w	#4,d2
	addq.w	#2,d1
	subq.w	#4,d3
	bsr	FillRect
	movem.w	(sp),d0-d3
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	bsr	FillRect
	; the body (one pixel lower when pressed)
	movem.w	(sp),d0-d3
	move.b	(a0),d4
	ext.w	d4
	addq.w	#1,d0
	add.w	d6,d1
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#3,d3
	sub.w	d6,d3
	addq.w	#1,d0
	subq.w	#2,d2
	bsr	FillRect			; (x+2, y+1, w-4, h-3)
	subq.w	#1,d0
	addq.w	#2,d2
	addq.w	#1,d1
	subq.w	#2,d3
	bsr	FillRect			; (x+1, y+2, w-2, h-5)
	; the light top edge
	movem.w	(sp),d0-d3
	move.b	1(a0),d4
	ext.w	d4
	addq.w	#2,d0
	add.w	d6,d1
	addq.w	#1,d1
	subq.w	#4,d2
	moveq	#1,d3
	bsr	FillRect
	; the dark bottom edge (not when pressed)
	tst.w	d6
	bne.s	.nb
	movem.w	(sp),d0-d3
	move.b	2(a0),d4
	ext.w	d4
	addq.w	#2,d0
	add.w	d3,d1
	subq.w	#3,d1
	subq.w	#4,d2
	moveq	#1,d3
	bsr	FillRect
.nb:	movem.w	(sp)+,d0-d3
	; the text
	add.w	d2,d0
	lsr.w	#1,d2
	sub.w	d2,d0				; centre x
	lsr.w	#1,d3
	add.w	d3,d1
	subq.w	#4,d1				; centre y
	add.w	d6,d1
	move.b	3(a0),d2
	ext.w	d2
	move.l	a0,d5
	move.l	BT_TEXT(a1),a0
	cmp.l	#BtnColsD,d5
	bne.s	.t
	bsr	DrawTextC
	bra.s	.x
.t:	bsr	DrawTextCS
.x:	movem.l	(sp)+,d0-d7/a0-a1
	rts

	section	uidata,data
BtnColsN:	dc.b	C_BLUE,C_LBLUE,C_DBLUE,C_WHITE
BtnColsL:	dc.b	C_GREEN,C_LIME,C_DGREEN,C_WHITE
BtnColsD:	dc.b	C_GREY,C_LGREY,C_MGREY,C_MGREY
BtnColsF:	dc.b	C_CYAN,C_PBLUE,C_BLUE,C_WHITE
BtnColsP:	dc.b	C_PURPLE,C_PINK,C_NAVY,C_WHITE
	section	code,code

; UiTick: a pressed button comes back up after a few frames (no waiting)
UiTick:
	tst.w	PressTimer
	beq.s	.x
	subq.w	#1,PressTimer
	bne.s	.x
	movem.l	d0/a0,-(sp)
	move.l	PressBtn,a0
	bclr	#2,BT_FLAGS+1(a0)
	move.w	PressGen,d0
	cmp.w	ScreenGen,d0
	bne.s	.n
	move.l	DrawTarget,-(sp)
	move.l	#Screen,DrawTarget
	bsr	DrawButton
	move.l	(sp)+,DrawTarget
.n:	movem.l	(sp)+,d0/a0
.x:	rts

; HitButtons: a0 table -> d0 = id of the button clicked / keyed, or -1.
; Uses Click / Key from PollInput.  A right click counts as ESC.
HitButtons:
	movem.l	d1-d4/a0,-(sp)
	cmp.l	FocusTab,a0			; V0.3: keyboard focus per table
	beq.s	.sm
	move.l	a0,FocusTab
	clr.l	FocusBtn
.sm:	move.w	Key,d4
	cmp.w	#2,Click
	bne.s	.kb
	move.w	#KEY_ESC,d4
	bra.s	.l
.kb:	tst.w	d4
	bmi.s	.l
	; cursor keys / TAB move the focus, when this table has no use for them
	cmp.w	#KEY_UP,d4
	beq.s	.nav
	cmp.w	#KEY_DOWN,d4
	beq.s	.nav
	cmp.w	#KEY_LEFT,d4
	beq.s	.nav
	cmp.w	#KEY_RIGHT,d4
	beq.s	.nav
	cmp.w	#KEY_TAB,d4
	beq.s	.nav
	cmp.w	#KEY_RETURN,d4
	beq.s	.ret
	cmp.w	#KEY_ENTER,d4
	bne.s	.l
.ret:	; RETURN: the button with the focus (when there is one)
	bsr	FocusValid
	beq.s	.ret1
	move.l	FocusBtn,a0
	bra	.hit
.ret1:	bsr	TabHasKey			; RETURN has its own button?
	bne.s	.l
	bsr	OnlyButton			; else: the only button there is
	beq.s	.l
	bra	.hit
.nav:	bsr	TabHasKey
	bne.s	.l
	bsr	FocusMove
	move.w	#-1,Key				; used: the other tables don't see it
	bra	.none
.l:	cmp.w	#-1,(a0)
	beq	.none
	btst	#0,BT_FLAGS+1(a0)
	bne.s	.next
	tst.w	d4
	bmi.s	.mouse
	cmp.w	BT_KEY(a0),d4
	beq.s	.hit
.mouse:	cmp.w	#1,Click
	bne.s	.next
	movem.w	(a0),d0-d3
	bsr	MouseIn
	bne.s	.hit
.next:	lea	BT_SIZE(a0),a0
	bra.s	.l
.hit:	move.w	BT_ID(a0),d0
	move.l	a0,LastButton
	movem.l	d0/a0,-(sp)
	moveq	#SFX_SELECT,d0
	bsr	PlaySfx
	movem.l	(sp)+,d0/a0
	; press the button: it comes back up in UiTick (Station Tycoon:
	; no more waiting here, the station keeps running)
	movem.l	d0/a1,-(sp)
	tst.w	PressTimer			; an older one up first
	beq.s	.po
	move.l	PressBtn,a1
	bclr	#2,BT_FLAGS+1(a1)
.po:	bset	#2,BT_FLAGS+1(a0)
	move.l	DrawTarget,-(sp)
	move.l	#Screen,DrawTarget
	bsr	DrawButton
	move.l	(sp)+,DrawTarget
	move.l	a0,PressBtn
	move.w	#5,PressTimer
	move.w	ScreenGen,PressGen
	movem.l	(sp)+,d0/a1
	movem.l	(sp)+,d1-d4/a0
	rts
.none:	moveq	#-1,d0
	movem.l	(sp)+,d1-d4/a0
	rts

; TabHasKey: a0 table, d4 key -> bne when a button of the table has it
TabHasKey:
	move.l	a0,-(sp)
.l:	cmp.w	#-1,(a0)
	beq.s	.no
	cmp.w	BT_KEY(a0),d4
	beq.s	.yes
	lea	BT_SIZE(a0),a0
	bra.s	.l
.yes:	move.l	(sp)+,a0
	moveq	#1,d0
	rts
.no:	move.l	(sp)+,a0
	moveq	#0,d0
	rts

; OnlyButton: a0 table -> a0 = the one button that can be used (bne),
; or a0 unchanged (beq) when there are more or none
OnlyButton:
	movem.l	d1/a1,-(sp)
	moveq	#0,d1
	move.l	a0,a1
.l:	cmp.w	#-1,(a1)
	beq.s	.e
	btst	#0,BT_FLAGS+1(a1)
	bne.s	.n
	addq.w	#1,d1
	move.l	a1,d0
.n:	lea	BT_SIZE(a1),a1
	bra.s	.l
.e:	cmp.w	#1,d1
	bne.s	.no
	move.l	d0,a0
	movem.l	(sp)+,d1/a1
	moveq	#1,d0
	rts
.no:	movem.l	(sp)+,d1/a1
	moveq	#0,d0
	rts

; FocusValid -> bne when FocusBtn is a usable button of FocusTab
FocusValid:
	movem.l	a0,-(sp)
	tst.l	FocusBtn
	beq.s	.no
	move.l	FocusTab,a0
.l:	cmp.w	#-1,(a0)
	beq.s	.no
	cmp.l	FocusBtn,a0
	beq.s	.f
	lea	BT_SIZE(a0),a0
	bra.s	.l
.f:	btst	#0,BT_FLAGS+1(a0)
	bne.s	.no
	movem.l	(sp)+,a0
	moveq	#1,d0
	rts
.no:	movem.l	(sp)+,a0
	moveq	#0,d0
	rts

; FocusMove: a0 table, d4 key: UP / LEFT back, the others forward.
; The first time the focus goes to the RETURN button (or the first one).
FocusMove:
	movem.l	d0-d3/a0-a2,-(sp)
	move.l	a0,a2				; the table
	bsr	FocusValid
	bne.s	.have
	; the start: the RETURN button, else the first usable one
	move.l	a2,a0
.s1:	cmp.w	#-1,(a0)
	beq.s	.s2
	btst	#0,BT_FLAGS+1(a0)
	bne.s	.s1n
	cmp.w	#KEY_RETURN,BT_KEY(a0)
	beq.s	.set
.s1n:	lea	BT_SIZE(a0),a0
	bra.s	.s1
.s2:	move.l	a2,a0
.s3:	cmp.w	#-1,(a0)
	beq	.x				; nothing usable
	btst	#0,BT_FLAGS+1(a0)
	beq.s	.set
	lea	BT_SIZE(a0),a0
	bra.s	.s3
.have:	move.l	FocusBtn,a1			; the old one
	; count the buttons
	moveq	#0,d1
	move.l	a2,a0
.c:	cmp.w	#-1,(a0)
	beq.s	.cd
	addq.w	#1,d1
	lea	BT_SIZE(a0),a0
	bra.s	.c
.cd:	move.w	d1,d3				; tries
	move.l	a1,a0
.mv:	cmp.w	#KEY_UP,d4
	beq.s	.bk
	cmp.w	#KEY_LEFT,d4
	beq.s	.bk
	lea	BT_SIZE(a0),a0			; forward
	cmp.w	#-1,(a0)
	bne.s	.ck
	move.l	a2,a0
	bra.s	.ck
.bk:	cmp.l	a2,a0				; back
	bne.s	.bk1
	move.w	d1,d2				; to the last one
	subq.w	#1,d2
	mulu	#BT_SIZE,d2
	lea	(a2,d2.l),a0
	bra.s	.ck
.bk1:	lea	-BT_SIZE(a0),a0
.ck:	btst	#0,BT_FLAGS+1(a0)
	beq.s	.set
	subq.w	#1,d3
	bne.s	.mv
	bra.s	.x
.set:	move.l	FocusBtn,a1
	move.l	a0,FocusBtn
	moveq	#SFX_TICK,d0
	bsr	PlaySfx
	cmp.l	a0,a1
	beq.s	.x
	bsr	DrawButton			; the new one
	move.l	a1,d0
	beq.s	.x
	move.l	a1,a0
	movem.l	a0,-(sp)
	move.l	a2,a0				; the old one: still in this table?
.ot:	cmp.w	#-1,(a0)
	beq.s	.notin
	cmp.l	(sp),a0
	beq.s	.in
	lea	BT_SIZE(a0),a0
	bra.s	.ot
.in:	movem.l	(sp)+,a0
	bsr	DrawButton
	bra.s	.x
.notin:	movem.l	(sp)+,a0
.x:	movem.l	(sp)+,d0-d3/a0-a2
	rts

; SetBtnFlag: a0 table, d0 id, d1 flags -> sets the flags of that button
SetBtnFlag:
	move.l	a0,-(sp)
.l:	cmp.w	#-1,(a0)
	beq.s	.x
	cmp.w	BT_ID(a0),d0
	bne.s	.n
	move.w	d1,BT_FLAGS(a0)
.n:	lea	BT_SIZE(a0),a0
	bra.s	.l
.x:	move.l	(sp)+,a0
	rts

; SetBtnText: a0 table, d0 id, a1 text
SetBtnText:
	move.l	a0,-(sp)
.l:	cmp.w	#-1,(a0)
	beq.s	.x
	cmp.w	BT_ID(a0),d0
	bne.s	.n
	move.l	a1,BT_TEXT(a0)
.n:	lea	BT_SIZE(a0),a0
	bra.s	.l
.x:	move.l	(sp)+,a0
	rts

;---------------------------------------------------------------------
; Message boxes (modal).  The caller redraws its screen afterwards.
;---------------------------------------------------------------------
; CountLines: a0 text -> d0 lines
CountLines:
	move.l	a0,-(sp)
	moveq	#1,d0
.l:	tst.b	(a0)
	beq.s	.x
	cmp.b	#1,(a0)
	bne.s	.n
	addq.l	#2,a0
	bra.s	.l
.n:	cmp.b	#10,(a0)+
	bne.s	.l
	addq.w	#1,d0
	bra.s	.l
.x:	move.l	(sp)+,a0
	rts

; Popup: d0 x, d1 y, d2 w, d3 h - a framed panel
Popup:
	; V0.4b: a station sign - navy and gold frame, PopBody inside, and a
	; purple title bar with rivets when PopTitle is set
	movem.l	d0-d5,-(sp)
	bsr	MapOff				; (a full screen picture now)
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	moveq	#C_YELLOW,d4			; the gold trim
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	move.w	PopBody,d4
	bsr	DrawPanelCol
	tst.w	PopTitle
	beq.s	.x
	moveq	#15,d3				; the title bar
	moveq	#C_PURPLE,d4
	bsr	FillRect
	moveq	#1,d3
	moveq	#C_PINK,d4
	bsr	FillRect
	add.w	#14,d1
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d1
	moveq	#C_YELLOW,d4
	bsr	FillRect
	sub.w	#11,d1				; the rivets
	move.w	d2,d5
	addq.w	#4,d0
	moveq	#2,d2
	moveq	#2,d3
	moveq	#C_LGREY,d4
	bsr	FillRect
	add.w	d5,d0
	sub.w	#10,d0
	bsr	FillRect
.x:	clr.w	PopTitle
	move.w	#C_PANEL,PopBody
	movem.l	(sp)+,d0-d5
	rts

; MenuCard: d0 x, d1 y, d2 w, d3 h, d4 colour - a card with a shadow
MenuCard:
	movem.l	d0-d5,-(sp)
	move.w	d4,d5
	movem.w	d0-d3,-(sp)
	addq.w	#2,d0				; the shadow
	addq.w	#2,d1
	moveq	#C_NAVY,d4
	bsr	FillRect
	movem.w	(sp),d0-d3
	moveq	#C_NAVY,d4			; the outline
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	move.w	d5,d4
	bsr	FillRect
	moveq	#1,d3				; a light top edge (light cards)
	moveq	#C_PBLUE,d4
	cmp.w	#C_LBLUE,d5
	beq.s	.l
	cmp.w	#C_WHITE,d5
	bne.s	.nl
.l:	bsr	FillRect
.nl:
	movem.w	(sp)+,d0-d3			; the round corners
	move.w	d2,d5
	moveq	#1,d2
	moveq	#1,d3
	moveq	#C_DBLUE,d4
	bsr	FillRect
	add.w	d5,d0
	subq.w	#1,d0
	bsr	FillRect
	movem.l	(sp)+,d0-d5
	rts

; CardIcon: d0 x, d1 y, d5 = big icon - in a little rounded frame (20 x 20)
CardIcon:
	movem.l	d0-d5/a0,-(sp)
	moveq	#20,d2
	moveq	#20,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	moveq	#18,d2
	moveq	#18,d3
	moveq	#C_PBLUE,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	lsl.w	#2,d5
	lea	BigIcons,a0
	move.l	(a0,d5.w),a0
	bsr	DrawIcon
	movem.l	(sp)+,d0-d5/a0
	rts

; CardIcon2: d0 x, d1 y, d5 = upgrade icon (8 x 8), drawn twice as big
CardIcon2:
	movem.l	d0-d7/a0,-(sp)
	moveq	#20,d2
	moveq	#20,d3
	moveq	#C_NAVY,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	moveq	#18,d2
	moveq	#18,d3
	moveq	#C_PBLUE,d4
	bsr	FillRect
	addq.w	#1,d0
	addq.w	#1,d1
	move.w	d0,d6
	move.w	d1,d7
	lsl.w	#2,d5
	lea	IconTab,a0
	move.l	(a0,d5.w),a0
.l:	move.w	(a0)+,d0
	bmi.s	.x
	movem.w	(a0)+,d1-d4
	add.w	d0,d0
	add.w	d1,d1
	add.w	d2,d2
	add.w	d3,d3
	add.w	d6,d0
	add.w	d7,d1
	bsr	FillRect
	bra.s	.l
.x:	movem.l	(sp)+,d0-d7/a0
	rts

; CardBtn: d0 id, d1 x, d2 y, d3 w, d4 flags, a1 text -> a button (16 high)
; in MenuBtns (row d0), drawn
CardBtn:
	movem.l	d0-d5/a0,-(sp)
	lea	MenuBtns,a0
	move.w	d0,d5
	mulu	#BT_SIZE,d5
	add.w	d5,a0
	move.w	d1,BT_X(a0)
	move.w	d2,BT_Y(a0)
	move.w	d3,BT_W(a0)
	move.w	#16,BT_H(a0)
	move.w	d0,BT_ID(a0)
	move.w	#-1,BT_KEY(a0)
	move.w	d4,BT_FLAGS(a0)
	move.l	a1,BT_TEXT(a0)
	move.w	#-1,BT_SIZE(a0)
	bsr	DrawButton
	movem.l	(sp)+,d0-d5/a0
	rts

; MsgBox: a0 title, a1 text (lines with 10).  OK button.
MsgBox:
	movem.l	d0-d7/a0-a2,-(sp)
	move.l	a0,a2
	move.l	a1,a0
	bsr	CountLines
	move.w	d0,d7
	mulu	#10,d7
	add.w	#56,d7				; height
	move.w	#272,d2
	move.w	d7,d3
	move.w	#24,d0
	move.w	#128,d1
	move.w	d7,d4
	lsr.w	#1,d4
	sub.w	d4,d1				; centred on y 128
	move.w	d1,d6
	move.w	#1,PopTitle			; V0.4b: a title bar, dark inside
	move.w	#C_DBLUE,PopBody
	bsr	Popup
	move.l	a2,a0
	move.w	#160,d0
	addq.w	#6,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextCS
	move.l	a1,a0
	move.w	#36,d0
	move.w	d6,d1
	add.w	#22,d1
	moveq	#C_WHITE,d2
	bsr	DrawText
	lea	OkButtons,a0
	move.w	d6,d1
	add.w	d7,d1
	sub.w	#24,d1
	move.w	d1,BT_Y(a0)
	bsr	DrawButtons
	bsr	WaitCalm			; V0.3: no click / key left over
.w:	bsr	Frame
	bsr	PollInput
	cmp.w	#KEY_ESC,Key
	beq.s	.ok
	lea	OkButtons,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.w
.ok:	movem.l	(sp)+,d0-d7/a0-a2
	rts

; Confirm: a0 title, a1 text -> d0 = 1 yes, 0 no
Confirm:
	movem.l	d1-d7/a0-a2,-(sp)
	move.l	a0,a2
	move.l	a1,a0
	bsr	CountLines
	move.w	d0,d7
	mulu	#10,d7
	add.w	#56,d7
	move.w	#272,d2
	move.w	d7,d3
	move.w	#24,d0
	move.w	#128,d1
	move.w	d7,d4
	lsr.w	#1,d4
	sub.w	d4,d1
	move.w	d1,d6
	move.w	#1,PopTitle
	move.w	#C_DBLUE,PopBody
	bsr	Popup
	move.l	a2,a0
	move.w	#160,d0
	addq.w	#6,d1
	moveq	#C_YELLOW,d2
	bsr	DrawTextCS
	move.l	a1,a0
	move.w	#36,d0
	move.w	d6,d1
	add.w	#22,d1
	moveq	#C_WHITE,d2
	bsr	DrawText
	lea	YesNoButtons,a0
	move.w	d6,d1
	add.w	d7,d1
	sub.w	#24,d1
	move.w	d1,BT_Y(a0)
	move.w	d1,BT_Y+BT_SIZE(a0)
	bsr	DrawButtons
	bsr	FlushInput
.w:	bsr	Frame
	bsr	PollInput
	lea	YesNoButtons,a0
	bsr	HitButtons
	tst.w	d0
	bmi.s	.w
	movem.l	(sp)+,d1-d7/a0-a2
	rts

; DrawBar: d0 x, d1 y, d2 w, d3 h, d5 value 0..100, d4 colour
DrawBar:
	movem.l	d0-d5,-(sp)
	movem.l	d0-d4,-(sp)
	moveq	#C_BLACK,d4
	bsr	DrawInset
	movem.l	(sp)+,d0-d4
	addq.w	#1,d0
	addq.w	#1,d1
	subq.w	#2,d2
	subq.w	#2,d3
	tst.w	d5
	bmi.s	.x
	cmp.w	#100,d5
	ble.s	.ok
	moveq	#100,d5
.ok:	mulu	d5,d2
	divu	#100,d2
	bsr	FillRect
.x:	movem.l	(sp)+,d0-d5
	rts

; WaitCalm: (V0.3) before a message box takes input: half a second, and
; the mouse buttons / fire let go, then nothing that came before counts
WaitCalm:
	movem.l	d0-d1,-(sp)
	moveq	#25,d1
.l:	bsr	Frame
	tst.w	Buttons
	beq.s	.up
	moveq	#10,d1				; still held: wait on
.up:	dbf	d1,.l
	bsr	FlushInput
	bsr	PollInput
	clr.w	Click
	move.w	#-1,Key
	movem.l	(sp)+,d0-d1
	rts
