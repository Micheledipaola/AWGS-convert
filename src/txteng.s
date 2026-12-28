* AWGS Convert - texts: the source character by character as the IIgs has it
* (cvgetc), the new file (cvputc). DOS, Windows, WordStar, AppleWorks, Teach;
* the formats with styles are in styles.s and docrd.s. The segments without
* texts (sheets.s) do not have it.
* From GS Transporter Tools (github.com/Micheledipaola/pct-tools), MIT License
* ---------------- the conversion: cvsrc -> pathbuf ----------------
cvrun1   lda cvphas             ; (the table is there already)
         cmp #2
         beq :ph
         stz cvloss
         stz stnh               ; (the free memory: what is asked for)
:ph      stz cverr
         stz cvcr
         stz cvback
         stz cvll
         stz cvlast
         stz cvop
         stz cvtot
         stz cvtot+2
         stz awleft
         stz awcr
         stz awlen
         stz awacc
         lda #1                 ; WordStar: at the start of a line
         sta wsbol
         stz wslast
         stz wshy
         stz cvsty
         stz wpnext
         stz wponce
         stz cvosty
         stz tenr
         stz terl
         stz terl+2
         lda cvjoin
         sta cvpar
         lda cvfrom             ; these have paragraphs already
         cmp #4
         bcc :o
         stz cvjoin
         beq :o                 ; (AppleWorks's have columns, often)
         lda #1
         sta cvpar
:o       DO TBL
         lda cvphas
         cmp #2
         beq :tb
         FIN
         jsr cvopen
         bcc :a
         rts
:a       lda cvfrom
         jsr cvistab            ; a table: tables.s
         bcc :a1
         DO TBL
:tb      jsr tbrun
         bcs :tbr
         lda cvphas
         cmp #1
         bne :tb2
         clc
:tbr     rts
:tb2     jmp :c2
         FIN
:a1      jsr :begin             ; what the format has before the text
         lda cverr
         bne :a2
         jsr cvmake             ; the new file
         bcs *+5
         jmp :c
:a2      jsr cvclose
         jsr stdone
         sec
         rts
:begin   lda cvfrom
         cmp #3
         bne *+5
         jmp terd
         cmp #4
         bne *+5
         jmp awhead
         cmp #12
         bne *+5
         jmp rtstart
         cmp #13
         bne *+5
         jmp wp5head
         cmp #15
         bne *+5
         jmp aghead
         DO REV
         cmp #17
         bne *+5
         jmp wdhead
         FIN
         DO NWT
         cmp #19
         bcc *+5
         jmp nxhead
         FIN
         rts
:start   lda cvto
         DO NWT
         cmp #17
         bcc *+5
         jmp nxstart
         FIN
         bne *+5
         jmp testart
         cmp #2
         bne *+5
         jmp awstart
         cmp #10
         bne *+5
         jmp rtfhead
         cmp #11
         bne *+5
         jmp agstart
         cmp #14
         bne *+5
         jmp dcstart
         cmp #12
         bcc :sr
         jmp wpstart
:sr      rts
:finish  lda cvto
         DO NWT
         cmp #17
         bcc *+5
         jmp nxend
         FIN
         cmp #2
         bne *+5
         jmp awend
         cmp #10
         bne *+5
         jmp rtfend
         cmp #11
         bne *+5
         jmp agend
         cmp #14
         bne *+5
         jmp dcend
         cmp #12
         bcc :sr
         jmp wpend
:c       jsr :start
:l       lda cverr
         beq *+5
         jmp :end
         jsr cvc
         bcs :eof
         cmp #13
         beq :cr
         sta cvlast
         inc cvll
         jsr cvputc
         bra :l
:cr      lda cvjoin             ; the end of a line: of a paragraph too?
         beq :out
         lda cvll               ; a short line ends one
         cmp #50
         bcc :out
         jsr cvc                ; and so does what comes after it: an empty
         bcs :oute              ; or indented line, a list
         sta cvbk
         inc cvback
         cmp #13
         beq :out
         cmp #12
         beq :out
         cmp #9
         beq :out
         cmp #' '
         beq :out
         cmp #'-'
         beq :out
         cmp #'*'
         beq :out
         lda cvlast             ; no: a space, or nothing after a hyphen
         cmp #' '
         beq :j
         cmp #'-'
         beq :j
         lda #' '
         jsr cvputc
:j       lda #1                 ; (the paragraph's first line was long: the
         sta cvll               ; next ones count from their start)
         bra :l
