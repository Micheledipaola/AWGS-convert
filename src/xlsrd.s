* AWGS Convert - Excel 97 ([MS-XLS]), reading: the first sheet that can be seen
* goes to the cell store, the cells of the others are counted. The numbers'
* formats become how many decimals, dollars, dates... The formulas are taken
* only for an AppleWorks GS spreadsheet, as they are (in reverse Polish).
* (C) 2026 Michele Di Paola - MIT License
XSI      = $50                  ; dp: where the texts are (longs)
XSS      = $54                  ; the texts
XFT      = $58                  ; the styles: a word each
XSH      = $5C                  ; the formulas that many cells share
XLXFS    = 4000                 ; styles at most
XLSHS    = 64                   ; shared formulas
XLSHTS   = 64                   ; sheets
* what a format is: 1 general, 2 fixed, 3 dollars, 4 commas, 5 per cent, 7
* scientific (as in the store), 8 date, 9 time, 10 both, 11 a time over 24
* hours; bits 4-6 decimals. In a style also bits 8-10 alignment, 15 bold
SANE     MAC                    ; from, to, what
         lda pbank
         pha
         pea ]1
         lda pbank
         pha
         pea ]2
         pea ]3
         TOOL $090A
         <<<

SANE1    MAC                    ; one operand
         lda pbank
         pha
         pea ]1
         pea ]2
         TOOL $090A
         <<<

         DO BIF
xlsrd    jsr olopen
         bcc *+5
         jmp :r
         ldx #xlnm
         jsr olfind
         bcc :y
         lda cverr
         beq *+5
         jmp :r
         jmp xlkbad
:y       jsr olmap
         bcc *+5
         jmp :r
         stz xsin
         stz xssn
         stz xssn+2
         stz xsfr
         stz xfn
         stz xxn
         stz xshn
         stz xsht
         stz x1904
         stz xpend
         stz xcnt
         ldx #0                 ; the formats: Excel's own, general
:f       lda #$0101
         cpx #50
         bcs :f1
         lda xlbf,x
:f1      sta xlft,x
         inx
         inx
         cpx #512
         bcc :f
         lda #XLXFS*2
         jsr stget
         bcs :r
         lda STN
         sta XFT
         lda STN+2
         sta XFT+2
         jsr xlrec              ; the first part: its start says which Excel
         bcs :bad
         lda xrt
         cmp #$0809
         bne :bad
         lda cfout
         cmp #$0600
         beq *+5
         jmp xlkbad
:g       lda cverr
         bne :r
         jsr xlrec
         bcs :bad
         ldx #0
:g1      lda xlgl,x
         beq :g
         cmp xrt
         beq :g2
         inx
         inx
         inx
         inx
         bra :g1
:g2      jsr (xlgl+2,x)
         lda xrt
         cmp #$000A
         bne :g
         lda cverr
         bne :r
         ldx #0                 ; the sheets: the first one that is not hidden
:s       cpx xsht
         bcs :s0
         lda xshh,x
         beq :s1
         inx
         inx
         bra :s
:s0      ldx #0
         lda xsht
         bne :s1
:bad     lda cverr
         bne :r
         lda #$FFFE
         sta cverr
:r       rts
:s1      stx xshw
         jsr :sheet
         lda #1                 ; the others are counted
         sta xcnt
         ldx #0
:o       cpx xsht
         bcs :r
         cpx xshw
         beq :o1
         phx
         jsr :sheet
         plx
:o1      inx
         inx
         bra :o
:sheet   lda cverr
         bne :r
         txa
         asl
         tay
         lda xshp,y
         ldx xshp+2,y
         jsr olseek
         stz xdep
:c       lda cverr
         bne :r
         jsr xlrec
         bcs :bad
         lda xpend              ; a formula waits for its text
         beq :c2
         ldx #0
:p       lda xlaf,x
         beq :p1
         cmp xrt
         beq :p2
         inx
         inx
         inx
         inx
         bra :p
:p2      jsr (xlaf+2,x)
         bra :c
:p1      jsr xlfgo
:c2      lda xrt
         cmp #$0809
         bne :c3
         inc xdep
         bra :c
:c3      cmp #$000A
         bne :c4
         dec xdep
         beq :r
         bpl :c
         brl :bad
