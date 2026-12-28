* AWGS Convert - the fourth segment: spreadsheets of the later years (.xlsx,
* .ods) and of the first ones (DIF, VisiCalc, Mouse Calc). They are read into
* the cell store and written from it, as the other tables; it is loaded only
* for these (cvrun, convert.s).
* (C) 2026 Michele Di Paola - MIT License

         mx %00
REV      = 0                    ; which parts of the sources
UI       = 0
TBL      = 0
XLW      = 0
BIF      = 0
NWT      = 0
ZOWN     = 0
CVBUF    = 4096                 ; how much is read at a time
CVOUT    = 8192                 ; how much is written at a time
FMTO     = 16
XFLAB    = 15                   ; the styles (excel.s), as offtabs.s has them
XFBOLD   = 19
XFFILL   = 23
XFDATE   = 24
XFNUM    = 25
OSP      = $98                  ; a cell of the row that is repeated
GSOS     MAC
         jsl $E100A8
         dw ]1
         adrl ]2
         <<<
TOOL     MAC
         ldx #]1
         jsl $E10000
         <<<
         put seghead.s
upc      cmp #'a'
         bcc :r
         cmp #'z'+1
         bcs :r
         and #$DF
:r       rts
userid   dw 0
pbank    dw 0
sfgood   ds 10
pathbuf  ds 260
dsparm   dw 1
dspath   adrl 0

* ---------------- the conversion ----------------
cvrun1   stz cverr
         stz cvop
         stz cvtot
         stz cvtot+2
         lda cvphas
         cmp #2
         beq :w
         stz cvloss
         stz cvcut
         stz cvform
         stz stnh
         ldx #0
:z       stz wkcw,x
         inx
         inx
         cpx #256
         bcc :z
         jsr cvopen
         bcs :r
         jsr stinit
         bcs :e
         lda cvfrom
         sec
         sbc #21
         asl
         tax
         jsr (:rd,x)
:e       jsr cvclose
         lda cverr
         bne :bad
         lda cvphas
         cmp #1
         beq :ok
:w       jsr cvmake
         bcs :bad
         lda #'.'
         sta tbodec
         lda cvto
         sec
         sbc #19
         asl
         tax
         jsr (:wr,x)
         jsr cvflush
         jsr cvoclose
         lda cverr
         beq :d
         lda #pathbuf+2         ; half a file: removed
         sta dspath
         lda pbank
         sta dspath+2
         GSOS $2002;dsparm      ; DestroyGS
:bad     jsr stdone
         sec
         rts
:d       jsr stdone
         lda cvto               ; DIF has only values
         cmp #21
         bne :ok
         stz cvform
:ok      clc
:r       rts
:rd      dw xsrd,osrd,difrd,vcrd,mcrd
:wr      dw xswr,oswr,difwr,mcwr

         put convert.s
         put cvtabs.s
         put tables.s
         put formula.s
         put formtx.s
         put excel.s
         put xlsrd.s
         put out.s
         put zip.s
         put xml.s
         put dict.s
         put xmlss.s
         put oldss.s

gsext    ds 10
gsx2d    SANE gsext;nbval;$0110 ; FX2D
         rts
* the style of a cell as Excel has them (xlxf) counts from here
xkind    jsr xlkind
         pha
         lda xlxf
         sec
         sbc #XFLAB
         sta xlxf
         pla
         rts
* a part of the archive: its name at X. C set: it is not there
xpart    jsr zfind
         bcs :r
         jsr xinit
         stz xtxon
         clc
:r       rts
* all of it: X the list of the tags that start something, Y of their ends
* (xdisp); the characters go to the routine in xtxon
xloop    stx xls
         sty xle
:l       lda cverr
         bne :r
         jsr xnext
         bcs :r
         cmp #3
         beq :c
         cmp #1
         bne :e
         ldx xls
         jsr xdisp
         bra :l
:e       ldx xle
         jsr xdisp
         bra :l
:c       lda xtxon
         beq :l
         ldx #0
         jsr (xtxon,x)
         bra :l
:r       rts
xls      dw 0
xle      dw 0
xtxon    dw 0
* the character goes to the text of the cell (250 at most)
xaddch   lda xch
         cmp #' '
         bcs :1
         lda #' '
:1       ldx txn
         cpx #250
         bcs :cut
         jmp txadd
:cut     inc stover
         rts
* to the formula
xaddfx   ldx fxlen
         cpx #FXMAX
         bcs :big
         lda xch
         sta fxin,x             ; (and a 0 after it)
         inc fxlen
         rts
:big     lda #$FFFF
         sta fxhas
         rts
* what both formats begin with
xsinit   stz xsin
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
         stz xtxon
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
         ldx #0
:s       stz xshu,x             ; no shared formulas
         inx
         inx
         cpx #512
         bcc :s
         jmp zopen
xsbad    lda cverr
         bne :r
         lda #$FFFE
         sta cverr
:r       rts

* ---------------- .xlsx ----------------
xsrd     jsr xsinit
         bcs xsbad
         lda #XLXFS*2
         jsr stget
         bcs xsbad
         lda STN
         sta XFT
         lda STN+2
         sta XFT+2
         stz xsn2
         ldx #xn_wb             ; the sheets' names, where they are
         jsr xpart
         bcs xsbad
         ldx #xl_wb
         ldy #xl_no
         jsr xloop
         ldx #xn_wr
         jsr xpart
         bcs xsbad
         ldx #xl_wr
         ldy #xl_no
         jsr xloop
         lda xsn2
         beq xsbad
         ldx #xn_st             ; the styles, the texts: there may be none
         jsr xpart
         bcs :1
         stz xctx
         ldx #xl_st
         ldy #xl_ste
         jsr xloop
:1       ldx #xn_ss
         jsr xpart
         bcs :2
         ldx #xl_ss
         ldy #xl_sse
         jsr xloop
:2       ldx #0                 ; the first sheet that is not hidden
:s       cpx xsn2
         bcs :s0
         lda xshh,x
         beq :s1
         inx
         inx
         bra :s
:s0      ldx #0
:s1      stx xshw
         jsr :sheet
         inc xcnt               ; the others are counted
         ldx #0
:o       cpx xsn2
         bcs xsrdr
         cpx xshw
         beq :o1
         phx
         jsr :sheet
         plx
:o1      inx
         inx
         bra :o
:sheet   lda cverr
         bne xsrdr
         lda xsho,x             ; its part: xl/ and what the relation says
         beq xsrdr
         tay
         ldx #0
         lda xspool-1,y
         and #$FF00
         cmp #'/'*256
         bne :xl
         iny
         bra :n
:xl      lda #'x'*256+'l'
         xba
         sta xpn
         lda #'/'
         sta xpn+2
         ldx #3
:n       sep #$20
:n1      lda xspool,y
         sta xpn,x
         beq :n2
         inx
         iny
         cpx #78
         bcc :n1
:n2      rep #$20
         ldx #xpn
         jsr xpart
         bcs xsrdr              ; (a sheet that is only a chart)
         lda #$FFFF
         sta xrow
         ldx #xl_sh
         ldy #xl_she
         jmp xloop
xsrdr    rts
xn_wb    asc 'xl/workbook.xml',00
xn_wr    asc 'xl/_rels/workbook.xml.rels',00
xn_st    asc 'xl/styles.xml',00
xn_ss    asc 'xl/sharedStrings.xml',00
xl_wb    dw xwpr
         asc 'workbookPr',00
         dw xwsh
         asc 'sheet',00
