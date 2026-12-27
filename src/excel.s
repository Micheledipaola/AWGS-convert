* AWGS Convert - Excel 97 ([MS-XLS]): the cell store as a workbook with one
* sheet, in a compound file (office.s). The texts are all together before the
* sheet (SST), the cells have their numbers. And the formulas: Excel keeps
* them in reverse Polish, as Lotus does; AppleWorks GS's come from awgs.s.
* (C) 2026 Michele Di Paola - MIT License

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

* ---------------- formulas ----------------
* They are made in fb, fbl long; fbs(i) is where each operand on the stack
* starts, fbp(i) what it is: 9 a simple one, 8 a cell, 7 a power, 1 others.
XLMAX    = 220                  ; tokens in a cell of the store, at most

xfinit   stz fbl
         stz fbn
         stz xfbad
         rts
* the byte, the word A into the formula
xfb      ldx fbl
         cpx #XLMAX
         bcs :big
         sep #$20
         sta fb,x
         rep #$20
         inc fbl
         rts
:big     inc xfbad
         rts
xfw      pha
         jsr xfb
         pla
         xba
         jmp xfb
* a new operand, of kind A
xfopen   ldx fbn
         cpx #22
         bcs :big
         sep #$20
         sta fbp,x
         lda fbl
         sta fbs,x
         rep #$20
         inc fbn
         rts
:big     inc xfbad
         rts
* the last operand is of kind A now
xfkind   ldx fbn
         beq :no
         dex
         sep #$20
         sta fbp,x
         rep #$20
         rts
:no      inc xfbad
         rts
* a number: the double in nbtmp / the integer A (0 up)
xfnum    lda #9
         jsr xfopen
         lda #$1F
         jsr xfb
         ldx #0
:l       lda nbtmp,x
         phx
         jsr xfw
         plx
         inx
         inx
         cpx #8
         bcc :l
         rts
xfint    pha
         lda #9
         jsr xfopen
         lda #$1E
         jsr xfb
         pla
         jmp xfw
* a cell: xfr, xfc the row and the column, with bit 15 and bit 14 of xfc set
* where they are relative
xfref    lda #8
         jsr xfopen
         lda #$44
         jsr xfb
         lda xfr
         jsr xfw
         lda xfc
         jmp xfw
* a range: from xfr1, xfc1 to xfr, xfc
xfrng    lda #9
         jsr xfopen
         lda #$25
         jsr xfb
         lda xfr1
         jsr xfw
         lda xfr
         jsr xfw
         lda xfc1
         jsr xfw
         lda xfc
         jmp xfw
* a op b: the token A
xfbin    pha
         lda fbn
         cmp #2
         bcc xfp0
         dec fbn
         pla
         pha
         jsr xfb
         pla
         ldx #1
         cmp #$07
         bne :k
         ldx #7
:k       txa
         jmp xfkind
xfp0     pla
xfno     inc xfbad
         rts
* -a (Excel has it stronger than a power: that gets parentheses)
xfneg    ldx fbn
         beq xfno
         lda fbp-1,x
         and #$00FF
         cmp #7
         bne :1
         lda #$15
         jsr xfb
:1       lda #$13
         jsr xfb
         lda #1
         jmp xfkind
xfpar    ldx fbn
         beq xfno
         lda #$15
         jsr xfb
         lda #9
         jmp xfkind

* A arguments, the last operands, for the function X of the table xftab: 4
* bytes each: how it is made, how many arguments (0: any number), Excel's
* number of it
xffun    sta fba
         txa
         asl
         asl
         tax
         lda xftab,x
         and #$00FF
         sta xfhow
         lda xftab+2,x
         sta xffn
         lda xftab+1,x
         and #$00FF
         beq :any
         cmp fba
         bne xfno
:any     lda fbn                ; are they there?
         sec
         sbc fba
         bcc xfno
         sta fbe                ; the first one
         lda xfhow
         asl
         tax
         jmp (:how,x)
:how     dw :fix,:var,:refs,:fin,:irr,:null,:zero,:npv
:fix     lda #$41               ; 0: always as many
         jsr xfb
         lda xffn
         jsr xfw
         bra :done
:null    lda #$1C               ; 5: an error
         jsr xfb
         lda xffn
         jsr xfb
         bra :done
:zero    lda xffn               ; 6: a number
         jsr xfint
         rts
:npv     lda fbe                ; 7: the first argument is a value
         inc
         bra :rs
