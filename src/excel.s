* AWGS Convert - Excel 97 ([MS-XLS]): the cell store as a workbook with one
* sheet, in a compound file (office.s). The texts are all together before the
* sheet (SST), the cells have their numbers. And the formulas: Excel keeps
* them in reverse Polish, as Lotus does; AppleWorks GS's come from awgs.s.
* (C) 2026 Michele Di Paola - MIT License

         DO XLW
xlwr     jsr tbsigns
         jsr tbwid
         ldx #xlsdir
         jsr cfbegin
         ldx #xglob             ; fonts, number formats, styles
         ldy #XGLEN
         jsr bput
         jsr cfwhere            ; the sheet: where it starts (later), its name
         lda cfpos
         clc
         adc #4
         sta xlbs
         ldx #0
:nm      lda stsht,x
         sta txt,x
         and #$00FF
         beq :nm1
         inx
         cpx #31
         bcc :nm
:nm1     stx txn
         jsr mkstr
         lda #$0085
         jsr wput
         lda xsn                ; (its length takes one byte here)
         clc
         adc #5
         jsr wput
         ldx #6
         jsr zput
         lda txn
         jsr cvput
         ldx #xsb+2
         ldy xsn
         dey
         dey
         jsr bput
* the texts
         stz xlns
         stz xlns+2
         lda #$00FC
         sta xlrec
         stz cfbuf              ; how many, twice: later
         stz cfbuf+2
         stz cfbuf+4
         stz cfbuf+6
         lda #8
         sta ssp
         jsr cfwhere
         lda cfpos
         clc
         adc #4
         sta xlst
         stz ssrow
:t       lda cverr
         beq *+3
         rts
         lda ssrow
         cmp strows
         bcs :te
         jsr stfirst
         bcs :tn
:t1      jsr xlkind
         cmp #1
         bne :t2
         jsr celltx
         jsr mkstr
         lda ssp                ; no room in the record: another one
         clc
         adc xsn
         cmp #8193
         bcc :t3
         jsr xlflsh
         lda #$003C             ; (CONTINUE)
         sta xlrec
:t3      ldx #0
         ldy ssp
:t4      lda xsb,x
         sep #$20
         sta cfbuf,y
         rep #$20
         iny
         inx
         cpx xsn
         bcc :t4
         sty ssp
         inc xlns
         bne :t2
         inc xlns+2
:t2      jsr stnext
         bcc :t1
:tn      inc ssrow
         bra :t
:te      jsr xlflsh
         lda #$000A             ; the end of the first part
         jsr wput
         lda #0
         jsr wput
* the sheet
         jsr cfwhere
         lda cfpos
         sec
         sbc #512
         sta xlsh
         lda cfpos+2
         sbc #0
         sta xlsh+2
         ldx #xbof
         ldy #XBOFLEN
         jsr bput
         stz sscol
:w       lda sscol              ; the columns' widths
         cmp stcols
         bcs :we
         lda #$007D
         jsr wput
         lda #12
         jsr wput
         lda sscol
         jsr wput
         lda sscol
         jsr wput
         ldx sscol
         lda wkcw,x
         and #$00FF
         xba
         clc
         adc #183
         jsr wput
         lda #XFLAB
         jsr wput
         ldx #4
         jsr zput
         inc sscol
         bra :w
:we      lda #$0200             ; how big it is
         jsr wput
         lda #14
         jsr wput
         ldx #4
         jsr zput
         lda strows
         jsr wput
         ldx #4
         jsr zput
         lda stcols
         jsr wput
         lda #0
         jsr wput
         stz xlni
         stz xlni+2
         stz ssrow
:r       lda cverr
         bne :x
         lda ssrow
         cmp strows
         bcs :re
         jsr stfirst
         bcs :rn
:r1      jsr xlkind
         asl
         tax
         jsr (xlcell,x)
         jsr stnext
         bcc :r1
:rn      inc ssrow
         bra :r
