;=====================================================================
;
;   S T R O N K I E   S T A T I O N   T Y C O O N   -   hard disk installer
;
;   Double-click "Install-HD" on the game disk (from Workbench), or run
;   it from the CLI on the game disk.  It asks where to put the game
;   (for example DH0: or Work:Games), makes a drawer there with an icon
;   and copies the game into it: the loader, the game, the loading
;   picture, the icon and the ReadMe.  Saved games and the high scores
;   in a drawer that is already there are kept.
;   Workbench 1.3 or higher, only dos.library.
;
;   (c) 2026 Stronkie Soft - Mark Stronks
;=====================================================================
	ifnd	ENHANCED
ENHANCED	equ	0
	endc
MODE_OLDFILE	equ	1005
MODE_NEWFILE	equ	1006
ACCESS_READ	equ	-2
BUFSIZE		equ	16384

	section	code,code
Start:
	movem.l	d1-d7/a0-a6,-(sp)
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
.cli:	lea	DosName,a1
	jsr	-408(a6)			; OldOpenLibrary
	move.l	d0,DosBase
	beq	.exit
	move.l	d0,a6
	; from Workbench: work in the drawer of this program (the game disk)
	move.l	WBMsg,d0
	beq.s	.con
	move.l	d0,a0
	move.l	36(a0),d0			; sm_ArgList
	beq.s	.con
	move.l	d0,a0
	move.l	(a0),d1				; wa_Lock of this program
	beq.s	.con
	jsr	-126(a6)			; CurrentDir
	move.l	d0,OldDir
	st	DirSet
	; a window to talk in
.con:	move.l	#ConName,d1
	move.l	#MODE_OLDFILE,d2
	jsr	-30(a6)				; Open
	move.l	d0,Con
	beq	.close
	lea	TxtHello,a0
	bsr	Print
.ask:	lea	TxtWhere,a0
	bsr	Print
	bsr	ReadLine			; -> Line
	tst.b	Line
	bne.s	.got
	lea	Line,a0				; just RETURN: DH0:
	lea	TxtDH0,a1
.d0:	move.b	(a1)+,(a0)+
	bne.s	.d0
.got:	tst.b	Line+1				; Q: stop
	bne.s	.nq
	move.b	Line,d0
	or.b	#$20,d0
	cmp.b	#'q',d0
	beq	.quit
.nq:	; is it there? (no "insert volume" requester when it is not)
	move.l	184(a4),-(sp)			; pr_WindowPtr
	move.l	#-1,184(a4)
	move.l	#Line,d1
	moveq	#ACCESS_READ,d2
	jsr	-84(a6)				; Lock
	move.l	(sp)+,184(a4)
	tst.l	d0
	bne.s	.there
	lea	TxtNoPlace,a0
	bsr	Print
	bra.s	.ask
.there:	move.l	d0,d1
	jsr	-90(a6)				; UnLock
	; the drawer: Line + (/ unless it ends with : or /) + the name
	lea	Base,a0
	lea	Line,a1
.c1:	move.b	(a1)+,(a0)+
	bne.s	.c1
	subq.l	#1,a0
	move.b	-1(a0),d0
	cmp.b	#':',d0
	beq.s	.ns
	cmp.b	#'/',d0
	beq.s	.ns
	move.b	#'/',(a0)+
.ns:	clr.b	(a0)
	lea	Drawer,a0
	lea	Base,a1
	bsr	StrCpy
	lea	DrawerName,a1
	bsr	StrCpy
	lea	TxtMaking,a0
	bsr	Print
	lea	Drawer,a0
	bsr	Print
	lea	TxtNL,a0
	bsr	Print
	move.l	#Drawer,d1
	jsr	-120(a6)			; CreateDir
	move.l	d0,d1
	bne.s	.made
	move.l	#Drawer,d1			; already there? that is fine
	moveq	#ACCESS_READ,d2
	jsr	-84(a6)				; Lock
	move.l	d0,d1
	bne.s	.made
	lea	TxtNoDrawer,a0
	bsr	Print
	bra	.ask
.made:	jsr	-90(a6)				; UnLock
	; the files
	lea	Files,a3
