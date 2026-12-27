* AWGS Convert - Word 97 ([MS-DOC]), reading. The text is in pieces, with one
* or two bytes for each character; pages of 512 bytes say where the runs of a
* style and the paragraphs begin and end in the file; a second stream has the
* tables that say where all this is, and the styles that have a name.
* Taken: the text, bold, italic, underline, super- and subscripts, tables as
* lines with tabs. Left out: notes, headers, pictures, what is deleted.
* (C) 2026 Michele Di Paola - MIT License
WDQ      = $64                  ; dp: one of the blocks below
WDP      = $70                  ; the pieces
WDC      = $74                  ; which page has which characters
WDA      = $78                  ; the same for the paragraphs
WDS      = $7C                  ; the styles

* before the text; cverr
wdhead   lda #2                 ; Windows's characters
         sta cvcs
         jsr olopen
         bcs :r
         ldx #wdnm
         jsr olfind
         bcs :bad
         jsr olmap
         bcs :r
         lda #0
         tax
         ldy #wdpg
         jsr olpage
         lda wdpg
         cmp #$A5EC
         bne :bad
         lda wdpg+2             ; which Word: 8 (97) or later
         cmp #193
         bcc :old
         lda wdpg+$0A
         bit #$0100             ; a password
         beq :1
:old     ldx #S_KIND+3
         jmp kbad
:bad     lda cverr
         bne :r
         lda #$FFFE
         sta cverr
:r       rts
:1       ldx #wdnt0
         bit #$0200
         beq :2
         ldx #wdnt1
:2       phx
         lda wdpg+$4C           ; how many characters
         sta wdcc
         lda wdpg+$4E
         sta wdcc+2
         ldx #0                 ; where the tables are: place, length
:t       ldy wdfib,x
         lda wdpg,y
         sta wdt,x
         lda wdpg+2,y
         sta wdt+2,x
         lda wdpg+4,y
         sta wdt+4,x
         lda wdpg+6,y
         sta wdt+6,x
         txa
         clc
         adc #8
         tax
         cpx #32
         bcc :t
         ldx #12                ; keep what cvget needs of this stream
:k       lda olst,x
         sta wdkp,x
         dex
         dex
         bpl :k
         lda OLM
         sta wdom
         lda OLM+2
         sta wdom+2
         plx
         jsr olfind
         bcs :bad
         jsr olmap
         bcs :r
         ldx #0
:l       jsr :load
         bcs :r
         txa
         clc
         adc #8
         tax
         cpx #32
         bcc :l
         ldx #12
:k2      lda wdkp,x
         sta olst,x
         dex
         dex
         bpl :k2
         lda wdom
         sta OLM
         lda wdom+2
         sta OLM+2
         jsr olrew
         jmp wdinit
* the table X -> its block, WDP + X/2
:load    lda wdt+6,x
         bne :big
         lda wdt+4,x
         cmp #$FFF0
         bcs :big
         sta wkn
         phx
         inc                    ; (never 0 bytes)
         jsr stget
         plx
         bcs :lr
         phx
         txa
         lsr
         tax
         lda STN
         sta WDP,x
         sta WDQ
         lda STN+2
         sta WDP+2,x
         sta WDQ+2
         lda 1,s
         tax
         lda wdt,x
         pha
         lda wdt+2,x
         tax
         pla
         jsr olseek
         ldy #0
:b       cpy wkn
         bcs :be
         phy
         jsr cvget
         ply
         bcs :be1
         sep #$20
         sta [WDQ],y
         rep #$20
         iny
         bra :b
:be      plx
         clc
:lr      rts
:be1     plx
         jmp olbad
:big     lda #$FFFB
         sta cverr
         sec
         rts
wdnm     str 'WordDocument'
wdnt0    str '0Table'
wdnt1    str '1Table'
* in the header: the pieces, the characters', the paragraphs' pages, the styles
wdfib    dw $1A2,0,0,0,$FA,0,0,0,$102,0,0,0,$A2,0,0,0