:x       rts
:re      ldx #xwin
         ldy #XWINLEN
         jsr bput
         ldx #1
         jsr cfclose
         jsr cfend
         lda cverr
         bne :x
         lda xlbs               ; what was left for later
         ldx #0
         jsr cfseek
         ldx #xlsh
         jsr lput
         lda xlst
         ldx #0
         jsr cfseek
         ldx #xlns
         jsr lput
         ldx #xlns
         jmp lput
xlcell   dw xlcn,xlct,xlcf

* the record in cfbuf, ssp long
xlflsh   lda xlrec
         jsr wput
         lda ssp
         jsr wput
         ldx #cfbuf
         ldy ssp
         jsr bput
         stz ssp
         rts

         FIN
* what the current cell is: A = 0 a number (in nbval), 1 a text, 2 a formula;
* xlxf: how it is shown
xlkind   lda sttyp
         and #$000F
         cmp #8
         bcc *+5
         jmp :fm
         cmp #2
         bne *+5
         jmp :num
         cmp #5
         beq :may
         cmp #4
         beq :date
         cmp #7
         beq :rep
         lda sttyp              ; a text: its alignment, bold or not
         lsr
         lsr
         lsr
         lsr
         and #7
         tax
         lda xlal,x
         and #$00FF
         clc
         adc #XFLAB
         sta xlxf
         lda sttyp
         bit #$0080
         bne :b
         lda ssrow              ; (the names of the fields too)
         bne :tx
         lda cvfrom
         cmp #8
         beq :b
         cmp #10
         bne :tx
:b       lda xlxf
         clc
         adc #XFBOLD-XFLAB
         sta xlxf
:tx      lda #1
         rts
:rep     lda #XFFILL
         sta xlxf
         bra :tx
:may     jsr numtx              ; a number?
         bcc :mn
         lda #1                 ; no: it is a text from now on
         sta sttyp
         ldy #6
         lda [STP],y
         and #$FF00
         ora #1
         sta [STP],y
         brl xlkind
:mn      lda #XFLAB
         sta xlxf
         lda #0
         rts
:date    jsr xldate
         bcc :dt
         lda #XFLAB
         sta xlxf
         bra :tx
:dt      lda #XFDATE
         sta xlxf
         lda #0
         rts
:num     jsr xlfmt
         jsr cellnb
         lda #0
         rts
:fm      beq :fn
         lda #XFLAB
         sta xlxf
         lda #2
         rts
:fn      jsr xlfmt
         lda xlf
         and #7
         bne :f2
         lda #XFDATE
         sta xlxf
:f2      lda #2
         rts
xlal     dfb 0,0,1,3,2,0,0,0
* the flags of the number -> xlxf
xlfmt    ldy #8
         lda [STP],y
         sta xlf
         ldx #XFLAB
         and #7
         cmp #2
         bcc :s
         cmp #6
         beq :s
         sec
         sbc #2                 ; 2-5, 7 -> 0-4, 8 numbers of decimals each
         cmp #5
         bne :1
         dec
:1       asl
         asl
         asl
         sta cvnb
         lda xlf
         xba
         and #7
         clc
         adc cvnb
         clc
         adc #XFNUM
         tax
:s       stx xlxf
         rts
* the date of the cell, YYYYMMDD -> a day number in nbval; C set: Excel has
* no such day. (Day 60 is the 29th of February 1900, that never was)
xldate   ldy #8
         jsr :two
         ldx #0                 ; the year from 1900
         cmp #19
         beq :y
         ldx #100
         cmp #20
         beq :y
:no      sec
         rts
:y       stx wky
         ldy #10
         jsr :two
         clc
         adc wky
         sta wky
         cmp #179               ; (up to 2078)
         bcs :no
         ldy #12
         jsr :two
         beq :no
         cmp #13
         bcs :no
         sta wkw
         ldy #14
         jsr :two
         beq :no
         cmp #32
         bcs :no
         sta wkn                ; the days: this month's
         ldx #1
:m       cpx wkw                ; the months before
         bcs :md
         lda wkmon-1,x
         and #$00FF
         cpx #2
         bne :m1
         pha
         lda wky
         and #3
         cmp #1                 ; C clear: a leap year
         pla
         bcs :m1
         inc
