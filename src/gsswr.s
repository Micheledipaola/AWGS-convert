* AWGS Convert - AppleWorks GS spreadsheets, writing (docs/awgs-ss.md has the
* format). The cells are records one after the other. A formula is kept as it
* is typed, in tokens, but every operator has a token too where its second
* operand ends. Here it is made from Excel's, that are in reverse Polish: the
* operands are in fb one after the other, as for AppleWorks (tables.s), and an
* operator goes between the last two.
* (C) 2026 Michele Di Paola - MIT License
GSROWS   = 9999
GSPT     = 1024                 ; in cfbuf: Excel's tokens
GSRF     = 1536                 ; the cells that the formula uses
GSCN     = 2048                 ; its constants
GSRFMAX  = 400
GSCNMAX  = 700
GSCELLS  = $42C                 ; in the file: where rows, columns, cells are

gsswr    jsr tbsigns
         lda strows             ; the cells of the rows after the last
         cmp #GSROWS+1
         bcc :r1
         lda #GSROWS
:r2      sta ssrow
         jsr stfirst
         bcs :r4
:r3      inc cvcut
         jsr stnext
         bcc :r3
:r4      lda ssrow
         inc
         cmp strows
         bcc :r2
         lda #GSROWS
         sta strows
:r1      jsr tbwid
         ldx #gshead
         ldy #$162
         jsr bput
         ldx #4
         jsr zput
         lda #$2C0              ; the columns' widths, from the second byte, in
         jsr wput               ; 4 dots (a character is 8)
         lda #0
         jsr cvput
         ldx #0
:w       phx
         lda #0
         cpx stcols
         bcs :w1
         lda wkcw,x
         and #$00FF
         asl
:w1      jsr cvput
         plx
         inx
         cpx #255
         bcc :w
         ldx #$2C0-256+4
         jsr zput
         lda strows
         jsr wput
         lda stcols
         jsr wput
         ldx #4                 ; (how long: later)
         jsr zput
         stz ssrow
:row     lda cverr
         beq *+3
         rts
         lda ssrow
         cmp strows
         bcs :end
         jsr stfirst
         bcs :rn
:c       jsr gsscel
         jsr stnext
         bcc :c
:rn      inc ssrow
         bra :row
:end     jsr cfwhere
         lda cfpos
         sec
         sbc #GSCELLS
         sta gsleft
         lda cfpos+2
         sbc #0
         sta gsleft+2
         ldx #4
         jsr zput
         lda #GSCELLS+4         ; what was left for later
         ldx #0
         jsr cfseek
         ldx #gsleft
         jsr lput
         lda gsleft
         clc
         adc #$50+$2C0
         sta gsleft
         bcc :e1
         inc gsleft+2
:e1      lda #$11C
         ldx #0
         jsr cfseek
         ldx #gsleft
         jsr lput
         lda #$150
         ldx #0
         jsr cfseek
         lda strows
         jsr wput
         lda stcols
         jmp wput

* ---- a cell ----
gsscel   stz gsfl
         lda #2
         sta gsfl+2
         lda sttyp
         and #$000F
         cmp #2
         beq :num
         cmp #5
         beq :may
         cmp #7
         beq :rep
         cmp #8
         bcs :fm
:text    jsr celltx
:label   jsr gslabf
:lab1    jsr gsrec              ; no value, then the text
         lda #0
         jsr gsput
         jsr gstxt
         bra :done
:rep     ldy #8                 ; a character all along the cell
         lda [STP],y
         and #$00FF
         sta wkw
         stz txn
         ldx stcol
         lda wkcw,x
         and #$00FF
         sta wkn
:rp      lda wkw
         jsr txadd
         dec wkn
         bne :rp
         bra :lab1
:may     jsr numtx
         bcs :text
         bra :n1
:num     jsr cellnb
:n0      jsr gsnfl
:n1      lda #$2000
         tsb gsfl
         jsr gsrec
         jsr gsval
:done    lda ssp                ; an odd length, always
         lsr
         bcs :odd
         lda #0
         jsr gsput