:c4      ldy xdep               ; (a chart in it has its own part)
         cpy #1
         bne :c
         ldx #0
:c5      lda xlsl,x
         beq :c
         cmp xrt
         beq :c6
         inx
         inx
         inx
         inx
         bra :c5
:c6      jsr (xlsl+2,x)
         bra :c
xlkbad   ldx #S_KIND+3          ; Excel 5, a password: not read
kbad     stx cvkind
         lda #$FFFD
         sta cverr
         rts
xlnm     str 'Workbook'

* which records, what does them: in the first part, in a sheet, after a formula
xlgl     dw $0085,xlgsht,$00FC,xlgsst,$0031,xlgfnt,$041E,xlgfmt,$00E0,xlgxf
         dw $0022,xlg04,$002F,xlkbad,$000A,xlnop,0
xlsl     dw $007D,xlcolw,$0203,xlrnum,$027E,xlrrk,$00BD,xlrmrk,$00FD,xlrsst
         dw $0204,xlrlab,$0205,xlrbe,$0006,xlrfm,0
xlaf     dw $0207,xlafs,$04BC,xlafsh,$0221,xlnop,$0236,xlnop,0
xlnop    rts

* the next record: xrt, xrl long, in cfout; C set: the end
xlrec    jsr :word
         bcs :r
         sta xrt
         jsr :word
         bcs :r
         sta xrl
         stz xri
         ldx #0
:l       cpx xrl
         bcs :ok
         phx
         jsr cvget
         plx
         bcs :r
         cpx #8440
         bcs :l1
         sep #$20
         sta cfout,x
         rep #$20
:l1      inx
         bra :l
:ok      stz cfout,x            ; (nothing after it from the one before)
         clc
:r       rts
:word    jsr cvget
         bcs :r
         pha
         jsr cvget
         bcc :w1
         pla
         sec
         rts
:w1      xba
         ora 1,s
         sta 1,s
         pla
         clc
         rts

* ---- the first part ----
xlgsht   lda cfout+5            ; a sheet with cells?
         and #$00FF
         bne :r
         ldx xsht
         cpx #XLSHTS*2
         bcs :r
         lda cfout+4
         and #$0003
         sta xshh,x
         txa
         asl
         tay
         lda cfout
         sta xshp,y
         lda cfout+2
         sta xshp+2,y
         inx
         inx
         stx xsht
:r       rts
xlg04    lda cfout              ; the days count from 1904
         sta x1904
         rts
xlgfnt   ldx xfn                ; a font: bold?
         cpx #4                 ; (there is no number 4)
         bne :1
         inx
:1       cpx #512
         bcs :r
         lda cfout+6
         cmp #600
         lda #0
         rol
         sep #$20
         sta xlfb,x
         rep #$20
:r       inx
         stx xfn
         rts
xlgxf    lda xxn                ; a style
         cmp #XLXFS
         bcs :r
         asl
         tay
         ldx cfout+2            ; its format
         lda #1
         cpx #512
         bcs :1
         lda xlft,x
         and #$00FF
:1       sta wkw
         lda cfout+6            ; its alignment
         and #$0007
         xba
         tsb wkw
         ldx cfout
         cpx #512
         bcs :2
         lda xlfb,x
         and #$0001
         beq :2
         lda #$8000
         tsb wkw
:2       lda wkw
         sta [XFT],y
         inc xxn
:r       rts

* a number's format: its first part is looked at
xlgfmt   lda cfout
         cmp #512
         bcs :r
         sta xfmi
         lda cvloss
         pha
         lda #2
         sta xri
         jsr xlword
         jsr xlstr0             ; -> txt
         pla
         sta cvloss
         jsr xlclas
         ldx xfmi
         sep #$20
         sta xlft,x
         rep #$20
:r       rts
         FIN
* the format in txt -> A
xlclas   ldx #22
:z       stz xcd,x
         dex
         dex
         bpl :z
         ldx txn
         stz txt,x
         ldx #0
