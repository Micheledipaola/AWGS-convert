* AWGS Convert - ZIP archives: the files inside .odt, .ods, .docx and .xlsx.
* Reading: the directory at the end, then one file at a time, stored or
* compressed (Deflate, RFC 1951), a piece at a time through a ring of 64 KB,
* so its size does not matter. Writing: files that are only stored, with their
* CRC-32; what is known at the end is written over the start (cfseek).
* (C) 2026 Michele Di Paola - MIT License
ZWN      = $80                  ; dp: the ring, 64 KB on a bank of its own
ZRD      = $84                  ; the next byte to give
ZWR      = $86                  ; where the next one goes
ZBB      = $88                  ; bits that wait, how many
ZBN      = $8A
ZT1      = $8C                  ; small things
ZT2      = $8E
ZT3      = $90
ZT4      = $92
ZPIECE   = 8192                 ; how much each time

* the archive (it is open, cvopen): where its directory is; C set: cverr
zopen    lda cvso+2
         sta zeof+2
         sta zmark+2
         GSOS $2019;zeof        ; GetEOF
         bcc *+5
         jmp zerr
         lda zeof+4             ; its last 8 KB
         sec
         sbc #CVBUF
         tay
         lda zeof+6
         sbc #0
         tax
         tya
         bcs :1
         lda #0
         tax
:1       jsr zseek
         bcs :r
         jsr cvfill
         lda cverr
         bne :e
         lda cvil               ; "PK", 5, 6, from the end
         sec
         sbc #22
         bcc :bad
         tax
:l       lda cfbuf,x
         cmp #$4B50
         bne :n
         lda cfbuf+2,x
         cmp #$0605
         beq :y
:n       dex
         bpl :l
:bad     jmp zbad
:y       lda cfbuf+10,x
         sta zents
         lda cfbuf+16,x
         sta zdir
         lda cfbuf+18,x
         sta zdir+2
         lda #0                 ; the ring
         jsr stget
         bcs :r
         lda STN
         sta ZWN
         lda STN+2
         sta ZWN+2
         jsr zcinit
         clc
         rts
:e       sec
:r       rts
zbad     lda #$FFFE             ; (damaged)
zerr     ldx cverr              ; (the first error counts)
         bne :e
         sta cverr
:e       sec
         rts
* the source goes on from X:A
zseek    sta zmark+6
         stx zmark+8
         stz cvip
         stz cvil
         GSOS $2016;zmark       ; SetMark
         bcs zerr
         rts
* A bytes of the source -> zhd (at most 46); C set: cverr
zread    sta ZT1
         ldy #0
:l       phy
         jsr cvget
         ply
         bcs zbad
         sep #$20
         sta zhd,y
         rep #$20
         iny
         cpy ZT1
         bcc :l
         clc
         rts
zpass    cmp #0                 ; A bytes more
         beq :r
         pha
         jsr cvget
         pla
         bcs zbad
         dec
         bra zpass
:r       clc
         rts

* the file with the name at X (a C string): zget gives its bytes from now on.
* C set: there is none (cverr = 0) or it cannot be read
zfind    stx znam
         lda zents
         sta zleft
         lda zdir
         ldx zdir+2
         jsr zseek
         bcs :r
:l       lda zleft
         beq :no
         dec zleft
         lda #46
         jsr zread
         bcs :r
         lda zhd
         cmp #$4B50
         bne :bad
         lda zhd+2
         cmp #$0201
         bne :bad
         lda zhd+28             ; how long its name is
         sta ZT2
         stz ZT3                ; (a character that is not the same)
         ldy #0
:c       cpy ZT2
         bcs :ce
         phy
         jsr cvget
         ply
         bcs :bad
         sta ZT4
         lda ZT3
         bne :c1
         tya
         clc
         adc znam
         tax
         lda: 0,x
         and #$00FF
         cmp ZT4
         beq :c1
         inc ZT3
