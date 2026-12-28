* Merlin 32 link script: AWGS Convert, a new desk accessory. The other
* segments are dynamic: nda.s loads the second one when it is needed, and that
* one the third (convert.s)
 dsk AWGS.CONVERT
 typ $B8
 asm nda.s
 sna nda
 asm code.s
 knd #$8000
 sna convert
 asm rev.s
 knd #$8000
 sna reverse
