* AWGS Convert - formulas as Excel has them, in reverse Polish: made from
* Lotus's here, from AppleWorks GS's in awgs.s. The cell store keeps them so,
* for an Excel workbook (excel.s) or an AppleWorks GS spreadsheet (gsswr.s).
* (C) 2026 Michele Di Paola - MIT License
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

         DO TBL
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
         FIN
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
         DO TBL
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
         FIN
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

         DO TBL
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
         FIN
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

         DO TBL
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

         FIN
* ---- data ----
xfbad    dw 0
xfhow    dw 0
xffn     dw 0
xfr      dw 0
xfc      dw 0
xfr1     dw 0
xfc1     dw 0
wkdt     dw 0