:c1      iny
         bra :c
:ce      lda ZT3
         bne :n
         tya                    ; and nothing after it
         clc
         adc znam
         tax
         lda: 0,x
         and #$00FF
         beq :y
:n       lda zhd+30
         clc
         adc zhd+32
         jsr zpass
         bcc :l
:r       rts
:no      sec
         rts
:bad     jmp zbad
:y       lda zhd+8              ; with a password
         lsr
         bcs :bad
         lda zhd+10
         sta zmeth
         beq :m
         cmp #8
         bne :bad

:m       lda zhd+16             ; its CRC
         eor #$FFFF
         sta zwant
         lda zhd+18
         eor #$FFFF
         sta zwant+2
         lda #$FFFF
         sta zrcrc
         sta zrcrc+2
         lda zhd+20             ; (its size, when it is stored)
         sta zsize
         lda zhd+22
         sta zsize+2
         lda zhd+42
         ldx zhd+44
         jsr zseek
         bcs :r
         lda #30
         jsr zread
         bcs :r
         lda zhd+26
         clc
         adc zhd+28
         jsr zpass
         bcs :r
         stz ZRD
         stz ZWR
         stz ZBB
         stz ZBN
         stz zlast
         stz zblk
         clc
         rts

* the next byte of the file in A; C set: the end. X, Y are not kept
zget     ldy ZRD
         cpy ZWR
         beq :m
:g       lda [ZWN],y
         and #$00FF
         iny
         sty ZRD
         clc
         rts
:m       jsr zmore
         ldy ZRD
         cpy ZWR
         bne :g
         sec
         rts
* more bytes in the ring; at the end their CRC must be the one that the
* directory has
zmore    lda ZWR
         sta zcks
         jsr zmore1
         lda cverr
         bne :r
         ldy zcks
:l       cpy ZWR
         beq :e
         lda [ZWN],y
         eor zrcrc
         and #$00FF
         asl
         asl
         tax
         lda zrcrc+1
         eor zcrt,x
         sta ZT1
         lda zrcrc+3
         and #$00FF
         eor zcrt+2,x
         sta zrcrc+2
         lda ZT1
         sta zrcrc
         iny
         bra :l
:e       lda zblk               ; the end?
         bne :r
         lda zmeth
         bne :c
         lda zsize
         ora zsize+2
         bne :r
         bra :w
:c       lda zlast
         beq :r
:w       lda zrcrc
         cmp zwant
         bne :bad
         lda zrcrc+2
         cmp zwant+2
         beq :r
:bad     jmp zbad
:r       rts
* 8 KB or some more, less at the end
zmore1   lda cverr
         bne :r
         lda ZWR
         clc
         adc #ZPIECE
         sta zstop
         lda zmeth
         beq :st
:b       lda zblk               ; in a block?
         beq :new
         cmp #1
         beq :raw
         jsr zinf
         bra :nx
:new     lda zlast              ; the last one is over
         bne :r
         ldx #1
         jsr zbits
         sta zlast
         ldx #2
         jsr zbits
         asl
         tax
         lda cverr
         bne :r
         jsr (:kind,x)
:nx      lda cverr
         bne :r
         lda zstop              ; enough?
         sec
         sbc ZWR
         beq :r
         bpl :b
:r       rts
:kind    dw zraw,zfix,zdyn,zbad
:raw     jsr zcopy
         bra :nx
:st      lda zsize+2            ; a file that is only stored
         bne :s1
         lda zsize
         beq :r
         cmp #ZPIECE
         bcc :s2
:s1      lda #ZPIECE
:s2      sta zcnt
         lda zsize
         sec
         sbc zcnt
         sta zsize
         bcs :s3
         dec zsize+2
:s3      jmp zcopy
* a stored block: its length after the rest of the byte
zraw     lda ZBN
         and #$0007
         tax
         jsr zbits
         ldx #16
         jsr zbits
         sta zcnt
         ldx #16
         jsr zbits
         eor zcnt
         inc
         beq :ok
         jmp zbad
