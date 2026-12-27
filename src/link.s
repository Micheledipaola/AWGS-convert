* Merlin 32 link script: AWGS Convert, a new desk accessory. The second
* segment is dynamic: nda.s loads it when it is needed
 dsk AWGS.CONVERT
 typ $B8
 asm nda.s
 sna nda
 asm code.s
 knd #$8000
 sna convert