xl_no    dw 0
xl_wr    dw xwrel
         asc 'Relationship',00
         dw 0
xl_st    dw xtxf
         asc 'xf',00
         dw xtal
         asc 'alignment',00
         dw xtnf
         asc 'numFmt',00
         dw xtft
         asc 'font',00
         dw xtb
         asc 'b',00
         dw xtc1
         asc 'fonts',00
         dw xtc2
         asc 'cellXfs',00
         dw 0
xl_ste   dw xtfte
         asc 'font',00
         dw xtc0
         asc 'fonts',00
         dw xtc0
         asc 'cellXfs',00
         dw 0
xl_ss    dw xtts
         asc 't',00
         dw xtsi
         asc 'si',00
         dw xskip
         asc 'rPh',00
         dw 0
xl_sse   dw xtoff
         asc 't',00
         dw xtsie
         asc 'si',00
         dw 0
xl_sh    dw xcst
         asc 'c',00
         dw xtts
         asc 'v',00
         dw xcfs
         asc 'f',00
         dw xtts
         asc 't',00
         dw xcrow
         asc 'row',00
         dw xskip
         asc 'rPh',00
         dw xccol
         asc 'col',00
         dw 0
xl_she   dw xcend
         asc 'c',00
         dw xtoff
         asc 'v',00
         dw xcfe
         asc 'f',00
         dw xtoff
         asc 't',00
         dw 0
* the number in the attribute X (0 if there is none; C set too)
xnatt    jsr xattr
         bcs :0
         jsr xint
         clc
         rts
:0       lda #0
         rts
xa_1904  asc 'date1904',00
xa_id    asc 'id',00
xa_Id    asc 'Id',00
xa_state asc 'state',00
xa_targ  asc 'Target',00
xwpr     ldx #xa_1904           ; the days count from 1904?
         jsr xattr
         bcs xwr
         lda: 0,x
         and #$00FF
         cmp #'1'
         beq :y
         cmp #'t'
         bne xwr
:y       lda #1
         sta x1904
xwr      rts
xwsh     ldx xsn2
         cpx #XLSHTS*2
         bcs xwr
         stz xsho,x
         stz xshh,x
         ldx #xa_state
         jsr xattr
         bcs :v
         lda: 0,x
         and #$00FF
         cmp #'v'               ; (visible, veryHidden)
         bne :h
         lda: 1,x
         and #$00FF
         cmp #'i'
         beq :v
:h       ldx xsn2
         inc xshh,x
:v       ldx #xa_id
         jsr xattr
         bcs xwr
         jsr xhash
         lda xsn2
         tay
         asl
         tax
         lda xh
         sta xshp,x
         lda xh+2
         sta xshp+2,x
         iny
         iny
         sty xsn2
         rts
xwrel    ldx #xa_Id
         jsr xattr
         bcs xwr
         jsr xhash
         ldx #xa_targ
         jsr xattr
         bcs xwr
         stx xan
         ldy #0
:l       cpy xsn2
         bcs xwr
         tya
         asl
         tax
         lda xshp,x
         cmp xh
         bne :n
         lda xshp+2,x
         cmp xh+2
         beq :y
:n       iny
         iny
         bra :l
:y       lda xsht               ; (0: none; so the first one is at 1)
         bne :y1
         inc
:y1      sta xsho,y
         tay
         ldx xan
         sep #$20
:c       cpy #2000
         bcs :e
         lda: 0,x
         sta xspool,y
         beq :e
         inx
         iny
         bra :c
:e       lda #0
         sta xspool,y
         rep #$20
         iny
         sty xsht
         rts

* styles
xa_nfid  asc 'numFmtId',00
xa_code  asc 'formatCode',00
xa_fid   asc 'fontId',00
xa_hor   asc 'horizontal',00
xa_val   asc 'val',00
xtc0     stz xctx
         rts
xtc1     lda #1
         sta xctx
         rts
xtc2     lda #2
         sta xctx
         rts
xtnf     ldx #xa_nfid
         jsr xnatt
         bcs :r
         cmp #512
         bcs :r
         sta xfmi
         ldx #xa_code
         jsr xattr
         bcs :r
         jsr xtotxt
         jsr xlclas
         ldx xfmi
         sep #$20
         sta xlft,x
         rep #$20
:r       rts
* the C string at X -> txt, 250 at most
xtotxt   stz txn
:l       lda: 0,x
         and #$00FF
         beq :r
         ldy txn
         cpy #250
         bcs :r
         phx
         jsr txadd
         plx
         inx
         bra :l
:r       rts
xtft     ldx xfn                ; a font
         cpx #512
         bcs :r
         lda xlfb,x
         and #$FF00
         sta xlfb,x
:r       rts
xtb      lda xctx
         cmp #1
         bne :r
         ldx #xa_val            ; <b val="0"/>
         jsr xattr
         bcs :y
         lda: 0,x
         and #$00FF
         cmp #'0'
         beq :r
         cmp #'f'
         beq :r
:y       ldx xfn
         cpx #512
         bcs :r
         lda xlfb,x
         ora #1
         sta xlfb,x
:r       rts
xtfte    lda xctx
         cmp #1
         bne :r
         inc xfn
:r       rts
xtxf     lda xctx
         cmp #2
         bne :r
         lda xxn
         cmp #XLXFS
         bcs :r
         ldx #xa_nfid
         jsr xnatt
         tax
         lda #1
         cpx #512
         bcs :1
         lda xlft,x
         and #$00FF
:1       sta wkw
         ldx #xa_fid
         jsr xnatt
         tax
         cpx #512
         bcs :2
         lda xlfb,x
         and #1
         beq :2
         lda #$8000
         tsb wkw
:2       lda xxn
         asl
         tay
         lda wkw
         sta [XFT],y
         inc xxn
:r       rts
xtal     lda xctx
         cmp #2
         bne :r
         lda xxn
         beq :r
         ldx #xa_hor
         jsr xattr
         bcs :r
         lda: 0,x
         ldy #$0100
         cmp #$656C             ; left
         beq :y
         ldy #$0200
         cmp #$6563             ; center
         beq :y
         ldy #$0300
         cmp #$6972             ; right
         bne :r
:y       sty wkw
         lda xxn
         dec
         asl
         tay
         lda [XFT],y
         ora wkw
         sta [XFT],y
:r       rts
* the texts that the cells share
xtsi     stz txn
         stz stover
         rts
xtts     lda #xaddch
         sta xtxon
         rts
xtoff    stz xtxon
         rts
xtsie    lda stover
         beq :1
         inc cvcut
         stz stover
:1       jsr xlkeep
         inc xsin
         inc xssn
         rts

* a sheet
xa_min   asc 'min',00
xa_max   asc 'max',00
xa_wid   asc 'width',00
xa_r     asc 'r',00
xa_s     asc 's',00
xa_t     asc 't',00
xa_si    asc 'si',00
xccol    lda xcnt
         bne :r
         ldx #xa_wid
         jsr xnatt
         bcs :r
         sta wkw
         bne :1
         inc wkw
:1       ldx #xa_max
         jsr xnatt
         sta wkn
         ldx #xa_min
         jsr xnatt
         beq :r
         dec
         jmp xswid
:r       rts
* columns A to wkn - 1 are wkw wide
xswid    tax
         lda wkw
         cmp #75
         bcc :2
         lda #75