:l       lda txt,x
         and #$00FF
         bne *+5
         jmp :end
         inx
         cmp #$3B               ; ;
         bne *+5
         jmp :end
         cmp #'"'
         bne *+5
         jmp :quo
         cmp #$5C
         bne *+5
         jmp :back
         cmp #'_'
         bne *+5
         jmp :skip
         cmp #'*'
         bne *+5
         jmp :skip
         cmp #'['
         bne *+5
         jmp :br
         jsr :cur
         ldy #0
         cmp #'a'
         bcc :t
         cmp #'z'+1
         bcs :t
         and #$00DF
:t       cmp #'G'               ; General
         bne :t0
         lda #1
         rts
:t0      sta cvnb
:t1      lda xltab,y
         and #$00FF
         beq :l
         cmp cvnb
         beq :t2
         iny
         iny
         bra :t1
:t2      lda xltab+1,y
         and #$00FF
         tay
         lda #1
         sta xcd,y
         cpy #xcg-xcd           ; a digit: a decimal one?
         bne :t3
         lda xcn
         bne *+5
         jmp :l
         lda xcs
         beq *+5
         jmp :l
         inc xcn
         brl :l
:t3      cpy #xca-xcd           ; AM/PM: its M are not months
         beq *+5
         jmp :l
:t4      lda txt,x
         and #$00FF
         bne *+5
         jmp :l
         jsr upc
         cmp #'M'
         beq :t5
         cmp #'/'
         beq :t5
         cmp #'P'
         beq *+5
         jmp :l
:t5      inx
         bra :t4
:back    lda txt,x
         jsr :cur
:skip    lda txt,x
         and #$00FF
         bne *+5
         jmp :l
         inx
         brl :l
:quo     lda txt,x
         and #$00FF
         bne *+5
         jmp :end
         inx
         cmp #'"'
         bne *+5
         jmp :l
         jsr :cur
         bra :quo
:br      lda txt,x              ; [$..-410]: a sign and a language; [h]
         and #$00FF
         cmp #'$'
         bne :b1
         lda txt+1,x
         and #$00FF
         cmp #'-'
         beq :b3
         lda #1
         sta xcu
         bra :b3
:b1      jsr upc
         cmp #'H'
         beq :b2
         cmp #'M'
         beq :b2
         cmp #'S'
         bne :b3
:b2      lda txt+1,x            ; (and not [Magenta])
         and #$00FF
         cmp #']'
         beq :b4
         eor txt,x
         and #$005F
         bne :b3
:b4      lda #1
         sta xce
:b3      lda txt,x
         and #$00FF
         beq :end
         inx
         cmp #']'
         bne :b3
         brl :l
:cur     and #$00FF             ; $, pound, yen, euro
         cmp #'$'
         beq :cy
         cmp #$A3
         beq :cy
         cmp #$B4
         beq :cy
         cmp #$DB
         bne :cr
:cy      ldy #1
         sty xcu
:cr      rts
:end     ldx #11
         lda xce
         bne :x
         lda xct
         beq :nt
         ldx #10
         lda xcd
         bne :x
         dex
:x       txa
         rts
:nt      ldx #8
         lda xcd
         ora xcm
         bne :x
         ldx #5
         lda xcp
         bne :d
         ldx #3
         lda xcu
         bne :d
         ldx #7
         lda xcs
         bne :d
         ldx #4
         lda xcc
         bne :d
         ldx #1
         lda xcg
         beq :x
         lda xcf                ; (1 1/2: as it is)
         bne :x
         inx
:d       lda xcn
         beq :x
         dec
         cmp #8
         bcc :d1
         lda #7
:d1      asl
         asl
         asl
         asl
         stx cvnb
         ora cvnb
         rts
XCT      MAC
         dfb ]1,]2-xcd
         <<<
xltab    XCT 'Y';xcd
         XCT 'D';xcd
         XCT 'M';xcm
         XCT 'H';xct
         XCT 'S';xct
         XCT 'E';xcs
         XCT 'A';xca
         XCT '%';xcp
         XCT ',';xcc
         XCT '.';xcn
         XCT '/';xcf
         XCT '0';xcg
         XCT '#';xcg
         XCT '?';xcg
         dfb 0
xlbf     dfb $01,$02,$22,$04,$24,$03,$03,$23,$23,$05,$25,$27,$01,$01,$08,$08
         dfb $08,$08,$09,$09,$09,$09,$0A,$01,$01,$01,$01,$01,$01,$01,$01,$01
         dfb $01,$01,$01,$01,$01,$04,$04,$24,$24,$04,$03,$24,$23,$09,$0B,$09
         dfb $17,$01

         DO BIF
