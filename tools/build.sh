#!/bin/sh
# build Stronkie Station Tycoon: the game, the loader, the packed ADF with
# the Stronkie Soft boot intro, the hard drive zip and the WHDLoad zip -
# for the full game and for the free demo.
# Needs: . amiga-toolkit/setup.sh  (vasm, the packer, $AMIGA_TK) and the
# intro built once (cd $AMIGA_TK/intro && ./build.sh).
cd "$(dirname "$0")/.."
TK=${AMIGA_TK:?run . amiga-toolkit/setup.sh first}
V=${VASM:-vasmm68k_mot}
VER=${VER:-0.1}
NAME=StronkieStationTycoon
mkdir -p build
python3 tools/make_art.py >/dev/null || exit 1          # src/gen.s, build/Station.pic
[ -f build/Station.trv ] && [ src/travel_gen.s -nt tools/make_travel.py ] || python3 tools/make_travel.py >/dev/null || exit 1   # the journey (build/Station.trv)
[ -f src/music.s ] || python3 tools/make_sound.py >/dev/null || exit 1
python3 tools/make_hd_icons.py >/dev/null || exit 1
python3 tools/make_icon.py build/Station.info >/dev/null || exit 1

# build ONE edition: $1 = "" (full) or "Demo"
edition() {
  ED=$1
  if [ -z "$ED" ]; then DEF=""; SUF=""; VOL="Station Tycoon"; RM=ReadMe.txt
  else DEF="-DDEMO=1"; SUF="_Demo"; VOL="Station Demo"; RM=ReadMe_Demo.txt; fi
  B=build/ed$SUF
  rm -rf $B && mkdir -p $B
  (cd src && $V -m68000 -quiet -Fhunkexe -kick1hunks -nosym $DEF -o ../$B/Station.game main.s) || exit 1
  (cd src && $V -m68000 -quiet -Fhunkexe -kick1hunks -nosym -o ../$B/Station loader.s) || exit 1
  (cd src && $V -m68000 -quiet -Fhunkexe -kick1hunks -nosym -o ../$B/Install-HD install.s) || exit 1
  # the floppy: packed programs (load about twice as fast)
  mkdir -p $B/disk/s
  python3 $TK/tools/pack/crunch.py $B/Station.game $B/disk/Station.game >/dev/null || exit 1
  python3 $TK/tools/pack/crunch.py $B/Station $B/disk/Station >/dev/null || exit 1
  cp build/Station.info $B/disk/
  cp build/Station.pic $B/disk/Station.pic
  cp build/Station.trv $B/disk/Station.trv
  cp $B/Install-HD $B/disk/; cp build/Install-HD.info $B/disk/
  cp $RM $B/disk/ReadMe
  printf 'Station\n' > $B/disk/s/startup-sequence
  python3 tools/adf.py build $B/plain.adf "$VOL" $B/disk tools/bootblock.bin >/dev/null || exit 1
  # the Stronkie Soft boot intro first
  python3 $TK/tools/add_intro.py $B/plain.adf build/${NAME}_V${VER}${SUF}.adf || exit 1
  # hard drive / CF card (plain programs)
  rm -rf $B/hd && mkdir -p $B/hd/Station$ED
  cp $B/Station $B/Station.game build/Station.info $B/hd/Station$ED/
  cp build/Station.pic $B/hd/Station$ED/Station.pic
  cp build/Station.trv $B/hd/Station$ED/Station.trv
  cp $RM $B/hd/Station$ED/ReadMe
  rm -f build/${NAME}_V${VER}${SUF}_harddrive.zip
  (cd $B/hd && zip -qr ../../${NAME}_V${VER}${SUF}_harddrive.zip Station$ED)
  # WHDLoad
  (cd src/whdload && ../../$V -m68000 -quiet -Fhunkexe -nosym $DEF -o ../../$B/Station.slave slave.s 2>/dev/null || $V -m68000 -quiet -Fhunkexe -nosym $DEF -o ../../$B/Station.slave slave.s) || exit 1
  rm -rf $B/whd && mkdir -p $B/whd/Station$ED/data
  cp $B/Station.slave $B/whd/Station$ED/Station.slave
  cp $B/Station.game $B/whd/Station$ED/data/Station.game
  cp build/Station.trv $B/whd/Station$ED/data/Station.trv
  cp $RM $B/whd/Station$ED/ReadMe
  cp src/whdload/ReadMe_WHDLoad.txt $B/whd/Station$ED/ReadMe.WHDLoad
  python3 tools/make_icon.py $B/whd/Station$ED/Station.info project WHDLoad SLAVE=Station.slave PRELOAD >/dev/null || exit 1
  rm -f $B/whd/Station$ED/Station.info.png build/${NAME}_V${VER}${SUF}_WHDLoad.zip
  (cd $B/whd && zip -qr ../../${NAME}_V${VER}${SUF}_WHDLoad.zip Station$ED)
}
edition ""
edition "Demo"
# a test build with symbols for the harness
(cd src && $V -m68000 -quiet -Fhunkexe -kick1hunks -o ../build/Station_sym main.s) || exit 1
ls -l build/*.adf build/*.zip
