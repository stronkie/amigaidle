;=====================================================================
; big.s : 64 bit numbers for the coins (idle games count to billions
; and beyond).  A number is two longs, high first, at an even address.
; 68000 only: 16 bit mulu/divu chained, addx/subx for the carries.
;=====================================================================

; B_Set: (a0) = d0.l (unsigned)
B_Set:
	clr.l	(a0)
	move.l	d0,4(a0)
	rts

; B_Copy: (a0) = (a1)
B_Copy:
	move.l	(a1),(a0)
	move.l	4(a1),4(a0)
	rts

; B_Clr: (a0) = 0
B_Clr:
	clr.l	(a0)
	clr.l	4(a0)
	rts

; B_Add: (a0) += (a1)
B_Add:
	movem.l	d0-d1,-(sp)
	move.l	4(a1),d0
	add.l	d0,4(a0)
	move.l	(a1),d0				; (move keeps X)
	move.l	(a0),d1
	addx.l	d0,d1
	move.l	d1,(a0)
	movem.l	(sp)+,d0-d1
	rts

; B_AddL: (a0) += d0.l (unsigned)
B_AddL:
	movem.l	d0-d1,-(sp)
	add.l	d0,4(a0)
	moveq	#0,d0
	move.l	(a0),d1
	addx.l	d0,d1
	move.l	d1,(a0)
	movem.l	(sp)+,d0-d1
	rts

; B_Sub: (a0) -= (a1)
B_Sub:
	movem.l	d0-d1,-(sp)
	move.l	4(a1),d0
	sub.l	d0,4(a0)
	move.l	(a1),d0
	move.l	(a0),d1
	subx.l	d0,d1
	move.l	d1,(a0)
	movem.l	(sp)+,d0-d1
	rts

; B_Cmp: (a0) ? (a1) -> d0 = -1 smaller, 0 same, 1 bigger (unsigned)
B_Cmp:
	move.l	d1,-(sp)
	move.l	(a0),d0
	move.l	(a1),d1
	cmp.l	d1,d0
	bne.s	.d
	move.l	4(a0),d0
	move.l	4(a1),d1
	cmp.l	d1,d0
	bne.s	.d
	moveq	#0,d0
	bra.s	.x
.d:	bhi.s	.b
	moveq	#-1,d0
	bra.s	.x
.b:	moveq	#1,d0
.x:	move.l	(sp)+,d1
	tst.w	d0
	rts

; B_IsZero: (a0) -> eq when 0
B_IsZero:
	move.l	d0,-(sp)
	move.l	(a0),d0
	or.l	4(a0),d0
	movem.l	(sp)+,d0			; (movem keeps the flags)
	rts

; B_MulW: (a0) *= d0.w (unsigned), the overflow is lost
B_MulW:
	movem.l	d1-d4/a1,-(sp)
	moveq	#0,d4				; the carry
	moveq	#3,d3
	lea	8(a0),a1
.l:	moveq	#0,d1
	move.w	-(a1),d1
	mulu	d0,d1
	add.l	d4,d1
	move.w	d1,(a1)
	clr.w	d1
	swap	d1
	move.l	d1,d4
	dbf	d3,.l
	movem.l	(sp)+,d1-d4/a1
	rts

; B_DivW: (a0) /= d0.w (1..65535) -> d1.l = the remainder
B_DivW:
	movem.l	d0/d2-d3/a0,-(sp)
	and.l	#$ffff,d0
	moveq	#0,d1				; the remainder so far
	moveq	#3,d3
.l:	swap	d1
	move.w	(a0),d1
	divu	d0,d1				; rem:quot
	move.w	d1,(a0)+
	clr.w	d1
	swap	d1				; the remainder
	dbf	d3,.l
	movem.l	(sp)+,d0/d2-d3/a0
	rts