* ---- texts ----
* a byte of the record, or of the next one (CONTINUE)
xlbyte   ldx xri
         cpx xrl
         bcs :n
         inc xri
         lda cfout,x
         and #$00FF
         rts
:n       jsr xlrec
         bcs :bad
         lda xrt
         cmp #$003C
         beq xlbyte
:bad     lda #$FFFE
         sta cverr
         stz xrl
         lda #0
         rts
xlword   jsr xlbyte
         pha
         jsr xlbyte
         xba
         ora 1,s
         sta 1,s
         pla
         rts
* A characters, after the byte that says how they are -> txt; stover: cut
xlstr0   sta xsc
         jsr xlbyte
         sta xsf
xlstr    stz txn
         stz stover
:l       lda xsc
         beq :r
         lda cverr
         bne :r
         ldx xri                ; in another record: that byte again
         cpx xrl
         bcc :1
         jsr xlbyte
         sta xsf
:1       lda xsf
         lsr
         bcs :2
         jsr xlbyte
         bra :3
:2       jsr xlword
:3       dec xsc
         cmp #$0020
         bcs :4
         lda #' '               ; (a line end)
:4       jsr cvunic
         bcs :l
         ldx txn
         cpx #250
         bcs :cut
         jsr txadd
         bra :l
:cut     inc stover
         bra :l
:r       rts
* all the texts: in memory, one after the other, their places in XSI
xlgsst   jsr xlword
         jsr xlword
         jsr xlword             ; how many (at most 65535)
         sta xssn
         jsr xlword
         stz xsin
:l       lda xsin
         cmp xssn
         bcc *+5
         jmp :r
         lda cverr
         beq *+5
         jmp :r
         jsr xlword             ; characters, how they are, formats and other
         sta xsc                ; things that come after
         jsr xlbyte
         sta xsf
         stz xsk
         stz xsk+2
         and #$0008
         beq :1
         jsr xlword
         sta xsk
         stz cvnb
         asl
         rol cvnb
         asl
         rol cvnb
         sta xsk
         lda cvnb
         sta xsk+2
:1       lda xsf
         and #$0004
         beq :2
         jsr xlword
         clc
         adc xsk
         sta xsk
         php
         jsr xlword
         plp
         adc xsk+2
         sta xsk+2
:2       jsr xlstr
         lda stover
         beq :3
         inc cvcut
:3       lda xsk                ; what is after
         ora xsk+2
         beq :4
         jsr xlbyte
         lda cverr
         bne :r
         lda xsk
         bne :5
         dec xsk+2
:5       dec xsk
         bra :3
:4       jsr xlkeep
         inc xsin
         beq *+5
         jmp :l
:r       rts
         FIN
* txt -> memory
xlkeep   lda xsin               ; a new block of places?
         and #$3FFF
         bne :1
         lda #0
         jsr stget
         bcs :r
         lda xsin
         xba                    ; / 16384 * 4
         lsr
         lsr
         lsr
         lsr
         and #$000C
         tax
         lda STN
         sta xsit,x
         sta XSI
         lda STN+2
         sta xsit+2,x
         sta XSI+2
:1       lda xsfr
         cmp #260
         bcs :2
         lda #STPIECE
         jsr stget
         bcs :r
         lda STN
         sta XSS
         lda STN+2
         sta XSS+2
         lda #STPIECE
         sta xsfr
:2       lda xsin
         and #$3FFF
         asl
         asl
         tay
         lda XSS
         sta [XSI],y
         iny
         iny
         lda XSS+2
         sta [XSI],y
         lda txn
         sta [XSS]
         ldy #1
         ldx #0
:c       cpx txn
         bcs :d
         lda txt,x
         sta [XSS],y
         inx
         inx
         iny
         iny
         bra :c
:d       lda txn
         inc
         sta cvnb
         clc
         adc XSS
         sta XSS
         lda xsfr
         sec
         sbc cvnb
         sta xsfr
:r       rts

         DO BIF
* ---- a sheet ----
xlcolw   lda xcnt
         bne :r
         lda cfout              ; from, to, how many characters * 256
         sta sscol