:m1      clc
         adc wkn
         sta wkn
         inx
         bra :m
:md      lda wky                ; the years before: 365 each and the leap ones
         beq :ok
         clc
         adc #3
         lsr
         lsr
         clc
         adc wkn
         sta wkn
         ldx wky
:yl      lda wkn
         clc
         adc #365
         sta wkn
         dex
         bne :yl
:ok      lda wkn
         jsr i2du
         clc
         rts
:two     lda [STP],y            ; two digits at Y
         and #$000F
         sta cftmp
         asl
         asl
         adc cftmp
         asl
         sta cftmp
         iny
         lda [STP],y
         and #$000F
         clc
         adc cftmp
         rts

         DO XLW
* the start of a cell's record: A the type, X the length after row, column,
* format
xlhead   phx
         jsr wput
         pla
         clc
         adc #6
         jsr wput
         lda ssrow
         jsr wput
         lda stcol
         jsr wput
         lda xlxf
         jmp wput
xlcn     lda #$0203             ; a number
         ldx #8
         jsr xlhead
         ldx #nbval
         ldy #8
         jmp bput
xlct     lda #$00FD             ; a text: its number
         ldx #4
         jsr xlhead
         ldx #xlni
         jsr lput
         inc xlni
         bne :r
         inc xlni+2
:r       rts
* a formula: what it gives, "calculate when the file is opened", its tokens
xlcf     lda sttyp
         and #$000F
         cmp #9
         beq :t
         jsr cellnb
         lda #10
         sta wkn                ; where the tokens are
         bra :g
:t       ldy #8                 ; a text: the tokens come after it
         lda [STP],y
         and #$00FF
         inc
         sta wkn
         stz nbval
         stz nbval+2
         stz nbval+4
         lda #$FFFF
         sta nbval+6
:g       lda stlen
         sec
         sbc wkn
         sta wklen
         clc
         adc #16
         tax
         lda #$0006
         jsr xlhead
         ldx #nbval
         ldy #8
         jsr bput
         lda #2
         jsr wput
         lda #0
         jsr wput
         lda #0
         jsr wput
         lda wklen
         jsr wput
         lda wkn
         clc
         adc #8
         tay
:o       lda [STP],y
         phy
         jsr cvput
         ply
         iny
         dec wklen
         bne :o
         lda sttyp
         and #$000F
         cmp #9
         beq :s
         rts
:s       stz txn                ; the text in a record after it
         ldy #9
:s1      lda txn
         inc
         cmp wkn
         bcs :s2
         lda [STP],y
         phy
         jsr txadd
         ply
         iny
         bra :s1
:s2      jsr mkstr
         lda #$0207
         jsr wput
         lda xsn
         jsr wput
         ldx #xsb
         ldy xsn
         jmp bput

* txt -> xsb as Excel has it, xsn long: how many characters, 0 or 1, one byte
* for each or two (Unicode, if one is over 255)
mkstr    lda txn
         sta xsb
         stz xsb+2
         ldx #0
:l       cpx txn
         bcs :1
         lda txt,x
         and #$00FF
         cmp #$80
         bcc :n
         asl
         tay
         lda cvmuni-256,y
         cmp #$0100
         bcs :2
:n       sep #$20
         sta xsb+3,x
         rep #$20
         inx
         bra :l
:1       lda txn
         clc
         adc #3
         sta xsn
         rts
:2       lda #1
         sta xsb+2
         ldx #0
         ldy #0
:w       cpx txn
         bcs :we
         phy
         lda txt,x
         and #$00FF
         cmp #$80
         bcc :w1
         asl
         tay
         lda cvmuni-256,y
:w1      ply
         sta xsb+3,y
         iny
         iny
         inx
         bra :w
:we      tya
         clc
         adc #3
         sta xsn
         rts

         FIN
* ---- data ----
xlbs     dw 0
xlst     dw 0
xlsh     adrl 0
xlns     adrl 0
xlni     adrl 0
xlrec    dw 0
xlxf     dw 0
xlf      dw 0
xsn      dw 0
xsb      ds 516