:ok      lda #1
         sta zblk
         rts
* zcnt bytes as they are, at most 8 KB; then the block is over
zcopy    ldx #ZPIECE
:l       lda zcnt
         beq :e
         phx
         lda ZBN                ; (some may be waiting already)
         beq :g
         ldx #8
         jsr zbits
         bra :p
:g       jsr cvget
         bcc :p
         plx
         jmp zbad
:p       ldy ZWR
         sep #$20
         sta [ZWN],y
         rep #$20
         inc ZWR
         dec zcnt
         plx
         dex
         bne :l
         rts
:e       stz zblk
         rts

* the next X bits (up to 16) in A
zbits    stz ZT1
         lda #1
         sta ZT2
:l       cpx #0
         beq :r
         lda ZBN
         bne :1
         phx
         jsr zbyte
         plx
:1       dec ZBN
         lsr ZBB
         bcc :0
         lda ZT2
         tsb ZT1
:0       asl ZT2
         dex
         bra :l
:r       lda ZT1
         rts
* another byte after the bits that wait (8 at most)
zbyte    jsr cvget
         bcc :1
         inc zover              ; (the last code may look past the end)
         lda zover
         cmp #8
         bcc :0
         jsr zbad
:0       lda #0
:1       ldx ZBN
         beq :3
:2       asl
         dex
         bne :2
:3       ora ZBB
         sta ZBB
         lda ZBN
         clc
         adc #8
         sta ZBN
         rts

* ---- the codes ----
* The lengths of X codes at zlen -> the table at zttab for the codes up to 9
* bits (each word: the symbol * 16 + how long), the counts at ztcnt and the
* symbols in order at ztsym for the others
ztab     stx zn
         ldx #30
         lda #0
:z       sta zcount,x
         dex
         dex
         bpl :z
         ldx #0
:c       cpx zn
         bcs :ce
         lda zlen,x
         and #$00FF
         asl
         tay
         lda zcount,y
         inc
         sta zcount,y
         inx
         bra :c
:ce      stz zcount
         stz zoff               ; the first code of each length, where its
         stz znext              ; symbols start
         ldx #2
:o       lda zoff-2,x
         clc
         adc zcount-2,x
         sta zoff,x
         lda znext-2,x
         clc
         adc zcount-2,x
         asl
         sta znext,x
         inx
         inx
         cpx #32
         bcc :o
         ldy #30                ; the counts for the slow way
:k       lda zcount,y
         sta (ZT3),y
         dey
         dey
         bpl :k
         ldy #1022              ; no short codes yet
         lda #0
:q       sta (ZT4),y
         dey
         dey
         bpl :q
         ldx #0
:s       cpx zn
         bcc *+3
         rts
         lda zlen,x
         and #$00FF
         beq :sn
         sta ZT1                ; how long
         stx zsy
         asl
         tay
         lda zoff,y
         pha
         inc
         sta zoff,y
         lda znext,y
         sta ZT2                ; its code
         inc
         sta znext,y
         pla
         asl
         clc
         adc #32                ; (after the counts)
         tay
         txa
         sta (ZT3),y
         lda ZT1
         cmp #10
         bcs :sn
         tay                    ; the bits the other way round
         lda #0
:rv      lsr ZT2
         rol
         dey
         bne :rv
         sta ZT2
         ldy ZT1                ; every 1 << length from there
         lda #1
:sh      asl
         dey
         bne :sh
         asl
         sta zstep
         lda zsy
         asl
         asl
         asl
         asl
         ora ZT1
         sta zval
         lda ZT2
         asl
         tay
:f       lda zval
         sta (ZT4),y
         tya
         clc
         adc zstep
         tay
         cpy #1024
         bcc :f
         ldx zsy
:sn      inx
         bra :s

* a block with the usual codes
zfix     ldx #0
         sep #$20
