;=====================================================================
; math.s : 32 bit multiply / divide, percentages, small helpers
;=====================================================================

; UMul32: d0.l * d1.l -> d0.l (the low 32 bits, unsigned)
UMul32:
	movem.l	d2-d4,-(sp)
	move.l	d0,d2
	move.l	d0,d3
	swap	d3				; a high
	move.l	d1,d4
	swap	d4				; b high
	mulu	d1,d2				; a lo * b lo
	mulu	d1,d3				; a hi * b lo
	mulu	d0,d4				; a lo * b hi
	add.w	d4,d3
	swap	d3
	clr.w	d3
	add.l	d3,d2
	move.l	d2,d0
	movem.l	(sp)+,d2-d4
	rts

; UDiv32: d0.l / d1.l -> d0.l quotient, d1.l remainder (unsigned)
UDiv32:
	movem.l	d2-d3,-(sp)
	move.l	d1,d3
	bne.s	.ok
	moveq	#0,d0				; (divide by 0: 0)
	moveq	#0,d1
	bra.s	.x
.ok:	moveq	#0,d1
	moveq	#31,d2
.l:	add.l	d0,d0
	addx.l	d1,d1
	cmp.l	d3,d1
	blo.s	.n
	sub.l	d3,d1
	addq.l	#1,d0
.n:	dbf	d2,.l
.x:	movem.l	(sp)+,d2-d3
	rts

; MulFrac: d0.l (signed) * d1.w / d2.w (both unsigned, d2 > 0) -> d0.l
MulFrac:
	movem.l	d1-d5,-(sp)
	moveq	#0,d5				; sign
	tst.l	d0
	bpl.s	.p
	neg.l	d0
	moveq	#1,d5
.p:	and.l	#$ffff,d1
	and.l	#$ffff,d2
	move.l	d1,d4				; the multiplier
	move.l	d2,d1
	bsr	UDiv32				; d0 = q, d1 = r
	move.l	d1,d3
	move.l	d4,d1
	bsr	UMul32				; q * m
	exg	d0,d3				; d3 = q*m, d0 = r
	mulu	d4,d0				; r * m (r < 65536, m < 65536)
	move.l	d2,d1
	bsr	UDiv32
	add.l	d3,d0
	tst.w	d5
	beq.s	.x
	neg.l	d0
.x:	movem.l	(sp)+,d1-d5
	rts

; MulPct: d0.l * d1.w / 100
MulPct:
	move.l	d2,-(sp)
	moveq	#100,d2
	bsr	MulFrac
	move.l	(sp)+,d2
	rts

; MulPm: d0.l * d1.w / 1000
MulPm:
	move.l	d2,-(sp)
	move.w	#1000,d2
	bsr	MulFrac
	move.l	(sp)+,d2
	rts

; Clamp: d0.w into d1.w .. d2.w
Clamp:
	cmp.w	d1,d0
	bge.s	.a
	move.w	d1,d0
.a:	cmp.w	d2,d0
	ble.s	.b
	move.w	d2,d0
.b:	rts



; RandPm: d0.w = max -> random -max..+max
RandPm:
	move.l	d1,-(sp)
	move.w	d0,d1
	add.w	d0,d0
	addq.w	#1,d0
	bsr	RandRange
	sub.w	d1,d0
	move.l	(sp)+,d1
	rts

; StrUpcase: a0 string -> its letters upper case
StrLen:
	move.l	a0,-(sp)
	moveq	#-1,d0
.l:	addq.w	#1,d0
	tst.b	(a0)+
	bne.s	.l
	move.l	(sp)+,a0
	rts

; StrCpyN: a1 -> a0, at most d0 characters (always ends with 0)
StrCpyN:
	movem.l	d0/a0-a1,-(sp)
	subq.w	#1,d0
.l:	move.b	(a1)+,(a0)+
	dbeq	d0,.l
	clr.b	(a0)
	movem.l	(sp)+,d0/a0-a1
	rts

; AppendNum: d0.l at a0 (FmtNum), a0 -> end
; AppendStr: a1 at a0
AppendStr	equ	StrCopy

	section	code,code
