* AWGS Convert - AppleWorks GS spreadsheets, reading (docs/awgs-ss.md has the
* format): the values, how they are shown, the columns' widths and, for Excel,
* the formulas. They are kept as they were typed, in tokens, but a token also
* tells where an operator's second operand ends: an operator waits on a stack
* until then, and that is reverse Polish.
* (C) 2026 Michele Di Paola - MIT License

gssrd    lda #3                 ; the IIgs's characters
         sta cvcs
         lda #$162              ; the header, the variables
         jsr :skip
         bcc *+5
         jmp :bad
         jsr :long              ; a handle that is not used
         bcc *+5
         jmp :bad
         jsr :word              ; the widths: a byte for each column, in 4
         bcc *+5             ; dots; 0: as all the others
         jmp :bad
         sta wkn
         stz wky
:w       lda wky
         cmp wkn
         bcs :wd
         jsr cvget
         bcc *+5
         jmp :bad
         ldx wky
         inc wky
         dex                    ; (columns count from 1)
         bmi :w
         cpx #255
         bcs :w
         lsr                    ; (a character is 8 dots)
         sep #$20
         sta wkcw,x
         rep #$20
         bra :w
:wd      jsr :long
         bcc *+5
         jmp :bad
         jsr :word              ; rows, columns, how long the cells are
         jsr :word
         jsr :word
         sta gsleft
         jsr :word
         bcc *+5
         jmp :bad
         sta gsleft+2
         lda gsleft             ; (these 8 bytes too)
         sec
         sbc #8
         sta gsleft
         bcs :c
         dec gsleft+2
:c       lda cverr
         beq *+5
         jmp :r
         lda gsleft+2
         bmi :r
         ora gsleft
         beq :r
         jsr :word              ; a cell: row, column, length, flags (long)
         bcs :r
         dec
         sta strow
         jsr :word
         bcs :r
         dec
         sta stcol
         jsr :word
         bcs :bad
         sta gslen
         cmp #10
         bcc :bad
         lda gsleft
         sec
         sbc gslen
         sta gsleft
         bcs :c1
         dec gsleft+2
:c1      jsr :word
         sta gsfl
         jsr :word
         sta gsfl+2
         ldx #0                 ; the rest in cfout
         lda gslen
         sec
         sbc #10
         sta wkn
:b       lda wkn
         beq :bd
         dec wkn
         phx
         jsr cvget
         plx
         bcs :r
         cpx #CVOUT
         bcs :b
         sep #$20
         sta cfout,x
         rep #$20
         inx
         bra :b
:bd      stx wklen
         lda gsfl
         bmi :c                 ; (not a cell's text)
         jsr gscell
         brl :c
:bad     lda #$FFFE
         sta cverr
:r       rts
:skip    sta wkn
:s1      jsr cvget
         bcs :r
         dec wkn
         bne :s1
         clc
         rts
:long    jsr :word
         bcs :r
:word    jsr cvget
         bcs :r
         sta wkw
         jsr cvget
         bcs :r
         xba
         ora wkw
         clc
         rts

* a cell: its value first (a length, then a text or 10 bytes)
gscell   stz stlen
         stz stover
         lda gsfl
         bit #$2000
         beq *+5
         jmp :num
         bit #$4000             ; a text, or a formula that gives one
         bne :ftx
         ldy #1                 ; (what was typed, after the value: if the
         lda cfout              ; value is empty they are the same)
         and #$00FF
         bne :t0
         ldy #2
         lda cfout+1
         and #$00FF
:t0      sta wkn
         tyx
         jsr gstext
:lab     lda gsfl               ; left, right, centre; bold
         and #$0003
         tax
         lda gsal,x
         and #$00FF
         sta wkw
         lda gsfl
         and #$0008
         beq :l1
         lda #$0080
:l1      ora wkw
         ora #1
         jmp tbcell
:ftx     lda cvto
         cmp #FMTO
         bne :ftv
         lda cfout              ; the tokens are after the text
         and #$00FF
         inc
         jsr gsform
         bcs :ftv
         lda cfout              ; room for both?
         and #$00FF
         clc
         adc fbl
         cmp #250
         bcs :ftv
         ldx #0
:f1      lda cfout+1,x
         sta txt,x
         inx
         inx
         cpx #256
         bcc :f1
         lda cfout
         and #$00FF
         sta txn
         jmp xlftxt
:ftv     inc cvform
         lda cfout
         and #$00FF
         sta wkn
         ldx #1
         jsr gstext
         bra :lab
:num     ldx #8                 ; an extended number -> a double
:n1      lda cfout+1,x
         sta gsext,x
         dex
         dex
         bpl :n1
         jsr gsx2d
         jsr gsfmt
         lda gsfl
         bit #$4000
         beq :val
         lda cvto
         cmp #FMTO
         bne :fv
         lda #11
         jsr gsform
         bcs :fv
         lda gsfl               ; NA, an error, infinity
         ldx #$2A
         bit #$0020
         beq :ni
         bit #$0010
         beq :er
         ldx #$0F
         bra :er