:l       lda #8
         cpx #144
         bcc :p
         inc
         cpx #256
         bcc :p
         lda #7
         cpx #280
         bcc :p
         lda #8
:p       sta zlen,x
         inx
         cpx #288
         bcc :l
         rep #$20
         jsr zlits
         ldx #0
         sep #$20
         lda #5
:d       sta zlen,x
         inx
         cpx #32
         bcc :d
         rep #$20
         ldx #30
         jsr zdists
         lda #2
         sta zblk
         rts
zlits    ldx #288
zlits1   lda #zlc
         sta ZT3
         lda #zlt
         sta ZT4
         jmp ztab
zdists   lda #zdc
         sta ZT3
         lda #zdt
         sta ZT4
         jmp ztab
* a block with its own: the lengths are compressed too
zdyn     ldx #5
         jsr zbits
         clc
         adc #257
         sta znl
         ldx #5
         jsr zbits
         inc
         sta znd
         ldx #4
         jsr zbits
         clc
         adc #4
         sta zcnt
         ldx #18
:z       stz zlen,x
         dex
         dex
         bpl :z
         stz zi
:o       ldx #3
         jsr zbits
         sta ZT1
         ldx zi
         lda zord,x
         and #$00FF
         tax
         lda ZT1
         sep #$20
         sta zlen,x
         rep #$20
         inc zi
         lda zi
         cmp zcnt
         bcc :o
         ldx #19
         jsr zlits1
         lda znl
         clc
         adc znd
         sta zcnt
         cmp #321
         bcc :nb
:bad     jmp zbad
:nb      stz zi
:l       lda cverr
         beq *+3
         rts
         lda zi
         cmp zcnt
         bcs :le
         jsr zslit
         cmp #16
         bcs :rep
         ldx zi
         sep #$20
         sta zlen2,x
         rep #$20
         inc zi
         bra :l
:rep     bne :r17               ; 16: the one before, 3 to 6 times
         ldx zi
         beq :bad
         lda zlen2-1,x
         and #$00FF
         pha
         ldx #2
         jsr zbits
         clc
         adc #3
         bra :rp
:r17     cmp #17                ; 17, 18: zeros
         bne :r18
         pea 0
         ldx #3
         jsr zbits
         clc
         adc #3
         bra :rp
:r18     pea 0
         ldx #7
         jsr zbits
         clc
         adc #11
:rp      tay
         clc
         adc zi
         cmp zcnt
         beq :rq
         bcc :rq
         pla
         bra :bad
:rq      ldx zi
         sta zi
         pla
         sep #$20
:rl      sta zlen2,x
         inx
         dey
         bne :rl
         rep #$20
         brl :l
:le      ldx #0                 ; the letters' and lengths', the distances'
         sep #$20
:c1      lda zlen2,x
         sta zlen,x
         inx
         cpx znl
         bcc :c1
         rep #$20
         ldx znl
         jsr zlits1
         ldy #0
         ldx znl
         sep #$20
:c2      lda zlen2,x
         sta zlen,y
         inx
         iny
         cpy znd
         bcc :c2
         rep #$20
         ldx znd
         jsr zdists
         lda #2
         sta zblk
         rts
zord     dfb 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15

* the next symbol, of the letters / of the distances
zslit    lda ZBN
         cmp #9
         bcs :a
         jsr zbyte
         lda ZBN
         cmp #9
         bcs :a
         jsr zbyte
:a       lda ZBB
         and #$01FF
         asl
         tax
         ldy zlt,x
         beq :slow
         tya
         and #$000F
         tax
         eor #$FFFF
         sec
         adc ZBN
         sta ZBN
         lda ZBB
:s       lsr
         dex
         bne :s
         sta ZBB
         tya
         lsr
         lsr
         lsr
         lsr
         rts
:slow    ldx #zlc
         jmp zslow