:l       ldx sscol
         cpx #255
         bcs :r
         cpx cfout+2
         beq :y
         bcs :r
:y       lda cfout+4
         xba
         and #$00FF
         bne :1
         inc
:1       cmp #75
         bcc :2
         lda #75
:2       sep #$20
         sta wkcw,x
         rep #$20
         inc sscol
         bra :l
:r       rts
* a cell: row, column, style (X: where it is in the record). C set: it is of
* another sheet, and counted
xlcell   lda xcnt
         beq :y
         inc cvcut
         sec
         rts
:y       lda cfout
         sta strow
         lda cfout+2
         sta stcol
         lda cfout,x
         FIN
xlsty    ldy #1                 ; its style
         cmp xxn
         bcs :n
         asl
         tay
         lda [XFT],y
         tay
:n       sty xfsty
         stz stlen
         stz stover
         clc
         rts
         DO BIF
xlrnum   ldx #4
         jsr xlcell
         bcs :r
         ldx #6
:l       lda cfout+6,x
         sta nbval,x
         dex
         dex
         bpl :l
         jmp xlnum
:r       rts
xlrrk    ldx #4
         jsr xlcell
         bcs xlrr
         ldx #6
         jsr xlrk
         jmp xlnum
xlrr     rts
xlrmrk   ldx #4                 ; many in a record
:l       txa
         clc
         adc #8
         cmp xrl
         beq :y
         bcs xlrr
:y       phx
         jsr xlcell
         bcs :n
         lda 1,s
         tax
         inx
         inx
         jsr xlrk
         jsr xlnum
:n       inc cfout+2
         pla
         clc
         adc #6
         tax
         bra :l
* a number in 4 bytes at X of the record -> nbval: 30 bits, bit 1: an integer,
* bit 0: / 100
xlrk     lda cfout,x
         sta xrk
         lda cfout+2,x
         sta xrk+2
         lda xrk
         sta cvnb
         bit #2
         bne :i
         and #$FFFC
         sta nbval+4
         lda xrk+2
         sta nbval+6
         stz nbval
         stz nbval+2
         SANE nbval;gsext;$010E ; FD2X
         bra :h
:i       lda xrk+2
         cmp #$8000
         ror xrk+2
         ror xrk
         lda xrk+2
         cmp #$8000
         ror xrk+2
         ror xrk
         SANE xrk;gsext;$030E   ; FL2X
:h       lda cvnb
         lsr
         bcc :x
         SANE xl100;gsext;$0406 ; FDIVI
:x       jmp gsx2d
xl100    dw 100
         FIN
* the number in nbval, as the cell's style wants
xlnum    lda xfsty
         and #$000F
         cmp #8
         bcs xldt
xlnval   jsr xlflag
         jmp wkval
* the flags of a number -> stdat
xlflag   lda xfsty
         and #$000F
         ora #$00A0
         sta stdat
         lda xfsty
         lsr
         lsr
         lsr
         lsr
         and #$0007
         xba
         tsb stdat
         rts
* a date, a time: a cell of its own kind, or a text
xldt     lda nbval+6            ; (only from 0 up)
         bmi xlnval
         lda x1904
         beq :1
         SANE nbval;gsext;$010E
         SANE xl1904;gsext;$0400 ; FADDI
         jsr gsx2d
:1       lda xfsty
         and #$000F
         cmp #8
         bne :t
         jsr wkday
         bcs xlnval
         jmp wkdd
:t       SANE nbval;gsext;$010E ; half a second more, then day and seconds
         SANE xlhalf;gsext;$0100 ; FADDD
         ldx #8
:c       lda gsext,x
         sta xlx2,x
         dex
         dex
         bpl :c
         SANE1 xlx2;$0016       ; FTINTX
         SANE xlx2;gsext;$0002  ; FSUBX
         SANE xlsecs;gsext;$0104 ; FMULD
         SANE1 gsext;$0016
         SANE gsext;xlsec;$0310 ; FX2L
         SANE xlx2;xlday;$0310
         lda xlday+2
         beq *+5
         jmp xlnval
         stz txn
         lda xfsty
         and #$000F
         cmp #10
         bne :h
         jsr i2dday             ; the date first
         jsr wkday
         bcs :h
         ldx #0