wdinit   ldy #0                 ; the pieces come after other things
:l       cpy wdt+4
         bcs :bad
         lda [WDP],y
         and #$00FF
         iny
         cmp #2
         beq :y
         cmp #1
         bne :bad
         lda [WDP],y
         inc
         inc
         sta wkn
         tya
         clc
         adc wkn
         tay
         bra :l
:bad     jmp olbad
:y       lda [WDP],y            ; 4 bytes for where each begins, 8 for each
         sec
         sbc #4
         ldx #0
:n       sec
         sbc #12
         bcc :n1
         inx
         bra :n
:n1      stx wdpn
         tya
         clc
         adc #4
         sta wdpb
         stz wdpi
         ldx #wdz1-wdz
:z       stz wdz-2,x
         dex
         dex
         bne :z
         lda #$FFFF
         sta wdpgn
         sta wdpgn+2
         sta wdsi
         rts

* the next character, as the IIgs has it, its style in cvsty; C set: the end
wdget    lda wdhold             ; one that waits, after the tabs
         beq :l
         ldx wdht
         beq :h1
         dec wdht
         lda #9
         clc
         rts
:h1      ldx wdhs
         stx cvsty
         stz wdhold
         clc
         rts
:l       lda cverr
         bne :end
         lda wdcc
         ora wdcc+2
         bne :go
:end     sec
         rts
:go      lda wdcc
         bne :g1
         dec wdcc+2
:g1      dec wdcc
:g2      lda wdpr               ; the piece is over?
         ora wdpr+2
         bne :in
         jsr wdpiec
         bcs :end
         bra :g2
:in      lda wdpr
         bne :i1
         dec wdpr+2
:i1      dec wdpr
         lda wdfc               ; past the paragraph, past the run?
         cmp wdlim+4
         lda wdfc+2
         sbc wdlim+6
         bcc :i2
         jsr wdpap
         lda wdnew              ; it begins on a new page
         and wdpbb
         sta wdff
         stz wdlim              ; (and its runs start from its style)
         stz wdlim+2
:i2      lda wdfc
         cmp wdlim
         lda wdfc+2
         sbc wdlim+2
         bcc :i3
         jsr wdchp
:i3      jsr cvget
         bcs :end
         inc wdfc
         bne :c1
         inc wdfc+2
:c1      ldx wdcm
         bne :one
         pha
         jsr cvget
         xba
         ora 1,s
         sta 1,s
         inc wdfc
         bne :c2
         inc wdfc+2
:c2      pla
         cmp #$0020
         bcc :ctl
         ldx wdfs
         beq *+5
         jmp :l
         ldx wddel
         beq *+5
         jmp :l
         jsr cvunic
         bcc *+5
         jmp :l
         bra :out
:one     cmp #$0020
         bcc :ctl
         ldx wdfs
         beq *+5
         jmp :l
         ldx wddel
         beq *+5
         jmp :l
         jsr tbchr
:out     ldx #0
         cmp #13
         bne :o0
         inx
:o0      stx wdnew
         ldx wdff               ; a page break first
         bne :ff
         ldx wdtabs             ; tabs first
         beq :o1
         stx wdht
         stz wdtabs
         sta wdhold
         lda wdst
         sta wdhs
         brl wdget
:ff      stz wdff
         sta wdhold
         stz wdht
         lda wdst
         sta wdhs
         lda #12
         clc
         rts
:o1      ldx wdst
         stx cvsty
         clc
         rts
:ctl     cmp #$13               ; a field: { code | what it gives }
         beq :fb
         cmp #$14
         beq :fs
         cmp #$15
         beq :fe
         ldx wdfs
         bne :l1
         ldx wddel
         bne :l1
         cmp #7
         beq :cell
         cmp #9
         beq :out
         cmp #12
         beq :out
         cmp #13
         beq :out
         cmp #11                ; a new line
         beq :cr
         cmp #$1E               ; a hyphen that does not break
         bne :l1
         lda #'-'
         bra :out
:cr      lda #13
         brl :out
:l1      brl :l
:fb      inc wdfd
         lda wdfs
         bne :l1
         lda wdfd
         sta wdfs
         bra :l1