.file:	move.l	(a3)+,d0
	beq.s	.icon
	move.l	d0,a2
	bsr	CopyFile
	tst.l	d0
	beq	.fail
	bra.s	.file
	; the icon of the drawer, next to it
.icon:	lea	Path,a0
	lea	Base,a1
	bsr	StrCpy
	lea	DrawerName,a1
	bsr	StrCpy
	lea	TxtDotInfo,a1
	bsr	StrCpy
	move.l	#Path,d1
	move.l	#MODE_NEWFILE,d2
	jsr	-30(a6)				; Open
	move.l	d0,d7
	beq	.fail
	move.l	d7,d1
	move.l	#DrawerIcon,d2
	move.l	#DrawerIconEnd-DrawerIcon,d3
	jsr	-48(a6)				; Write
	move.l	d0,d6
	move.l	d7,d1
	jsr	-36(a6)				; Close
	cmp.l	#DrawerIconEnd-DrawerIcon,d6
	bne	.fail
	lea	TxtDone1,a0
	bsr	Print
	lea	Drawer,a0
	bsr	Print
	lea	TxtDone2,a0
	bsr	Print
	bra.s	.wait
.fail:	lea	TxtFail,a0
	bsr	Print
.wait:	lea	TxtPress,a0
	bsr	Print
	bsr	ReadLine
.quit:	move.l	Con,d1
	jsr	-36(a6)				; Close
.close:	tst.b	DirSet
	beq.s	.nd
	move.l	OldDir,d1
	jsr	-126(a6)			; CurrentDir: back
.nd:	move.l	a6,a1
	move.l	4.w,a6
	jsr	-414(a6)			; CloseLibrary
.exit:	move.l	4.w,a6
	move.l	WBMsg,d0
	beq.s	.x
	jsr	-132(a6)			; Forbid
	move.l	WBMsg,a1
	jsr	-378(a6)			; ReplyMsg
.x:	movem.l	(sp)+,d1-d7/a0-a6
	moveq	#0,d0
	rts

; CopyFile: a2 the name -> d0 = 1 copied, 0 failed (a6 = dos)
CopyFile:
	movem.l	d1-d7/a0-a2,-(sp)
	lea	TxtCopy,a0
	bsr	Print
	move.l	a2,a0
	bsr	Print
	lea	TxtDots,a0
	bsr	Print
	lea	Path,a0				; the drawer / the name
	lea	Drawer,a1
	bsr	StrCpy
	move.b	#'/',(a0)+
	move.l	a2,a1
	bsr	StrCpy
	move.l	a2,d1				; from the game disk
	move.l	#MODE_OLDFILE,d2
	jsr	-30(a6)
	move.l	d0,d4
	beq.s	.no
	move.l	#Path,d1
	move.l	#MODE_NEWFILE,d2
	jsr	-30(a6)
	move.l	d0,d5
	beq.s	.c1
.l:	move.l	d4,d1
	move.l	#Buf,d2
	move.l	#BUFSIZE,d3
	jsr	-42(a6)				; Read
	move.l	d0,d6
	bmi.s	.c2
	beq.s	.ok
	move.l	d5,d1
	move.l	#Buf,d2
	move.l	d6,d3
	jsr	-48(a6)				; Write
	cmp.l	d6,d0
	bne.s	.c2
	bra.s	.l
.ok:	moveq	#1,d7
	bra.s	.c3
.c2:	moveq	#0,d7
.c3:	move.l	d5,d1
	jsr	-36(a6)
	move.l	d4,d1
	jsr	-36(a6)
	tst.l	d7
	beq.s	.no2
	lea	TxtOK,a0
	bsr	Print
	moveq	#1,d0
	bra.s	.x
.c1:	move.l	d4,d1
	jsr	-36(a6)
.no:
.no2:	lea	TxtErr,a0
	bsr	Print
	moveq	#0,d0
.x:	movem.l	(sp)+,d1-d7/a0-a2
	rts

; Print: a0 text to the window
Print:
	movem.l	d0-d3/a0-a1,-(sp)
	move.l	a0,d2
	moveq	#-1,d3