:odd     lda ssp
         sta cfbuf+4
         ldx #cfbuf
         ldy ssp
         jmp bput

:fm      jsr gsfrm              ; a formula
         bcc :fy
         inc cvform             ; its value alone
         lda sttyp
         and #$000F
         cmp #9
         beq :ft
         jsr cellnb
         lda nbval+6
         cmp #$FFFF
         bne :n0
         ldx #stna              ; an error: a word
         lda nbval+2
         and #$00FF
         cmp #$2A
         beq :w
         ldx #sterr
:w       stz txn
:w1      lda: 0,x
         and #$00FF
         beq :w2
         phx
         jsr txadd
         plx
         inx
         bra :w1
:w2      brl :lab1
:ft      jsr gsctx
         lda txn
         beq :fr
         brl :lab1
:fr      rts
:fy      ldy #8
         lda [STP],y
         bpl *+5
         inc cvnov
         lda sttyp
         and #$000F
         cmp #9
         beq :fyt
         jsr cellnb
         jsr gsnfl
         lda #$6000
         ldx nbval+6
         cpx #$FFFF
         bne :fy1
         lda nbval+2            ; not available, or an error
         and #$00FF
         stz nbval
         stz nbval+2
         stz nbval+4
         stz nbval+6
         cmp #$07               ; (1/0 is infinite here)
         beq :inf
         cmp #$2A
         beq :na
         lda #$6030
         bra :fy1
:inf     lda #$7FF0
         sta nbval+6
         lda #$6000
         bra :fy1
:na      lda #$6020
:fy1     tsb gsfl
         jsr gsrec
         jsr gsval
         bra :fy2
:fyt     lda #$4000
         tsb gsfl
         jsr gsctx
         jsr gsrec
         jsr gstxt
:fy2     lda gsrn               ; where the code is, the constants
         clc
         adc #4
         pha
         adc gscn
         jsr gspw
         pla
         jsr gspw
         ldx #0
:c1      cpx gsrn
         bcs :c2
         lda cfbuf+GSRF,x
         phx
         jsr gsput
         plx
         inx
         bra :c1
:c2      ldx #0
:c3      cpx gscn
         bcs :c4
         lda cfbuf+GSCN,x
         phx
         jsr gsput
         plx
         inx
         bra :c3
:c4      ldx #0
:c5      cpx fbl
         bcs :c6
         lda fb,x
         phx
         jsr gsput
         plx
         inx
         bra :c5
:c6      lda #0
         jsr gsput
         jmp :done

* the record's start: row, column, length (later), flags
gsrec    lda ssrow
         inc
         sta cfbuf
         lda stcol
         inc
         sta cfbuf+2
         lda gsfl
         sta cfbuf+6
         lda gsfl+2
         sta cfbuf+8
         lda #10
         sta ssp
         rts
gspw     pha
         jsr gsput
         pla
         xba
gsput    ldx ssp
         sep #$20
         sta cfbuf,x
         rep #$20
         inc ssp
         rts
* txt, its length first
gstxt    lda txn
         jsr gsput
         ldx #0
:l       cpx txn
         bcs :r
         lda txt,x
         phx
         jsr gsput
         plx
         inx
         bra :l
:r       rts
* the number in nbval, extended
gsval    lda #10
         jsr gsput
         jsr gsd2x
         ldx #0
:l       lda gsext,x
         phx
         jsr gspw
         plx
         inx
         inx
         cpx #10
         bcc :l
         rts
gsd2x    lda pbank
         pha
         pea nbval
         lda pbank
         pha
         pea gsext
         pea $010E              ; FD2X
         TOOL $090A
         rts
* the text of a formula's cell -> txt
gsctx    stz txn
         ldy #8
         lda [STP],y
         and #$00FF
         sta wkn
:l       lda wkn
         beq :r
         dec wkn
         iny
         lda [STP],y
         phy
         jsr txadd
         ply
         bra :l