:fs      lda wdfs
         cmp wdfd
         bne :l1
         stz wdfs
         bra :l1
:fe      lda wdfs
         cmp wdfd
         bne :fe1
         stz wdfs
:fe1     lda wdfd
         beq :l1
         dec wdfd
         bra :l1
:cell    lda wdttp              ; a table's cell ends, or a row
         bne :row
         inc wdtabs
         bra :l1
:row     lda wdtabs
         beq :cr
         dec wdtabs
         bra :cr

* the next piece; C set: no more
wdpiec   lda wdpi
         cmp wdpn
         bcs :r
         asl
         asl
         adc wdpb
         tay
         lda [WDP],y            ; how many characters: to the next one
         sta wkw
         iny
         iny
         lda [WDP],y
         sta wky
         iny
         iny
         lda [WDP],y
         sec
         sbc wkw
         sta wdpr
         iny
         iny
         lda [WDP],y
         sbc wky
         sta wdpr+2
         lda wdpn               ; where: after the places, 8 bytes each
         inc
         asl
         asl
         adc wdpb
         sta wkw
         lda wdpi
         asl
         asl
         asl
         adc wkw
         inc
         inc
         tay
         lda [WDP],y
         sta wdfc
         iny
         iny
         lda [WDP],y
         sta wdfc+2
         inc wdpi
         stz wdcm
         bit #$4000             ; one byte each: twice the place
         beq :1
         and #$3FFF
         lsr
         sta wdfc+2
         ror wdfc
         inc wdcm
:1       stz wdlim
         stz wdlim+2
         stz wdlim+4
         stz wdlim+6
         lda wdfc
         ldx wdfc+2
         jsr olseek
         clc
:r       rts

* ---- the pages ----
* the paragraph at wdfc: its style's number, is it a row's end?
wdpap    ldx #4
         jsr wdfind
         bcs :no
         lda wdpg+512,x         ; how long: in words, or in the next byte
         and #$00FF
         beq :0
         inx
         asl
         dec
         bra :1
:0       lda wdpg+513,x
         and #$00FF
         inx
         inx
         asl
:1       sec
         sbc #2                 ; (the style's number)
         bcc :no
         sta wdgn
         lda wdpg+512,x
         pha
         txa
         clc
         adc #wdpg+514
         tax
         jsr wdcopy
         stz wdttp
         stz wdpbb
         jsr wdsprm
         pla
         bra :y
:no      stz wdttp
         stz wdpbb
         lda #0
:y       cmp wdsi               ; (the same as before)
         beq :r
         sta wdsi
         stz wddep
         jsr wdstyl
         sta wdbase
:r       rts
* the run of characters at wdfc: its style
wdchp    lda wdbase
         sta wdst
         stz wddel
         ldx #0
         jsr wdfind
         bcs :r
         lda wdpg,x
         and #$00FF
         sta wdgn
         txa
         clc
         adc #wdpg+1
         tax
         jsr wdcopy
         jmp wdsprm
:r       rts
* wdgn bytes at X -> wdgr
wdcopy   ldy #0
:l       cpy wdgn
         bcs :r
         lda: 0,x
         sta wdgr,y
         inx
         inx
         iny
         iny
         bra :l
:r       rts

* X = 0 the characters, 4 the paragraphs: what is at wdfc? X: where its data is
* in the page; C set: there is none. wdlim+X: where it ends
wdfind   stx wdx
         lda WDC,x
         sta WDQ
         lda WDC+2,x
         sta WDQ+2
         txa
         asl
         tax
         lda wdt+12,x           ; how many pages: (length - 4) / 8
         sec
         sbc #4
         lsr
         lsr
         lsr
         sta wkn
         beq :none
         stz wkw                ; which one
:p       lda wkw
         inc
         cmp wkn
         bcs :pf
         asl
         asl
         tay
         lda wdfc
         cmp [WDQ],y
         iny
         iny
         lda wdfc+2
         sbc [WDQ],y
         bcc :pf
         inc wkw
         bra :p
:none    ldx wdx                ; to the end
         lda #$FFFF
         sta wdlim,x
         sta wdlim+2,x
         sec
         rts