:ni      ldx #$07
         lda nbval+6
         and #$7FF0
         cmp #$7FF0
         bne :ok
:er      jsr xlerr
:ok      jsr xlform
         lda #8
         jmp tbcell
:fv      inc cvform
:val     ldx #stna              ; without the formula: words for the errors
         lda gsfl
         bit #$0020
         beq :v1
         bit #$0010
         beq :w
         ldx #sterr
:w       jmp tbword
:v1      jmp wkval
gsal     dfb $10,$30,$40,$10
* wkn characters at cfout+X -> stdat
gstext   lda wkn
         beq :r
         dec wkn
         lda cfout,x
         and #$00FF
         phx
         jsr tbput
         plx
         inx
         bra gstext
:r       rts
gsx2d    lda pbank
         pha
         pea gsext
         lda pbank
         pha
         pea nbval
         pea $0110              ; FX2D
         TOOL $090A
         rts
* how a number is shown -> AppleWorks's flags in stdat
gsfmt    lda gsfl
         ldy #3
         bit #$0400             ; dollars
         bne :d
         ldy #5
         bit #$1000             ; per cent
         bne :d
         ldy #7
         bit #$0080             ; scientific: Excel only
         beq :1
         lda cvto
         cmp #FMTO
         beq :d
         ldy #6
         bra :d
:1       ldy #1
         bit #$0040             ; fixed, with commas or not
         beq :d
         ldy #2
         bit #$0800
         beq :d
         ldy #4
:d       tya
         ora #$00A0
         sta stdat
         lda gsfl+2             ; decimals: 7 at most
         and #$000F
         cmp #8
         bcc :2
         lda #7
:2       cpy #2
         bcc :r
         cpy #6
         beq :r
         xba
         ora stdat
         sta stdat
:r       rts

* ---- the formula at cfout+A -> Excel's, in fb; C set: no ----
* Two words, where the code and the constants are; the cells, 5 bytes each;
* the constants, a number (10 bytes, then as it was typed) or a text; the code
gsform   clc
         adc #cfout
         sta gsbase
         tax
         lda: 0,x
         clc
         adc gsbase
         sta gspc
         lda: 2,x
         clc
         adc gsbase
         sta gscon
         stz gssp
         jsr xfinit
:l       jsr gsbyte
         cmp #0
         beq :end
         cmp #$6F
         bcs :no
         asl
         tax
         lda gsops,x
         and #$00FF
         beq :no
         pha
         lda gsops+1,x
         and #$00FF
         sta fbt
         pla
         asl
         tax
         jsr (:acts,x)
         lda xfbad
         beq :l
:no      sec
         rts
:end     lda gssp
         bne :no
         lda fbn
         cmp #1
         bne :no
         lda fbl
         beq :no
         clc
         rts
:acts    dw 0,:ref,:num,:open,:close,:rng,:com,:comj,:str,:fun,:fun0,:fend
         dw :op,:oend
:open    rts
:close   jmp xfpar
:ref     jsr gsword
         jsr gscref
         jmp xfref
:rng     jsr gsword
         pha
         jsr gscref
         lda xfr
         sta xfr1
         lda xfc
         sta xfc1
         pla
         clc
         adc #5
         jsr gscref
         jmp xfrng
:num     jsr gsword
         clc
         adc gscon
         tax
         ldy #0
:n1      lda: 0,x
         sta gsext,y
         inx
         inx
         iny
         iny
         cpy #10
         bcc :n1
         ldx #6                 ; (nbval is the cell's)
:n2      lda nbval,x
         sta nbsav,x
         dex
         dex
         bpl :n2
         jsr gsx2d
         ldx #6
:n3      lda nbval,x
         sta nbtmp,x
         lda nbsav,x
         sta nbval,x
         dex
         dex
         bpl :n3
         jmp xfnum
:str     lda #9
         jsr xfopen
         lda #$17
         jsr xfb
         jsr gsword
         clc
         adc gscon
         tax
         lda: 0,x
         and #$00FF
         sta wkn
         phx
         jsr xfw                ; its length, one byte each
         plx
:s1      lda wkn
         beq :r
         dec wkn
         inx
         lda: 0,x
         and #$00FF
         phx
         jsr xfch
         plx
         bra :s1
:r       rts
* functions: how many arguments is counted on the way
:fun0    ldx fbt                ; without arguments
         lda #0
         jmp xffun
:fun     lda fbt
         ora #$8000
         jsr gspush
         lda #1
         jmp gspush
:comj    jsr gsword             ; (If, Choose: where to go on)
:com     ldx gssp
         beq :bad
         inc gsstk-2,x
         rts
:fend    ldx gssp
         cpx #4
         bcc :bad
         dex
         dex
         dex
         dex
         stx gssp
         lda gsstk,x
         bpl :bad
         and #$00FF
         pha
         lda gsstk+2,x
         plx
         jmp xffun