:d       lda stdat,x
         and #$00FF
         phx
         jsr txadd
         plx
         cpx #3
         beq :d1
         cpx #5
         bne :d2
:d1      phx
         lda #'-'
         jsr txadd
         plx
:d2      inx
         cpx #8
         bcc :d
         lda #' '
         jsr txadd
:h       ldx #0                 ; hours, minutes, seconds
:h1      lda xlsec
         sec
         sbc #3600
         tay
         lda xlsec+2
         sbc #0
         bcc :h2
         sta xlsec+2
         sty xlsec
         inx
         bra :h1
:h2      stx wkw
         lda xfsty
         and #$000F
         cmp #11
         bne :h3
         ldx xlday              ; (all the hours)
         cpx #2700
         bcs :h3
:h4      cpx #0
         beq :h3
         lda wkw
         clc
         adc #24
         sta wkw
         dex
         bra :h4
:h3      lda wkw
         cmp #100
         bcc :h5
         jsr i2du
         jsr numout             ; (nothing is before it)
         bra :h6
:h5      jsr :two
:h6      ldx #0
:m       lda xlsec
         sec
         sbc #60
         bcc :m1
         sta xlsec
         inx
         bra :m
:m1      phx
         lda #':'
         jsr txadd
         pla
         jsr :two
         lda xlsec
         beq :x
         lda #':'
         jsr txadd
         lda xlsec
         jsr :two
:x       jsr xltxt              ; (its alignment 5: gsfind knows it by that)
         ldy #6
         lda [STN],y
         and #$FF8F
         ora #$0050
         sta [STN],y
         rts
:two     jsr two
         pha
         and #$00FF
         jsr txadd
         pla
         xba
         and #$00FF
         jmp txadd
i2dday   lda xlday
         jmp i2du
* the text in txt: a cell, as its style wants
xltxt    ldx #0
:c       cpx txn
         bcs :d
         lda txt,x
         sta stdat,x
         inx
         inx
         bra :c
:d       lda txn
         sta stlen
         lda xfsty                ; its alignment: left, centre, right
         xba
         and #$0007
         tax
         lda :al,x
         and #$00FF
         ldx xfsty
         bpl :n
         ora #$0080
:n       ora #1
         jmp tbcell
:al      dfb 0,$20,$40,$30,0,0,0,0
         DO BIF
xlrsst   ldx #4
         jsr xlcell
         bcs :r
         lda cfout+8
         bne :r
         lda cfout+6            ; which text
         jmp xlsstn
:r       rts
         FIN
xlsstn   cmp xssn
         bcs :r
         pha
         xba
         lsr
         lsr
         lsr
         lsr
         and #$000C
         tax
         lda xsit,x
         sta XSI
         lda xsit+2,x
         sta XSI+2
         pla
         and #$3FFF
         asl
         asl
         tay
         lda [XSI],y
         sta XSS
         iny
         iny
         lda [XSI],y
         sta XSS+2
         lda [XSS]
         and #$00FF
         sta txn
         ldx #0
         ldy #1
:c       cpx txn
         bcs :d
         lda [XSS],y
         sta txt,x
         inx
         inx
         iny
         iny
         bra :c
:d       jmp xltxt
:r       rts
         DO BIF
xlrlab   ldx #4
         jsr xlcell
         bcs :r
         lda #6
         sta xri
         jsr xlword
         jsr xlstr0
         jmp xltxt
:r       rts
xlrbe    ldx #4                 ; true, false, an error
         jsr xlcell
         bcc *+5
         jmp xlnop
         lda cfout+7
         and #$00FF
         tax
         lda cfout+6
         and #$00FF
         cpx #0
         bne xlerrv
         pha
         lda cvto               ; (a function without arguments)
         cmp #16
         bne :v
         jsr xfinit
         lda #$1D
         jsr xfb
         pla
         pha
         jsr xfb
         pla
         jsr i2du
         lda #1
         sta xfsty
         jmp xlfput
:v       pla
         FIN
xlbool   ldx #xltrue
         cmp #0
         bne :w
         ldx #xlfals
:w       jmp tbword
:r       rts
xlerrv   ldx #stna
         cmp #$2A
         beq :w
         ldx #sterr