:pf      lda wkw                ; its number
         sec
         adc wkn
         asl
         asl
         tay
         lda [WDQ],y
         ldx wdx
         cmp wdpgn,x
         beq :have
         sta wdpgn,x
         stz olt                ; * 512
         sta olt+1
         stz olt+3
         asl olt
         rol olt+2
         txa                    ; (4: 512 bytes further)
         xba
         lsr
         clc
         adc #wdpg
         tay
         lda olt
         ldx olt+2
         jsr olpage
:have    lda wdx
         xba
         lsr
         tax                    ; X: the page
         lda wdpg+511,x
         and #$00FF
         sta wkn                ; how many runs
         beq :none
         sta wky
         phx
:r       lda wdfc               ; which one ends after this place
         cmp wdpg+4,x
         lda wdfc+2
         sbc wdpg+6,x
         bcc :rf
         inx
         inx
         inx
         inx
         dec wky
         bne :r
         plx
         bra :none
:rf      ldy wdx
         lda wdpg+4,x
         sta wdlim,y
         lda wdpg+6,x
         sta wdlim+2,y
         lda wkn                ; how many before it
         sec
         sbc wky
         cpy #0
         beq :c
         sta cvnb               ; * 13 for the paragraphs
         asl
         adc cvnb
         asl
         asl
         adc cvnb
:c       sta cvnb
         lda wkn
         inc
         asl
         asl
         adc cvnb
         adc 1,s
         tax
         lda wdpg,x             ; where its data is, / 2
         and #$00FF
         beq :zero
         asl
         ply
         tax
         clc
         rts
:zero    plx
         sec
         rts

* ---- what changes the style ----
* wdgn bytes in wdgr -> wdst, wddel, wdttp
wdsprm   stz wdgi
:l       ldx wdgi
         inx
         inx
         cpx wdgn
         bcs :r
         stx wdgi
         lda wdgr-2,x
         sta wdop
         lda wdgr,x
         and #$00FF
         sta wdv
         ldy #0
:t       lda wdtab,y
         beq :n
         cmp wdop
         beq :y
         iny
         iny
         iny
         iny
         bra :t
:y       tyx
         jsr (wdtab+2,x)
:n       ldx wdgi               ; how long it is
         lda wdop
         xba
         lsr
         lsr
         lsr
         lsr
         lsr
         and #$0007
         cmp #6
         beq :var
         tay
         lda :len,y
         and #$00FF
         bra :s
:var     lda wdop
         cmp #$D608             ; (its length has two bytes)
         bne :v1
         lda wdgr,x
         inc
         bra :s
:v1      lda wdgr,x
         and #$00FF
         inc
:s       clc
         adc wdgi
         sta wdgi
         bcc :l
:r       rts
:len     dfb 1,1,2,4,2,2,0,3
wdtab    dw $0835,wdbold,$0836,wdital,$2A3E,wdund,$2A48,wdiss,$0800,wdrdel
         dw $4A30,wdcsty,$2417,wdtend,$2407,wdpage,$2A33,wdplain,0
wdbold   lda #1
         bra wdtog
wdital   lda #2
wdtog    sta cvnb               ; 0 off, 1 on, $80 as the style, $81 not so
         ldx wdv
         cpx #$80
         bcc :1
         and wdbase
         beq :0
         lda #1
:0       sta wkw
         txa
         eor wkw
         and #1
         tax
:1       lda cvnb
         cpx #0
         beq wdoff
wdon     tsb wdst
         rts
wdoff    trb wdst
         rts
wdund    lda #4
         ldx wdv
         beq wdoff
         bra wdon
wdiss    lda #$C0
         trb wdst
         lda #$40
         ldx wdv
         beq wdoff
         cpx #1
         beq wdon
         lda #$80
         bra wdon
wdrdel   lda wdv
         sta wddel
         rts
wdpage   lda wdv
         and #1
         sta wdpbb
         rts
wdtend   lda wdv
         sta wdttp
         rts
wdplain  lda wdbase
         sta wdst
         rts