; B_MulL: (a0) *= d0.l (unsigned, the overflow is lost)
B_MulL:
	movem.l	d0-d1/a1,-(sp)
	lea	BTmp1,a1
	move.l	(a0),(a1)
	move.l	4(a0),4(a1)
	move.l	d0,d1
	bsr	B_MulW				; (a0) = x * low word
	swap	d1
	tst.w	d1
	beq.s	.x
	exg	a0,a1				; BTmp1 = x * high word << 16
	move.w	d1,d0
	bsr	B_MulW
	move.w	2(a0),(a0)
	move.w	4(a0),2(a0)
	move.w	6(a0),4(a0)
	clr.w	6(a0)
	exg	a0,a1
	bsr	B_Add
.x:	movem.l	(sp)+,d0-d1/a1
	rts

; B_Shl: (a0) <<= d0.w (0..63)
B_Shl:
	movem.l	d0-d2,-(sp)
	move.l	(a0),d1
	move.l	4(a0),d2
	subq.w	#1,d0
	bmi.s	.x
.l:	add.l	d2,d2
	addx.l	d1,d1
	dbf	d0,.l
	move.l	d1,(a0)
	move.l	d2,4(a0)
.x:	movem.l	(sp)+,d0-d2
	rts

; B_Pct: (a0) = (a0) * d0.w / 100
B_Pct:
	movem.l	d0-d1,-(sp)
	bsr	B_MulW
	moveq	#100,d0
	bsr	B_DivW
	movem.l	(sp)+,d0-d1
	rts

; B_Frac: (a0) = (a0) * d0.w / 65536 (d0 unsigned)
B_Frac:
	movem.l	d0-d1,-(sp)
	bsr	B_MulW
	move.w	4(a0),6(a0)
	move.w	2(a0),4(a0)
	move.w	(a0),2(a0)
	clr.w	(a0)
	movem.l	(sp)+,d0-d1
	rts

;---------------------------------------------------------------------
; B_Fmt: (a0) -> short text at a1 ("9,999", "10.0K", "71.8M", "940B"),
; a1 -> the 0.  Suffixes K M B T Qa Qi.
;---------------------------------------------------------------------
B_Fmt:
	movem.l	d0-d4/a0/a2,-(sp)
	lea	BTmp2,a2
	move.l	(a0),(a2)
	move.l	4(a0),4(a2)
	tst.l	(a2)
	bne.s	.big
	cmp.l	#10000,4(a2)
	bhs.s	.big
	move.l	4(a2),d0
	move.l	a1,a0
	bsr	FmtNum
	move.l	a0,a1
	bra	.x
.big:	; divide by 1000 until it is below 1,000,000: then it is 1000..999999
	moveq	#0,d3				; the suffix
	move.l	a2,a0
.d:	tst.l	(a2)
	bne.s	.d1
	cmp.l	#1000000,4(a2)
	blo.s	.ok
.d1:	move.w	#1000,d0
	bsr	B_DivW
	addq.w	#1,d3
	bra.s	.d
.ok:	move.l	4(a2),d0			; 1000..999999, the unit is 1000^(d3+1)
	divu	#1000,d0			; d0 = whole : rem
	move.l	d0,d4
	swap	d4				; the rest 0..999
	and.l	#$ffff,d0
	move.l	a1,a0
	bsr	FmtNum				; the whole part (1..999)
	move.l	a0,a1
	cmp.w	#100,d0
	bhs.s	.suf
	move.b	#'.',(a1)+
	and.l	#$ffff,d4
	cmp.w	#10,d0
	bhs.s	.one
	divu	#10,d4				; two decimals
	and.l	#$ffff,d4
	divu	#10,d4
	add.b	#'0',d4
	move.b	d4,(a1)+
	swap	d4
	add.b	#'0',d4
	move.b	d4,(a1)+
	bra.s	.suf
.one:	divu	#100,d4
	add.b	#'0',d4
	move.b	d4,(a1)+
.suf:	lea	BSuffix,a0
	add.w	d3,d3
	add.w	d3,a0
	move.b	(a0)+,(a1)+
	move.b	(a0),d0
	beq.s	.nz
	move.b	d0,(a1)+
.nz:	clr.b	(a1)
.x:	movem.l	(sp)+,d0-d4/a0/a2
	rts

	section	bigdata,data
BSuffix:	dc.b	'K',0,'M',0,'B',0,'T',0,'QA','QI','??','??'
	even
	section	code,code
