* AWGS Convert - compound files ([MS-CFB]), reading: a disk inside a file, with
* sectors of 512 bytes, chains (FAT), a directory; the streams under 4096
* bytes are in pieces of 64 in another one. Where each piece of the stream is
* in the file goes in a block of memory; cvget then reads the stream as if
* it were a file (cvfill calls olfill).
* (C) 2026 Michele Di Paola - MIT License
OLM      = $68                  ; dp: where the stream's pieces are (longs)
OLR      = $6C                  ; the same for the small streams' own
OLMAX    = 16384                ; pieces at most: 8 MB

* read the header; C set: cverr
olopen   stz olon
         lda #$FFFF
         sta olfc
         lda #0
         tax
         ldy #cfbuf
         jsr olraw
         bcs :r
         lda cfbuf+$1E          ; sectors of 512 bytes
         cmp #9
         bne olbad
         ldx #0
         txy
:l       lda cfbuf+$4C,y        ; where the FAT is: 109 sectors
         sta oldif,x
         iny
         iny
         iny
         iny
         inx
         inx
         cpx #218
         bcc :l
         lda cfbuf+$30          ; the directory
         sta oldst
         lda cfbuf+$3C          ; the small streams' FAT
         sta olmst
         jsr olents             ; the first entry: where the small ones are
         bcs :r
         lda olsb+$74
         sta olrst
         lda olsb+$78
         sta olrsz
         lda olsb+$7A
         sta olrsz+2
         stz OLR
         stz OLR+2
         clc
:r       rts
olbad    lda #$FFFE             ; (damaged)
         sta cverr
         sec
         rts
olents   lda oldst              ; the directory's first sector
olsec    ldy #olsb              ; the sector A -> Y
olsecy   inc                    ; (the header is before)
         stz olt
         sta olt+1
         lda olt+2
         and #$00FF
         sta olt+2
         asl olt
         rol olt+2
         lda olt
         ldx olt+2
* 512 bytes at X:A of the file -> Y; C set: cverr
olraw    sta olmk+6
         stx olmk+8
         sty olrd+4
         lda #512
olrawn   sta olrd+8
         lda pbank
         sta olrd+6
         lda cvso+2
         sta olmk+2
         sta olrd+2
         GSOS $2016;olmk        ; SetMark
         bcs :e
         GSOS $2012;olrd        ; Read
         bcc :r
         cmp #$004C
         bne :e
         clc                    ; (a last sector that is not whole)
:r       rts
:e       sta cverr
         sec
         rts
olmk     dw 3
         dw 0
         dw 0
         adrl 0
olrd     dw 4
         dw 0
         adrl 0
         adrl 0
         adrl 0

* the sector after A in its chain; C set: there is none
olnext   pha
         xba                    ; / 128: which sector of the FAT
         asl
         and #$01FF
         tax
         lda 1,s
         and #$0080
         beq :0
         inx
:0       cpx olfc
         beq :have
         cpx #109
         bcs :big
         phx
         txa
         asl
         tax
         lda oldif,x
         ldy #olfb
         jsr olsecy
         plx
         bcs :no
         stx olfc
:have    pla
         and #$007F
         asl
         asl
         tax
         lda olfb+2,x
         bne :end
         lda olfb,x
         clc
         rts
:end     sec
         rts
:big     lda #$FFFB
         sta cverr
:no      pla
         sec
         rts

* the stream whose name is at X (its length, then ASCII): olst, olsz; C set:
* there is none
olfind   stx olnm
         lda oldst
:s       sta olds
         jsr olsec
         bcs :no
         ldy #0
:e       lda olsb+$40,y         ; its length, twice, with a zero
         lsr
         dec
         sta cvnb
         ldx olnm
         lda: 0,x
         and #$00FF
         cmp cvnb
         bne :n
         phy
:c       inx
         lda: 0,x
         and #$00FF
         cmp olsb,y
         bne :cn
         iny
         iny
         dec cvnb
         bne :c
         ply
         lda olsb+$74,y
         sta olst
         lda olsb+$78,y
         sta olsz
         lda olsb+$7A,y
         sta olsz+2
         clc
         rts
:cn      ply
:n       tya
         clc
         adc #128
         tay
         cpy #512
         bcc :e
         lda olds
         jsr olnext
         bcc :s
:no      sec
         rts

* the stream olst, olsz becomes what cvget reads; C set: cverr
olmap    lda olsz+2
         bne :b
         lda olsz
         cmp #4096
         bcs :b
         lda OLR                ; a small one: first where they all are
         ora OLR+2
         bne :s
         lda olsz
         pha
         lda olst
         pha
         lda olrst
         sta olst
         lda olrsz
         sta olsz
         lda olrsz+2
         sta olsz+2
         jsr :b
         pla
         sta olst
         pla
         sta olsz
         stz olsz+2
         bcs :r
         lda OLM
         sta OLR
         lda OLM+2
         sta OLR+2
:s       jmp olmini
:r       rts
:b       lda #512
         sta olun
         stz olon
         lda olsz+2             ; how many
         cmp #$007F
         bcs :big
         lda olsz               ; / 512, up
         clc
         adc #511
         sta olt
         lda olsz+2
         adc #0
         sta olt+2
         lda olt+1
         lsr
         sta oln
         jsr olblk
         bcs :r
         stz oli
         lda olst