:2       sep #$20
:l       cpx #255
         bcs :e
         cpx wkn
         bcs :e
         sta wkcw,x
         inx
         bra :l
:e       rep #$20
         rts
xcrow    inc xrow
         stz xcol
         ldx #xa_r
         jsr xnatt
         bcs :r
         dec
         sta xrow
:r       rts
xcst     jsr xcnew
         ldx #xa_r              ; where: B5, or after the one before
         jsr xattr
         bcs :1
         jsr fxcell
         bcs :1
         lda xfr
         sta xrow
         lda xfc
         and #$00FF
         sta xcol
         bra :2
:1       ldx #xa_r              ; (out of the store's columns)
         jsr xattr
         bcs :2
         lda #255
         sta xcol
:2       ldx #xa_s
         jsr xnatt
         sta xcsty
         ldx #xa_t
         lda #'n'
         sta xctyp
         jsr xattr
         bcs :r
         lda: 0,x
         sta xctyp
:r       rts
xcnew    stz txn                ; nothing yet
         stz stover
         stz fxhas
         stz fxlen
         stz fxin
         stz xcsha
         stz xctyp
         rts
xcfs     lda #xaddfx
         sta xtxon
         lda fxhas
         ora #1
         sta fxhas
         ldx #xa_si
         jsr xnatt
         sta xcsi
         ldx #xa_t
         jsr xattr
         bcs :r
         lda: 0,x
         and #$00FF
         cmp #'s'
         beq :s
         cmp #'n'
         beq :r
         lda #$FFFF             ; a table, an array: its value
         sta fxhas
:r       rts
:s       inc xcsha
         rts
xcfe     stz xtxon
         rts
* the cell is complete
xcend    jsr xcend1
         inc xcol
         rts
xcend1   lda txn
         ora fxhas
         bne *+3
         rts
         lda xcnt
         beq :y
         inc cvcut
         rts
:y       lda xrow
         sta strow
         sta xfrow
         lda xcol
         sta stcol
         sta xfcol
         lda stover
         pha
         lda xcsty
         jsr xlsty
         pla
         sta stover
         lda fxhas
         bne :fm
         jsr xcval              ; a value
         bcs :tx
         lda xfval+6
         cmp #$FFFF
         beq :sp
         jsr xlfv
         jmp xlnum
:tx      lda txn
         beq :r
         jmp xltxt
:sp      lda xfval+2
         ldx xfval
         cpx #1
         beq :b
         jmp xlerrv
:b       jmp xcbool
:r       rts
:fm      lda txn                ; a formula: its value first
         sta xcnv
         jsr xcval
         bcc :f1
         stz xfval              ; (a text)
         lda txn
         bne :f0
         lda #3
         sta xfval
:f0      lda #$FFFF
         sta xfval+6
:f1      jsr xcfor
         jmp xcput
* what it is -> xfval, as Excel has it in a formula; C set: a text, in txt
xcval    ldx txn
         stz txt,x
         stz xfval+2
         stz xfval+4
         lda xctyp
         cmp #$0073             ; s: one of the shared texts
         beq :sh
         and #$00FF
         cmp #'s'
         beq :t
         cmp #'i'
         beq :t
         cmp #'b'
         beq :b
         cmp #'e'
         beq :e
         cmp #'d'
         beq :d
         ldx #txt
         jsr xnum
         bcs :t0
         ldx #6
:v       lda nbval,x
         sta xfval,x
         dex
         dex
         bpl :v
         clc
         rts
:t0      lda txn                ; nothing: 0
         beq :0
:t       sec
         rts
:0       sta xfval
         sta xfval+6
         clc
         rts
:b       lda txt
         and #1
         sta xfval+2
         lda #1
:sp      sta xfval
         lda #$FFFF
         sta xfval+6
         clc
         rts
:e       ldy #$2A
         lda txt+2
         and #$00FF
         cmp #'/'               ; #N/A
         beq :e1
         ldy #$0F
:e1      sty xfval+2
         lda #2
         bra :sp
:sh      ldx #txt
         jsr xint
         jsr xlsget
         sec
         rts
:d       ldx #txt               ; a date as ISO 8601 has them
         jmp odate
* the shared text A -> txt
xlsget   stz txn
         cmp xssn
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
         bcs :r
         lda [XSS],y
         sta txt,x
         inx
         inx
         iny
         iny
         bra :c
:r       rts
* the cell with the formula (fxok: in fb) and its value (xfval; xcnv = 0:
* the file does not say it)
xcput    lda xcnv
         bne :go
         jsr fxkeep
         bcc :go
         lda fxhas              ; a value that nobody knows: the formula
         bmi :go
         inc cvform
         stz txn
         lda #'='
         jsr txadd
         ldx #fxin
:l       lda: 0,x
         and #$00FF
         beq :e
         phx
         jsr txadd
         plx
         inx
         bra :l
:e       lda txn
         cmp #251
         bcc :1
         lda #250
         sta txn
:1       lda xfsty
         and #$FFF0
         ora #1
         sta xfsty
         jmp xltxt
:go      jsr xlfgo
         lda xcnv
         bne :r
         lda fxok
         beq :r
         ldy #8                 ; (no value: xsform wants to know)
         lda [STN],y
         ora #$8000
         sta [STN],y
:r       rts
* true or false (A): a formula, where there may be one
xcbool   pha
         inc fxok
         lda #1
         sta xfsty
         jsr fxkeep
         pla
         bcs :t
         pha
         jsr xfinit
         lda #$1D
         jsr xfb
         lda 1,s
         jsr xfb
         pla
         jsr i2du
         jmp xlfput
:t       jmp xlbool
* are the tokens in fb, and do they go in the new file? C clear: yes (xlfgo)
fxkeep   lda fxok
         beq :no
         ldx #:l
:n       lda: 0,x
         beq :no
         cmp cvto
         beq :y
         inx
         inx
         bra :n
:y       lda xfsty              ; a date: only where it can look like one
         and #$000F
         cmp #8
         bcc :ok
         bne :no
         lda x1904
         bne :no
         lda cvto
         cmp #16
         beq :no
         cmp #22
         beq :no
         lda xfval+6
         cmp #$FFFF
         beq :ok
         lda xfsty
         and #$FFF0
         sta xfsty
:ok      clc
         rts
:no      sec
         rts
:l       dw 15,16,19,20,22,0
* the formula in fxin -> fb, fxok; one that many cells share is kept with its
* first cell (xshu: row + 1, xshv: column)
xcfor    stz fxok
         lda fxhas
         bmi :r
         lda #0
         sta fxmode
         lda xcsha
         beq :one
         lda xcsi
         cmp #255
         bcs :r
         lda fxlen
         beq :child
         jsr fxparse
         bcs :r
         inc fxok
         lda xshn               ; the first one: their memory
         bne :1
         jsr stget
         bcs :r
         inc xshn
         lda STN
         sta XSH
         lda STN+2
         sta XSH+2
:1       lda xcsi
         asl
         tax
         lda xrow
         inc
         sta xshu,x
         lda xcol
         sta xshv,x
         lda xcsi
         xba
         tay
         lda fbl
         sta [XSH],y
         iny
         iny
         ldx #0
:c       lda fb,x
         sta [XSH],y
         iny
         iny
         inx
         inx
         cpx fbl
         bcc :c
:r       rts
:one     jsr fxparse
         bcs :r
         inc fxok
         rts