:r       rts
* the flags of a text: its alignment, bold (the fields' names too)
gslabf   lda sttyp
         lsr
         lsr
         lsr
         lsr
         and #7
         tax
         lda :al,x
         and #$00FF
         sta gsfl
         lda sttyp
         bit #$0080
         bne :b
         lda ssrow
         bne :r
         lda cvfrom
         cmp #8
         beq :b
         cmp #10
         bne :r
:b       lda #8
         tsb gsfl
:r       rts
:al      dfb 0,0,0,1,2,0,0,0
* the flags of a number, from the cell's
gsnfl    ldy #8
         lda [STP],y
         sta wkw
         and #7
         asl
         tax
         lda :t,x
         sta gsfl
         beq :r
         lda wkw
         xba
         and #7
         sta gsfl+2
:r       rts
:t       dw 0,0,$0040,$0400,$0840,$1000,0,$0080

* ---------------- a formula: Excel's -> ours ----------------
* the current cell's -> fb, the cells at GSRF (gsrn long), the constants at
* GSCN (gscn long). C set: something that is not there in AppleWorks GS
gsfrm    ldy #18                ; the tokens: after the double, the text
         lda sttyp
         and #$000F
         cmp #9
         bne :1
         ldy #8
         lda [STP],y
         and #$00FF
         clc
         adc #9
         tay
:1       lda stlen
         clc
         adc #8
         sta wkn
         ldx #0
:c       cpy wkn
         bcs :cd
         lda [STP],y
         sep #$20
         sta cfbuf+GSPT,x
         rep #$20
         inx
         iny
         bra :c
:cd      stx gspe
         stz gspi
         stz fbl
         stz fbn
         stz gsrn
         stz gscn
         stz xfbad
         lda #'.'
         sta tbodec
:l       lda gspi
         cmp gspe
         bcs :end
         jsr gstok
         cmp #$0040             ; the class of its value does not matter
         bcc :k
         cmp #$0060
         bcc :k0
         sbc #$0020
:k0      sec
         sbc #$0020
:k       asl
         tax
         lda gskin,x
         and #$00FF
         beq :no
         pha
         lda gskin+1,x
         and #$00FF
         sta fbt
         pla
         asl
         tax
         stz gsty
         jsr (:acts,x)
         lda xfbad
         bne :no
         ldx fbn                ; is the last operand a text?
         lda gsty
         cmp #2                 ; (as it was)
         beq :ty
         sep #$20
         sta gstys-1,x
         rep #$20
:ty
         lda fbn                ; room for more?
         cmp #20
         bcs :no
         lda fbl
         cmp #230
         bcs :no
         lda gsrn
         cmp #GSRFMAX
         bcs :no
         lda gscn
         cmp #GSCNMAX
         bcc :l
:no      sec
         rts
:end     bne :no
         lda fbn
         cmp #1
         bne :no
         jsr gsnorg
         lda xfbad
         bne :no
         clc
         rts
:acts    dw 0,gsbin,gscat,gsnop,gsneg,gspct,gspar,gsstr,gsattr,gserr,gsbool
         dw gsint,gsdbl,gsfix,gsvar,gsrefx,gsarea
* the next byte, word
gstok    ldx gspi
         inc gspi
         lda cfbuf+GSPT,x
         and #$00FF
         rts
gstow    ldx gspi
         inc gspi
         inc gspi
         lda cfbuf+GSPT,x
         rts
gsnop    lda #2
         sta gsty
         rts
gsbad    inc xfbad
         rts
* what each token is: which of :acts, with what (operators: which of gsopt)
gskin    dfb 0,0,0,0,0,0,1,0,1,1,1,2,1,3,1,4          ; 00: exp tbl + - * / ^
         dfb 2,0,1,5,1,6,1,7,1,8,1,9,1,10,0,0         ; 08: & < <= = >= > <>
         dfb 0,0,0,0,3,0,4,0,5,0,6,0,0,0,7,0          ; 10: + - % ( ) text
         dfb 0,0,8,0,0,0,0,0,9,0,10,0,11,0,12,0       ; 18: attributes, constants
         dfb 0,0,13,0,14,0,0,0,15,0,16,0,0,0,0,0      ; 20: functions, cells
         dfb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
         dfb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
         dfb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
gsopt    dfb $65,5,$67,5,$64,6,$69,6,$61,7           ; the operator, how strong
         dfb $6E,3,$6D,3,$66,3,$6C,3,$6B,3,$68,3

* no ranges among the last A operands: where a formula wants one cell, Excel
* takes the one of the range that is in its row or column
gsnorg   sta cvnb
         lda fbn
         sec
         sbc cvnb
         tax
:l       cpx fbn
         bcs :r
         lda gstys,x
         and #$00FF
         cmp #3
         beq :b
         inx
         bra :l
:b       inc xfbad
:r       rts
* operand X must be at least A strong, or it gets parentheses
gsneed   sta cvnb
         lda fbp,x
         and #$00FF
         cmp cvnb
         bcs :r
         jmp fbwrap
:r       rts
* the last operand is A strong
gslev    ldx fbn
         sep #$20
         sta fbp-1,x
         rep #$20
         rts
gsbin    lda fbn
         cmp #2
         bcs *+5
         jmp gsbad
         lda #2
         jsr gsnorg
         lda fbt
         asl
         tax
         lda gsopt+1,x
         and #$00FF
         sta fbe
         lda gsopt,x
         and #$00FF
         sta fbq
         ldx fbn                ; the second one: stronger
         dex
         lda fbe
         inc
         jsr gsneed
         ldx fbn
         dex
         dex
         lda fbe
         cmp #7                 ; (powers: always clear)
         bne :1
         lda #9
:1       jsr gsneed
         ldx fbn
         dex
         lda fbq
         jsr fbins
         lda #$5E
         jsr fbadd
         dec fbn
         lda fbe
         jmp gslev
gscat    lda fbn                ; a & b: Concat(a,b)
         cmp #2
         bcc gsbad1
         lda #2
         sta fba
         lda #$3A
         stz fbt
         jmp gscall
gsbad1   jmp gsbad
gsneg    ldx fbn
         beq gsbad1
         dex
         lda fbp,x
         and #$00FF
         cmp #8                 ; -(-a)
         beq :un
         lda #1
         jsr gsnorg
         ldx fbn
         dex
         lda #9
         jsr gsneed
         ldx fbn
         dex
         lda #$6A
         jsr fbins
         lda #$5E
         jsr fbadd
         lda #8
         jmp gslev
:un      lda fbs,x
         and #$00FF
         tax
         sep #$20
:u       lda fb+1,x
         sta fb,x
         inx
         cpx fbl
         bcc :u
         rep #$20
         dec fbl
         dec fbl
         lda #9
         jmp gslev
gspct    ldx fbn                ; a%: a/100
         beq gsbad1
         lda #1
         jsr gsnorg
         ldx fbn
         dex
         lda #6
         jsr gsneed
         lda #$69
         jsr fbadd
         lda #100
         jsr i2du
         jsr gsconst
         lda #$5E
         jsr fbadd
         lda #6
         jmp gslev
gspar    jsr gsnop
         ldx fbn
         bne *+5
         jmp gsbad1
         dex
         jmp fbwrap

* ---- constants ----
gscadd   ldx gscn
         sep #$20
         sta cfbuf+GSCN,x
         rep #$20
         inc gscn
         rts
gsint    jsr gstow
         jsr i2du
         bra gsnum
gsdbl    ldy #0
:l       phy
         jsr gstow
         ply
         sta nbval,y
         iny
         iny
         cpy #8
         bcc :l
gsnum    jsr fbopen
         lda nbval+6            ; without its sign
         bpl gsconst
         and #$7FFF
         sta nbval+6
         jsr gsconst
         jmp gsneg
gsconst  lda #$02               ; the number in nbval: the token, where it is
         jsr fbadd
         jsr gsaddr
         jsr gsd2x
         ldx #0
:l       lda gsext,x
         phx
         jsr gscadd
         plx
         inx
         cpx #10
         bcc :l
         jsr numout             ; and as it would be typed
gsctxt   lda txn
         jsr gscadd
         ldx #0
:l       cpx txn
         bcs :r
         lda txt,x
         phx
         jsr gscadd
         plx
         inx
         bra :l
:r       rts
gsaddr   lda gscn
gsaddw   pha
         jsr fbadd
         pla
         xba
         jmp fbadd
gsstr    jsr gstok              ; a text: 1 or 2 bytes for each character
         sta wkn
         jsr gstok
         and #1
         sta wkw
         stz txn
:l       lda wkn
         beq :e
         dec wkn
         lda wkw
         beq :1
         jsr gstow
         bra :2
:1       jsr gstok
:2       jsr cvunic
         bcs :l
         jsr txadd
         bra :l
:e       inc gsty
         jsr fbopen
         lda #$09
         jsr fbadd
         jsr gsaddr
         bra gsctxt
gsbool   jsr gstok
         tax
         lda #$2F
         cpx #0
         beq gszero
         lda #$39
gszero   pha                    ; a function without arguments
         jsr fbopen
         pla
         jmp fbadd
gserr    jsr gstok
         tax
         lda #$48
         cpx #$2A
         bne gszero
         lda #$4A
         bra gszero

* ---- cells ----
* what the cell at gsr1, gsc1 is: 0 a number, 1 a text or nothing, 2 a date
gsfind   lda gsr1
         cmp strows
         bcs :t
         asl
         asl
         tay
         lda [STH],y
         tax
         iny
         iny
         lda [STH],y
:l       sta STQ+2
         stx STQ
         ora STQ
         beq :t
         lda gsc1
         and #$00FF
         ldy #4
         cmp [STQ],y
         beq :y
         bcc :t
         lda [STQ]
         tax
         ldy #2
         lda [STQ],y
         bra :l
:y       ldy #6
         lda [STQ],y
         and #$007F
         cmp #$0051             ; a time
         beq :d
         and #$000F
         tax
         lda :k,x
         and #$00FF
         rts
:d       lda #2
         rts
:t       lda #1
         rts
:k       dfb 1,1,0,0,2,0,0,1,0,1
* is the formula's own cell in there? AppleWorks GS would never end opening the
* file: only the value
gsself   lda ssrow
         cmp gsr1
         bcc :r
         lda gsr2
         cmp ssrow
         bcc :r
         lda gsc1
         and #$00FF
         cmp stcol
         beq :c
         bcs :r
:c       lda gsc2
         and #$00FF
         cmp stcol
         bcc :r
         inc xfbad
:r       rts
gsrefx   jsr gstow
         sta gsr1
         sta gsr2
         jsr gstow
         sta gsc1
         sta gsc2
         jsr gsself
         jsr gsfind             ; what is there: a date is a text here, and
         sta gsty               ; a formula that calculates with it is not one
         cmp #2
         bcc *+5
         jmp gsbad
         jsr fbopen
         lda #$01
         jsr fbadd
         lda gsrn
         clc
         adc #4
         jsr gsaddw
         lda #0
         brl gsrefo
gsarea   jsr gstow
         sta gsr1
         jsr gstow
         sta gsr2
         jsr gstow
         sta gsc1
         jsr gstow
         sta gsc2
         lda gsr2               ; a whole column: as far as there are cells,
         cmp #GSROWS            ; or AppleWorks GS takes minutes to open it
         bcc :0
         lda strows
         dec
         cmp gsr1
         bcs :0
         lda gsr1
:0       sta gsr2
         jsr gsself
         lda #3                 ; (a range)
         sta gsty
         jsr fbopen
         lda #$05
         jsr fbadd
         lda gsrn
         clc
         adc #4
         jsr gsaddw
         lda #$80
         jsr gsrefo
         lda gsr2
         sta gsr1
         lda gsc2
         sta gsc1
         lda #0
* 5 bytes: flags ($80 in A or not), row, column
gsrefo   sta gsrf
         lda gsr1
         cmp #GSROWS
         bcs :bad
         ldx gsc1
         bmi :rr
         inc                    ; the row itself
         pha
         lda #2
         bra :r1
:rr      sec                    ; how far
         sbc ssrow
         beq :r0
         bcs :rp
         eor #$FFFF
         inc
:r0      pha
         lda #0
         bra :r1
:rp      pha
         lda #1
:r1      tsb gsrf
         lda gsc1
         and #$00FF
         pha
         lda gsc1
         bit #$4000
         bne :cr
         pla
         inc
         pha
         lda #8
         bra :c1
:cr      pla
         sec
         sbc stcol
         beq :c0
         bcs :cp
         eor #$FFFF
         inc
:c0      pha
         lda #0
         bra :c1
:cp      pha
         lda #4
:c1      ora gsrf
         ldx gsrn
         sep #$20
         sta cfbuf+GSRF,x
         rep #$20
         pla
         sta cfbuf+GSRF+3,x
         pla
         sta cfbuf+GSRF+1,x
         txa
         clc
         adc #5
         sta gsrn
         rts
:bad     jmp gsbad

* ---- functions ----
* an attribute: a sum; the others say how to calculate, or are spaces
gsattr   jsr gstok
         sta wkw
         jsr gstow
         tay
         lda wkw
         bit #$04               ; (Choose: a list of jumps)
         beq :1
         tya
         inc
         asl
         clc
         adc gspi
         sta gspi
         rts
:1       bit #$10
         bne *+5
         jmp gsnop
         lda #1
         sta fba
         lda #4
         bra gsfn
gsvar    jsr gstok
         and #$007F
         sta fba
         jsr gstow
         bra gsfn
gsfix    lda #$FFFF
         sta fba
         jsr gstow
* the function A of Excel, with fba arguments ($FFFF: as many as it has)
gsfn     sta cvnb
         ldx #0
:l       lda gsfns,x
         bmi :bad
         cmp cvnb
         beq :y
         txa
         clc
         adc #5
         tax
         bra :l
:bad     jmp gsbad
:y       lda gsfns+3,x          ; how many
         and #$00FF
         ldy fba
         bpl :y1
         sta fba
:y1      cmp #0
         beq :y2
         cmp #$00FF             ; (none)
         bne :y3
         stz fba
         bra :y2
:y3      cmp fba
         beq :y2
         lda gsfns+4,x          ; some may have less
         and #$00FF
         cmp #2
         beq :y2
         cmp #4
         bne :bad
:y2      lda gsfns+2,x
         and #$00FF
         pha
         lda gsfns+4,x
         and #$00FF
         sta fbt
         pla
         ldy fba
         beq *+5
         jmp gscall
         jmp gszero
* which arguments must be texts, and is the result one? Concat leaves out the
* numbers, and the others want a text too, where Excel makes one. IsError does
* not see a division by zero: it is infinite here
gstype   sta gse                ; the first argument
         ldy #0                 ; ranges only for these
:rl      lda :rf,y
         and #$00FF
         cmp fbq
         beq :rk
         iny
         cpy #12
         bcc :rl
         lda fba
         jsr gsnorg
:rk      lda gse
         tax
         lda gstys,x
         and #$00FF
         sta gsj
         ldy #0
:tl      cpy #14
         bcs :t0
         lda :tt,y
         and #$00FF
         cmp fbq
         beq :t1
         iny
         bra :tl
:t0      lda fbq
         cmp #$33
         bne :tr
         lda fbs,x
         and #$00FF
         tax
:t0a     cpx fbl
         bcs :tr
         lda fb,x
         and #$00FF
         cmp #$69
         beq :tb
         inx
         bra :t0a
:t1      cpy #9                 ; the first one only
         bcs :ta
         lda gsj
         beq :tb
         cpy #3                 ; Len, Asc, Val: a number
         bcc :tr
:t2      lda #1
         sta gsty
:tr      rts
:tb      jmp gsbad
:ta      cpy #11                ; Char
         beq :t2
         cpy #10                ; Concat: all of them. If, Choose: all but
         beq :tc                ; the first, to be a text
         inx
         lda fbq
         cmp #$30
         bne :tc
         lda fba
         cmp #3
         bne :tr
:tc      cpx fbn
         bcs :t2
         lda gstys,x
         inx
         and #$00FF
         cmp #1
         beq :tc
         cpy #10
         beq :tb
         rts
:rf      dfb $15,$16,$17,$18,$19,$1B,$1C,$1D,$28,$29,$2E,$38
:tt      dfb $3B,$42,$45,$3C,$3F,$40,$41,$FF,$FF,$30,$3A,$43,$47,$FF
* the function A with the last fba operands; fbt: 0 as they are, 2 If (3
* arguments or 2), 3 money, 4 Irr (2 or 1), 5 Left
gscall   sta fbq
         lda fbn
         sec
         sbc fba
         bcs *+5
         jmp :bad
         jsr gstype
         lda fbt
         asl
         tax
         jsr (:how,x)
         lda fbn
         sec
         sbc fba
         sta fbe                ; the first one
         ldx fbn
         lda fbl
         sta gse                ; where the last one ends
:c       dex
         cpx fbe
         beq :cd
         phx
         lda fbt
         cmp #2
         bne :c1
         lda fbs,x              ; If: how far the next comma is
         and #$00FF
         sta cvnb
         lda gse
         sec
         sbc cvnb
         clc
         adc #3
         sta gsj
         lda #0
         jsr fbins
         lda 1,s
         tax
         lda gsj
         jsr fbins
         lda 1,s
         tax
         lda #$08
         bra :c2
:c1      lda #$07
:c2      jsr fbins
         plx
         lda fbs,x
         and #$00FF
         sta gse
         bra :c
:cd      lda fbq
         jsr fbins
         lda #$5D
         jsr fbadd
         ldx fbe
         inx
         stx fbn
         lda #9
         jsr gslev
         lda fbt
         cmp #3
         bne :r
         jmp gsneg
:bad     jmp gsbad
:r       rts
:how     dw :r,0,:if,:fin,:irr,:left
:if      lda fba
         cmp #3
         beq :r
         cmp #2
         bne :bad
         lda #$2F               ; or else False
         jsr gszero
         inc fba
         rts
:fin     lda fba                ; PMT(rate, n, a) is -Pmt(a, rate, n)
         bra :rot
:irr     lda fba                ; IRR(range, guess) is Irr(guess, range)
         cmp #2
         beq :rot
         cmp #1
         bne :bad
         jsr fbopen
         ldx #6
:i1      lda :tenth,x
         sta nbval,x
         dex
         dex
         bpl :i1
         jsr gsconst
         inc fba
         lda #2
         bra :rot
:tenth   hex 9A9999999999B93F
:left    jsr fbopen             ; LEFT(a, n) is SubStr(a, 1, n)
         lda #1
         jsr i2du
         jsr gsconst
         inc fba
         lda #2
* the last one goes before the other A-1
:rot     sta cvnb
         lda fbn
         sec
         sbc cvnb
         sta fbi
         tax
         lda fbs,x
         and #$00FF
         sta fbx                ; where they start
         ldx fbn
         lda fbs-1,x
         and #$00FF
         sta cvnb
         lda fbl
         sec
         sbc cvnb
         sta fbz                ; how long the last one is
         sta fbj
:o       ldx fbl                ; a byte at a time
         lda fb-1,x
         and #$00FF
         pha
         dex
         sep #$20
:o1      lda fb-1,x
         sta fb,x
         dex
         cpx fbx
         bne :o1
         rep #$20
         pla
         sep #$20
         sta fb,x
         rep #$20
         dec fbj
         bne :o
         ldx fbn                ; the others start later
:s       dex
         cpx fbi
         beq :sd
         lda fbs-1,x
         and #$00FF
         clc
         adc fbz
         sep #$20
         sta fbs,x
         rep #$20
         bra :s
:sd      rts

* Excel's functions: number, ours, how many arguments (0 any number, $FF
* none), how they go (gscall)
GSF      MAC
         dw ]1
         dfb ]2,]3,]4
         <<<