:l       ldx oln
         beq :ok
         pha
         inc                    ; (A + 1) * 512
         stz olt
         sta olt+1
         lda olt+2
         and #$00FF
         sta olt+2
         asl olt
         rol olt+2
         ldy oli
         lda olt
         sta [OLM],y
         iny
         iny
         lda olt+2
         sta [OLM],y
         iny
         iny
         sty oli
         pla
         dec oln
         beq :ok
         jsr olnext
         bcc :l
         jmp olbad              ; the chain ends too early
:ok      jsr olrew
         clc
         rts
:big     lda #$FFFB
         sta cverr
         sec
         rts
olblk    lda oln                ; memory for it
         inc
         asl
         asl
         jsr stget
         bcs :r
         lda STN
         sta OLM
         lda STN+2
         sta OLM+2
:r       rts
olmini   lda #64
         sta olun
         lda olsz
         clc
         adc #63
         lsr
         lsr
         lsr
         lsr
         lsr
         lsr
         sta oln
         jsr olblk
         bcs :r
         stz oli
         lda olst
:l       ldx oln
         beq :ok
         pha
         lsr                    ; / 8: which sector, 4 bytes each
         and #$FFFC
         tay
         lda 1,s
         and #$0007             ; * 64: where in it
         xba
         lsr
         lsr
         clc
         adc [OLR],y
         pha
         iny
         iny
         lda [OLR],y
         adc #0
         tax
         ldy oli
         pla
         sta [OLM],y
         iny
         iny
         txa
         sta [OLM],y
         iny
         iny
         sty oli
         dec oln
         beq :last
         lda 1,s                ; the next one: the small streams' FAT
         xba
         asl
         and #$01FF
         tax
         lda 1,s
         and #$0080
         beq :0
         inx
:0       stx cvnb
         lda olmst
:f       ldx cvnb
         beq :fd
         dec cvnb
         jsr olnext
         bcc :f
:bad     pla
         jmp olbad
:fd      jsr olsec
         bcs :bad
         pla
         and #$007F
         asl
         asl
         tax
         lda olsb,x
         bra :l
:last    pla
:ok      jsr olrew
         clc
:r       rts

* go on reading from the start / from X:A of the stream
olrew    lda #0
         tax
olseek   sta olps
         stx olps+2
         stz cvip
         stz cvil
         lda #1
         sta olon
         rts
* where the next byte is -> X:A
olwhere  lda cvil
         sec
         sbc cvip
         sta cvnb
         lda olps
         sec
         sbc cvnb
         pha
         lda olps+2
         sbc #0
         tax
         pla
         rts
* the buffer is empty: more
olfill   lda #CVBUF
         ldy #cfbuf
         jsr olpart
         sta cvil
         rts
* 512 bytes at X:A of the stream -> Y (what cvget reads stays)
olpage   sta olsv
         stx olsv+2
         sty olto
         ldx #2
:k       lda olps,x             ; keep the place
         sta olkp,x
         lda olsv,x
         sta olps,x
         dex
         dex
         bpl :k
         lda #512
:l       sta olleft
         ldy olto
         jsr olpart
         cmp #0
         beq :d
         pha
         clc
         adc olto
         sta olto
         pla
         eor #$FFFF
         sec
         adc olleft
         bne :l
:d       lda olkp
         sta olps
         lda olkp+2
         sta olps+2
         rts
* at most A bytes from olps, as many as there are together -> Y; A: how many
olpart   sta olmx
         sty olrd+4
         lda olsz               ; what is left
         sec
         sbc olps
         tax
         lda olsz+2
         sbc olps+2
         bcs *+5
         jmp :none
         bne :a
         cpx #0
         bne *+5
         jmp :none
         cpx olmx
         bcs :a
         stx olmx
:a       lda olps               ; the piece: / 512 (or 64), 4 bytes each
         sta olt
         lda olps+2
         sta olt+2
         ldx #7
         lda olun
         cmp #64
         bne :s
         ldx #4
:s       lsr olt+2
         ror olt
         dex
         bne :s
         lda olt
         and #$FFFC
         tay
         lda olun
         dec
         and olps               ; where in it
         sta cvnb
         clc
         adc [OLM],y
         sta olmk+6
         iny
         iny
         lda [OLM],y
         adc #0
         sta olmk+8
         dey
         dey
         lda olun
         sec
         sbc cvnb
         sta cvnb               ; as far as its end, and the next ones if they
:m       lda cvnb               ; are after it in the file too
         cmp olmx
         bcs :full
         lda [OLM],y
         clc
         adc olun
         sta olt
         iny
         iny
         lda [OLM],y
         adc #0
         sta olt+2
         iny
         iny
         lda [OLM],y
         cmp olt
         bne :go
         iny
         iny
         lda [OLM],y
         dey
         dey
         cmp olt+2
         bne :go
         lda cvnb
         clc
         adc olun
         sta cvnb
         bra :m
:full    lda olmx
         sta cvnb
:go      lda cvnb
         jsr olrawn
         bcs :none
         lda olps
         clc
         adc cvnb
         sta olps
         bcc :g1
         inc olps+2
:g1      lda cvnb
         rts
:none    lda #0
         rts

* ---- data ----
olon     dw 0                   ; cvget reads a stream
olfc     dw 0                   ; which sector of the FAT is in olfb
oldst    dw 0
olds     dw 0
olmst    dw 0
olrst    dw 0
olrsz    adrl 0
olst     dw 0
olsz     adrl 0
olun     dw 0
oln      dw 0
oli      dw 0
olnm     dw 0
olps     adrl 0
olkp     adrl 0
olsv     adrl 0
olleft   dw 0
olto   dw 0
olmx     dw 0
olt      ds 6
oldif    ds 220
olfb     ds 512
olsb     ds 512