:w       jmp tbword
xltrue   asc 'TRUE',00
xlfals   asc 'FALSE',00

* ---- formulas ----
         DO BIF
* the cell waits for the record after it: the text, the shared formula
xlrfm    ldx #4
         jsr xlcell
         bcs :r
         ldx #6
:v       lda cfout+6,x
         sta xfval,x
         dex
         dex
         bpl :v
         stz txn
         lda strow
         sta xfrow
         lda stcol
         sta xfcol
         lda cfout+20           ; how long it is, its tokens
         sta xfcce
         cmp #255
         bcs :l
         ldx #0
:t       lda cfout+22,x
         sta xftk,x
         inx
         inx
         cpx xfcce
         bcc :t
:l       inc xpend
:r       rts
xlafs    stz xri                ; its text
         jsr xlword
         jsr xlstr0
         FIN
xlfgo    stz xpend              ; the cell
         lda xfrow
         sta strow
         lda xfcol
         sta stcol
         stz stlen
         DO BIF
         lda cvto
         cmp #16
         bne :val
         jsr xlftok
         ELSE
         jsr fxkeep             ; (sheets.s)
         FIN
         bcs :val
         lda xfval+6            ; what it gives: a number?
         cmp #$FFFF
         beq :sp
         lda xfsty
         and #$000F
         cmp #8
         bcs :val               ; (dates would be shown as numbers)
         jsr xlfv
:n       jmp xlfput
:sp      lda xfval
         and #$00FF
         beq :tx
         cmp #3
         beq :tx
         cmp #2
         beq :er
         lda xfval+2            ; true, false
         and #$00FF
         jsr i2du
         bra :n
:er      lda xfval+2
         and #$00FF
         tax
         jsr xlerr
         bra :n
:tx      lda txn                ; a text: is there room for both?
         clc
         adc fbl
         cmp #250
         bcs :val
         lda stover
         bne :val
         jmp xlftxt
:val     inc cvform             ; its value alone
         lda xfval+6
         cmp #$FFFF
         beq :vs
         jsr xlfv
         jmp xlnum
:vs      lda xfval
         and #$00FF
         beq :vt
         cmp #3
         beq :vt
         tax
         lda xfval+2
         and #$00FF
         cpx #1
         beq :vb
         jmp xlerrv
:vb      jmp xlbool
:vt      lda txn
         bne :vt1
         rts
:vt1     jmp xltxt
xlfv     ldx #6
:v       lda xfval,x
         sta nbval,x
         dex
         dex
         bpl :v
         rts
* a cell with the formula in fb and what it gives in nbval
xlfput   jsr xlflag
         jsr xlform
         lda #8
         jmp tbcell

         DO BIF
* a formula that more cells have, for the cell that waits: keep it
xlafsh   lda cfout+8
         cmp #250
         bcs :r
         ldx xshn
         cpx #XLSHS
         bcs :r
         cpx #0
         bne :1
         lda #XLSHS*256
         jsr stget
         bcs :r
         lda STN
         sta XSH
         lda STN+2
         sta XSH+2
         ldx #0
:1       txa
         asl
         tay
         lda xfrow
         sta xshr,y
         lda xfcol
         sta xshc,y
         inc xshn
         txa
         xba
         tay
         lda cfout+8
         sta [XSH],y
         iny
         iny
         ldx #0
:c       lda cfout+10,x
         sta [XSH],y
         iny
         iny
         inx
         inx
         cpx cfout+8
         bcc :c
:r       rts
* the waiting cell's tokens -> fb; C set: no
xlftok   jsr xfinit
         lda xfcce
         beq :no
         cmp #XLMAX+1
         bcs :no
         lda xftk
         and #$00FF
         cmp #1
         beq :sh
         ldx #0
:c       lda xftk,x
         sta fb,x
         inx
         inx
         cpx xfcce
         bcc :c
         lda xfcce
         sta fbl
         clc
         rts
:no      sec
         rts
:sh      ldx #0                 ; it says which cell has it
:s       txa
         lsr
         cmp xshn
         bcs :no
         lda xshr,x
         cmp xftk+1
         bne :s1
         lda xshc,x
         cmp xftk+3
         beq :s2
