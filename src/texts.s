* AWGS Convert - the fifth segment: the texts of the later years (.docx,
* .odt), read and written, and Mouse Write's documents, read. A character at a
* time, with its style, as the others (txteng.s); it is loaded only for these
* (cvrun, convert.s).
* (C) 2026 Michele Di Paola - MIT License

         mx %00
REV      = 1                    ; which parts of the sources
UI       = 0
TBL      = 0
XLW      = 0
BIF      = 0
NWT      = 1
ZOWN     = 1
CVBUF    = 4096                 ; how much is read at a time
CVOUT    = 4096                 ; how much is written at a time
FMTO     = 16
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
tch      dw 0
cnt      dw 0
* a kind that is not read (X: its name)
kbad     stx cvkind
         lda #$FFFD
         sta cverr
         sec
         rts

         put convert.s
         put txteng.s
         put cvtabs.s
         put tables.s
         put styles.s
         put out.s
         put office.s
         put offtabs.s
         put ole.s
         put docrd.s
         put zip.s
         put xml.s
         put dict.s
         put xmltx.s

* what comes before the text: C set, cverr
nxhead   cmp #26
         bne *+5
         jmp mwhead
         stz dxq
         stz dxtext
         stz dxinr
         stz dxrun
         stz dxppr
         stz dxtc
         stz dxsp
         stz dxpp
         stz dxsn
         stz dxn
         jsr zopen
         bcs :r
         jsr odinit
         bcs :r
         lda cvfrom
         cmp #19
         bne :odt
         ldx #dn_st             ; the styles: there may be none
         jsr dxpart
         bcs :1
         ldx #dl_st
         ldy #dl_ste
         jsr dxall
:1       ldx #dn_do
         jsr dxpart
         bcc :r
         bra :bad
:odt     ldx #tn_st
         jsr dxpart
         bcs :2
         ldx #tl_s
         ldy #tl_e
         jsr dxall
:2       ldx #tn_co
         jsr dxpart
         bcc :r
:bad     lda cverr
         bne :r
         lda #$FFFE
         sta cverr
:r       rts
dxpart   jsr zfind
         bcs :r
         jsr xinit
         clc
:r       rts
* only the styles: all the tags of the lists X, Y
dxall    stx dxls
         sty dxle
:l       lda cverr
         bne :r
         jsr xnext
         bcs :r
         cmp #3
         beq :l
         cmp #1
         bne :e
         ldx dxls
         jsr xdisp
         bra :l
:e       ldx dxle
         jsr xdisp
         bra :l
:r       rts
dn_st    asc 'word/styles.xml',00
dn_do    asc 'word/document.xml',00
tn_st    asc 'styles.xml',00
tn_co    asc 'content.xml',00

* a merge of styles: the bits on in the low byte of A, those that it says
* something about in the high one, over what is in dxm
dxmerge  sta dxt
         xba
         and #$00FF
         eor #$FFFF
         and dxm
         sta dxm
         lda dxt
         xba
         and dxt
         and #$00FF
         ora dxm
         sta dxm
         rts
* the bits Y are on (C set) or off in dxw, a word of that kind
dxbit    php
         tya
         eor #$FFFF
         and dxw
         sta dxw
         tya
         xba
         tsb dxw
         plp
         bcc :r
         tya
         tsb dxw
:r       rts
* is the attribute X there with no in it (0, false, none, off)? C clear: no
dxno     jsr xattr
         bcs :on
         lda: 0,x
         cmp #$6F6E             ; no, none, normal
         beq :off
         cmp #$666F             ; off
         beq :off
         and #$00FF
         cmp #'0'
         beq :off
         cmp #'f'
         beq :off
:on      sec
         rts
:off     clc
         rts

* ---- the next character of the text, for both; C set: the end ----
dxget
otget    lda dxn                ; more of the same (spaces)?
         beq :1
         dec dxn
         lda #' '
         clc
         rts