:child   lda xcsi
         asl
         tax
         lda xshu,x
         beq :r
         dec
         sta fxbase             ; how far this cell is from the first one
         lda xrow
         sec
         sbc fxbase
         sta fxbase
         lda xcol
         sec
         sbc xshv,x
         sta fxn
         lda xcsi
         xba
         tay
         lda [XSH],y
         sta fbl
         iny
         iny
         ldx #0
:g       lda [XSH],y
         sta fb,x
         iny
         iny
         inx
         inx
         cpx fbl
         bcc :g
         inc fxok
         ldx #0
:t       cpx fbl
         bcs :r
         lda fb,x
         and #$00FF
         cmp #$17
         beq :str
         cmp #$40
         bcc :k
         and #$001F
         ora #$0020
:k       tay
         cmp #$24
         beq :ref
         cmp #$25
         beq :area
:next    lda xltkl,y
         and #$00FF
         stx fxt
         clc
         adc fxt
         tax
         bra :t
:str     lda fb+1,x
         and #$00FF
         clc
         adc #3
         stx fxt
         adc fxt
         tax
         bra :t
:ref     phy
         ldy #2                 ; (row, column)
         jsr :mv
         ply
         bra :next
:area    phy
         ldy #4
         jsr :mv
         inx
         inx
         jsr :mv
         dex
         dex
         ply
         bra :next
* the row at X+1 and the column Y bytes after it
:mv      sty fxt
         phx
         txa
         clc
         adc fxt
         tax
         lda fb+1,x
         bpl :m1
         pha
         lda 3,s
         tax
         lda fb+1,x
         clc
         adc fxbase
         sta fb+1,x
         txa
         clc
         adc fxt
         tax
         pla
:m1      bit #$4000
         beq :m2
         pha
         and #$FF00
         sta fxe
         pla
         clc
         adc fxn
         and #$00FF
         ora fxe
         sta fb+1,x
:m2      plx
         rts

* ---------------- .ods ----------------
osrd     jsr xsinit
         bcs osbad
         jsr odinit
         bcs osbad
         stz ostyle
         stz oncell
         ldx #0                 ; the columns' styles
:c       lda #1
         sta occ,x
         inx
         inx
         cpx #512
         bcc :c
         lda #$FFFF
         sta xcnt               ; (no table yet)
         ldx #on_st
         jsr xpart
         bcs :1
         ldx #ol_s
         ldy #ol_e
         jsr xloop
:1       ldx #on_co
         jsr xpart
         bcs osbad
         ldx #ol_s
         ldy #ol_e
         jmp xloop
osbad    jmp xsbad
on_st    asc 'styles.xml',00
on_co    asc 'content.xml',00
ol_s     dw ocst
         asc 'table-cell',00
         dw ops
         asc 'p',00
         dw orow
         asc 'table-row',00
         dw ocst
         asc 'covered-table-cell',00
         dw ospc
         asc 's',00
         dw ospt
         asc 'tab',00
         dw ospt
         asc 'line-break',00
         dw ocol
         asc 'table-column',00
         dw otab
         asc 'table',00
         dw xskip
         asc 'annotation',00
         dw xskip
         asc 'frame',00
         dw xskip
         asc 'custom-shape',00
         dw xskip
         asc 'shapes',00
         dw xskip
         asc 'tracked-changes',00
         dw xskip
         asc 'master-styles',00
         dw osty
         asc 'style',00
         dw ostx
         asc 'text-properties',00
         dw ospa
         asc 'paragraph-properties',00
         dw osce
         asc 'table-cell-properties',00
         dw osco
         asc 'table-column-properties',00
         dw osta
         asc 'table-properties',00
         dw onfix
         asc 'number-style',00
         dw ondol
         asc 'currency-style',00
         dw onper
         asc 'percentage-style',00
         dw ondat
         asc 'date-style',00
         dw ontim
         asc 'time-style',00
         dw ongen
         asc 'boolean-style',00
         dw ongen
         asc 'text-style',00
         dw onnum
         asc 'number',00
         dw onsci
         asc 'scientific-number',00
         dw oncur
         asc 'currency-symbol',00
         dw oncur
         asc 'text',00
         dw onday
         asc 'day',00
         dw onday
         asc 'month',00
         dw onday
         asc 'year',00
         dw onhou
         asc 'hours',00
         dw onhou
         asc 'minutes',00
         dw 0
ol_e     dw ocend
         asc 'table-cell',00
         dw xtoff
         asc 'p',00
         dw orowe
         asc 'table-row',00
         dw ocend
         asc 'covered-table-cell',00
         dw ostye
         asc 'style',00
         dw one
         asc 'number-style',00
         dw one
         asc 'currency-style',00
         dw one
         asc 'percentage-style',00
         dw one
         asc 'date-style',00
         dw one
         asc 'time-style',00
         dw one
         asc 'boolean-style',00
         dw one
         asc 'text-style',00
         dw xtoff
         asc 'currency-symbol',00
         dw xtoff
         asc 'text',00
         dw 0
* how numbers look: on0 what kind, on1 decimals, on2 thousands, on3 days,
* on4 hours
ongen    lda #1
         bra onst
onfix    lda #2
         bra onst
ondol    lda #4                 ; (3 if the sign is $)
         bra onst
onper    lda #5
         bra onst
ondat    lda #8
         bra onst
ontim    lda #9
onst     sta on0
         stz on2
         stz on3
         stz on4
         stz on5
         lda #$FFFF
         sta on1
         ldx #oa_trun           ; hours over 24
         jsr xattr
         bcs :1
         lda: 0,x
         and #$00FF
         cmp #'f'
         bne :1
         lda #11
         sta on0
:1       ldx #oa_name
         jsr xattr
         bcs :r
         lda #'N'
         jsr ohash
         lda xh
         sta onh
         lda xh+2
         sta onh+2
:r       rts
oa_name  asc 'name',00
oa_trun  asc 'truncate-on-overflow',00
oa_dec   asc 'decimal-places',00
oa_grp   asc 'grouping',00
oa_fam   asc 'family',00
oa_par   asc 'parent-style-name',00
oa_dat   asc 'data-style-name',00
oa_wgt   asc 'font-weight',00
oa_ali   asc 'text-align',00
oa_src   asc 'text-align-source',00
oa_rep   asc 'repeat-content',00
oa_cw    asc 'column-width',00
oa_disp  asc 'display',00
oa_sty   asc 'style-name',00
oa_ncr   asc 'number-columns-repeated',00
oa_nrr   asc 'number-rows-repeated',00
oa_dcs   asc 'default-cell-style-name',00
oa_vt    asc 'value-type',00
oa_val   asc 'value',00
oa_dv    asc 'date-value',00
oa_tv    asc 'time-value',00
oa_bv    asc 'boolean-value',00
oa_sv    asc 'string-value',00
oa_for   asc 'formula',00
oa_c     asc 'c',00
onsci    lda #7
         sta on0
onnum    ldx #oa_dec
         jsr xnatt
         bcs :1
         sta on1
:1       ldx #oa_grp
         jsr xattr
         bcs :r
         lda: 0,x
         and #$00FF
         cmp #'t'
         bne :r
         inc on2
:r       rts
oncur    lda #oncurc
         sta xtxon
         rts
oncurc   lda xch
         cmp #'$'
         bne :r
         inc on5
:r       rts
onday    inc on3
         rts
onhou    inc on4
         rts