:s1      inx
         inx
         bra :s
:s2      txa                    ; its tokens, with the cells moved
         xba
         lsr
         tay
         lda [XSH],y
         sta xfcce
         iny
         iny
         ldx #0
:s3      lda [XSH],y
         sta xftk,x
         iny
         iny
         inx
         inx
         cpx xfcce
         bcc :s3
         ldx #0
:l       cpx xfcce
         beq :ok
         bcs :no
         stx xri
         lda xftk,x
         and #$00FF
         cmp #$40
         bcc :k
         cmp #$60
         bcc :k0
         sbc #$20
:k0      sec
         sbc #$20
:k       tay
         lda xltkl,y            ; how long this one is
         and #$00FF
         beq :no
         sta wkn
         cpy #$2C
         beq :ref
         cpy #$2D
         beq :area
         cpy #$17
         beq :str
:put     ldx xri
:p       lda xftk,x
         phx
         jsr xfb
         plx
         inx
         dec wkn
         bne :p
         bra :l
:ok      lda xfbad
         beq *+5
         jmp :no
         clc
         rts
:str     lda xftk+2,x           ; a text
         lsr
         lda xftk+1,x
         and #$00FF
         bcc :st1
         asl
:st1     clc
         adc #3
         sta wkn
         bra :put
:ref     lda xftk,x
         sec
         sbc #$0008
         sta xftk,x
         jsr :row
         lda xftk+3,x
         jsr :col
         sta xftk+3,x
         bra :put
:area    lda xftk,x
         sec
         sbc #$0008
         sta xftk,x
         lda xftk+5,x
         sta wky
         jsr :row
         lda xftk+7,x           ; the last row: its column says how
         bpl :a1
         lda xftk+3,x
         clc
         adc strow
         sta xftk+3,x
:a1      lda xftk+7,x
         jsr :col
         sta xftk+7,x
         lda wky
         jsr :col
         sta xftk+5,x
         brl :put
* the row at X+1: from this one, if the column at X+3 (X+5 of an area) says so
:row     ldy wkn
         lda xftk+3,x
         cpy #5
         beq :r1
         lda xftk+5,x
:r1      cmp #$8000
         bcc :r2
         lda xftk+1,x
         clc
         adc strow
         sta xftk+1,x
:r2      rts
:col     sta cvnb
         bit #$4000
         beq :c1
         clc
         adc stcol
         and #$00FF
         sta fbx
         lda cvnb
         and #$FF00
         ora fbx
:c1      rts
         FIN
* how long each token is; 0: not in these
xltkl    dfb 0,0,0,1,1,1,1,1,1,1,1,1,1,1,1,0
         dfb 0,0,1,1,1,1,1,3,0,4,0,0,2,2,3,9
         dfb 0,3,4,0,5,9,0,0,0,0,0,0,5,9,0,0
         dfb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

* ---- data ----
xl1904   dw 1462
xlhalf   hex 2951CEA0C845D83E   ; 1/172800
xlsecs   hex 000000000018F540   ; 86400
xlx2     ds 10
xlsec    adrl 0
xlday    adrl 0
xrt      dw 0
xrl      dw 0
xri      dw 0
xrk      adrl 0
xsc      dw 0
xsf      dw 0
xsk      adrl 0
xsin     dw 0
xssn     adrl 0
xsfr     dw 0
xsit     ds 16
xfn      dw 0
xxn      dw 0
xfsty    dw 0
xfmi     dw 0
xshn     dw 0
xsht     dw 0
xshw     dw 0
x1904    dw 0
xpend    dw 0
xcnt     dw 0
xdep     dw 0
xfrow    dw 0
xfcol    dw 0
xfcce    dw 0
xfval    ds 8
xcd      dw 0                   ; (these twelve together)
xct      dw 0
xcm      dw 0
xce      dw 0
xcu      dw 0
xcp      dw 0
xcc      dw 0
xcs      dw 0
xcg      dw 0
xcn      dw 0
xcf      dw 0
xca      dw 0
xftk     ds 258
xshh     ds XLSHTS*2
xshp     ds XLSHTS*4
xshr     ds XLSHS*2
xshc     ds XLSHS*2
xlft     ds 512
xlfb     ds 514
