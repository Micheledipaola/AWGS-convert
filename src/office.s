* AWGS Convert - the frame of the Office 97 files, a compound file ([MS-CFB]):
* a header of 512 bytes, the streams one after the other, the directory, the
* table of the 512-byte sectors (FAT). The file goes out in order; what is
* known only at the end is written over (SetMark). And Word 97 ([MS-DOC]):
* the text with one byte for each character, then pages with the styles' runs
* and with the paragraphs, then a stream of tables that says where they are.
* The fixed parts are in offtabs.s (../tools/office.py).
* (C) 2026 Michele Di Paola - MIT License
DCP      = $60                  ; dp: a block of the paragraphs' table
DCBLKS   = 16                   ; at most: 16384 paragraphs each

* ---- what is common ----
* A: a word to the file; Y bytes at X; X zeros
wput     pha
         jsr cvput
         pla
         xba
         jmp cvput
bput     cpy #0
         beq :r
:l       lda: 0,x
         phx
         phy
         jsr cvput
         ply
         plx
         inx
         dey
         bne :l
:r       rts
zput     cpx #0
         beq :r
:l       phx
         lda #0
         jsr cvput
         plx
         dex
         bne :l
:r       rts
* where the file is -> cfpos
cfwhere  lda cvtot
         clc
         adc cvop
         sta cfpos
         lda cvtot+2
         adc #0
         sta cfpos+2
         rts
* zeros up to a multiple of 512
cfpad    jsr cfwhere
         lda cfpos
         and #$01FF
         beq :r
         eor #$01FF
         inc
         tax
         jsr zput
         jsr cfwhere
:r       rts
* cfpos / 512 - 1: the sector that begins there, in A
cfsect   lda cfpos+1            ; / 256
         sta cftmp
         lda cfpos+3
         lsr                    ; (over 32 MB: not here)
         ror cftmp
         lda cftmp
         dec
         rts
* begin: the header's room. X: the directory (512 bytes)
cfbegin  ldy #0
:c       lda: 0,x
         sta cfdirb,y
         inx
         inx
         iny
         iny
         cpy #512
         bcc :c
         stz cfn
         ldx #512
         jsr zput
* a stream begins here
cfopen   jsr cfwhere
         lda cfpos
         sta cfstart
         lda cfpos+2
         sta cfstart+2
         rts
* the stream ends: entry X (0-3) of the directory gets its place and its
* length. It is 4096 bytes at least, or it would go in another place
cfclose  phx
         jsr cfwhere
         lda cfpos
         sec
         sbc cfstart
         tax
         lda cfpos+2
         sbc cfstart+2
         bne :big
         cpx #4096
         bcs :big
         stx cftmp
         lda #4096
         sec
         sbc cftmp
         tax
         jsr zput
:big     jsr cfpad
         pla
         xba                    ; * 128
         lsr
         tay
         lda cfpos
         sec
         sbc cfstart
         sta cfdirb+DSTART+4,y
         lda cfpos+2
         sbc cfstart+2
         sta cfdirb+DSTART+6,y
         phy
         jsr cfsect             ; the end: where the next chain starts
         ldx cfn
         sta cfends,x
         inx
         inx
         stx cfn
         lda cfpos
         pha
         lda cfpos+2
         pha
         lda cfstart
         sta cfpos
         lda cfstart+2
         sta cfpos+2
         jsr cfsect
         sta cftmp
         pla
         sta cfpos+2
         pla
         sta cfpos
         ply
         lda cftmp
         sta cfdirb+DSTART,y
         lda #0
         sta cfdirb+DSTART+2,y
         rts