:refs    lda fbe                ; 2: these take cells as cells, not values
:rs      sta fbi
:rl      ldx fbi
         cpx fbn
         bcs :var
         lda fbp,x
         and #$00FF
         cmp #8
         bne :rn
         lda fbs,x
         and #$00FF
         tax
         sep #$20
         lda #$24
         sta fb,x
         rep #$20
:rn      inc fbi
         bra :rl
:var     lda fba                ; 1: any number
         beq xfno1
         lda #$42
         jsr xfb
         lda fba
         jsr xfb
         lda xffn
         jsr xfw
:done    lda fbe                ; one operand in place of them
         sta fbn
         lda fba
         bne :d1
         lda fbl                ; (it had none: it starts here)
         sec
         sbc #3
         ldx xfhow
         cpx #5
         bne :d0
         inc
:d0      ldx fbn
         sep #$20
         sta fbs,x
         rep #$20
:d1      inc fbn
         lda #9
         jmp xfkind
:fin     jsr xfrot              ; 3: @PMT(a, rate, n) is -PMT(rate, n, a)
         jsr :var
         lda #$13
         jsr xfb
         lda #1
         jmp xfkind
:irr     jsr xfrot              ; 4: @IRR(guess, range) is IRR(range, guess)
         bra :var
xfno1    jmp xfno
* the first argument goes after the others
xfrot    ldx fbe
         lda fbs,x
         and #$00FF
         sta fbx
         lda fbs+1,x
         and #$00FF
         sec
         sbc fbx
         sta fbz                ; how long it is
:l       ldx fbx                ; a byte at a time
         lda fb,x
         pha
:m       inx
         cpx fbl
         bcs :e
         lda fb,x
         sep #$20
         sta fb-1,x
         rep #$20
         bra :m
:e       pla
         sep #$20
         sta fb-1,x
         rep #$20
         dec fbz
         bne :l
         rts

* the functions: how, arguments, Excel's number
XFABS    = 0
XFTRUNC  = 1
XFSQRT   = 2
XFLOG    = 3
XFLN     = 4
XFPI     = 5
XFSIN    = 6
XFCOS    = 7
XFTAN    = 8
XFATAN2  = 9
XFATAN   = 10
XFASIN   = 11
XFACOS   = 12
XFEXP    = 13
XFMOD    = 14
XFISNA   = 15
XFISERR  = 16
XFFALSE  = 17
XFTRUE   = 18
XFRAND   = 19
XFDATEF  = 20
XFNOW    = 21
XFPMT    = 22
XFPV     = 23
XFFV     = 24
XFIF     = 25
XFDAY    = 26
XFMONTH  = 27
XFYEAR   = 28
XFROUND  = 29
XFTIME   = 30
XFHOUR   = 31
XFMIN    = 32
XFSEC    = 33
XFISNUM  = 34
XFISTXT  = 35
XFLEN    = 36
XFVALUE  = 37
XFCHAR   = 38
XFCODE   = 39
XFUPPER  = 40
XFLOWER  = 41
XFLEFT   = 42
XFRIGHT  = 43
XFPROP   = 44
XFTRIM   = 45
XFCLEAN  = 46
XFEXACT  = 47
XFREPT   = 48
XFSUM    = 49
XFAVG    = 50
XFCNTA   = 51
XFMINF   = 52
XFMAX    = 53
XFNPV    = 54
XFVARP   = 55
XFSTDP   = 56
XFIRR    = 57
XFSLN    = 58
XFSYD    = 59
XFDDB    = 60
XFROWS   = 61
XFCOLS   = 62
XFNA     = 63
XFERR    = 64
XFAND    = 65
XFOR     = 66
XFNOT    = 67
XFVLK    = 68
XFHLK    = 69
XFSIGN   = 70
XFCOUNT  = 71
XFPROD   = 72
XFSTDEV  = 73
XFVAR    = 74
XFDEG    = 75
XFRAD    = 76
XFBLANK  = 77
XFISER   = 78
XFMID    = 79
XFCONC   = 80
XFCHOO   = 81
XFT      MAC
         dfb ]1,]2
         dw ]3
         <<<
