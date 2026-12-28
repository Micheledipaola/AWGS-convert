#!/bin/sh
# build.sh [en|it|...] : out/xx/AWGS.CONVERT (data fork) and .r (resource fork)
# build.sh test       : the tests' program (src/test.s, batch.s), out/test/
# Needs Python 3 and Merlin 32 on the PATH (or MERLIN=program).
set -e
cd "$(dirname "$0")"
L=${1:-en} LINK=link.s O=out/$L
[ "$L" = test ] && { LINK=linktest.s; L=en; }
mkdir -p "$O/src"
python3 tools/mkcvt.py src/cvtabs.s
python3 tools/mkoffice.py src/offtabs.s
python3 tools/mkxml.py src/xmlss.s src/xmltx.s
python3 tools/icons.py src/setico.s "$O/AWGS.CONV.ICONS"
cp src/*.s "$O/src/"
rm -f "$O/src/AWGS.CONVERT"
( cd "$O/src" && ${MERLIN:-merlin32} . $LINK > log 2>&1; ! grep -iE 'error' log ) || exit 1
mv "$O/src/AWGS.CONVERT" "$O/AWGS.CONVERT"
python3 tools/gsres.py res/app.py "$O/AWGS.CONVERT.r" "$L"
ls -l "$O"