one      stz xtxon
         ldx on0
         lda on1                ; no decimals said: general
         bpl :1
         stz on1
         cpx #2
         bne :1
         lda on2
         bne :1
         dex
:1       cpx #4
         beq :11
         cpx #2                 ; 1,234
         bne :2
         lda on2
         beq :2
         ldx #4
:11      lda on5
         beq :2
         dex
:2       cpx #8                 ; a date with the time, or only that
         bne :3
         lda on4
         beq :3
         ldx #10
         lda on3
         bne :3
         dex
:3       cpx #8
         bcc :4
         stz on1
:4       stx on0
         lda on1
         cmp #8
         bcc :5
         lda #7
:5       asl
         asl
         asl
         asl
         ora on0
         ldx onh
         stx xh
         ldx onh+2
         stx xh+2
         jmp odadd

* the styles: ostyle the first letter of the family's kind (0: not in one),
* osw their word
osty     stz ostyle
         ldx #oa_fam
         jsr xattr
         bcs :r
         ldy #'C'               ; table-cell, table-column, table
         lda: 5,x
         and #$00FF
         bne :1
         ldy #'T'
         lda: 0,x
         cmp #$6174
         beq :y
         rts
:1       cmp #'-'
         bne :r
         lda: 6,x
         cmp #$6563
         beq :y
         ldy #'W'
         cmp #$6F63
         bne :r
:y       sty ostyle
         ldx #oa_name
         jsr xattr
         bcs :no
         lda ostyle
         jsr ohash
         lda xh
         sta osh
         lda xh+2
         sta osh+2
         stz osw
         stz ossrc
         lda ostyle
         cmp #'C'
         bne :r
         lda #1
         sta osw
         ldx #oa_par            ; as another one
         lda #'C'
         jsr odatt
         bcs :2
         sta osw
:2       ldx #oa_dat            ; its numbers
         lda #'N'
         jsr odatt
         bcs :r
         sep #$20
         sta osw
         rep #$20
:r       rts
:no      stz ostyle
         rts
ostye    lda ostyle
         beq :r
         ldx osh
         stx xh
         ldx osh+2
         stx xh+2
         lda osw
         jsr odadd
         stz ostyle
:r       rts
ostx     lda ostyle
         cmp #'C'
         bne :r
         ldx #oa_wgt
         jsr xattr
         bcs :r
         lda: 0,x
         and #$00FF
         ldy #$8000
         cmp #'b'
         beq :b
         cmp #'6'               ; 600 and more
         bcc :n
         cmp #':'
         bcc :b
:n       ldy #0
:b       sty wkw
         lda osw
         and #$7FFF
         ora wkw
         sta osw
:r       rts
osce     ldx #oa_src            ; as the kind of value wants
         jsr xattr
         bcs :r
         lda: 0,x
         and #$00FF
         cmp #'v'
         bne :r
         inc ossrc
:r       rts
ospa     lda ostyle
         cmp #'C'
         bne :r
         lda ossrc
         bne :r
         ldx #oa_ali
         jsr xattr
         bcs :r
         lda: 0,x
         ldy #$0100
         cmp #$7473             ; start, left
         beq :y
         cmp #$656C
         beq :y
         ldy #$0200
         cmp #$6563
         beq :y
         ldy #$0300
         cmp #$6E65             ; end, right
         beq :y
         cmp #$6972
         bne :r
:y       sty wkw
         lda osw
         and #$F8FF
         ora wkw
         sta osw
:r       rts
osta     lda ostyle
         cmp #'T'
         bne :r
         ldx #oa_disp
         jsr xattr
         bcs :r
         lda: 0,x
         and #$00FF
         cmp #'f'
         bne :r
         inc osw
:r       rts
osco     lda ostyle
         cmp #'W'
         beq *+5
         jmp :r
         ldx #oa_cw
         jsr xattr
         bcc *+5
         jmp :r
         jsr xnum
         bcc *+5
         jmp :r
         lda: 0,x               ; the unit -> characters
         ldx #ocm
         cmp #$6D63
         beq :y
         ldx #oin
         cmp #$6E69
         beq :y
         ldx #opt
         cmp #$7470
         beq :y
         ldx #omm
         cmp #$6D6D
         bne :r
:y       ldy #0
:c       lda: 0,x
         sta xlx2,y
         inx
         inx
         iny
         iny
         cpy #8
         bcc :c
         SANE nbval;gsext;$010E
         SANE xlx2;gsext;$0104  ; FMULD
         SANE1 gsext;$0016      ; FTINTX
         SANE gsext;xlsec;$0310 ; FX2L
         lda xlsec
         bne :1
         inc
:1       sta osw
:r       rts
ocm      hex DFAC608767241440   ; 5.0356
oin      hex BF0E9C33A2942940   ; 12.7903
opt      hex E37EFCF401BDC63F   ; .1776
omm      hex 4C8A809F1F1DE03F   ; .50356

* tables
otab     lda #0
         sta oh0
         ldx #oa_sty
         lda #'T'
         jsr odatt
         bcs :1
         sta oh0                ; 1: hidden
:1       lda xcnt
         bmi :f
         lda #1                 ; the first one is over
         sta xcnt
         bra :go
:f       lda oh0
         bne :go
         stz xcnt
:go      stz xrow
         stz xcol
         stz orn
         rts
ocol     lda xcnt
         bne :r
         ldx #oa_ncr
         jsr xnatt
         bcc :1
         lda #1
:1       clc
         adc xcol
         sta wkn
         ldx #oa_sty
         lda #'W'
         jsr odatt
         bcs :2
         sta wkw
         lda xcol
         jsr xswid
:2       ldx #oa_dcs
         lda #'C'
         jsr odatt
         bcc :3
         lda #1
:3       tay
         lda xcol
         asl
         tax
         tya
         ldy xcol
:l       cpy #256
         bcs :e
         cpy wkn
         bcs :e
         sta occ,x
         inx
         inx
         iny
         bra :l
:e       lda wkn
         cmp #256
         bcc :e1
         lda #256
:e1      sta xcol
:r       rts
orow     stz xcol
         stz orhas
         ldx #oa_nrr
         jsr xnatt
         bcc :1
         lda #1
:1       sta orn
         rts
orowe    lda orhas              ; the row, and those that are the same
         beq :n
         lda xcnt
         bne :n
         lda orn
         sta orl
:l       dec orl
         beq :n
         lda xrow
         clc
         adc orl
         bcs :l
         cmp #STMAXR
         bcs :l
         sta ortgt
         lda xrow
         jsr stfirst
         bcs :l
:c       lda STP
         sta OSP
         lda STP+2
         sta OSP+2
         ldy #8
         ldx #0
:d       lda [OSP],y
         sta stdat,x
         iny
         iny
         inx
         inx
         cpx stlen
         bcc :d
         lda ortgt
         sta strow
         jsr stadd
         bcs :r
         lda OSP
         sta STP
         lda OSP+2
         sta STP+2
         jsr stnext
         bcc :c
         bra :l
:n       lda xrow
         clc
         adc orn
         bcc :n1
         lda #$FFFF
:n1      sta xrow
         stz orn
:r       rts

* a cell
ocst     jsr xcnew
         inc oncell
         stz opn
         stz ofix
         ldx #oa_ncr
         jsr xnatt
         bcc :1
         lda #1