* operators: until $5E, that closes the last one
:op      lda fbt
         jmp gspush
:oend    ldx gssp
         beq :bad
         dex
         dex
         stx gssp
         lda gsstk,x
         bmi :bad
         cmp #$13
         beq :neg
         cmp #$80
         bcs :log
         jmp xfbin
:neg     jmp xfneg
:bad     inc xfbad
         rts
:log     and #$007F             ; and, or, not: functions
         tax
         lda #2
         cpx #XFNOT
         bne :lg
         dec
:lg      jmp xffun

gspush   ldx gssp
         cpx #80
         bcs :bad
         sta gsstk,x
         inx
         inx
         stx gssp
         rts
:bad     inc xfbad
         rts
gsbyte   ldx gspc
         inc gspc
         lda: 0,x
         and #$00FF
         rts
gsword   ldx gspc
         inc gspc
         inc gspc
         lda: 0,x
         rts
* the cell at A in the formula -> xfr, xfc. Flags: 1 a row below, 2 the row is
* fixed, 4 a column to the right, 8 the column is fixed; then the row and the
* column: how far, or which (from 1)
gscref   clc
         adc gsbase
         tax
         lda: 0,x
         and #$00FF
         sta gsrf
         lda: 1,x
         sta wkw
         lda gsrf
         bit #2
         bne :ra
         lsr
         lda strow
         bcs :rb
         sbc wkw                ; (C is clear: one more)
         inc
         bra :r1
:rb      clc
         adc wkw
:r1      sta xfr
         lda #$8000
         bra :c
:ra      lda wkw
         dec
         sta xfr
         lda #0
:c       sta xfc
         lda: 3,x
         sta wkw
         lda gsrf
         bit #8
         bne :ca
         and #4
         bne :cr
         lda stcol
         sec
         sbc wkw
         bra :c1
:cr      lda stcol
         clc
         adc wkw
:c1      cmp #256
         bcs :no
         ora #$4000
         bra :cs
:ca      lda wkw
         dec
         cmp #256
         bcs :no
:cs      ora xfc
         sta xfc
         lda xfr
         bmi :no
         rts
:no      inc xfbad
         rts

* the tokens: what to do (:acts of gsform), with what
gsops    dfb 0,0,1,0,2,0,3,0,4,0,5,0,0,0,6,0
         dfb 7,0,8,0,9,XFABS,9,XFEXP,0,0,0,0,9,XFTRUNC,9,XFLN  ; 08: Frac, Inf
         dfb 9,XFLOG,9,XFMOD,9,XFROUND,9,XFSIGN               ; 10
         dfb 9,XFSQRT,9,XFAVG,9,XFCOUNT,9,XFMAX
         dfb 9,XFMINF,9,XFPROD,0,0,9,XFSTDEV                  ; 18: Random
         dfb 9,XFSUM,9,XFVAR,9,XFACOS,9,XFASIN
         dfb 9,XFATAN,9,XFCOS,9,XFDEG,10,XFPI                 ; 20
         dfb 9,XFRAD,9,XFSIN,9,XFTAN,9,XFFV
         dfb 9,XFIRR,9,XFNPV,9,XFPMT,9,XFPV                   ; 28
         dfb 0,0,0,0,9,XFAND,10,XFFALSE                       ; 2C: Rate, Term
         dfb 9,XFIF,9,XFBLANK,0,0,9,XFISER                    ; 30: IsEmpty
         dfb 9,XFISNA,9,XFISNUM,9,XFISTXT,9,XFNOT
         dfb 9,XFOR,10,XFTRUE,9,XFCONC,9,XFLEN                ; 38
         dfb 9,XFLOWER,0,0,0,0,9,XFPROP                       ; 3C: Null, Position
         dfb 9,XFMID,9,XFUPPER,9,XFCODE,9,XFCHAR              ; 40
         dfb 0,0,9,XFVALUE,0,0,9,XFCHOO                       ; 44: String, Alert
         dfb 10,XFERR,0,0,10,XFNA,0,0                         ; 48: the look-ups
         dfb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0                  ; 4C: dates
         dfb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
         dfb 0,0,11,0,13,0,0,0                                ; 5C: ) end %
         dfb 12,$80+XFAND,12,$07,12,$80+XFOR,12,$80+XFNOT     ; 60: & ^ | not
         dfb 12,$05,12,$03,12,$0B,12,$04                      ; 64: * + = -
         dfb 12,$0E,12,$06,12,$13,12,$0D                      ; 68: <> / -a >
         dfb 12,$0C,12,$0A,12,$09                             ; 6C: >= <= <

gsleft   adrl 0
gslen    dw 0
gsfl     adrl 0
gsext    ds 10
gsbase   dw 0
gspc     dw 0
gscon    dw 0
gsrf     dw 0
gssp     dw 0
gsstk    ds 84
