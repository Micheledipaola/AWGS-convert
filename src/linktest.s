* Merlin 32 link script: the tests' program
 dsk AWGS.CONVERT
 typ $B3
 asm test.s
 sna main
 asm nda.s
 knd #$8000
 sna unused
 asm rev.s
 knd #$8000
 sna reverse
 asm sheets.s
 knd #$8000
 sna sheets
 asm texts.s
 knd #$8000
 sna texts