:1       sta orep
         ldx #oa_vt
         jsr xattr
         bcc *+5                 ; nothing in it
         jmp :r
         lda: 0,x
         sta xctyp
         lda xcnt
         beq *+5
         jmp :r
         lda xcol               ; its style, or the column's
         cmp #256
         bcc *+5
         jmp :r
         asl
         tax
         lda occ,x
         sta xcsty
         ldx #oa_sty
         lda #'C'
         jsr odatt
         bcs :2
         sta xcsty
:2       lda #0
         sta xfval
         sta xfval+2
         sta xfval+4
         sta xfval+6
         lda xctyp
         and #$00FF
         ldx #oa_val            ; float, percentage, currency
         cmp #'d'
         bne :3
         ldx #oa_dv
         jsr xattr
         bcs :for
         jsr odate
         bcc :for
         bra :text              ; (a day that Excel does not have)
:3       cmp #'t'
         bne :4
         ldx #oa_tv
         jsr xattr
         bcs :for
         jsr otime
         bra :for
:4       cmp #'b'
         bne :5
         ldx #oa_bv
         jsr xattr
         bcs :for
         lda: 0,x
         and #$00FF
         cmp #'t'
         bne :b
         inc xfval+2
:b       lda #1
         sta xfval
         lda #$FFFF
         sta xfval+6
         bra :for
:5       cmp #'s'
         bne :num
         ldx #oa_sv             ; a text: here, or in what follows
         jsr xattr
         bcs :for
         lda: 0,x
         and #$00FF
         beq :for
:text    lda #'s'
         sta xctyp
         jsr xtotxt
         inc ofix
         bra :for
:num     jsr xattr
         bcs :for
         jsr xnum
         ldx #6
:v       lda nbval,x
         sta xfval,x
         dex
         dex
         bpl :v
:for     ldx #oa_for            ; of:=...
         jsr xattr
         bcs :r
         inc fxhas
:f1      lda: 0,x
         inx
         and #$00FF
         beq :r
         cmp #'='
         bne :f1
         ldy #0
:f2      lda: 0,x
         sta fxin,y
         and #$00FF
         beq :f3
         inx
         iny
         cpy #FXMAX
         bcc :f2
         lda #$FFFF
         sta fxhas
:f3      sty fxlen
:r       rts
ops      lda oncell
         beq :r
         lda opn                ; more paragraphs: a space
         beq :1
         lda #' '
         sta xch
         jsr xaddch
:1       inc opn
         lda ofix
         bne :r
         lda #xaddch
         sta xtxon
:r       rts
ospt     lda #1
         bra ospn
ospc     ldx #oa_c
         jsr xnatt
         bcc ospn
         lda #1
ospn     tay
         lda #' '
         sta xch
:l       phy
         jsr ospa1
         ply
         dey
         beq :r
         bpl :l
:r       rts
ospa1    lda xtxon
         beq :r
         jmp xaddch
:r       rts
ocend    stz oncell
         stz xtxon
         lda xctyp
         beq :skip
         lda xcnt
         beq :y
         bmi :skip
         inc cvcut
:skip    lda xcol
         clc
         adc orep
         bcs :far
         cmp #1024
         bcc :s1
:far     lda #1024
:s1      sta xcol
         rts
:y       inc orhas
         lda xctyp
         and #$00FF
         cmp #'s'
         bne :k
         ldx txn                ; a text
         stz txt,x
         stz xfval
         lda txn
         bne :t1
         lda #3
         sta xfval
:t1      lda #$FFFF
         sta xfval+6
         lda fxhas              ; an error is a text too
         beq :l
         lda txt
         and #$00FF
         cmp #'#'
         beq :er
         lda txt
         cmp #$7245             ; Err:
         bne :l
         lda txt+2
         cmp #$3A72
         bne :l
:er      ldy #$2A
         lda txt+1
         cmp #$2F4E
         beq :er1
         ldy #$0F
:er1     sty xfval+2
         lda #2
         sta xfval
         bra :l
:k       tay                    ; a number: does its style say what it is?
         lda xcsty
         and #$000F
         cmp #2
         bcs :k1
         ldx #$25               ; no: 2 decimals
         cpy #'p'
         beq :ks
         ldx #$24
         cpy #'c'
         beq :ks
         bra :k2
:k1      cmp #8
         bcs :l
:k2      ldx #8
         cpy #'d'
         beq :ks
         ldx #9
         cpy #'t'
         bne :l
:ks      stx wkw
         lda xcsty
         and #$FF00
         ora wkw
         sta xcsty
:l       lda xcol
         cmp #255
         bcc *+5
         jmp :skip
         jsr :put
         inc xcol
         dec orep
         bne :l
         rts
:put     lda xrow
         sta strow
         sta xfrow
         lda xcol
         sta stcol
         sta xfcol
         lda stover
         pha
         lda xcsty
         sta xfsty
         stz stlen
         pla
         sta stover
         lda fxhas
         bne :fm
         lda xfval+6
         cmp #$FFFF
         beq :sp
         jsr xlfv
         jmp xlnum
:sp      lda xfval
         and #$00FF
         beq :tx
         cmp #1
         bne :r
         lda xfval+2
         jmp xcbool
:tx      jmp xltxt
:r       rts
:fm      sta xcnv
         stz fxok
         bmi :fv
         lda #1
         sta fxmode
         jsr fxparse
         bcs :fv
         inc fxok
:fv      jmp xcput

* a date at X, 2026-12-28 or with T10:30:15 -> xfval; C set: Excel does not
* have it
odate    stx odx
         ldy #0                 ; YYYYMMDD
:l       lda: 0,x
         and #$00FF
         beq :no
         cmp #'-'
         beq :n
         sep #$20
         sta odb,y
         rep #$20
         iny
:n       inx
         cpy #8
         bcc :l
         phx
         lda STP                ; (xldate reads it from a cell)
         pha
         lda STP+2
         pha
         lda #odb-8
         sta STP
         lda pbank
         sta STP+2
         jsr xldate
         pla
         sta STP+2
         pla
         sta STP
         plx
         bcs :no
         stz ossec
         stz ossec+2
         lda: 0,x
         and #$00FF
         cmp #'T'
         bne :v
         inx
         lda #3600
         jsr :part
         lda #60
         jsr :part
         lda #1
         jsr :part
:v       jsr osadd
         clc
         rts
:no      ldx odx
         sec
         rts
:part    pha
         jsr xint
         ply
         inx
         jmp osmul
* ossec += A * Y
osmul    sta wkw
         cpy #0
         beq :r
:l       lda wkw
         clc
         adc ossec
         sta ossec
         bcc :1
         inc ossec+2
:1       dey
         bne :l
:r       rts
* nbval + the seconds in ossec -> xfval
osadd    lda ossec
         ora ossec+2
         beq :v
         SANE ossec;gsext;$030E ; FL2X
         SANE xlsecs;gsext;$0106 ; FDIVD
         SANE nbval;gsext;$0100 ; FADDD
         jsr gsx2d
:v       ldx #6
:c       lda nbval,x
         sta xfval,x
         dex
         dex
         bpl :c
         rts
* a time at X, PT12H30M15S -> xfval
otime    stz ossec
         stz ossec+2
         ldx #6
:z       stz nbval,x
         dex
         dex
         bpl :z
         ldx #oa_tv
         jsr xattr
