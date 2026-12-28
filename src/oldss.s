* AWGS Convert - the spreadsheets of the Apple II's first years: DIF (Data
* Interchange Format), read and written; VisiCalc's sheets, read; Mouse Calc's
* (Version Soft), read and written. What is known of Mouse Calc's file is from
* 6502retro's converter (github.com/6502retro).
* (C) 2026 Michele Di Paola - MIT License
MCHDR    = $883                 ; Mouse Calc: before the cells
MCW      = $2A                  ; there: the columns' widths, twice
MCW2     = $69
MCX      = $A8                  ; and where they are on the screen
MCCOLS   = 62
MCROWS   = 254

* a line of the source -> fxin, a C string; C set: no more
difln    ldy #0
:l       phy
         jsr cvget
         ply
         bcs :eof
         cmp #13
         beq :cr
         cmp #10
         beq :lf
         stz cvcr
         cpy #FXMAX
         bcs :l
         sta fxin,y
         iny
         bra :l
:lf      lda cvcr               ; (of a CR LF)
         stz cvcr
         bne :l
         bra :e
:cr      inc cvcr
:e       lda #0
         sta fxin,y
         clc
         rts
:eof     lda #0
         sta fxin,y
         cpy #1
         lda #0
         rol
         lsr                    ; C clear: something was there
         bcs :e0
         sec
         rts
:e0      clc
         rts
* a cell at xrow, xcol without a style
xwhere   lda xrow
         sta strow
         sta xfrow
         lda xcol
         sta stcol
         sta xfcol
         stz stlen
         stz stover
         stz txn
         lda #1
         sta xfsty
         rts

* ---------------- DIF ----------------
difrd    lda #2                 ; Windows's letters, or the IIgs's
         ldx sfgood+2
         cpx #$0004
         bne :0
         inc
:0       sta cvcs
         stz cvcr
         lda #$FFFF
         sta xrow
         stz xcol
:h       jsr difln              ; the header: three lines each
         bcc *+5
         jmp xsbad
         lda fxin
         cmp #$4144             ; DATA
         php
         jsr difln
         jsr difln
         plp
         bne :h
:l       lda cverr
         bne :r
         jsr difln
         bcs :r
         ldx #fxin              ; what it is, a number
         lda: 0,x
         and #$00FF
         cmp #'-'
         beq :sp
         pha
:c       lda: 0,x
         and #$00FF
         beq :c1
         inx
         cmp #$2C
         bne :c
:c1      jsr xnum
         jsr xwhere
         jsr difln
         inc xcol
         pla
         cmp #'1'
         beq :t
         lda fxin
         cmp #$414E             ; NA
         beq :na
         cmp #$5245             ; ERROR
         beq :er
         cmp #$5254             ; TRUE
         beq :true
         cmp #$4146
         beq :false
         jsr xlnum
         bra :l
:na      ldx #stna
         bra :w
:er      ldx #sterr
         bra :w
:true    ldx #xltrue
         bra :w
:false   ldx #xlfals
:w       jsr tbword
         bra :l
:sp      jsr difln
         lda fxin
         cmp #$4F42             ; BOT
         bne :r
         inc xrow
         stz xcol
         bra :l
:r       rts
:t       ldx #0                 ; a text, mostly in quotes
         stz csvq
         lda fxin
         and #$00FF
         cmp #'"'
         bne :t1
         inc csvq
         inx
:t1      lda fxin,x
         and #$00FF
         beq :te
         inx
         cmp #'"'
         bne :t2
         ldy csvq
         beq :t2
         lda fxin,x
         and #$00FF
         cmp #'"'
         bne :te
         inx
:t2      phx
         jsr tbchr
         jsr tbput
         plx
         bra :t1
:te      lda #1
         jsr tbcell
         brl :l

difwr    jsr tbsigns
         ldx #:h1
         jsr difs
         lda stcols
         jsr difn
         ldx #:h2
         jsr difs
         lda strows
         jsr difn
         ldx #:h3
         jsr difs
         stz ssrow
:row     lda cverr
         bne :end
         lda ssrow
         cmp strows
         bcs :end
         ldx #:bot
         jsr difs
         stz sscol
         lda ssrow
         jsr stfirst
         bcs :eol
:c       lda stcol
         cmp sscol
         beq :f
         bcc :n
         ldx #:none
         jsr difs
         inc sscol
         bra :c
:f       jsr :cell
         inc sscol