xftab    XFT 0;1;24             ; ABS
         XFT 1;1;197            ; TRUNC
         XFT 0;1;20             ; SQRT
         XFT 0;1;23             ; LOG10
         XFT 0;1;22             ; LN
         XFT 0;0;19             ; PI
         XFT 0;1;15             ; SIN
         XFT 0;1;16             ; COS
         XFT 0;1;17             ; TAN
         XFT 0;2;97             ; ATAN2
         XFT 0;1;18             ; ATAN
         XFT 0;1;98             ; ASIN
         XFT 0;1;99             ; ACOS
         XFT 0;1;21             ; EXP
         XFT 0;2;39             ; MOD
         XFT 0;1;2              ; ISNA
         XFT 0;1;126            ; ISERR
         XFT 0;0;35             ; FALSE
         XFT 0;0;34             ; TRUE
         XFT 0;0;63             ; RAND
         XFT 0;3;65             ; DATE
         XFT 0;0;74             ; NOW
         XFT 3;3;59             ; PMT
         XFT 3;3;56             ; PV
         XFT 3;3;57             ; FV
         XFT 1;3;1              ; IF
         XFT 0;1;67             ; DAY
         XFT 0;1;68             ; MONTH
         XFT 0;1;69             ; YEAR
         XFT 0;2;27             ; ROUND
         XFT 0;3;66             ; TIME
         XFT 0;1;71             ; HOUR
         XFT 0;1;72             ; MINUTE
         XFT 0;1;73             ; SECOND
         XFT 0;1;128            ; ISNUMBER
         XFT 0;1;127            ; ISTEXT
         XFT 0;1;32             ; LEN
         XFT 0;1;33             ; VALUE
         XFT 0;1;111            ; CHAR
         XFT 0;1;121            ; CODE
         XFT 0;1;113            ; UPPER
         XFT 0;1;112            ; LOWER
         XFT 1;2;115            ; LEFT
         XFT 1;2;116            ; RIGHT
         XFT 0;1;114            ; PROPER
         XFT 0;1;118            ; TRIM
         XFT 0;1;162            ; CLEAN
         XFT 0;2;117            ; EXACT
         XFT 0;2;30             ; REPT
         XFT 2;0;4              ; SUM
         XFT 2;0;5              ; AVERAGE
         XFT 2;0;169            ; COUNTA
         XFT 2;0;6              ; MIN
         XFT 2;0;7              ; MAX
         XFT 7;2;11             ; NPV
         XFT 2;0;194            ; VARP
         XFT 2;0;193            ; STDEVP
         XFT 4;2;62             ; IRR
         XFT 0;3;142            ; SLN
         XFT 0;4;143            ; SYD
         XFT 1;4;144            ; DDB
         XFT 0;1;76             ; ROWS
         XFT 0;1;77             ; COLUMNS
         XFT 5;0;$2A            ; #N/A
         XFT 5;0;$0F            ; #VALUE!
         XFT 1;0;36             ; AND
         XFT 1;0;37             ; OR
         XFT 0;1;38             ; NOT
         XFT 1;3;102            ; VLOOKUP
         XFT 1;3;101            ; HLOOKUP
         XFT 0;1;26             ; SIGN
         XFT 2;0;0              ; COUNT
         XFT 2;0;183            ; PRODUCT
         XFT 2;0;12             ; STDEV
         XFT 2;0;46             ; VAR
         XFT 0;1;343            ; DEGREES
         XFT 0;1;342            ; RADIANS
         XFT 0;1;129            ; ISBLANK
         XFT 0;1;3              ; ISERROR
         XFT 0;3;31             ; MID
         XFT 1;0;336            ; CONCATENATE
         XFT 1;0;100            ; CHOOSE

* ---- a Lotus formula: the cell with it, or its value ----
xlwfor   jsr xlrpn
         bcc :ok
         jmp xlwval
:ok      stz wkdt
         jsr wkdate             ; it is shown as a date?
         bcs :nd
         inc wkdt