gsfns    GSF 0;$16;0;0          ; COUNT
         GSF 1;$30;3;2          ; IF
         GSF 2;$34;1;0          ; ISNA
         GSF 3;$33;1;0          ; ISERROR
         GSF 4;$1C;0;0          ; SUM
         GSF 5;$15;0;0          ; AVERAGE
         GSF 6;$18;0;0          ; MIN
         GSF 7;$17;0;0          ; MAX
         GSF 10;$4A;$FF;0       ; NA
         GSF 11;$29;0;0         ; NPV
         GSF 12;$1B;0;0         ; STDEV
         GSF 15;$25;1;0         ; SIN
         GSF 16;$21;1;0         ; COS
         GSF 17;$26;1;0         ; TAN
         GSF 18;$20;1;0         ; ATAN
         GSF 19;$23;$FF;0       ; PI
         GSF 20;$14;1;0         ; SQRT
         GSF 21;$0B;1;0         ; EXP
         GSF 22;$0F;1;0         ; LN
         GSF 23;$10;1;0         ; LOG10
         GSF 24;$0A;1;0         ; ABS
         GSF 25;$0E;1;0         ; INT
         GSF 26;$13;1;0         ; SIGN
         GSF 27;$12;2;0         ; ROUND
         GSF 31;$40;3;0         ; MID
         GSF 32;$3B;1;0         ; LEN
         GSF 33;$45;1;0         ; VALUE
         GSF 34;$39;$FF;0       ; TRUE
         GSF 35;$2F;$FF;0       ; FALSE
         GSF 36;$2E;0;0         ; AND
         GSF 37;$38;0;0         ; OR
         GSF 38;$37;1;0         ; NOT
         GSF 39;$11;2;0         ; MOD
         GSF 46;$1D;0;0         ; VAR
         GSF 56;$2B;3;3         ; PV
         GSF 57;$27;3;3         ; FV
         GSF 59;$2A;3;3         ; PMT
         GSF 62;$28;2;4         ; IRR
         GSF 98;$1F;1;0         ; ASIN
         GSF 99;$1E;1;0         ; ACOS
         GSF 100;$47;0;0        ; CHOOSE
         GSF 111;$43;1;0        ; CHAR
         GSF 112;$3C;1;0        ; LOWER
         GSF 113;$41;1;0        ; UPPER
         GSF 114;$3F;1;0        ; PROPER
         GSF 115;$40;2;5        ; LEFT
         GSF 121;$42;1;0        ; CODE
         GSF 127;$36;1;0        ; ISTEXT
         GSF 128;$35;1;0        ; ISNUMBER
         GSF 129;$31;1;0        ; ISBLANK
         GSF 183;$19;0;0        ; PRODUCT
         GSF 197;$0E;1;0        ; TRUNC
         GSF 336;$3A;0;0        ; CONCATENATE
         GSF 342;$24;1;0        ; RADIANS
         GSF 343;$22;1;0        ; DEGREES
         dw $FFFF