:n       jsr stnext
         bcc :c
:eol     lda sscol
         cmp stcols
         bcs :nr
         ldx #:none
         jsr difs
         inc sscol
         bra :eol
:nr      inc ssrow
         bra :row
:end     ldx #:eod
         jmp difs
:cell    lda sttyp
         and #$000F
         cmp #8                 ; (a formula that was kept: what it gives)
         beq :num
         cmp #2
         beq :num
         cmp #9
         beq :ftx
         cmp #5
         bne :tx
         jsr numtx
         bcc :val
:tx      jsr celltx
:txo     lda #250
         jsr txasc
         ldx #:tx1
         jsr difs
         ldx #0
:t       cpx txn
         bcs :te
         lda txt,x
         and #$00FF
         phx
         cmp #'"'
         bne :t1
         jsr cvput
         lda #'"'
:t1      jsr cvput
         plx
         inx
         bra :t
:te      ldx #:tx2
         jmp difs
:ftx     lda #1
         sta fxmode
         jsr xsform
         bra :txo
:num     jsr cellnb
         lda nbval+6
         and #$7FF0
         cmp #$7FF0
         bne :val
         ldx #:na
         lda nbval+2
         and #$00FF
         cmp #$2A
         beq :o
         ldx #:er
:o       jmp difs
:val     ldx #:n1
         jsr difs
         jsr numout
         jsr txput
         ldx #:n2
         jmp difs
:h1      asc 'TABLE',0D,'0,1',0D,'""',0D,'VECTORS',0D,'0,',00
:h2      asc 0D,'""',0D,'TUPLES',0D,'0,',00
:h3      asc 0D,'""',0D,'DATA',0D,'0,0',0D,'""',0D,00
:bot     asc '-1,0',0D,'BOT',0D,00
:eod     asc '-1,0',0D,'EOD',0D,00
:none    asc '1,0',0D,'""',0D,00
:tx1     asc '1,0',0D,'"',00
:tx2     asc '"',0D,00
:n1      asc '0,',00
:n2      asc 0D,'V',0D,00
:na      asc '0,0',0D,'NA',0D,00
:er      asc '0,0',0D,'ERROR',0D,00
* the C string at X / the number A
difs     lda: 0,x
         and #$00FF
         beq :r
         phx
         jsr cvput
         plx
         inx
         bra difs
:r       rts
difn     jsr i2du
         jsr numout
         jmp txput

* ---------------- VisiCalc ----------------
* the file is what one would type: >A1:"TEXT, >B2:/F$+A1*3, /GC9...
vcrd     lda #9
         sta vcgw
         lda #'G'
         sta vcgf
         stz cvcr
:l       lda cverr
         bne :r
         jsr difln
         bcs :r
         ldx #0                 ; (DOS 3.3 had bit 7 in its texts)
:m       lda fxin,x
         and #$007F
         sep #$20
         sta fxin,x
         rep #$20
         beq :m1
         inx
         bra :m
:m1      lda fxin
         and #$00FF
         cmp #'>'
         beq :cell
         cmp #'/'
         bne :l
         lda fxin+1             ; /GC12: the columns; /GF$: the numbers
         cmp #$4347
         bne :g1
         ldx #fxin+3
         jsr xint
         sta vcgw
         bra :l
:g1      cmp #$4647
         bne :l
         lda fxin+3
         and #$00FF
         sta vcgf
         bra :l
:r       ldx #0
         lda vcgw
         sep #$20
:w       sta wkcw,x
         inx
         cpx #255
         bcc :w
         rep #$20
         rts
:cell    ldx #fxin+1
         jsr fxcell
         bcs :l
         lda: 0,x
         and #$00FF
         cmp #':'
         bne :l
         inx
         lda xfr
         sta xrow
         lda xfc
         and #$00FF
         sta xcol
         phx
         jsr xwhere
         plx
         stz fxhas
         stz stlen
         lda vcgf
         sta vcf
:o       lda: 0,x
         and #$00FF
         beq :ll
         cmp #'/'
         bne :val
         lda: 1,x
         and #$00FF
         cmp #'F'               ; how it is shown
         bne :rep
         lda: 2,x
         and #$00FF
         beq :ll
         sta vcf
         inx
         inx
         inx
         bra :o
:rep     cmp #'-'               ; a character all along
         bne :ll
         lda: 2,x
         and #$00FF
         beq :ll
         sta stdat
         lda #1
         sta stlen
         lda #7
         jsr tbcell
