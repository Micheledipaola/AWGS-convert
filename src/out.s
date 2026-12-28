* AWGS Convert - words, bytes, zeros to the new file; writing over what is
* there already (SetMark). Used by office.s, excel.s, gsswr.s.
* (C) 2026 Michele Di Paola - MIT License

* A: a word to the file; Y bytes at X; X zeros
wput     pha
         jsr cvput
         pla
         xba
         jmp cvput
* the long at X
lput     phx
         lda: 0,x
         jsr wput
         plx
         lda: 2,x
         jmp wput
bput     cpy #0
         beq :r
:l       lda: 0,x
         phx
         phy
         jsr cvput
         ply
         plx
         inx
         dey
         bne :l
:r       rts
zput     cpx #0
         beq :r
:l       phx
         lda #0
         jsr cvput
         plx
         dex
         bne :l
:r       rts
* where the file is -> cfpos
cfwhere  lda cvtot
         clc
         adc cvop
         sta cfpos
         lda cvtot+2
         adc #0
         sta cfpos+2
         rts
* go on writing from X:A (what is in the buffer goes first)
cfseek   pha
         phx
         jsr cvflush
         pla
         sta cfmk+8
         sta cvtot+2
         pla
         sta cfmk+6
         sta cvtot
         lda cvwr+2
         sta cfmk+2
         GSOS $2016;cfmk        ; SetMark
         bcc :r
         ldx cverr
         bne :r
         sta cverr
:r       rts
cfmk     dw 3
         dw 0
         dw 0                   ; from the start of the file
         adrl 0
cfpos    adrl 0