:out     lda #13
         jsr cvputc
         stz cvll
         bra :l
:oute    lda #13
         jsr cvputc
:eof     jsr :finish
         jsr cvflush
:end     jsr cvclose
         lda cverr
         bne :bad
         lda cvto               ; Teach: the resource fork
         bne :c3
         jsr cvteach
:c3      jsr stdone
:c2      jsr cvoclose
         lda cverr
         bne :bad
         clc
         rts
:bad     jsr cvoclose
         jsr stdone
         lda #pathbuf+2         ; half a file: removed
         sta dspath
         lda pbank
         sta dspath+2
         GSOS $2002;dsparm      ; DestroyGS
         sec
         rts

* the next character, with one that was put back
cvc      lda cvback
         beq cvgetc
         stz cvback
         lda cvbk
         clc
         rts

* ---- a character of the source, as the IIgs has it; C set: the end ----
cvgetc   lda cvfrom
         asl
         tax
         jmp (:t,x)
:t       dw :l,:l,:l,:te,awget,wsget,wsget,:l,:l,:l,:l,:l
         dw rtfget,wp5get,wp4get,agget
         DO REV
         dw 0,wdget
         FIN
         DO NWT
         dw 0,dxget,otget,0,0,0,0,0,mwget
         FIN
:te      jsr ternext            ; (Teach's styles)
:l       jsr cvget
         bcc *+3
         rts
         cmp #10                ; LF: after CR nothing, alone a Return
         bne :1
         lda cvcr
         beq :ret
         stz cvcr
         bra :l
:1       stz cvcr
         cmp #13
         bne :2
         inc cvcr
:ret     lda #13
         clc
         rts
:2       cmp #$1A               ; Control-Z: the end of a DOS text
         bne :3
         lda cvfrom
         cmp #2
         bcs :l
         sec
         rts
:3       cmp #$20
         bcs :4
         cmp #9
         beq :ok
         cmp #12
         beq :ok
         bra :l                 ; other control characters: left out
:4       cmp #$7F
         beq :l
         cmp #$80
         bcc :ok
         ldy cvfrom
         cpy #3
         beq :ok
         pha                    ; through the table of the set
         tya
         asl
         tay
         pla
         clc
         adc cvtofs,y
         tax
         lda cvtin-$80,x
         and #$00FF
         bne :ok
         inc cvloss
         lda #'?'
:ok      clc
         rts
cvtofs   dw 0,128,256

* ---- write a character ----
* (a change of style first)
cvputc   sta cvpch
         lda cvsty
         cmp cvosty
         beq :same
         lda cvpch              ; (AppleWorks's end at a Return by themselves)
         cmp #13
         bne :ch
         lda cvto
         cmp #2
         beq :same
:ch      jsr cvstch
         lda cvsty
         sta cvosty
:same    lda cvto
         asl
         tax
         lda cvpch
         jmp (:t,x)
:t       dw cvputx,cvputx,awput,cvputx,cvputx,cvputx,0,0,0,0
         dw rtfput,agput,wpput,wpput,dcput
         DO NWT
         dw 0,0,dxput,otput
         FIN
cvputx   ldx cvto
         cpx #2
         bcs :dos
         cmp #12                ; Teach has no page breaks
         bne :w
         cpx #0
         bne :w
         lda #13
:w       jmp cvput
:dos     cmp #13
         bne :d1
         jsr cvput
         lda #10
         jmp cvput
:d1      cmp #$80
         bcc :w
         cmp #$C9               ; ...
         bne :d2
         cpx #5
         beq :d2
         lda #'.'
         jsr cvput
         lda #'.'
         jsr cvput
         lda #'.'
         jmp cvput
:d2      sta tch
         txa                    ; 3, 4, 5: the tables 0, 1, 2
         sec
         sbc #3
         xba
         lsr
         clc
         adc tch
         tax
         lda cvtout-$80,x
         and #$00FF
         bne :w
         inc cvloss
         lda #'?'
         bra :w

* ---- AppleWorks word processor, reading ----
awhead   lda #300               ; the header, then the line records
         sta cnt
         ldx #0
:l       phx
         jsr cvget
         plx
         bcs :bad
         cpx #4
         bne :1
         cmp #$4F
         bne :bad
:1       cpx #183               ; written by 3.0: the first record is not one
         bne :2
         sta awv3
:2       inx
         cpx cnt
         bcc :l
         lda awv3
         beq :ok
         jsr cvget
         jsr cvget
:ok      clc
         rts
:bad     lda cverr
         bne :b1
         lda #$FFFE
         sta cverr
:b1      sec
         rts
awget    lda awleft
         beq :rec
         dec awleft
         jsr cvget
         bcs :r
         and #$007F
         cmp #$20
         bcs :ok
         cmp #$0B               ; a sticky space
         beq :sp
         cmp #$16               ; a tab
         beq :tab
         cmp #9                 ; 1 to 8: a style begins, ends
         bcs awget
         tay
         lda awstys,y
         and #$00FF
         tax
         tya
         lsr                    ; (odd: it begins)
         jsr styset
         bra awget
:tab     lda #9
         bra :ok
:sp      lda #' '
:ok      clc
:r       rts
:rec     lda awcr               ; the Return at the end of the line
         beq :new
         stz awcr
:ret     stz cvsty              ; (styles go no further)
         lda #13
         clc
         rts
:new     jsr cvget              ; the next record
         bcs :r
         sta awb
         jsr cvget
         bcs :r
         cmp #$00FF
         beq :end
         cmp #$00D0             ; an empty line
         beq :ret
         cmp #$00E9             ; a new page
         beq :ff
         cmp #0
         bne :new               ; another command
         lda awb
         cmp #2
         bcc :new
         jsr cvget              ; the column, or $FF: a ruler
         bcs :r
         sta tch
         jsr cvget              ; the length, bit 7: Return
         bcs :r
         ldx tch
         cpx #$00FF
         beq :rul
         pha
         and #$007F
         sta awleft
         pla
         and #$0080
         sta awcr
         brl awget
:rul     lda awb
         dec
         dec
         sta awb
:rl      lda awb
         beq :new
         dec awb
         jsr cvget
         bcc :rl
         rts
:ff      lda #12
         clc
         rts
:end     sec
         rts

awstys   dfb 0,1,1,$40,$40,$80,$80,4,4
wsstys   dfb 2,1,4,1,$13,4,$14,$40,$16,$80,$19,2,0,0

* ---- WordStar, reading (all versions) ----
* Up to 4 the last letter of a word has bit 7 on; 5 to 7 have a header and
* "symmetrical sequences" ($1D, a count, a type...) for tabs, fonts, notes.
* Lines that the word wrap made end with $8D: a paragraph is put together
* again. Left out: dot commands (but .PA, a new page), notes.
wsget    jsr cvget
         bcs :end
         cmp #$1D
         bne *+5
         jmp :sym
         cmp #$1B
         bne *+5
         jmp :ext
         cmp #$1A               ; the end (the style library may follow)
         beq :end
         cmp #$8D
         bne *+5
         jmp :soft
         cmp #$8C               ; where a page ended
         beq wsget
         cmp #$A0
         bne *+5
         jmp :sp
         and #$007F
         cmp #13
         bne *+5
         jmp :ret
         cmp #12
         beq :ret
         cmp #9
         bne *+5
         jmp :tab
         cmp #$0F               ; a binding space
         beq :bs
         cmp #$1F               ; a word broken here: no hyphen, no space
         beq :hy
         sta cvnb
         cmp #$20
         bcc :sty
         cmp #$7F
         beq wsget
         cmp #'.'
         bne :out
         ldx wsbol
         cpx #1
         bne *+5
         jmp :dot
:out     stz wsbol
         stz wshy
         sta wslast
         clc
         rts
:end     sec
         rts
:sty     ldx #0                 ; each of these begins or ends a style
:y1      lda wsstys,x
         and #$00FF
         beq :y3
         sta wst
         lda cvnb
         cmp wst
         beq :y2
         inx
         inx
         bra :y1
:y2      lda wsstys+1,x
         and #$00FF
         cmp #2                 ; (^Y was a colour up to 4)
         bne :y4
         ldy cvfrom
         cpy #5
         beq :y3
:y4      tax
         jsr stytog
:y3      jmp wsget
:bs      lda #' '
         bra :out
:hy      inc wshy
         brl wsget
:ret     ldx #1
         stx wsbol
         stx wslast
         stz wshy
         clc
         rts
:soft    ldx wsbol              ; a space between the lines, if there is none
         lda #2
         sta wsbol
         cpx #0
         bne :l
         lda wshy
         bne :l
         lda wslast
         cmp #' '
         beq :l
         lda #' '
         sta wslast
         clc
         rts
:l       jmp wsget
* soft spaces: after a space they justify the line, after a soft return they
* are the margin; anywhere else they were a tab
:sp      lda wsbol
         cmp #2
         beq :l
         lda wslast
         cmp #' '
         beq :l
         cmp #9
         beq :l
:tab     lda #9
         brl :out
* a dot command: up to the end of its line
:dot     jsr :dc
         bcc *+5
         jmp :end
         sta wst
         cmp #13
         beq :l
         jsr :dc
         bcc *+5
         jmp :end
         cmp #13
         beq :l
         xba
         ora wst
         sta wst
:d1      jsr :dc
         bcc *+5
         jmp :end
         cmp #13
         bne :d1
         lda wst
         cmp #$4150             ; PA
         bne :l
         lda #12
         clc
         rts
:dc      jsr cvget
         bcs :r
         cmp #$1D
         bne :dc1
         jsr :skip
         bcc :dc
         rts
:dc1     and #$007F
         jsr upc
         clc
:r       rts
:sym     lda cvfrom             ; (3 and 4 had none)
         cmp #5
         bne *+5
         jmp wsget
         jsr :skip
         bcc *+5
         jmp :end
         lda wst
         cmp #9
         beq :tab
         jmp wsget
* over a symmetrical sequence; its type in wst
:skip    jsr cvget
         bcs :r
         sta wsn
         jsr cvget
         bcs :r
         xba
         ora wsn
         sta wsn
         beq :sk0
         jsr cvget
         bcs :r
         sta wst
:s1      dec wsn
         beq :sk0
         jsr cvget
         bcs *+5
         jmp :s1
         rts
:sk0     clc
         rts
* $1B, a character of the PC's set (437), $1C
:ext     jsr cvget
         bcs :e1
         pha
         jsr cvget
         pla
         cmp #$80
         bcc :x1
         tax
         lda cvtin,x            ; (the second table)
         and #$00FF
         bne :x2
         inc cvloss
         lda #'?'
:x2      jmp :out
:x1      cmp #$20
         bcs :x2
         jmp wsget
:e1      sec
         rts

* ---- AppleWorks word processor, writing ----
* Lines of CVAWW characters with no side margins (a DOS text has its own
* lines of up to 80), or of CVAWP with the usual ones (paragraphs)
awstart  ldx #0
:h       lda cvawh,x
         and #$00FF
         cpx #91                ; the smallest margin on the screen
         bne :h1
         ldy cvpar
         beq :h1
         lda #10
:h1      phx
         jsr cvput
         plx
         inx
         cpx #300
         bcc :h
         lda #CVAWP
         sta awmax
         lda cvpar
         bne :r
         lda #CVAWW
         sta awmax
         lda #0                 ; left margin 0, right margin 0
         ldx #$D9
         jsr awcmd
         lda #0
         ldx #$DA
         jmp awcmd
:r       rts
awcmd    phx
         jsr cvput
         pla
         jmp cvput
awput    sta awch
         jsr awflac
         lda awch
         cmp #13
         beq :cl
         cmp #12
         bne :1
:cl      jsr awclose            ; (the styles end with the paragraph)
         lda awch
:1       cmp #13
         bne :2
         lda awlen
         bne :cr
         lda #0                 ; an empty line
         ldx #$D0
         jmp awcmd
:cr      lda #$80
         jmp awline
:2       cmp #12
         bne :3
         lda awlen
         beq :ff
         lda #$80
         jsr awline
:ff      lda #0
         ldx #$E9
         jmp awcmd
:3       cmp #9                 ; a tab: up to the next multiple of 8
         bne :4
:t       lda #' '
         jsr awadd
         lda awlen
         and #7
         bne :t
         rts
:4       cmp #$80
         bcc awadd
         cmp #$C9               ; ...
         bne :5
         lda #'.'
         jsr awadd
         lda #'.'
         jsr awadd
         lda #'.'
         bra awadd
:5       tax
         lda cvasc-$80,x
         and #$00FF
         bne :6
         inc cvloss
         lda #'?'
         bra awadd
:6       cmp #$80
         bcc awadd
         inc awacc
         and #$007F
         jmp awadd
* an accented letter before this character (awch): at a word's end an
* apostrophe follows it
awflac   lda awacc
         beq :r
         stz awacc
         lda awch
         cmp #$80
         bcc :a
         tax                    ; (another accent, or a curly quote)
         lda cvasc-$80,x
         and #$007F
:a       cmp #$27
         beq :r
         jsr upc
         cmp #'A'
         bcc :ap
         cmp #'Z'+1
         bcc :r
:ap      lda #$27
         ldx cvto
         cpx #12
         bne awadd
         jmp wpch
:r       rts
* a character into the line; a full line is written up to its last space
awadd    ldx awlen
         sep #$20
         sta awbuf,x
         rep #$20
         inx
         stx awlen
         cpx awmax
         bcs :full
         rts
:full    lda awbuf-1,x
         and #$00FF
         cmp #' '
         beq :cut
         dex
         bne :full
         ldx awlen              ; no space in it: all of it
:cut     stx awcut
         lda awlen
         pha
         stx awlen
         lda #0
         jsr awline             ; (no Return)
         pla
         sec
         sbc awcut
         sta awlen
         beq :r
         ldx awcut              ; the rest begins the next line
         ldy #0
:m       lda awbuf,x
         sep #$20
         sta awbuf,y
         rep #$20
         inx
         iny
         cpy awlen
         bcc :m
:r       rts
* write awbuf as a text record, A = $80 with a Return; then empty
awline   sta awb
         lda awlen
         inc
         inc
         jsr cvput
         lda #0
         jsr cvput
         lda #0
         jsr cvput
         lda awlen
         ora awb
         jsr cvput
         ldx #0
:l       cpx awlen
         bcs :r
         lda awbuf,x
         phx
         jsr cvput
         plx
         inx
         bra :l
:r       stz awlen
         rts
awend    lda awacc              ; the last line, and the end marks
         beq :1
         stz awacc
         lda #$27
         jsr awadd
:1       lda awlen
         beq :2
         lda #$80
         jsr awline
:2       lda #$FF
         jsr cvput
         lda #$FF
         jmp cvput

* ---- Teach's resource fork: its styles ----
cvteach  GSOS $2014;cvocl       ; close the data fork, open the other
         lda #1
         sta cvoo+10
         GSOS $2010;cvoo
         bcs :e
         lda cvoo+2
         sta cvocl+2
         sta cvwr+2
         jmp teend
:e       sta cverr
         rts