:ll      brl :l
:val     ldy #0
:f       lda vcfs,y             ; its style
         and #$00FF
         beq :f1
         cmp vcf
         beq :f2
         iny
         iny
         iny
         bra :f
:f1      ldy #0
:f2      lda vcfs+1,y
         sta xfsty
         lda: 0,x
         and #$00FF
         cmp #'"'
         beq :lab
         cmp #'A'               ; +A1, (, @SUM, 12, .5, -3, #
         bcs :txt
         cmp #'!'
         beq :txt
         bra :num
:lab     inx
:txt     jsr xtotxt
         lda txn
         beq :ll
         lda xfsty
         and #$0700
         ora #1
         sta xfsty
         jsr xltxt
         brl :l
:num     phx
         jsr xnum
         bcs :fm
         lda: 0,x               ; only a number
         and #$00FF
         bne :fm
         plx
         jsr xlnum
         brl :l
:fm      plx
         ldy #0
:c       lda: 0,x
         sta fxin,y
         and #$00FF
         beq :c1
         inx
         iny
         bra :c
:c1      stz xcnv               ; what it gives is not in the file
         ldx #6
:z       stz xfval,x
         dex
         dex
         bpl :z
         jsr xfor2
         brl :l
vcfs     dfb 'G',1,0,'D',1,0,'I',2,0,'$',$22,0,'L',1,1,'R',1,3,'*',1,0,0
* a formula of these programs, in fxin: the cell
xfor2    lda #1
         sta fxhas
         inc
         sta fxmode
         stz fxok
         jsr fxparse
         bcs :1
         inc fxok
:1       jmp xcput

* ---------------- Mouse Calc ----------------
mcrd     stz xrow               ; the header: only the widths
:h       jsr cvget
         bcs :bad
         ldx xrow
         inx
         stx xrow
         cpx #MCHDR
         bcs :he
         cpx #MCW+1
         bcc :h
         cpx #MCW+MCCOLS+1
         bcs :h
         sep #$20
         cmp #$FF
         beq :d
         cmp #0
         bne :w
:d       lda #11
:w       sta wkcw-MCW-1,x
         rep #$20
         bra :h
:bad     jmp xsbad
:he      jsr cvget              ; how many rows, columns
         jsr cvget
:l       lda cverr
         beq *+5
         jmp :r
         jsr cvget
         bcc *+5
         jmp :r
         dec
         sta xrow
         jsr cvget
         bcs :bad
         dec
         and #$00FF
         sta xcol
         jsr cvget
         bcs :bad
         sta mct
         ldy #0
:b       phy                    ; up to $FF
         jsr cvget
         ply
         bcs :bad
         cmp #$FF
         beq :be
         cpy #255
         bcs :b
         sep #$20
         sta mcb,y
         rep #$20
         iny
         bra :b
:be      sta mcb,y
         sty mcn
         lda xrow
         bmi :l
         jsr xwhere
         lda mct
         and #$000F
         asl
         tay
         lda mcfs,y
         sta xfsty
         lda mct
         bit #$0080
         bne :num
         ldx #0                 ; a text
:t       cpx mcn
         bcs :te
         lda mcb,x
         and #$007F
         phx
         jsr txadd
         plx
         inx
         bra :t
:te      lda txn
         bne *+5
         jmp :l
         cmp #251
         bcc :t1
         lda #250
         sta txn
:t1      lda mct
         and #$000F
         cmp #1
         bne :t2
         lda txn                ; one character, repeated
         cmp #1
         bne :t2
         sta stlen
         lda txt
         sta stdat
         lda #7
         jsr tbcell
         brl :l
:t2      jsr xltxt
         brl :l
:r       rts
:num     ldx #0
         jsr mcval
         lda mct
         bit #$0040
         beq :n1
         lda mcb,x
         and #$00FF
         cmp #$FE
         beq :fm
:n1      lda xfval+6
         cmp #$FFFF
         beq :sp
         jsr xlfv
         jsr xlnum
         brl :l
:sp      lda xfval+2
         ldx xfval
         cpx #1
         beq :sp1
         jsr xlerrv
         brl :l
:sp1     jsr xcbool
         brl :l
:fm      inx
         jsr mctext
         lda #1
         sta xcnv
         jsr xfor2
         brl :l