:l       lda: 0,x
         and #$00FF
         beq :e
         sec
         sbc #'0'
         bcc :n
         cmp #10
         bcs :n
         jsr xint
         pha
         lda: 0,x
         and #$00FF
         ldy #1
         cmp #'S'
         beq :m
         cmp #'.'               ; (parts of a second: left out)
         beq :last
         ldy #60
         cmp #'M'
         beq :m
         ldy #3600
         cmp #'H'
         beq :m
         ldy #0
:m       pla
         jsr osmul
:n       inx
         bra :l
:last    pla
         jsr osmul
:e       lda ossec+2            ; a day or more: all its hours
         cmp #1
         bcs *+5
         jmp osadd
         bne :d
         lda ossec
         cmp #$5180
         bcs *+5
         jmp osadd
:d       lda xcsty
         and #$FF00
         ora #11
         sta xcsty
         brl osadd

* ---------------- writing: what both have ----------------
* the archive's file with the name at Y is the C string at X
zone     phx
         tyx
         jsr zwbeg
         plx
         jsr zs
         jmp zwend
xsstart  jsr tbsigns
         lda #'.'
         sta tbodec
         jsr tbwid
         jmp zwinit
* the name of the sheet
xsname   ldx #0
:l       cpx #31
         bcs :r
         lda stsht,x
         and #$00FF
         beq :r
         phx
         jsr zc
         plx
         inx
         bra :l
:r       rts
* the number in nbval, as a text
xsnum    jsr numout
xstxt    ldx #0
:l       cpx txn
         bcs :r
         lda txt,x
         and #$00FF
         phx
         jsr zc
         plx
         inx
         bra :l
:r       rts
* the current cell's formula -> fo (fxmode); C set: only its value. Then
* xsv: 0 a number in nbval, 1 a text in txt, 2 an error at X
xsform   lda stlen
         sta wklen
         lda sttyp
         and #$000F
         cmp #9
         beq :t
         jsr cellnb
         stz xsv
         ldy #18                ; the tokens
         lda #10
         bra :g
:t       stz txn                ; the text, the tokens after it
         ldy #8
         lda [STP],y
         and #$00FF
         sta wkn
         iny
:t1      lda txn
         cmp wkn
         bcs :t2
         lda [STP],y
         phy
         jsr txadd
         ply
         iny
         bra :t1
:t2      lda #1
         sta xsv
         lda wkn
         inc
:g       sta wkn
         lda wklen
         sec
         sbc wkn
         sta fbl
         ldx #0
:c       cpx fbl
         bcs :p
         lda [STP],y
         sta fb,x
         iny
         iny
         inx
         inx
         bra :c
:p       ldx #6                 ; (numout, for the numbers in it)
:s       lda nbval,x
         sta nbsav,x
         dex
         dex
         bpl :s
         lda txn
         sta xsn
         ldx #0
:s1      lda txt,x
         sta xsb,x
         inx
         inx
         cpx #256
         bcc :s1
         jsr fxprt
         php
         ldx #6
:b       lda nbsav,x
         sta nbval,x
         dex
         dex
         bpl :b
         lda xsn
         sta txn
         ldx #0
:b1      lda xsb,x
         sta txt,x
         inx
         inx
         cpx #256
         bcc :b1
         lda xsv
         bne :e
         lda nbval+6            ; NA, ERROR
         and #$7FF0
         cmp #$7FF0
         bne :e
         lda #2
         sta xsv
         lda nbval+2
         and #$00FF
         jsr xerrtx
         stx xsx
:e       plp
         bcc :r
         inc cvform
         lda xsv                ; no formula, no value: the formula as a text
         bne :no
         ldy #8
         lda [STP],y
         bpl :no
         stz fxmode
         jsr fxprt
         bcs :no
         stz txn
         lda #'='
         jsr txadd
         ldx #0
:f       lda fo,x
         and #$00FF
         phx
         jsr txadd
         plx
         inx
         cpx fol
         bcc :f
         inc xsv
:no      sec
:r       rts
* the formula in fo, a character at a time
xsfout   ldx #0
:l       cpx fol
         bcs :r
         lda fo,x
         and #$00FF
         phx
         cmp #$80
         bcs :u
         jsr zc
         bra :n
:u       jsr zuc
:n       plx
         inx
         bra :l
:r       rts

* ---------------- .xlsx ----------------
xswr     jsr xsstart
         ldx #xs_ct
         ldy #xn_ct
         jsr zone
         ldx #xs_rl
         ldy #xn_rl
         jsr zone
         ldx #xn_wb
         jsr zwbeg
         ldx #xs_wb1
         jsr zs
         jsr xsname
         ldx #xs_wb2
         jsr zs
         jsr zwend
         ldx #xs_wr
         ldy #xn_wr
         jsr zone
         ldx #xn_st             ; the styles: 8 of each kind
         jsr zwbeg
         ldx #xs_st1
         jsr zs
         stz ssp
:f       lda ssp
         jsr xsgrp
         lda ssp
         clc
         adc #200
         sta ztn
         ldx xsgt,y
         jsr zt
         inc ssp
         lda ssp
         cmp #40
         bcc :f
         ldx #xs_st2
         jsr zs
         lda #200
         sta ztn
:x       ldx #xs_xf
         jsr zt
         inc ztn
         lda ztn
         cmp #240
         bcc :x
         ldx #xs_st3
         jsr zs
         jsr zwend
         ldx #xn_s1             ; the sheet
         jsr zwbeg
         ldx #xs_sh1
         jsr zs
         stz ssp
:c       ldx ssp
         lda wkcw,x
         and #$00FF
         pha
         inx
         stx ztn
         ldx #xs_col
         jsr zt
         pla
         jsr znum
         ldx #xs_col2
         jsr zs
         inc ssp
         lda ssp
         cmp stcols
         bcc :c
         ldx #xs_sh2
         jsr zs
         stz ssrow
:row     lda cverr
         bne :end
         lda ssrow
         cmp strows
         bcs :end
         jsr stfirst
         bcs :nr
         lda ssrow
         inc
         sta ztn
         ldx #xs_row
         jsr zt
:cl      jsr xscell
         jsr stnext
         bcc :cl
         ldx #xs_rowe
         jsr zs
:nr      inc ssrow
         bra :row
:end     ldx #xs_sh3
         jsr zs
         jsr zwend
         jmp zwfin
xn_ct    asc '[Content_Types].xml',00
xn_rl    asc '_rels/.rels',00
xn_s1    asc 'xl/worksheets/sheet1.xml',00
xsgt     dw xs_f0,xs_f1,xs_f2,xs_f3,xs_f4
osgt     dw os_f0,os_f1,os_f2,os_f3,os_f4
* the style A (0-39) of numbers: Y its kind * 2, ztd decimals
xsgrp    pha
         and #7
         sta ztd
         pla
         lsr
         lsr
         and #$000E
         tay
         rts
xscell   jsr xkind
         pha
         ldx #xs_c
         jsr zs
         stz fol                ; (fpcol writes there)
         lda stcol
         jsr fpcol
         jsr xsfout
         lda ssrow
         jsr i2d1
         jsr zs
         ldx #xs_s
         jsr zs
         lda xlxf
         jsr znum
         pla
         beq :num
         dec
         beq :txt
         stz fxmode
         jsr xsform
         ldx xsv
         bcs :val
         phx
         txa
         asl
         tax
         lda :ft,x
         tax
         jsr zs
         jsr xsfout
         ldx #xs_v
         jsr zs
         plx
         jsr :v
         ldx #xs_e
         jmp zs