:1       lda dxq                ; one that waits
         beq :l
         stz dxq
         brl :st
:l       stz dxc
         jsr xnext
         bcc *+5
         jmp :r
         cmp #3
         beq :ch
         cmp #1
         bne :e
         ldx #dl_d
         lda cvfrom
         cmp #19
         beq :s1
         ldx #tl_s
:s1      jsr xdisp
         bra :c
:e       ldx #dl_de
         lda cvfrom
         cmp #19
         beq :e1
         ldx #tl_e
:e1      jsr xdisp
:c       lda cverr
         bne :end
         lda dxc
         beq :l
         cmp #13                ; what is new begins here
         beq :nl
         cmp #12
         beq :nl
         cmp #' '
         beq :sp
         bra :out
:nl      stz dxsp
         stz dxpp
         clc
         rts
:sp      lda dxn                ; (so many)
         beq :l
         dec dxn
         lda #' '
         bra :out
:ch      lda dxtext
         beq :l
         lda xch
         cmp #' '+1
         bcs :out
         lda cvfrom             ; spaces, line ends: one space in OpenDocument
         cmp #19
         beq :w
         lda dxsp
         bne *+5
         jmp :l
         stz dxsp
:w       lda #' '
         bra :o2
:out     ldx #1
         stx dxsp
:o2      ldx dxpp               ; another paragraph in the same cell
         beq :st
         stz dxpp
         sta dxq
         lda #' '
         clc
         rts
:st      ldx dxcur
         stx cvsty
         clc
:r       rts
:end     sec
         rts
* a paragraph ends: a Return, but not in a table
dxpend   lda dxtc
         beq :r
         inc dxpp
         rts
:r       stz cvsty
         stz dxcur
         lda #13
         sta dxc
         rts
* tables: tabs between the cells, a Return after a row
dxrow    stz dxcn
         inc dxtc
         rts
dxrowe   lda dxtc
         beq :r
         dec dxtc
         bne :r
         stz cvsty
         stz dxcur
         lda #13
         sta dxc
:r       rts
dxcell   stz dxpp
         inc dxcn
         lda dxcn
         cmp #2
         bcs dxtab
         rts
dxtab    lda #9
         sta dxc
         rts

* ---------------- .docx ----------------
dl_st    dw dxsty
         asc 'style',00
         dw dxsbas
         asc 'basedOn',00
         dw dxbold
         asc 'b',00
         dw dxital
         asc 'i',00
         dw dxund
         asc 'u',00
         dw dxver
         asc 'vertAlign',00
         dw 0
dl_ste   dw dxstye
         asc 'style',00
         dw 0
dl_d     dw dxt1
         asc 't',00
         dw dxr
         asc 'r',00
         dw dxp
         asc 'p',00
         dw dxbold
         asc 'b',00
         dw dxital
         asc 'i',00
         dw dxund
         asc 'u',00
         dw dxver
         asc 'vertAlign',00
         dw dxppr1
         asc 'pPr',00
         dw dxpst
         asc 'pStyle',00
         dw dxrst
         asc 'rStyle',00
         dw dxpbb
         asc 'pageBreakBefore',00
         dw dxtab1
         asc 'tab',00
         dw dxbr
         asc 'br',00
         dw dxcr
         asc 'cr',00
         dw dxhy
         asc 'noBreakHyphen',00
         dw dxrow
         asc 'tr',00
         dw dxcell
         asc 'tc',00
         dw xskip
         asc 'del',00
         dw xskip
         asc 'moveFrom',00
         dw xskip
         asc 'drawing',00
         dw xskip
         asc 'pict',00
         dw xskip
         asc 'object',00
         dw xskip
         asc 'Fallback',00
         dw 0
dl_de    dw dxt0
         asc 't',00
         dw dxr0
         asc 'r',00
         dw dxpend
         asc 'p',00
         dw dxppr0
         asc 'pPr',00
         dw dxrowe
         asc 'tr',00
         dw 0