* how its formats look
mcfs     dw 1,1,$02,$0101,$0301,$24,$03,$04,$23,$12,$22,$32,$42,$52,$62,$0201
* the number at mcb + X -> fxin (.1234E6), X after it; Y: the next one there
mcdig    lda mcb,x
         and #$00FF
         sta mce
         inx
         lda #'.'
         jsr mcput
         stz mcz
:l       cpx mcn
         bcs :e
         lda mcb,x
         and #$00FF
         cmp #$9A
         bcs :e
         inx
         inc mcz
         pha
         lsr
         lsr
         lsr
         lsr
         ora #'0'
         jsr mcput
         pla
         and #$000F
         ora #'0'
         jsr mcput
         bra :l
:e       lda mcz
         bne :1
         lda #'0'
         jsr mcput
:1       lda #'E'
         jsr mcput
         lda mce
         and #$003F
         asl
         sec
         sbc #$3E
         bcs :2
         eor #$FFFF
         inc
         pha
         lda #'-'
         jsr mcput
         pla
:2       phx
         phy
         dec                    ; (0: no digits, that is 0)
         bmi :30
         jsr i2d1
         ply
:3       lda: 0,x
         and #$00FF
         beq :4
         jsr mcput
         inx
         bra :3
:4       plx
         rts
:30      ply
         bra :4
mcput    cpy #FXMAX
         bcs :r
         sta fxin,y             ; (and a 0)
         iny
:r       rts
* what is at mcb + X -> xfval, X after it
mcval    stz xfval
         stz xfval+2
         stz xfval+4
         stz xfval+6
         cpx mcn
         bcs :r
         lda mcb,x
         and #$00FF
         cmp #$80
         beq :sp
         ldy #0
         jsr mcdig
         phx
         ldx #fxin
         jsr xnum
         lda mce
         and #$0040
         beq :p
         lda nbval+6            ; (not -0)
         beq :p
         ora #$8000
         sta nbval+6
:p       ldx #6
:c       lda nbval,x
         sta xfval,x
         dex
         dex
         bpl :c
         plx
:r       rts
:sp      jsr mcspec
         lda #$FFFF
         sta xfval+6
         tya
         cmp #2
         bcs :b
         ldy #$0F
         lsr
         bcc :s1
         ldy #$2A
:s1      sty xfval+2
         lda #2
         sta xfval
         rts
:b       sbc #3                 ; 3 false, 4 true
         sta xfval+2
         lda #1
         sta xfval
         rts
* $80 at mcb + X and what may follow -> Y, X after it
mcspec   inx
         ldy #0
         cpx mcn
         bcs :r
         lda mcb,x
         and #$00FF
         cmp #5
         bcs :r
         tay
         inx
:r       rts
* the formula at mcb + X -> fxin, as one would type it
mctext   ldy #0
:l       cpx mcn
         bcs :r
         lda mcb,x
         and #$00FF
         cmp #$80
         bcs :1
         jsr mcdig
         bra :l
:r       lda #0
         sta fxin,y
         rts
:1       bne :2
         phy
         jsr mcspec
         tya
         ply
         clc
         adc #$F0               ; (after the others in mctok)
         bra :tk
:2       cmp #$C0
         bcs :t
         and #$003F             ; a cell: its column, its row
         dec
         phx
         stz fol
         jsr fpcol
         ldx #0
:c       lda fo,x
         and #$00FF
         jsr mcput
         inx
         cpx fol
         bcc :c
         plx
         phx
         phy
         lda mcb+1,x
         and #$00FF
         dec
         jsr i2d1
         ply
:w       lda: 0,x
         and #$00FF
         beq :w1
         jsr mcput
         inx
         bra :w
:w1      plx
         inx
         inx
         brl :l
:t       inx
:tk      phx
         ldx #0                 ; what it is called
         pha
:f       lda mctok,x
         and #$00FF
         beq :f0
         cmp 1,s
         beq :fy
:f1      inx
         lda mctok,x
         and #$00FF
         bne :f1
         inx
         bra :f
:f0      lda #'?'               ; (not known: the parser stops there)
         jsr mcput
         bra :fe
:fy      inx
         lda mctok,x
         and #$00FF
         beq :fe
         jsr mcput
         bra :fy
:fe      pla
         plx
         brl :l