:val     cpx #0
         beq :num
         cpx #1
         beq :tx1
         jsr xserr
         bra :tx1
:num     ldx #xs_n
         jsr zs
         jsr xsnum
         ldx #xs_e
         jmp zs
:txt     jsr celltx
:tx1     ldx #xs_t
         jsr zs
         jsr xstxt
         ldx #xs_te
         jmp zs
:v       cpx #0
         beq :vn
         cpx #1
         beq :vt
         ldx xsx
         jmp zs
:vn      jmp xsnum
:vt      jmp xstxt
:ft      dw xs_f,xs_fs,xs_fe
xserr    ldx xsx                ; the error's name -> txt
         jmp xtotxt

* ---------------- .ods ----------------
oswr     jsr xsstart
         ldx #os_mt             ; (this one must be the first)
         ldy #on_mt
         jsr zone
         ldx #os_mf
         ldy #on_mf
         jsr zone
         ldx #os_st
         ldy #on_st
         jsr zone
         ldx #on_co
         jsr zwbeg
         ldx #os_c1
         jsr zs
         stz ssp
:f       lda ssp
         jsr xsgrp
         lda ssp
         clc
         adc #10
         sta ztn
         ldx osgt,y
         jsr zt
         ldx #os_xf
         jsr zt
         inc ssp
         lda ssp
         cmp #40
         bcc :f
         ldx #os_c2
         jsr zs
         stz ssp
:c       jsr :col
         ldx #os_co
         jsr zt
         ldx ssp                ; 2 mm for each character
         lda wkcw,x
         and #$00FF
         asl
         inc
         jsr znum
         ldx #os_co2
         jsr zs
         inc ssp
         lda ssp
         cmp stcols
         bcc :c
         ldx #os_c3
         jsr zs
         jsr xsname
         lda #'"'
         jsr zp
         lda #'>'
         jsr zp
         stz ssp
:cu      jsr :col
         ldx #os_cu
         jsr zt
         inc ssp
         lda ssp
         cmp stcols
         bcc :cu
         stz ssrow
         stz orn                ; empty rows
:row     lda cverr
         bne :end
         lda ssrow
         cmp strows
         bcs :end
         jsr stfirst
         bcc :go
         inc orn
         bra :nr
:go      lda orn
         beq :g1
         sta ztn
         ldx #os_gap
         jsr zt
         stz orn
:g1      ldx #os_row
         jsr zs
         stz sscol
:cl      lda stcol
         cmp sscol
         bcc :cn                ; (two in the same place: the first one)
         sbc sscol
         beq :c1
         sta ztn
         ldx #os_cg
         jsr zt
:c1      lda stcol
         inc
         sta sscol
         jsr oscell
:cn      jsr stnext
         bcc :cl
         ldx #os_rowe
         jsr zs
:nr      inc ssrow
         bra :row
:end     lda strows             ; (a table has at least a row)
         bne :e1
         inc
         sta ztn
         ldx #os_gap
         jsr zt
:e1      ldx #os_e
         jsr zs
         jsr zwend
         jmp zwfin
:col     lda ssp
         inc
         sta ztn
         rts
on_mt    asc 'mimetype',00
on_mf    asc 'META-INF/manifest.xml',00
oscell   jsr xkind
         pha
         ldx #os_cell
         jsr zs
         lda xlxf
         beq :1
         sta ztn
         ldx #os_sn
         jsr zt
:1       pla
         beq :num
         dec
         beq :txt
         lda #1
         sta fxmode
         jsr xsform
         bcs :val
         ldx #os_fo
         jsr zs
         jsr xsfout
         lda #'"'
         jsr zp
:val     ldx xsv
         beq :num
         dex
         beq :tx1
         jsr xserr
         bra :tx1
:txt     jsr celltx
:tx1     ldx #os_vs
         jsr zs
         ldx #os_p
         jsr zs
         ldx #0                 ; more spaces in a row, or at the start
         ldy #' '
:t       cpx txn
         bcs :pe
         lda txt,x
         and #$00FF
         phx
         pha
         cmp #' '
         bne :t1
         cpy #' '
         bne :t1
         ldx #os_sp
         jsr zs
         bra :t2
:t1      jsr zc
:t2      ply
         plx
         inx
         bra :t
:num     lda xlxf               ; what its style says it is
         cmp #9
         beq :date
         ldx #os_vf
         cmp #10
         bcc :n1
         sbc #10
         jsr xsgrp
         ldx #os_vf
         cpy #2
         bne :n0
         ldx #os_vc
:n0      cpy #6
         bne :n1
         ldx #os_vp
:n1      jsr zs
         jsr xsnum
:n2      lda #'"'
         jsr zp
         ldx #os_p
         jsr zs
         jsr xstxt
:pe      ldx #os_pe
         jmp zs
:date    jsr cellday
         ldx #os_vf
         bcs :n1
         ldx #os_vd
         jsr zs
         jsr xstxt
         bra :n2
os_sp    asc '<text:s/>',00
* the day in nbval, or in a cell of its own kind -> txt, YYYY-MM-DD. C set:
* it is not one
cellday  lda sttyp
         and #$000F
         cmp #4
         bne :1
         jsr celltx
         clc
         rts
:1       ldx #6
:s       lda nbval,x
         sta nbsav,x
         dex
         dex
         bpl :s
         lda nbval+6            ; (0: the file did not say it)
         beq :0
         jsr wkday
         bcs :no
         stz txn
         ldx #0
:l       lda stdat,x
         and #$00FF
         phx
         jsr txadd
         plx
         cpx #3
         beq :h
         cpx #5
         bne :n
:h       phx
         lda #'-'
         jsr txadd
         plx
:n       inx
         cpx #8
         bcc :l
         clc
         rts
:0       ldx #:z
         jsr xtotxt
         clc
         rts
:z       asc '1899-12-30',00
:no      ldx #6
:b       lda nbsav,x
         sta nbval,x
         dex
         dex
         bpl :b
         sec
         rts

* ---- data ----
cftmp    dw 0
xsn2     dw 0
xctx     dw 0
xrow     dw 0
xcol     dw 0
xcsty    dw 0
xctyp    dw 0
xcsha    dw 0
xcsi     dw 0
xcnv     dw 0
fxhas    dw 0                   ; there is a formula ($FFFF: not to be read)
fxlen    dw 0
fxok     dw 0
xsv      dw 0
xsx      dw 0
ostyle   dw 0
osw      dw 0
ossrc    dw 0
osh      ds 4
onh      ds 4
on0      dw 0
on1      dw 0
on2      dw 0
on3      dw 0
on4      dw 0
on5      dw 0
oh0      dw 0
oncell   dw 0
opn      dw 0
ofix     dw 0
orep     dw 0
orn      dw 0
orl      dw 0
orhas    dw 0
ortgt    dw 0
odx      dw 0
odb      ds 10
ossec    adrl 0
xpn      ds 82
xsho     ds XLSHTS*2+2
cfbuf    ds CVBUF+4
cfout    ds CVOUT+256
* what is only for reading is where the new file will be made
zlen     = cfout
zlen2    = cfout+322
zlt      = cfout+644
zdt      = cfout+1668
zlc      = cfout+2692
zdc      = cfout+3304
xshu     = cfout+3404
xshv     = cfout+3916
occ      = cfout+4428
xspool   = cfout+4942           ; (2004)
* and this where the old one was
mcp      = cfbuf