zsdis    lda ZBN
         cmp #9
         bcs :a
         jsr zbyte
         lda ZBN
         cmp #9
         bcs :a
         jsr zbyte
:a       lda ZBB
         and #$01FF
         asl
         tax
         ldy zdt,x
         beq :slow
         tya
         and #$000F
         tax
         eor #$FFFF
         sec
         adc ZBN
         sta ZBN
         lda ZBB
:s       lsr
         dex
         bne :s
         sta ZBB
         tya
         lsr
         lsr
         lsr
         lsr
         rts
:slow    ldx #zdc
         jmp zslow
* a long code, a bit at a time: the counts and the symbols are at X
zslow    stx ZT3
         stz ZT1                ; the code, the first one of this length, how
         stz ZT2                ; many symbols are before it
         stz ZT4
         lda #2
         sta zi2
:l       lda ZBN
         bne :1
         jsr zbyte
:1       dec ZBN
         lsr ZBB
         rol ZT1
         ldy zi2
         lda (ZT3),y
         sta zval
         lda ZT1
         sec
         sbc ZT2
         cmp zval
         bcc :y
         lda ZT4
         clc
         adc zval
         sta ZT4
         lda ZT2
         clc
         adc zval
         asl
         sta ZT2
         iny
         iny
         sty zi2
         cpy #32
         bcc :l
         jsr zbad
         lda #0
         rts
:y       clc
         adc ZT4
         asl
         clc
         adc #32
         tay
         lda (ZT3),y
         rts

* a compressed block, until there is enough
zinf     lda zstop
         sec
         sbc ZWR
         beq :r
         bmi :r
         lda cverr
         bne :r
         jsr zslit
         cmp #256
         bcs :c
         ldy ZWR
         sep #$20
         sta [ZWN],y
         rep #$20
         iny
         sty ZWR
         bra zinf
:c       bne :m
         stz zblk               ; the end of the block
:r       rts
:m       sbc #257               ; a copy: how long
         cmp #29
         bcs :bad
         asl
         tay
         lda zlbase,y
         pha
         lda zlext,y
         tax
         jsr zbits
         clc
         adc 1,s
         sta 1,s
         jsr zsdis              ; from how far
         cmp #30
         bcs :bad1
         asl
         tay
         lda zdbase,y
         pha
         lda zdext,y
         tax
         jsr zbits
         clc
         adc 1,s
         sta 1,s
         pla
         eor #$FFFF
         sec
         adc ZWR
         tay                    ; Y from, X to, both in the ring's bank
         pla
         ldx ZWR
         clc
         adc ZWR
         sta ZT1
         sta ZWR
         sep #$20
         phb
         lda ZWN+2
         pha
         plb
:l       lda: 0,y
         sta: 0,x
         iny
         inx
         cpx ZT1
         bne :l
         plb
         rep #$20
         jmp zinf
:bad1    pla
:bad     jmp zbad
zlbase   dw 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115
         dw 131,163,195,227,258
zlext    dw 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0
zdbase   dw 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025
         dw 1537,2049,3073,4097,6145,8193,12289,16385,24577
zdext    dw 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13

* ---------------- writing ----------------
zwinit   stz zwn
zcinit                          ; the table of the CRC
         ldx #0
:t       txa
         sta ZT1
         stz ZT2
         ldy #8
:b       lsr ZT2
         ror ZT1
         bcc :b1
         lda ZT1
         eor #$8320
         sta ZT1
         lda ZT2
         eor #$EDB8
         sta ZT2
:b1      dey
         bne :b
         phx
         txa
         asl
         asl
         tax
         lda ZT1
         sta zcrt,x
         lda ZT2
         sta zcrt+2,x
         plx
         inx
         cpx #256
         bcc :t
         rts