mctok    dfb $C1
         asc 'SUM',00
         dfb $C2
         asc 'MIN',00
         dfb $C3
         asc 'MAX',00
         dfb $C4
         asc 'COUNT',00
         dfb $C5
         asc 'AVERAGE',00
         dfb $C6
         asc 'ABS',00
         dfb $C7
         asc 'INT',00
         dfb $CA
         asc 'CHOOSE',00
         dfb $CB
         asc 'LOOKUP',00
         dfb $CC
         asc 'NOT',00
         dfb $CD
         asc 'AND',00
         dfb $CE
         asc 'OR',00
         dfb $CF
         asc 'IF',00
         dfb $D0
         asc 'SQRT',00
         dfb $D1
         asc 'EXP',00
         dfb $D2
         asc 'LOG10',00
         dfb $D3
         asc 'LN',00
         dfb $D5
         asc 'ROUND',00
         dfb $D6
         asc 'ROW',00
         dfb $D7
         asc 'COLUMN',00
         dfb $D8
         asc 'ERROR',00
         dfb $D9
         asc 'NA',00
         dfb $DA
         asc 'TRUE',00
         dfb $DB
         asc 'FALSE',00
         dfb $E0
         asc '+',00
         dfb $E1
         asc '-',00
         dfb $E2
         asc '*',00
         dfb $E3
         asc '/',00
         dfb $E4
         asc '<',00
         dfb $E5
         asc '=',00
         dfb $E6
         asc '>',00
         dfb $E7
         asc '<=',00
         dfb $E8
         asc '>=',00
         dfb $E9
         asc '<>',00
         dfb $EA
         asc '^',00
         dfb $EB
         asc ';',00
         dfb $EC
         asc '...',00
         dfb $ED
         asc '(',00
         dfb $EE
         asc ')',00
         dfb $F0
         asc 'ERROR',00
         dfb $F1
         asc 'NA',00
         dfb $F3
         asc 'FALSE',00
         dfb $F4
         asc 'TRUE',00
         dfb 0

* writing: the header first
mcwr     jsr tbsigns
         jsr tbwid
         ldx #mchdr             ; (its usual contents are packed: PackBits)
         ldy #0
:u       lda: 0,x
         and #$00FF
         inx
         cmp #$80
         beq :ue
         bcs :ur
         inc
         sta mcn
:u1      sep #$20
         lda: 0,x
         sta cfbuf,y
         rep #$20
         inx
         iny
         dec mcn
         bne :u1
         bra :u
:ur      eor #$00FF             ; 257 - A times
         inc
         inc
         sta mcn
         sep #$20
:u2      lda: 0,x
         sta cfbuf,y
         iny
         rep #$20
         dec mcn
         sep #$20
         bne :u2
         rep #$20
         inx
         bra :u
:ue      ldx #0                 ; the widths, where the first columns are
         lda #3
         sta mce
:w       cpx stcols
         bcs :we
         cpx #MCCOLS
         bcs :we
         lda wkcw,x
         and #$00FF
         cmp #70
         bcc :w1
         lda #70
:w1      sta mcz
         cmp #11
         bne :w2
         lda #$FF
:w2      sep #$20
         sta cfbuf+MCW,x
         sta cfbuf+MCW2,x
         rep #$20
         lda mce
         clc
         adc mcz
         cmp #$50
         bcs :wx
         pha
         lda mce
         sep #$20
         sta cfbuf+MCX,x
         rep #$20
         pla
         sta mce
         bra :wn
:wx      lda #$7000             ; (no more on the screen)
         sta mce
:wn      inx
         bra :w
:we      ldx #cfbuf
         ldy #MCHDR
         jsr bput
         lda strows
         cmp #MCROWS
         bcc :r1
         lda #MCROWS
:r1      sta mcr
         jsr :one
         lda stcols
         cmp #MCCOLS
         bcc :c1
         lda #MCCOLS
:c1      sta mcc
         jsr :one
         stz ssrow              ; what is out of its reach is counted
:o       lda ssrow
         cmp strows
         bcs :oe
         jsr stfirst
         bcs :on
:o1      lda ssrow
         cmp #MCROWS
         bcs :o2
         lda stcol
         cmp #MCCOLS
         bcc :o3
:o2      inc cvcut
:o3      jsr stnext
         bcc :o1
:on      inc ssrow
         bra :o
:oe      ldy #0                 ; the first cell of each row
:p       lda [STH],y
         sta mcp,y
         iny
         iny
         cpy #MCROWS*4
         bcc :p
         stz sscol              ; column by column
:col     lda sscol
         cmp mcc
         bcs :r
         stz ssrow
