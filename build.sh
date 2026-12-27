#!/bin/sh
# build.sh [en|it|...] : out/AWGS.CONVERT (data fork) and .r (resource fork)
# build.sh test       : the tests' version (src/batch.s), out/test/
# Needs Python 3 and Merlin 32 on the PATH (or MERLIN=program).
set -e
cd "$(dirname "$0")"
L=${1:-en} T=0 O=out/$L
[ "$L" = test ] && { T=1; L=en; }
mkdir -p "$O/src"
python3 tools/mkcvt.py src/cvtabs.s
python3 tools/mkoffice.py src/offtabs.s
python3 tools/icons.py src/setico.s "$O/AWGS.CONV.ICONS"
cp src/*.s "$O/src/"
echo "TEST     = $T" | cat - src/main.s > "$O/src/main.s"
( cd "$O/src" && ${MERLIN:-merlin32} . link.s > log 2>&1; ! grep -iE 'error' log ) || exit 1
mv "$O/src/AWGS.CONVERT" "$O/AWGS.CONVERT"
python3 tools/gsres.py res/app.py "$O/AWGS.CONVERT.r" "$L"
ls -l "$O"
