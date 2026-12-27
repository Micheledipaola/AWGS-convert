* AWGS Convert - the tests' version (build.sh test): it converts, without
* windows, what the file LIST beside it says. Each entry: cvfrom, cvto,
* cvjoin, cvhdr (words; cvfrom $FF: guess), source and new file (GS/OS
* strings, 34 bytes each, at most 32 characters). A word 0 where the source's
* length should be ends the list. RESULT gets for each entry: cvfrom, cverr,
* cvloss, cvcut, cvform (words).
batch    GSOS $2010;bopen
         bcc *+5
         jmp :r
         lda bopen+2
         sta bread+2
         sta bclose+2
         GSOS $2002;bdel
         GSOS $2001;bnew
         GSOS $2010;bopen2
         lda bopen2+2
         sta bwrite+2
         sta bclose2+2
:l       GSOS $2012;bread       ; the next one
         bcc *+5
         jmp :done
         ldx #0
         lda blist+8
         bne *+5
         jmp :done
         ldy #0
:s       lda blist+8,x
         sta cvsrc,y
         inx
         inx
         iny
         iny
         cpy #34
         bcc :s
         ldy #0
:d       lda blist+8,x
         sta pathbuf+2,y
         inx
         inx
         iny
         iny
         cpy #34
         bcc :d
         lda blist+2
         sta cvto
         lda blist+4
         sta cvjoin
         lda blist+6
         sta cvhdr
         ldy #0                 ; the name, for .CSV
         lda cvsrc
         sep #$20
         sta cvname
:n       lda cvsrc+2,y
         sta cvname+1,y
         iny
         cpy #32
         bcc :n
         rep #$20
         lda #cvsrc             ; type and aux type
         sta binfo+2
         lda pbank
         sta binfo+4
         stz sfgood+2
         stz sfgood+4
         GSOS $2006;binfo
         lda binfo+8
         sta sfgood+2
         lda binfo+10
         sta sfgood+4
         stz cverr
         stz cvloss
         stz cvcut
         stz cvform
         lda blist
         cmp #$00FF
         bne :k
         jsr cvguess
         bcs :e
         bra :go
:k       pha
         jsr cvguess            ; (for the signs of a CSV)
         pla
         sta cvfrom
:go      lda blist+2
         cmp #$00FF             ; (only: what is it?)
         beq :e
         jsr cvrun
:e       lda cvfrom
         sta bres
         lda cverr
         sta bres+2
         lda cvloss
         sta bres+4
         lda cvcut
         sta bres+6
         lda cvform
         sta bres+8
         GSOS $2013;bwrite
         brl :l
:done    GSOS $2014;bclose
         GSOS $2014;bclose2
         TOOL $CA04             ; InitCursor: no more clock, it is over
         bra *                  ; (as START, it would begin again)
:r       rts
bopen    dw 2,0
         adrl blname
bopen2   dw 3,0
         adrl brname
         dw 2
bdel     dw 1
         adrl brname
bnew     dw 4
         adrl brname
         dw $C3,$06
         adrl 0
bread    dw 4,0
         adrl blist
         adrl 76
         adrl 0
bwrite   dw 4,0
         adrl bres
         adrl 10
         adrl 0
bclose   dw 1,0
bclose2  dw 1,0
binfo    dw 4
         adrl 0
         dw 0
         dw 0
         adrl 0
blname   strl '9:LIST'
brname   strl '9:RESULT'
bres     ds 10
blist    ds 76