.l:	addq.l	#1,d3
	tst.b	(a0)+
	bne.s	.l
	move.l	Con,d1
	jsr	-48(a6)				; Write
	movem.l	(sp)+,d0-d3/a0-a1
	rts

; ReadLine: a line from the window into Line (without the RETURN)
ReadLine:
	movem.l	d0-d3/a0,-(sp)
	move.l	Con,d1
	move.l	#Line,d2
	move.l	#120,d3
	jsr	-42(a6)				; Read
	lea	Line,a0
	tst.l	d0
	bgt.s	.n
	moveq	#0,d0
.n:	clr.b	(a0,d0.l)
.s:	move.b	(a0)+,d1			; cut at the end of the line
	beq.s	.x
	cmp.b	#10,d1
	beq.s	.e
	cmp.b	#13,d1
	bne.s	.s
.e:	clr.b	-1(a0)
.x:	lea	Line,a0				; no spaces in front
.sp:	cmp.b	#' ',(a0)
	bne.s	.y
	addq.l	#1,a0
	bra.s	.sp
.y:	lea	Line,a1
	cmp.l	a0,a1
	beq.s	.z
.mv:	move.b	(a0)+,(a1)+
	bne.s	.mv
.z:	movem.l	(sp)+,d0-d3/a0
	rts

; StrCpy: a1 -> a0 (a0 ends on the 0)
StrCpy:	move.b	(a1)+,(a0)+
	bne.s	StrCpy
	subq.l	#1,a0
	rts

	section	data,data
DosName:	dc.b	'dos.library',0
ConName:	dc.b	"CON:20/24/600/170/Stronkie Station Tycoon - hard disk installer",0
DrawerName:	dc.b	'Station',0
TxtHello:	dc.b	10,' STRONKIE STATION TYCOON',10
		dc.b	' Hard disk installer - (c) 2026 Stronkie Soft, Mark Stronks',10,10
		dc.b	' The game needs an Amiga 500 with 1 MB chip memory',10
		dc.b	' and Kickstart / Workbench 3.1.',10,10,0
TxtWhere:	dc.b	' Where shall the game go? A disk or drawer, for example',10
		dc.b	' DH0:  or  Work:Games   (just RETURN: DH0:, Q: stop)',10
		dc.b	' > ',0
TxtDH0:		dc.b	'DH0:',0
TxtNoPlace:	dc.b	10,' That disk or drawer is not there. Try again.',10,10,0
TxtNoDrawer:	dc.b	10,' The drawer could not be made there. Try again.',10,10,0
TxtMaking:	dc.b	10,' Installing into ',0
TxtNL:		dc.b	10,0
TxtCopy:	dc.b	'   ',0
TxtDots:	dc.b	' ... ',0
TxtOK:		dc.b	'ok',10,0
TxtErr:		dc.b	'FAILED',10,0
TxtDotInfo:	dc.b	'.info',0
TxtDone1:	dc.b	10,' Done! Open the drawer ',0
TxtDone2:	dc.b	10,' and double-click Station to play. The saved game',10
		dc.b	' (Station.sav) is kept in that drawer.',10,0
TxtFail:	dc.b	10,' Something went wrong (is the hard disk full or',10
		dc.b	' write protected?). Nothing else was changed.',10,0
TxtPress:	dc.b	10,' Press RETURN to close this window.',0
FN1:		dc.b	'Station',0
FN2:		dc.b	'Station.game',0
FN3:		dc.b	'Station.pic',0
FN4:		dc.b	'Station.info',0
FN5:		dc.b	'ReadMe',0
		even
Files:		dc.l	FN1,FN2,FN3,FN4,FN5,0
DrawerIcon:	incbin	"../build/drawer.info"
DrawerIconEnd:
		even

	section	vars,bss
DosBase:	ds.l	1
WBMsg:		ds.l	1
OldDir:		ds.l	1
DirSet:		ds.w	1
Con:		ds.l	1
Line:		ds.b	128
Base:		ds.b	160
Drawer:		ds.b	200
Path:		ds.b	240
Buf:		ds.b	BUFSIZE