:nd      jsr wkfmt              ; (stdat was the date's)
         lda stdat
         and #$FFF8
         ldx wkdt
         bne :fl
         lda stdat
:fl      sta stdat
         lda nbval+6            ; NA, ERR
         and #$7FF0
         cmp #$7FF0
         bne :v
         ldx #$2A
         lda nbval+6
         bmi :e
         ldx #$0F
:e       jsr xlerr
:v       jsr xlform
         lda #8
         jmp tbcell
xlwval   inc cvform
         jmp wkfval
wkfval   jsr wkdate             ; the value of the Lotus formula alone
         bcc :d
         jmp wkval
:d       jmp wkdd
* nbval = the error X
xlerr    stx nbval+2
         lda #2
         sta nbval
         stz nbval+4
         lda #$FFFF
         sta nbval+6
         rts
* the cell of a formula in stdat, after its flags: the double, the tokens
xlform   ldx #6
:v       lda nbval,x
         sta stdat+2,x
         dex
         dex
         bpl :v
         ldx #0
:t       cpx fbl
         bcs :td
         lda fb,x
         sta stdat+10,x
         inx
         inx
         bra :t
:td      lda fbl
         clc
         adc #10
         sta stlen
         rts
* what the formula gives, when it is a text: its cell is the last one added
xlwstr   lda strow
         cmp wklrow
         beq *+5
         jmp wkstr1
         lda stcol
         cmp wklcol
         beq *+5
         jmp wkstr1
         ldy #6
         lda [STN],y
         and #$000F
         cmp #8                 ; (it became a value)
         beq *+5
         jmp wkstr1
         ldx #5
         stz txn
:t       lda cfout,x
         and #$00FF
         beq :e
         phx
         jsr tbchr
         jsr txadd
         plx
         inx
         bra :t
:e       ldy #6                 ; room for both?
         lda [STN],y
         xba
         and #$00FF
         sec
         sbc #10
         sta wkn
         clc
         adc txn
         cmp #250
         bcc :ok
         inc cvform
         jmp wkstr1
:ok      lda [STN],y            ; the old cell goes away
         and #$FF00
         sta [STN],y
         ldx #0
         ldy #18
:c       lda [STN],y
         sta fb,x
         iny
         iny
         inx
         inx
         cpx wkn
         bcc :c
         lda wkn
         sta fbl
xlftxt   sep #$20               ; txt and the tokens -> a cell
         lda txn
         sta stdat
         rep #$20
         ldx #0
:x       cpx txn
         bcs :xe
         lda txt,x
         sta stdat+1,x
         inx
         inx
         bra :x
:xe      ldy txn
         ldx #0
:f       cpx fbl
         bcs :fe
         lda fb,x
         sta stdat+1,y
         inx
         inx
         iny
         iny
         bra :f
:fe      lda txn
         sec
         adc fbl
         sta stlen
         lda #9
         jmp tbcell

* the tokens at cfout+15 -> fb; C set: no
xlrpn    jsr xfinit
         lda strow
         sta wklrow
         lda stcol
         sta wklcol
         ldy #0
:l       lda cfout+15,y
         and #$00FF
         iny
         sty wky
         cmp #$0079
         bcs :no
         asl
         tax
         lda xlops,x
         and #$00FF
         beq :no
         pha
         lda xlops+1,x
         and #$00FF
         sta fbt
         pla
         asl
         tax
         jsr (:acts,x)
         lda xfbad
         bne :no
         ldy wky
         bra :l
:no      sec
         rts
:acts    dw 0,:con,:ref,:rng,:end,:pr,:int,:str,:bin,:lg,:fun,:any,:neg,:nop
         dw :lk
:end     pla
         lda fbn
         cmp #1
         bne :no
         clc
         rts
:nop     rts
:con     ldy wky
         ldx #0
:c       lda cfout+15,y
         sta nbtmp,x
         iny
         iny
         inx
         inx
         cpx #8
         bcc :c
         sty wky
         jmp xfnum
:int     ldy wky
         lda cfout+15,y
         iny
         iny
         sty wky
         cmp #$8000
         bcs :in
         jmp xfint
:in      eor #$FFFF
         inc
         jsr xfint
         jmp xfneg
:pr      jmp xfpar
:neg     jmp xfneg
:bin     lda fbt
         jmp xfbin
:lg      lda #2                 ; #AND#, #OR#
         bra :f
:fun     lda fbt                ; as many as the table says
         asl
         asl
         tax
         lda xftab+1,x
         and #$00FF
:f       ldx fbt
         jmp xffun
:any     ldy wky                ; as many as the next byte says
         lda cfout+15,y
         and #$00FF
         iny
         sty wky
         bra :f
:lk      ldx fbn                ; @VLOOKUP counts the columns from 0
         beq :bad
         lda fbp-1,x
         and #$00FF
         cmp #8
         bcs :lk1
         jsr xfpar
:lk1     lda #1
         jsr xfint
         lda #$03
         jsr xfbin
         bra :fun
:bad     inc xfbad
         rts
:ref     jsr :cell
         jmp xfref
:rng     jsr :cell
         lda xfr
         sta xfr1
         lda xfc
         sta xfc1
         jsr :cell
         jmp xfrng
* a cell: the distance (bit 15, 14 bits signed) or the place
:cell    ldy wky
         lda cfout+15,y
         ldx stcol
         jsr :rel
         cmp #256
         bcs :bad
         sta xfc
         lda cfout+15,y
         bpl :c1
         lda xfc
         ora #$4000
         sta xfc
:c1      iny
         iny
         lda cfout+15,y
         ldx strow
         jsr :rel
         sta xfr
         lda cfout+15,y
         bpl :c2
         lda xfc
         ora #$8000
         sta xfc
:c2      iny
         iny
         sty wky
         rts
:rel     cmp #$8000
         bcc :abs
         and #$3FFF
         cmp #$2000
         bcc :p
         ora #$C000
:p       stx cvnb
         clc
         adc cvnb
         rts
:abs     and #$3FFF
         rts
:str     lda #9                 ; a text, up to a zero
         jsr xfopen
         lda #$17
         jsr xfb
         lda fbl
         sta fbz                ; (its length: later)
         lda #0
         jsr xfw
         ldy wky
:s       lda cfout+15,y
         iny
         sty wky
         and #$00FF
         beq :se
         jsr tbchr
         jsr xfch
         ldy wky
         bra :s
:se      jmp xflen
* a character of a text in a formula: only the ones up to 255
xfch     cmp #$80
         bcc :1
         asl
         tax
         lda cvmuni-256,x
         cmp #$0100
         bcs :no
:1       jmp xfb
:no      inc xfbad
         rts
xflen    lda fbl                ; the length: what came after the two bytes
         sec
         sbc fbz
         dec
         dec
         ldx fbz
         sep #$20
         sta fb,x
         rep #$20
         rts

* Lotus's codes: what to do (:acts), with what
xlops    dfb 1,0,2,0,3,0,4,0,5,0,6,0,7,0,0,0
         dfb 12,0,8,$03,8,$04,8,$05,8,$06,8,$07,8,$0B,8,$0E ; 8: - + - * / ^ = <>
         dfb 8,$0A,8,$0C,8,$09,8,$0D,9,XFAND,9,XFOR,10,XFNOT,13,0 ; 10: <= >= < >
         dfb 8,$08,0,0,0,0,0,0,0,0,0,0,0,0,10,XFNA            ; 18: &
         dfb 10,XFERR,10,XFABS,10,XFTRUNC,10,XFSQRT           ; 20
         dfb 10,XFLOG,10,XFLN,10,XFPI,10,XFSIN
         dfb 10,XFCOS,10,XFTAN,10,XFATAN2,10,XFATAN           ; 28
         dfb 10,XFASIN,10,XFACOS,10,XFEXP,10,XFMOD
         dfb 0,0,10,XFISNA,10,XFISERR,10,XFFALSE              ; 30: CHOOSE
         dfb 10,XFTRUE,10,XFRAND,10,XFDATEF,10,XFNOW
         dfb 10,XFPMT,10,XFPV,10,XFFV,10,XFIF                 ; 38
         dfb 10,XFDAY,10,XFMONTH,10,XFYEAR,10,XFROUND
         dfb 10,XFTIME,10,XFHOUR,10,XFMIN,10,XFSEC            ; 40
         dfb 10,XFISNUM,10,XFISTXT,10,XFLEN,10,XFVALUE
         dfb 0,0,0,0,10,XFCHAR,10,XFCODE,0,0,0,0,0,0,0,0      ; 48: FIXED, MID...
         dfb 11,XFSUM,11,XFAVG,11,XFCNTA,11,XFMINF            ; 50
         dfb 11,XFMAX,14,XFVLK,10,XFNPV,11,XFVARP
         dfb 11,XFSTDP,10,XFIRR,14,XFHLK,0,0,0,0,0,0,0,0,0,0  ; 58
         dfb 0,0,0,0,0,0,10,XFCOLS,10,XFROWS,10,XFREPT        ; 60
         dfb 10,XFUPPER,10,XFLOWER,10,XFLEFT,10,XFRIGHT,0,0   ; 66
         dfb 10,XFPROP,0,0,10,XFTRIM,10,XFCLEAN,0,0           ; 6B
         dfb 0,0,10,XFEXACT,0,0,0,0,0,0,0,0,0,0               ; 70
         dfb 10,XFSLN,10,XFSYD                                ; 77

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
xfbad    dw 0
xfhow    dw 0
xffn     dw 0
xfr      dw 0
xfc      dw 0
xfr1     dw 0
xfc1     dw 0
wkdt     dw 0