* a new file in the archive: its name at X
zwbeg    lda zwn
         asl
         tay
         txa
         sta zwnam,y
         tya
         asl
         tay
         phx
         phy
         jsr cfwhere
         ply
         lda cfpos
         sta zwoff,y
         lda cfpos+2
         sta zwoff+2,y
         ldx #zwlh
         ldy #26
         jsr bput
         lda 1,s
         jsr zstrl
         jsr wput
         lda #0
         jsr wput
         plx
         jsr zraws
         jsr cfwhere
         lda cfpos
         sta zwst
         lda cfpos+2
         sta zwst+2
         lda #$FFFF
         sta zcrc
         sta zcrc+2
         rts
* it is complete: its CRC, its size
zwend    lda zwn
         asl
         asl
         tay
         lda zcrc
         eor #$FFFF
         sta zwcrc,y
         lda zcrc+2
         eor #$FFFF
         sta zwcrc+2,y
         phy
         jsr cfwhere
         ply
         lda cfpos
         sec
         sbc zwst
         sta zwsiz,y
         lda cfpos+2
         sbc zwst+2
         sta zwsiz+2,y
         lda cfpos
         sta zwst
         lda cfpos+2
         sta zwst+2
         phy
         lda zwoff+2,y
         tax
         lda zwoff,y
         clc
         adc #14
         bcc :1
         inx
:1       jsr cfseek
         lda 1,s
         clc
         adc #zwcrc
         tax
         jsr lput
         lda 1,s
         clc
         adc #zwsiz
         tax
         phx
         jsr lput
         plx
         jsr lput
         ply
         inc zwn
         lda zwst
         ldx zwst+2
         jmp cfseek
* the archive is complete: its directory
zwfin    jsr cfwhere
         lda cfpos
         sta zwst
         lda cfpos+2
         sta zwst+2
         stz zi
:l       lda zi
         cmp zwn
         bcs :e
         ldx #zwch
         ldy #16
         jsr bput
         lda zi
         asl
         asl
         pha
         clc
         adc #zwcrc
         tax
         jsr lput
         lda 1,s
         clc
         adc #zwsiz
         tax
         phx
         jsr lput
         plx
         jsr lput
         lda zi
         asl
         tay
         lda zwnam,y
         jsr zstrl
         jsr wput
         ldx #12
         jsr zput0
         pla
         clc
         adc #zwoff
         tax
         jsr lput
         lda zi
         asl
         tay
         ldx zwnam,y
         jsr zraws
         inc zi
         bra :l
:e       jsr cfwhere
         lda cfpos
         sec
         sbc zwst
         sta zwsiz
         lda cfpos+2
         sbc zwst+2
         sta zwsiz+2
         lda #$4B50
         jsr wput
         lda #$0605
         jsr wput
         ldx #4
         jsr zput0
         lda zwn
         jsr wput
         lda zwn
         jsr wput
         ldx #zwsiz
         jsr lput
         ldx #zwst
         jsr lput
         lda #0
         jmp wput
zput0    jmp zput
zwlh     hex 504B030414000000000000002100000000000000000000000000
zwch     hex 504B0102140014000000000000002100
* how long the C string A is -> A; the C string at X, out of the CRC
zstrl    tax
         ldy #0
:l       lda: 0,x
         and #$00FF
         beq :e
         inx
         iny
         bra :l
:e       tya
         rts
zraws    lda: 0,x
         and #$00FF
         beq :r
         phx
         jsr cvput
         plx
         inx
         bra zraws
:r       rts
* a byte of the file in the archive (X, Y are not kept)
zp       and #$00FF
         pha
         eor zcrc
         and #$00FF
         asl
         asl
         tax
         lda zcrc+1
         eor zcrt,x
         tay
         lda zcrc+3
         and #$00FF
         eor zcrt+2,x
         sta zcrc+2
         sty zcrc
         pla
         jmp cvput
* the character A of the IIgs, in XML: UTF-8, &amp; and the others
zc       cmp #$80
         bcs :u
         cmp #'&'
         beq :a
         cmp #'<'
         beq :l
         cmp #'>'
         beq :g
         cmp #'"'
         beq :q
         cmp #' '
         bcs zp
         cmp #9
         beq zp
         rts