* ---- data ----
gsty     dw 0                   ; the last operand: 1 a text, 0 no, 2 as before
gstys    ds 22
gsrn     dw 0
gscn     dw 0
gspi     dw 0
gspe     dw 0
gsr1     dw 0
gsr2     dw 0
gsc1     dw 0
gsc2     dw 0
gse      dw 0
gsj      dw 0
* the header and the program's variables, as in a new spreadsheet
gshead
         hex 11101A01300000000000FF0BF707FF7FFD000D00000000000008002000000000
         hex 0000000000000000000001000000000000000000000040000000000FF000FF0F
         hex 00000F00F00FFF0F0000000FF000FF0F00000F00F00FFF0F0000000000000000
         hex 000000000000000000000000000000000000000000000000A000020201004800
         hex 500000000000F4028002EEFFECFF060394024B002805FC03000001000000C003
         hex 0000000001004800500000000000F402800250002000800200280C0000010101
         hex 0000000000000000000001000F27010080010000000000000000000000000000
         hex 0000000000000000000000000000000000000000000000000000000000000000
         hex 00000000000002F0163B6D52F502F09A0A000F000600C6007B02060000000000
         hex 0000000017003400000000000000000000000000000000000000000000000000
         hex 0000500001000100010001000100010000000000000000030200000000000000
         hex 0000