wdcsty   ldx wdgi               ; a style of characters
         lda wdgr,x
         ldx wddep              ; (not from inside another style)
         bne :r
         ldx wdgn
         phx
         ldx wdgi
         phx
         ldx wdop
         phx
         ldx wdst
         phx
         ldy #0                 ; (the list is needed again)
:k       ldx wdgr,y
         phx
         iny
         iny
         cpy #64
         bcc :k
         jsr wdstyl
         sta wkw
         ldy #62
:k1      plx
         txa
         sta wdgr,y
         dey
         dey
         bpl :k1
         pla
         ora wkw
         sta wdst
         pla
         sta wdop
         pla
         sta wdgi
         pla
         sta wdgn
:r       rts

* ---- the styles with a name ----
* number A -> its bits, with the ones of the style it comes from
wdstyl   cmp #$0FFF
         beq :zero
         ldx wdt+28
         beq :zero
         ldy #2
         cmp [WDS],y            ; how many there are
         bcs :zero
         ldx wddep
         cpx #10
         bcs :zero
         inc wddep
         sta wkn
         lda [WDS]              ; the first one
         inc
         inc
         tay
:l       lda wkn
         beq :y
         dec wkn
         tya
         clc
         adc [WDS],y
         inc
         inc
         tay
         cpy wdt+28
         bcc :l
         dec wddep
:zero    lda #0
         rts
:y       lda [WDS],y            ; (an empty one)
         bne *+5
         jmp :none
         iny
         iny
         phy
         iny
         iny
         lda [WDS],y            ; from which
         lsr
         lsr
         lsr
         lsr
         jsr wdstyl
         sta wdst
         ply
         lda wdbase             ; (what "as the style" means here)
         pha
         lda wdst
         sta wdbase
         phy
         iny
         iny
         lda [WDS],y            ; of paragraphs: the second list, of
         and #$000F             ; characters: the first
         sta wkw
         ldy #4
         lda [WDS],y            ; after its fixed part and its name
         clc
         adc 1,s
         tay
         lda [WDS],y
         inc
         inc
         asl
         sta cvnb
         tya
         clc
         adc cvnb
         jsr :even
         ldx wkw
         cpx #2
         beq :c
         cpx #1
         bne :end
         clc
         adc [WDS],y
         inc
         inc
         jsr :even
:c       lda [WDS],y
         cmp #250
         bcs :end
         sta wdgn
         iny
         iny
         ldx #0
:g       lda [WDS],y
         sta wdgr,x
         iny
         iny
         inx
         inx
         cpx wdgn
         bcc :g
         jsr wdsprm
:end     ply
         pla
         sta wdbase
         dec wddep
         lda wdst
         rts
:none    dec wddep
         lda #0
         rts
:even    sec                    ; an even distance from the style's start
         sbc 3,s
         inc
         and #$FFFE
         clc
         adc 3,s
         tay
         rts

* ---- data ----
wdt      ds 32
wdkp     ds 14
wdom     adrl 0
wdpn     dw 0                   ; how many pieces
wdpb     dw 0                   ; where they are in the block
wdpi     dw 0                   ; the next one
wdcc     adrl 0
wdz                             ; (all zeros to begin with)
wdpr     adrl 0                 ; characters left in the piece
wdfc     adrl 0                 ; where the next one is
wdcm     dw 0                   ; 1: a byte each
wdlim    adrl 0,0               ; where the run, the paragraph end
wdst     dw 0                   ; the style now, the paragraph's
wdbase   dw 0
wddel    dw 0
wdttp    dw 0
wdpbb    dw 0                   ; the paragraph begins on a new page
wdnew    dw 0                   ; a paragraph begins
wdff     dw 0
wdfd     dw 0
wdfs     dw 0
wdtabs   dw 0
wdht     dw 0
wdhold   dw 0
wdhs     dw 0
wddep    dw 0
wdz1
wdsi     dw 0
wdpgn    dw 0,0,0,0             ; the pages in memory
wdx      dw 0
wdgn     dw 0
wdgi     dw 0
wdop     dw 0
wdv      dw 0
wdgr     ds 600
wdpg     ds 1024