:a       ldx #ze_amp
         brl zs
:l       ldx #ze_lt
         brl zs
:g       ldx #ze_gt
         brl zs
:q       ldx #ze_quot
         brl zs
:u       asl
         tax
         lda cvmuni-256,x
zuc      cmp #$0800             ; (the Unicode character A)
         bcc :2
         pha
         xba
         lsr
         lsr
         lsr
         lsr
         and #$000F
         ora #$00E0
         jsr zp
         lda 1,s
         lsr
         lsr
         lsr
         lsr
         lsr
         lsr
         and #$003F
         ora #$0080
         bra :3
:2       pha
         lsr
         lsr
         lsr
         lsr
         lsr
         lsr
         ora #$00C0
:3       jsr zp
         pla
         and #$003F
         ora #$0080
         jmp zp
ze_amp   asc '&amp;',00
ze_lt    asc '&lt;',00
ze_gt    asc '&gt;',00
ze_quot  asc '&quot;',00
* the number A (0 up), in decimal
znum     ldy #0
         sta ZT1
         ldx #0
:d       lda #0
         sta ZT2
:s       lda ZT1
         cmp zten,x
         bcc :o
         sbc zten,x
         sta ZT1
         inc ZT2
         bra :s
:o       lda ZT2
         bne :p
         cpy #0
         bne :p
         cpx #8
         bne :n
:p       ora #'0'
         iny
         phx
         phy
         jsr zp
         ply
         plx
:n       inx
         inx
         cpx #10
         bcc :d
         rts
zten     dw 10000,1000,100,10,1
* the C string at X. A byte over 127 is two others (tools/mkxml.py, pack); 1:
* ztn in decimal, 2: the digit ztd, 3: so many decimals
zs
zt       lda: 0,x
         and #$00FF
         beq :r
         phx
         jsr :c
         plx
         inx
         bra zt
:r       rts
:c       cmp #$80
         bcc :1
         asl
         tax
         lda zspair-256,x
         pha
         and #$00FF
         jsr :c
         pla
         xba
         and #$00FF
         bra :c
:1       cmp #4
         bcs :p
         cmp #2
         beq :2
         bcs :3
         lda ztn
         jmp znum
:2       lda ztd
         ora #'0'
:p       jmp zp
:3       lda ztd
         beq :r
         pha
         lda #'.'
         jsr zp
:30      lda #'0'
         jsr zp
         pla
         dec
         pha
         bne :30
         pla
         rts

* ---- data ----
zeof     dw 2
         dw 0
         adrl 0
zmark    dw 3
         dw 0
         dw 0
         adrl 0
zents    dw 0
zleft    dw 0
zdir     adrl 0
zhd      ds 48
znam     dw 0
zmeth    dw 0
zsize    adrl 0
zstop    dw 0
zlast    dw 0
zblk     dw 0                   ; 0 none, 1 stored, 2 compressed
zcnt     dw 0
zover    dw 0
zn       dw 0
zsy      dw 0
zstep    dw 0
zval     dw 0
znl      dw 0
znd      dw 0
zi       dw 0
zi2      dw 0
zcount   ds 32
zoff     ds 34
znext    ds 34
         DO ZOWN                ; (sheets.s has them in cfout)
zlen     ds 322
zlen2    ds 322
zlt      ds 1024
zdt      ds 1024
zlc      ds 32+580
zdc      ds 32+66
         FIN
ztn      dw 0
ztd      dw 0
zwn      dw 0
zwst     adrl 0
zcrc     adrl 0
zrcrc    ds 5                   ; (the reader's; a byte more is read)
zwant    adrl 0
zcks     dw 0
zwnam    ds 16
zwoff    ds 32
zwcrc    ds 32
zwsiz    ds 32
zcrt     ds 1024