:row     lda cverr
         bne :r
         lda ssrow
         cmp mcr
         bcs :nc
         asl
         asl
         tax
         lda mcp,x
         sta STQ
         lda mcp+2,x
         sta STQ+2
         jsr stn1
:chk     bcs :none
         lda stcol
         cmp sscol
         beq :cell
         bcs :nr
         jsr stnext             ; (two in the same place)
         bra :chk
:none    lda ssrow
         asl
         asl
         tax
         stz mcp,x
         stz mcp+2,x
         bra :nr
:cell    lda ssrow              ; the next one of this row
         asl
         asl
         tax
         lda [STP]
         sta mcp,x
         ldy #2
         lda [STP],y
         sta mcp+2,x
         jsr mccell
:nr      inc ssrow
         bra :row
:nc      inc sscol
         bra :col
:r       rts
:one     cmp #0
         bne :one1
         inc
:one1    jmp cvput
mccell   lda ssrow
         inc
         jsr cvput
         lda sscol
         inc
         jsr cvput
         jsr xkind
         pha
         jsr :fmt
         pla
         bne *+5
         jmp :num
         dec
         bne *+5
         jmp :txt
         lda #3
         sta fxmode
         jsr xsform
         bcs :val
         lda xsv
         cmp #1
         beq :val0              ; (formulas give only numbers there)
         lda fol
         cmp #200
         bcs :val0
         ldx #0
:k       lda fo,x               ; (fo is used for the number too)
         sta txc,x
         inx
         inx
         cpx fol
         bcc :k
         lda fol
         sta mcn
         lda mcf
         ora #$00C0
         jsr cvput
         jsr :value
         lda #$FE
         jsr cvput
         lda txc                ; it begins with a sign or a (
         and #$00FF
         cmp #$E0
         beq :s
         cmp #$E1
         beq :s
         cmp #$ED
         beq :s
         lda #$E0
         jsr cvput
:s       ldx #0
:s1      lda txc,x
         phx
         jsr cvput
         plx
         inx
         cpx mcn
         bcc :s1
         bra :end
:val0    inc cvform
:val     lda xsv
         cmp #1
         beq :tx1
         bra :n1
:num     lda xlxf
         cmp #9
         beq :date
         stz xsv
:n1      lda mcf
         ora #$0080
         jsr cvput
         jsr :value
:end     lda #$FF
         jmp cvput
:date    jsr cellday
         stz mcf
         bcs :num0
         bra :tx1
:num0    stz xsv
         bra :n1
:txt     jsr celltx
:tx1     lda #250
         jsr txasc
         lda mcf
         jsr cvput
         ldx #0
:t       cpx txn
         bcs :end
         lda txt,x
         ora #$0080
         phx
         jsr cvput
         plx
         inx
         bra :t
:value   lda xsv
         bne :err
         jsr mcbcd
         bcs :big
         ldx #0
:v       cpx fol
         bcs :vr
         lda fo,x
         phx
         jsr cvput
         plx
         inx
         bra :v
:vr      rts
:err     lda nbval+2
         and #$00FF
         cmp #$2A
         bne :big
         lda #$80
         jsr cvput
         lda #1
         jmp cvput
:big     lda #$80
         jmp cvput
* xlxf -> mcf, its format
:fmt     ldx xlxf
         cpx #10
         bcs :f1
         lda :fs,x
         bra :f9
:f1      txa
         sec
         sbc #10
         jsr xsgrp
         ldx ztd
         cpy #2
         beq :fd
         cpy #4
         beq :fc
         cpy #8
         beq :f0
         cpy #6                 ; per cent: two decimals more
         bne :ff
         inx
         inx
:ff      cpx #7
         bcc :ff1
         ldx #6
:ff1     lda :fx,x
         bra :f9
:fd      lda #6                 ; $
         cpx #0
         beq :f9
         lda #8
         bra :f9
:fc      lda #7
         cpx #0
         beq :f9
         lda #5
         bra :f9
:f0      lda #0
:f9      and #$00FF
         sta mcf
         rts
:fs      dfb 0,3,15,4,0,3,15,4,1,0,0
:fx      dfb 2,9,10,11,12,13,14,14
mcbcd    stz fol
         tsc
         sta fxs
         jsr fpbcd
         clc
         rts

vcgw     dw 0
vcgf     dw 0
vcf      dw 0
mct      dw 0
mcn      dw 0
mce      dw 0
mcz      dw 0
mcr      dw 0
mcc      dw 0
mcf      dw 0
mcb      ds 260