* the end: the directory, the FAT, the header over its room
cfend    jsr cfpad
         jsr cfsect
         sta cfdsec
         inc
         ldx cfn
         sta cfends,x           ; (the directory's end)
         sta cffat              ; where the FAT starts
         inx
         inx
         stx cfn
         ldx #cfdirb
         ldy #512
         jsr bput
         lda cfpos+2            ; over 109 sectors of FAT (7 MB): too big
         cmp #$006D
         bcs :big
         ldx #0                 ; how many: they are in the FAT too
:n       inx
         txa
         xba
         lsr                    ; * 128
         sta cftmp
         txa
         clc
         adc cffat
         cmp cftmp
         beq :n1
         bcs :n
:n1      stx cfnfat
         stz cfi
:f       lda cfi
         cmp cffat
         bcs :fs
         inc                    ; the next sector, or the end of a chain
         ldx #0
:e       cpx cfn
         bcs :nx
         cmp cfends,x
         beq :last
         inx
         inx
         bra :e
:nx      jsr wput
         lda #0
         bra :w
:last    lda #$FFFE
         jsr wput
         lda #$FFFF
:w       jsr wput
         inc cfi
         bra :f
:big     lda #$FFFB
         sta cverr
         rts
:fs      ldx cfnfat             ; its own sectors
:s       phx
         lda #$FFFD
         jsr wput
         lda #$FFFF
         jsr wput
         inc cfi
         plx
         dex
         bne :s
:u       lda cfi                ; free ones up to the end
         and #$007F
         beq :h
         lda #$FFFF
         jsr wput
         lda #$FFFF
         jsr wput
         inc cfi
         bra :u
:h       lda cfnfat
         sta cfhdr+CFNFAT
         lda cfdsec
         sta cfhdr+CFDIR
         lda #0
         tax
         jsr cfseek
         ldx #cfhdr
         ldy #CFLIST
         jsr bput
         stz cfi
:l       lda cfi                ; where the FAT is
         cmp cfnfat
         bcs :lf
         adc cffat
         jsr wput
         lda #0
         jsr wput
         bra :l1
:lf      lda #$FFFF
         jsr wput
         lda #$FFFF
         jsr wput
:l1      inc cfi
         lda cfi
         cmp #109
         bcc :l
         rts
CFLIST   = 76
* go on writing from X:A (what is in the buffer goes first)
cfseek   pha
         phx
         jsr cvflush
         pla
         sta cfmk+8
         sta cvtot+2
         pla
         sta cfmk+6
         sta cvtot
         lda cvwr+2
         sta cfmk+2
         GSOS $2016;cfmk        ; SetMark
         bcc :r
         ldx cverr
         bne :r
         sta cverr
:r       rts
cfmk     dw 3
         dw 0
         dw 0                   ; from the start of the file
         adrl 0
cfpos    adrl 0
cfstart  adrl 0
cftmp    dw 0
cfn      dw 0
cfends   ds 8
cfdsec   dw 0
cffat    dw 0
cfnfat   dw 0
cfi      dw 0
cfdirb   ds 512

* ---------------- Word 97 ----------------
* The styles' runs are the ones that Teach has (terun, styles.s). A table has
* where each paragraph ends, bit 31: it begins on a new page.
dcstart  stz dcnn
         stz dcnn+2
         stz dcnb
         stz dcopen
         stz dcbrk
         ldx #docdir
         jsr cfbegin
         ldx #1024              ; the information block goes here
         jsr zput
         jmp testart            ; the first run
dcput    cmp #13
         beq dcpar
         cmp #12
         beq :ff
         cmp #$80
         bcc :p
         tax
         lda cvtout+256-$80,x   ; Windows's characters
         and #$00FF
         bne :p
         inc cvloss
         lda #'?'
:p       jsr cvput
         lda #1
         sta dcopen
         rts
:ff      lda dcopen
         beq :f1
         jsr dcpar
:f1      lda #$8000
         sta dcbrk
         rts
* a paragraph ends
dcpar    lda #13
         jsr cvput
         lda dcnn
         and #$3FFF
         bne :in
         lda dcnb               ; a new block of the table
         cmp #DCBLKS
         bcs :big
         lda #0
         jsr stget
         bcs :r
         lda dcnb
         asl
         asl
         tax
         lda STN
         sta DCP
         sta dcblk,x
         lda STN+2
         sta DCP+2
         sta dcblk+2,x
         inc dcnb
:in      jsr cfwhere
         lda dcnn
         asl
         asl
         tay
         lda cfpos
         sec
         sbc #512
         sta [DCP],y
         iny
         iny
         lda cfpos+2
         sbc #0
         ora dcbrk
         sta [DCP],y
         stz dcbrk
         stz dcopen
         inc dcnn
         bne :r
         inc dcnn+2
:r       rts
:big     lda #$FFFB
         sta cverr
         rts

* the text is complete
dcend    lda cverr
         beq *+3
         rts
         lda dcopen
         ora dcbrk
         ora dcnn
         ora dcnn+2
         beq :one               ; (one paragraph at least)
         lda dcopen
         ora dcbrk
         beq :all
:one     jsr dcpar
         lda cverr
         beq :all
         rts
:all     jsr cfwhere
         lda tern               ; the end of the last run
         asl
         asl
         asl
         tay
         lda cfpos
         sta [AGS],y
         iny
         iny
         lda cfpos+2
         sta [AGS],y
         lda cfpos
         sec
         sbc #512
         sta fibt+FIBMAC
         tax
         lda cfpos+2
         sbc #0
         sta fibt+FIBMAC+2
         sta dcfin+2
         stx dcfin
         txa
         sec
         sbc #1024
         sta fibt+FIBCCP
         sta dcccp
         lda dcfin+2
         sbc #0
         sta fibt+FIBCCP+2
         sta dcccp+2
         jsr cfpad
         jsr dcruns             ; the runs with something in them
         jsr cfsect
         sta dcpgc
         jsr dcchpx
         jsr cfwhere
         jsr cfsect
         sta dcpgp
         jsr dcpapx
         jsr cfwhere            ; the page: its size, its margins
         lda cfpos
         sec
         sbc #512
         sta dcsep
         lda cfpos+2
         sbc #0
         sta dcsep+2
         ldx #sepa4
         lda stpap
         and #$00FF
         jsr upc
         cmp #'A'
         beq :a4
         ldx #seplt
:a4      ldy #SEPLEN
         jsr bput
         ldx #1
         jsr cfclose
         lda cfdirb+128+DSTART+4
         sta fibt+FIBCBM
         lda cfdirb+128+DSTART+6
         sta fibt+FIBCBM+2

         jsr cfopen             ; the tables
         ldx #FBSTSH
         jsr dcbeg
         ldx #stsh0
         lda cvpar
         beq :st
         ldx #stsh1
:st      ldy #STSHLEN
         jsr bput
         jsr dcfin1
         ldx #FBDOP
         jsr dcbeg
         ldx #dopt
         ldy #DOPLEN
         jsr bput
         jsr dcfin1
         ldx #FBFFN
         jsr dcbeg
         ldx #ffnt
         ldy #FFNLEN
         jsr bput
         jsr dcfin1
         ldx #FBSED             ; one section
         jsr dcbeg
         lda #0
         jsr wput
         lda #0
         jsr wput
         ldx #dcccp
         jsr lput
         lda #0
         jsr wput
         ldx #dcsep
         jsr lput
         lda #0
         jsr wput
         lda #$FFFF
         jsr wput
         lda #$FFFF
         jsr wput
         jsr dcfin1
         ldx #FBCLX             ; the text is in one piece
         jsr dcbeg
         ldx #dcclx
         ldy #9
         jsr bput
         ldx #dcccp
         jsr lput
         ldx #dcclx+9
         ldy #8
         jsr bput
         jsr dcfin1
         ldx #FBCHPX            ; the pages: where each starts, which it is
         jsr dcbeg
         stz dci
         stz dci+2
:c       lda dci
         cmp dcrn
         bcs :cd
         jsr dcrsta
         ldx #dcfc
         jsr lput
         lda dci
         clc
         adc #DCRPG
         sta dci
         bra :c
:cd      ldx #dcfin
         jsr lput
         lda dcpgp              ; (its pages end where the others begin)
         ldx dcpgc
         jsr :pn
         jsr dcfin1
         ldx #FBPAPX
         jsr dcbeg
         stz dci
         stz dci+2
:p       lda dci+2
         cmp dcnn+2
         bcc :p1
         lda dci
         cmp dcnn
         bcs :pd
:p1      jsr dcpsta
         ldx #dcfc
         jsr lput
         lda dci
         clc
         adc #DCPPG
         sta dci
         bcc :p
         inc dci+2
         bra :p
:pd      ldx #dcfin
         jsr lput
         lda dcpge
         ldx dcpgp
         jsr :pn
         jsr dcfin1
         ldx #2
         jsr cfclose
         jsr cfend
         lda cverr
         bne :r
         lda #512               ; the information block in its room
         ldx #0
         jsr cfseek
         ldx #fibt
         ldy #FIBLEN
         jmp bput
:r       rts
:pn      sta cftmp              ; the numbers X to A - 1
:pn1     cpx cftmp
         bcs :r
         phx
         txa
         jsr wput
         lda #0
         jsr wput
         plx
         inx
         bra :pn1
* a long at X
lput     phx
         lda: 0,x
         jsr wput
         plx
         lda: 2,x
         jmp wput
* a part of the tables: fibt+X gets where it starts, then its length
dcbeg    stx dcfb
         jsr dcwh
         sta fibt,x
         lda #0
         sta fibt+2,x
         rts
dcwh     jsr cfwhere
         ldx dcfb
         lda cfpos              ; (the tables are not over 64 KB: 131072
         sec                    ; paragraphs would need 36)
         sbc cfstart
         rts
dcfin1   jsr dcwh
         sec
         sbc fibt,x
         sta fibt+4,x
         lda #0
         sta fibt+6,x
         lda cfpos              ; to a multiple of 4
         sec
         sbc cfstart
         eor #3
         inc
         and #3
         tax
         jmp zput

* the empty runs go away: their number in dcrn
dcruns   stz dcrn
         stz dci
:l       lda dci
         cmp tern
         bcs :e
         asl
         asl
         asl
         tay
         lda [AGS],y            ; this one starts where the next one does?
         sta dcfc
         iny
         iny
         lda [AGS],y
         sta dcfc+2
         iny
         iny
         lda [AGS],y
         sta cvsb
         iny
         iny
         iny
         iny
         lda [AGS],y
         cmp dcfc
         bne :k
         iny
         iny
         lda [AGS],y
         cmp dcfc+2
         beq :n
:k       lda dcrn
         asl
         asl
         asl
         tay
         lda dcfc
         sta [AGS],y
         iny
         iny
         lda dcfc+2
         sta [AGS],y
         iny
         iny
         lda cvsb
         sta [AGS],y
         inc dcrn
:n       inc dci
         bra :l
:e       lda dcrn               ; and the end after them
         asl
         asl
         asl
         tay
         lda dcfin
         clc
         adc #512
         sta [AGS],y
         iny
         iny
         lda dcfin+2
         adc #0
         sta [AGS],y
         rts
* where run dci starts, in the stream -> dcfc; its style in A
dcrsta   lda dci
         asl
         asl
         asl
         tay
         lda [AGS],y
         sec
         sbc #512
         sta dcfc
         iny
         iny
         lda [AGS],y
         sbc #0
         sta dcfc+2
         iny
         iny
         lda [AGS],y
         rts
* where paragraph dci starts -> dcfc: the end of the one before
dcpsta   lda dci
         ora dci+2
         bne :1
         lda #1024
         sta dcfc
         stz dcfc+2
         rts
:1       lda dci
         sec
         sbc #1
         tax
         lda dci+2
         sbc #0
         tay
         txa
         jsr dcpent
         sta dcfc
         stx dcfc+2
         rts
* the entry Y:A of the paragraphs' table: X:A its end, dcbrk its bit 31
dcpent   sta dcq
         xba                    ; the block: the bits 14 up
         and #$00C0
         asl
         asl
         xba
         sta dcq+2
         tya
         asl
         asl
         ora dcq+2
         asl
         asl
         tax
         lda dcblk,x
         sta DCP
         lda dcblk+2,x
         sta DCP+2
         lda dcq
         asl
         asl
         tay
         iny
         iny
         lda [DCP],y
         pha
         and #$8000
         sta dcbrk
         pla
         and #$7FFF
         tax
         dey
         dey
         lda [DCP],y
         rts

DCRPG    = 26                   ; runs in a page
DCPPG    = 29                   ; paragraphs in a page
* a page of 512 bytes in cfbuf: zeros; X: up to how many items
dcpage   ldx #0
         txa
:z       sta cfbuf,x
         inx
         inx
         cpx #512
         bcc :z
         rts
* the pages of the runs: where each one starts, a byte that says where its
* styles are (in words, 0: none), the styles, how many runs
dcchpx   stz dci
         stz dci+2
:pg      lda dci
         cmp dcrn
         bcc :go
         rts
:go      jsr dcpage
         lda dcrn               ; how many here
         sec
         sbc dci
         cmp #DCRPG
         bcc :n
         lda #DCRPG
:n       sta dck
         asl
         asl
         clc
         adc #4
         sta dcrgb              ; after n + 1 places
         stz dcj
:l       jsr dcrsta
         pha
         lda dcj
         asl
         asl
         tax
         lda dcfc
         sta cfbuf,x
         lda dcfc+2
         sta cfbuf+2,x
         pla
         ldx dcj
         cpx dck
         bcs :end
         and #$00C7
         beq :nx
         sta cvsb
         lda dcj                ; 14 bytes each from 136 on
         asl
         sta cftmp
         asl
         asl
         asl
         sec
         sbc cftmp
         clc
         adc #136
         sta dcat
         pha
         lda dcj
         clc
         adc dcrgb
         tax
         pla
         lsr
         sep #$20
         sta cfbuf,x
         rep #$20
         ldy #0                 ; the length, then the codes
         ldx dcat
         inx
:s       lda dcsprm,y
         beq :sd
         and cvsb
         beq :sn
         lda dcsprm+2,y
         sta cfbuf,x
         lda dcsprm+4,y
         sep #$20
         sta cfbuf+2,x
         rep #$20
         inx
         inx
         inx
:sn      tya
         clc
         adc #6
         tay
         bra :s
:sd      txa
         sec
         sbc dcat
         dec
         ldx dcat
         sep #$20
         sta cfbuf,x
         rep #$20
:nx      inc dcj
         inc dci
         brl :l
:end     lda dck
         jsr dcout
         brl :pg
* the page goes out, A: how many items
dcout    sep #$20
         sta cfbuf+511
         rep #$20
         ldx #cfbuf
         ldy #512
         jmp bput
* bits, code, value
dcsprm   dw 1,$0835,1
         dw 2,$0836,1
         dw 4,$2A3E,1
         dw $40,$2A48,1
         dw $80,$2A48,2
         dw 0
* the pages of the paragraphs: as above, with 13 bytes for each; only the
* ones that begin a page have something, the same for all, at 504
dcpapx   stz dci
         stz dci+2
:pg      jsr dcpage
         stz dcj
         jsr dcpsta
         lda dcfc
         sta cfbuf
         lda dcfc+2
         sta cfbuf+2
         stz dck
:l       lda dci+2
         cmp dcnn+2
         bcc :l1
         lda dci
         cmp dcnn
         bcs :end
:l1      lda dcj
         cmp #DCPPG
         bcs :end
         ldy dci+2
         lda dci
         jsr dcpent
         pha
         phx
         inc dcj
         lda dcj
         asl
         asl
         tay
         plx
         pla
         sta cfbuf,y
         txa
         sta cfbuf+2,y
         lda dcbrk
         beq :nb
         lda dcj
         dec
         tax
         lda #1
         sta dck
         sep #$20
         sta dcmks,x
         rep #$20
         bra :nx
:nb      lda dcj
         dec
         tax
         sep #$20
         stz dcmks,x
         rep #$20
:nx      inc dci
         bne :l
         inc dci+2
         bra :l
:end     lda dck                ; the marks: the places are known now
         beq :out
         ldx #0
         lda dcj
         inc
         asl
         asl
         tay
:m       lda dcmks,x
         and #$00FF
         beq :mn
         sep #$20
         lda #252
         sta cfbuf,y
         rep #$20
:mn      tya
         clc
         adc #13
         tay
         inx
         cpx dcj
         bcc :m
         lda #$0003             ; 5 bytes: the style, "page break before"
         sta cfbuf+504
         lda #$0700
         sta cfbuf+506
         lda #$0124
         sta cfbuf+508
:out     lda dcj
         jsr dcout
         lda dci+2
         cmp dcnn+2
         bcc :more
         lda dci
         cmp dcnn
         bcs :r
:more    brl :pg
:r       jsr cfwhere
         jsr cfsect
         sta dcpge
         stz dcbrk
         rts

dcclx    hex 0210000000          ; a piece table, 16 bytes: from 0 to the end,
         hex 00000000            ; then the piece: at 1024, a byte for each
         hex 0000,00080040,0000  ; character
dcnn      adrl 0                 ; paragraphs
dcnb     dw 0
dcblk    ds DCBLKS*4
dcopen   dw 0
dcbrk    dw 0
dcfin    adrl 0                 ; where the text ends in the stream
dcccp    adrl 0                 ; its length
dcsep    adrl 0
dcfc     adrl 0
dcfb     dw 0
dcq      dw 0,0
dcrn     dw 0
dci      adrl 0
dcj      dw 0
dck      dw 0
dcat     dw 0
dcrgb    dw 0
dcpgc    dw 0                   ; the first page of each kind, the last
dcpgp    dw 0
dcpge    dw 0
dcmks    ds 30