da_id    asc 'styleId',00
da_type  asc 'type',00
da_val   asc 'val',00
dxsty    stz dxw
         stz dxinr
         ldx #da_id
         jsr xattr
         bcs dxrts
         lda #'S'
         jsr ohash
         lda xh
         sta dxh
         lda xh+2
         sta dxh+2
         inc dxinr
dxrts    rts
dxsbas   ldx #da_val            ; it begins as the other one
         lda #'S'
         jsr odatt
         bcs dxrts
         sta dxw
         rts
dxstye   lda dxinr
         beq dxrts
         stz dxinr
         lda dxh
         sta xh
         lda dxh+2
         sta xh+2
         lda dxw
         jmp odadd
* these are in a style and in a run
dxbold   ldy #1
         bra dxonoff
dxital   ldy #2
         bra dxonoff
dxund    ldy #4
dxonoff  lda dxinr
         beq dxrts
         lda dxppr              ; (the paragraph's own mark: no)
         bne dxrts
         phy
         ldx #da_val
         jsr dxno
         ply
dxapply  jsr dxbit
         lda dxrun
         beq dxrts
         lda dxbas              ; the run as it is now
         sta dxm
         lda dxw
         jsr dxmerge
         sta dxcur
         rts
dxver    lda dxinr
         beq dxrts
         lda dxppr
         bne dxrts
         ldx #da_val
         jsr xattr
         bcs dxrts
         lda: 2,x               ; superscript, subscript, baseline
         pha
         ldy #$C0
         clc
         jsr dxbit
         pla
         ldy #$40
         cmp #$6570             ; pe
         sec
         beq dxapply
         ldy #$80
         cmp #$7362             ; bs
         sec
         beq dxapply
         ldy #0
         bra dxapply
dxp      stz dxps
         stz dxppr
         rts
dxppr1   inc dxppr
         rts
dxppr0   stz dxppr
         rts
dxpst    ldx #da_val
         lda #'S'
         jsr odatt
         bcs :r
         stz dxm
         jsr dxmerge
         sta dxps
:r       rts
dxpbb    ldx #da_val
         jsr dxno
         bcc :r
         lda #12
         sta dxc
:r       rts
dxr      lda dxps
         sta dxbas
         sta dxcur
         stz dxw
         lda #1
         sta dxinr
         sta dxrun
         rts
dxr0     stz dxinr
         stz dxrun
         rts
dxrst    ldx #da_val
         lda #'S'
         jsr odatt
         bcs :r
         pha
         lda dxbas
         sta dxm
         pla
         jsr dxmerge
         sta dxbas
         sta dxcur
:r       rts
dxt1     lda #1
         sta dxtext
         rts
dxt0     stz dxtext
         rts
dxtab1   lda dxinr              ; (not the places of the tabs)
         beq :r
         jmp dxtab
:r       rts
dxbr     ldx #da_type
         jsr xattr
         bcs dxcr
         lda: 0,x
         cmp #$6170             ; page
         bne dxcr
         lda #12
         bra dxcr1
dxcr     lda #13
         ldx dxtc               ; (in a table: a space)
         beq dxcr1
         lda #1
         sta dxn
         lda #' '
dxcr1    sta dxc
         rts
dxhy     lda #'-'
         sta dxc
         rts

* ---------------- .odt ----------------
tl_s     dw otspan
         asc 'span',00
         dw otp
         asc 'p',00
         dw otp
         asc 'h',00
         dw otsp
         asc 's',00
         dw dxtab
         asc 'tab',00
         dw dxcr
         asc 'line-break',00
         dw otsty
         asc 'style',00
         dw ottx
         asc 'text-properties',00
         dw otpp
         asc 'paragraph-properties',00
         dw dxrow
         asc 'table-row',00
         dw dxcell
         asc 'table-cell',00
         dw xskip
         asc 'note',00
         dw xskip
         asc 'annotation',00
         dw xskip
         asc 'tracked-changes',00
         dw xskip
         asc 'frame',00
         dw xskip
         asc 'custom-shape',00
         dw xskip
         asc 'forms',00
         dw xskip
         asc 'master-styles',00
         dw 0
tl_e     dw otspe
         asc 'span',00
         dw otpe
         asc 'p',00
         dw otpe
         asc 'h',00
         dw otstye
         asc 'style',00
         dw dxrowe
         asc 'table-row',00
         dw 0
ta_name  asc 'name',00
ta_fam   asc 'family',00
ta_par   asc 'parent-style-name',00
ta_wgt   asc 'font-weight',00
ta_sty   asc 'font-style',00
ta_und   asc 'text-underline-style',00
ta_pos   asc 'text-position',00
ta_brk   asc 'break-before',00
ta_sn    asc 'style-name',00
ta_c     asc 'c',00
* a style: dxw its bits (bit 3: on a new page), dxfam P or T
otsty    stz dxw
         stz dxinr
         ldx #ta_fam
         jsr xattr
         bcs :r
         ldy #'P'
         lda: 0,x
         cmp #$6170             ; paragraph
         beq :1
         ldy #'T'
         cmp #$6574             ; text
         bne :r
:1       sty dxfam
         ldx #ta_par
         lda dxfam
         jsr odatt
         bcs :2
         and #$F7F7             ; (a new page is not inherited)
         sta dxw
:2       ldx #ta_name
         jsr xattr
         bcs :r
         lda dxfam
         jsr ohash
         lda xh
         sta dxh
         lda xh+2
         sta dxh+2
         inc dxinr
:r       rts
otstye   jmp dxstye
ottx     lda dxinr
         bne *+5
         jmp :r
         ldx #ta_wgt            ; normal, bold, 400...
         jsr xattr
         bcs :1
         lda: 0,x
         and #$00FF
         cmp #'b'
         beq :b
         cmp #':'
         bcs :nb
         cmp #'6'
         bcs :b
:nb      clc
:b       ldy #1
         jsr dxbit
:1       ldx #ta_sty
         jsr xattr
         bcs :2
         lda: 0,x
         and #$00FF
         cmp #'n'
         clc
         beq :i
         sec
:i       ldy #2
         jsr dxbit
:2       ldx #ta_und
         jsr xattr
         bcs :3
         lda: 0,x
         and #$00FF
         cmp #'n'
         clc
         beq :u
         sec
:u       ldy #4
         jsr dxbit
:3       ldx #ta_pos            ; super 58%, 33% 58%, -33% 58%, 0% 100%
         jsr xattr
         bcs :r
         lda: 0,x
         pha
         ldy #$C0
         clc
         jsr dxbit
         pla
         ldy #$80
         cmp #$7573             ; su: super, sub
         bne :4
         lda: 2,x
         and #$00FF
         cmp #'b'
         beq :s
         ldy #$40
         bra :s
:4       and #$00FF
         cmp #'-'
         beq :s
         cmp #'0'
         beq :r
         ldy #$40
:s       sec
         jmp dxbit
:r       rts
otpp     lda dxinr
         beq :r
         ldx #ta_brk
         jsr xattr
         bcs :r
         lda: 0,x
         and #$00FF
         cmp #'p'               ; page
         bne :r
         ldy #8
         sec
         jmp dxbit
:r       rts
otp      stz dxps
         stz dxsn
         stz dxsp
         inc dxtext
         ldx #ta_sn
         lda #'P'
         jsr odatt
         bcs :1
         stz dxm
         jsr dxmerge
         pha
         and #$00C7
         sta dxps
         pla
         and #8
         beq :1
         lda #12
         sta dxc
:1       lda dxps
         sta dxcur
         rts
otpe     stz dxtext
         jmp dxpend
otspan   lda dxsn
         inc dxsn
         cmp #20                ; (deeper: as the last one)
         bcs :r
         asl
         tax
         lda dxcur
         sta dxst,x
         sta dxm
         ldx #ta_sn
         lda #'T'
         jsr odatt
         bcs :r
         and #$F7F7
         jsr dxmerge
         sta dxcur
:r       rts
otspe    lda dxsn
         beq :r
         dec
         sta dxsn
         cmp #20
         bcs :r
         asl
         tax
         lda dxst,x
         sta dxcur
:r       rts
otsp     lda dxtext
         beq :r
         ldx #ta_c
         jsr xattr
         lda #1
         bcs :1
         jsr xint
:1       sta dxn
         lda #' '
         sta dxc
:r       rts

* ---------------- Mouse Write (Roger Wagner Publishing) ----------------
* 512 bytes, then the lines as they are on the screen, all as long as byte
* $41 says; the ones that a Return ends are filled with spaces, the others go
* on in the next one. 4 to 11 begin or end a style. From 6502retro's
* description (github.com/6502retro/mousewrite): the program is not here, so
* it is only read.
MWWID    = $41
mwhead   stz cvpar              ; its lines are of a printer with one pitch
         stz mwsoft
         stz mwff
         stz mwskip
         stz mwpar
         ldx #0
:l       phx
         jsr cvget
         plx
         bcs :bad
         cpx #MWWID
         bne :1
         sta mww
:1       inx
         cpx #512
         bcc :l
         stz mwi
         stz mwn
         clc
         rts
:bad     lda #$FFFE
         sta cverr
         sec
         rts
mwget    ldx mwi
         cpx mwn
         bcs :next
         inc mwi
         lda mwb,x
         and #$007F
         cmp #' '
         bcs :ok
         cmp #13
         beq :cr
         cmp #12
         beq :ff
         tay
         lda mwstys,y
         and #$00FF
         beq mwget
         tax
         jsr stytog
         bra mwget
:ok      ldy #1
         sty mwpar
         clc
         rts
:cr      stz mwpar
         clc
         rts
:ff      lda mwpar              ; the next paragraph is on a new page
         bne :ff1
         lda #12
         clc
         rts
:ff1     inc mwff
         bra mwget
:next    lda mwff               ; (now it is)
         beq :n0
         lda mwpar
         bne :n0
         stz mwff
         lda #12
         clc
         rts
:n0      ldy #0                 ; another line
:rd      cpy mww
         bcs :go
         phy
         jsr cvget
         ply
         bcs :eof
         sep #$20
         sta mwb,y
         rep #$20
         iny
         bra :rd
:eof     cpy #0
         bne :go
         sec
         rts
:go      sty mwn
         stz mwi
         ldx mwsoft
         stz mwsoft
         phx
         lda mwskip             ; the program's own commands: up to a Return
         bne :sk
         lda mwpar
         bne :f
         lda mwb
         and #$007F
         cmp #$1E
         bne :f
         inc mwskip
:sk      ldx #0
:sk1     cpx mwn
         bcs :sk9
         lda mwb,x
         and #$007F
         inx
         cmp #13
         bne :sk1
         stz mwskip
:sk9     stz mwn
         plx
         brl mwget
:f       ldx #0                 ; does a Return end it?
:f1      cpx mwn
         bcs :soft
         lda mwb,x
         and #$007F
         inx
         cmp #13
         bne :f1
         stx mwn
         plx
         beq :g
         lda mwb                ; (after a full line: only the Return)
         and #$007F
         cmp #13
         beq :g
         bra :space
:g       brl mwget
:soft    ldx mwn                ; no: a space at its end, not after a hyphen
:s1      beq :s3
         lda mwb-1,x
         and #$007F
         cmp #' '
         bne :s2
         dex
         bra :s1
:s2      cmp #'-'
         bne :s3
         cpx #2
         bcc :s3
         lda mwb-2,x
         and #$007F
         cmp #' '
         beq :s3
         stx mwn
         bra :s4
:s3      stx mwn
         inc mwsoft
:s4      plx
         beq :g
         lda mwn                ; (an empty line in the middle)
         beq :g
:space   lda #' '
         clc
         rts
mwstys   dfb 0,0,0,0,4,1,0,0,$40,$80,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

* ---------------- writing ----------------
* the archive's file with the name at Y is the C string at X
zone     phx
         tyx
         jsr zwbeg
         plx
         jsr zs
         jmp zwend
nxstart  stz nwpar
         stz nwff
         lda #$FFFF
         sta nwrun
         jsr zwinit
         lda cvto
         cmp #18
         bne *+5
         jmp :odt
         ldx #dx_ct
         ldy #nn_ct
         jsr zone
         ldx #dx_rl
         ldy #nn_rl
         jsr zone
         ldx #dx_dr
         ldy #nn_dr
         jsr zone
         ldx #dn_st
         jsr zwbeg
         ldx #dx_st1
         jsr zs
         ldx #dx_sa             ; as the other formats: 12 points, or 10 for
         lda cvpar              ; lines and columns
         bne :1
         ldx #dx_sb
:1       jsr zs
         ldx #dx_st2
         jsr zs
         jsr zwend
         ldx #dn_do
         jsr zwbeg
         ldx #dx_h
         jmp zs
:odt     ldx #ot_mt
         ldy #nn_mt
         jsr zone
         ldx #ot_mf
         ldy #nn_mf
         jsr zone
         ldx #tn_st
         jsr zwbeg
         ldx #ot_s1
         jsr zs
         ldx #ot_sa
         lda cvpar
         bne :2
         ldx #ot_sb
:2       jsr zs
         ldx #ot_s2
         jsr zs
         ldx #ot_a4
         ldy #ot_us
         jsr :paper
         ldx #ot_s3
         jsr zs
         jsr zwend
         ldx #tn_co
         jsr zwbeg
         ldx #ot_c1
         jsr zs
         lda #1                 ; a style for each group of bits
         sta ztn
:s       ldx #ot_t
         jsr zt
         ldx #0
:b       phx
         lda ztn
         and :bits,x
         beq :b1
         lda :bits+2,x
         tax
         jsr zs
:b1      plx
         inx
         inx
         inx
         inx
         cpx #20
         bcc :b
         ldx #ot_te
         jsr zs
         inc ztn
         lda ztn
         cmp #24
         bcc :s
         ldx #ot_c2
         jmp zs
:paper   lda stpap
         and #$00FF
         cmp #'A'
         beq :p
         tyx
:p       jmp zs
:bits    dw 1,ot_b,2,ot_i,4,ot_u,8,ot_su,16,ot_sd
nn_ct    asc '[Content_Types].xml',00
nn_rl    asc '_rels/.rels',00
nn_dr    asc 'word/_rels/document.xml.rels',00
nn_mt    asc 'mimetype',00
nn_mf    asc 'META-INF/manifest.xml',00

* a character: the paragraph and its piece of one style are opened when there
* is something in them
dxput
otput    cmp #13
         beq :par
         cmp #12
         bne :ch
         ldx nwpar              ; a new page: the next paragraph's
         beq :ff
         jsr nwclose
:ff      inc nwff
         rts
:par     jsr nwopen
         jmp nwclose
:ch      pha
         jsr nwopen
         lda nwrun
         cmp cvsty
         beq :same
         jsr nwrune
         lda cvsty
         sta nwrun
         jsr nwruns
:same    lda cvto
         cmp #18
         beq :o
         pla
         cmp #9
         bne :z
         ldx #dx_te             ; a tab is out of the text
         jsr zs
         ldx #dx_tab
         jsr zs
         ldx #dx_t
         jmp zs
:z       jmp zc
:o       pla
         ldy nwlast
         sta nwlast
         cmp #9
         bne :o1
         ldx #ot_tab
         jmp zs
:o1      cmp #' '
         bne :z
         cpy #' '
         beq :o2
         cpy #13
         bne :z
:o2      ldx #ot_s              ; more than one space, one at the start
         jmp zs
nwopen   lda nwpar
         bne :r
         inc nwpar
         lda #13
         sta nwlast
         lda cvto
         cmp #18
         beq :o
         ldx #dx_p
         jsr zs
         lda nwff
         beq :r
         stz nwff
         ldx #dx_pb
         jmp zs
:o       ldx #ot_p
         lda nwff
         beq :o1
         stz nwff
         ldx #ot_pb
:o1      jmp zs
:r       rts
nwclose  jsr nwrune
         stz nwpar
         ldx #dx_pe
         lda cvto
         cmp #18
         bne :1
         ldx #ot_pe
:1       jmp zs
* the piece of one style ends / begins
nwrune   lda nwrun
         cmp #$FFFF
         beq :r
         pha
         lda #$FFFF
         sta nwrun
         pla
         ldx cvto
         cpx #18
         beq :o
         ldx #dx_te
         jsr zs
         ldx #dx_re
         jmp zs
:o       cmp #0
         beq :r
         ldx #ot_spe
         jmp zs
:r       rts
nwruns   lda cvto
         cmp #18
         beq :o
         ldx #dx_r
         jsr zs
         lda cvsty
         beq :t
         ldx #dx_rp
         jsr zs
         ldx #0
:b       phx
         lda cvsty
         and :bits,x
         beq :b1
         lda :bits+2,x
         tax
         jsr zs
:b1      plx
         inx
         inx
         inx
         inx
         cpx #20
         bcc :b
         ldx #dx_rpe
         jsr zs
:t       ldx #dx_t
         jmp zs
:o       lda cvsty              ; 1, 2, 4, $40, $80 -> 1 to 23
         beq :r
         and #$00C0
         lsr
         lsr
         lsr
         sta ztn
         lda cvsty
         and #7
         ora ztn
         sta ztn
         ldx #ot_sp
         jmp zt
:r       rts
:bits    dw 1,dx_b,2,dx_i,4,dx_u,$40,dx_su,$80,dx_sd
* the text is over
nxend    lda nwpar
         beq :1
         jsr nwclose
:1       lda cvto
         cmp #18
         beq :o
         ldx #dx_e1
         jsr zs
         ldx #dx_a4
         lda stpap
         and #$00FF
         cmp #'A'
         beq :2
         ldx #dx_us
:2       jsr zs
         ldx #dx_e2
         bra :e
:o       ldx #ot_e
:e       jsr zs
         jsr zwend
         jmp zwfin

* ---- data ----
dxq      dw 0                   ; a character that waits
dxc      dw 0                   ; what a tag gives
dxn      dw 0                   ; more spaces
dxtext   dw 0                   ; characters are text
dxinr    dw 0                   ; in a run, in a style
dxrun    dw 0                   ; in a run
dxppr    dw 0                   ; in what describes the paragraph
dxtc     dw 0                   ; in a table
dxcn     dw 0                   ; which cell of the row
dxpp     dw 0                   ; a paragraph ended in the cell
dxsp     dw 0                   ; a space would show
dxsn     dw 0                   ; spans that are open
dxst     ds 40
dxps     dw 0                   ; the styles: the paragraph's, what the run
dxbas    dw 0                   ; begins with, now
dxcur    dw 0
dxm      dw 0
dxt      dw 0
dxw      dw 0
dxh      ds 4
dxfam    dw 0
dxls     dw 0
dxle     dw 0
mww      dw 0
mwi      dw 0
mwn      dw 0
mwsoft   dw 0
mwff     dw 0
mwskip   dw 0
mwpar    dw 0
mwb      ds 134
nwpar    dw 0
nwff     dw 0
nwrun    dw 0
nwlast   dw 0
cfbuf    ds CVBUF+4
cfout    ds CVOUT+256
