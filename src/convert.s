* AWGS Convert - File > Convert...: texts between DOS, Windows, the IIgs, and
* what goes with tables.s (tables), styles.s (formats with styles), awgs.s
* (AppleWorks GS spreadsheets), office.s (Word 97 and Excel 97).
* From GS Transporter Tools (github.com/Micheledipaola/pct-tools), MIT License
* The file is read and written a buffer at a time (cfbuf, cfout), so it can
* be of any length. Every character passes as the IIgs has it (Mac Roman,
* Return = 13): cvgetc makes it from the source, cvputc writes it as the
* destination wants. The tables are in cvtabs.s (../tools/mkcvt.py). The
* source is only read.
* cvfrom: 0 DOS 850, 1 DOS 437, 2 Windows, 3 IIgs, 4 AppleWorks WP, 5 WordStar
* 3-4, 6 WordStar 5-7, 7 CSV, 8 dBASE, 9 Lotus, 10 AppleWorks DB, 11 its SS,
* 12 RTF, 13 WordPerfect 5, 14 WordPerfect 4, 15 AppleWorks GS WP, 16 its SS,
* 17 Word 97, 18 Excel 97
* cvto: 0 Teach, 1 text, 2 AppleWorks WP, 3 DOS 850, 4 DOS 437, 5 Windows, 6
* AppleWorks SS, 7 its DB, 8 CSV with commas, 9 CSV with semicolons, 10 RTF,
* 11 AppleWorks GS WP, 12 WordPerfect IIgs, 13 WordPerfect 4.2, 14 Word 97,
* 15 Excel 97, 16 AppleWorks GS SS. Also from 17 Word 97, 18 Excel 97: these and
* to 16 are in the third segment, that is made from the same sources (REV = 1)

CVAWW    = 76                   ; AppleWorks lines: characters at most
CVAWP    = 59                   ; the same, lines joined into paragraphs
A_CVERR  = 3                    ; alerts, as in ../res/app.py
A_CVBIN  = 4
A_CVBAD  = 5
A_CVSAME = 6
A_CVDONE = 7
A_CVLOSS = 8
A_CVNOT  = 9
A_CVTAB  = 10
A_CVMANY = 11
A_CVBIG  = 12
A_CVKIND = 13
A_CVCALC = 14
S_CVIN   = $1007                ; strings
S_CVOUT  = $1008
S_EXT    = $1100                ; + cvto: the ends of the names
S_KIND   = $1120                ; + 0-6: files that cannot be read
S_FIELD  = $1130                ; words that go into a file
S_SHEET  = $1131
S_PAPER  = $1132
S_NA     = $1133
S_ERR    = $1134
P_FROM   = $310                 ; the first items of the pop-up menus
P_TO     = $340
P_TAB    = $360

         DO UI                  ; (all this only in the segment with windows)
* the words that go into a file, once
cvstrs   lda #S_FIELD
         ldx #stfld
         jsr string
         lda #S_SHEET
         ldx #stsht
         jsr string
         lda #S_PAPER
         ldx #stpap
         jsr string
         lda #S_NA
         ldx #stna
         jsr string
         lda #S_ERR
         ldx #sterr
         jmp string
convert  lda #S_CVIN            ; "The file to convert:"
         jsr getfile
         bcc *+3
         rts
         ldx #0                 ; its path (pathbuf is used again below)
:p       lda pathbuf+2,x
         sta cvsrc,x
         inx
         inx
         cpx #258
         bcc :p
         ldx #0                 ; its name, a Pascal string for the window
         sep #$20
         lda namebuf+2          ; (length word, then the name)
         cmp #33
         bcc :nl
         lda #32
:nl      sta cvname
         rep #$20
:n       lda namebuf+4,x
         sta cvname+1,x
         inx
         inx
         cpx #32
         bcc :n
         jsr wait
         jsr cvguess            ; what is it?
         php
         jsr arrow
         plp
         bcc :win
         jmp cvfail
:win     jsr cvwin              ; the choices
         bcc :go
         rts
:go      ldx cvfrom             ; Word to Word, Excel to Excel...: no
         lda cvsame,x
         and #$00FF
         cmp cvto
         bne :go1
         lda #A_CVKIND
         jsr alert
         bra :win
:go1     jsr cvoname            ; Save as..., with a name to start from
         lda #S_CVOUT
         ldx #cvonm
         jsr putfile
         bcc :same
         rts
:same    lda pathbuf+2          ; not over the file being read
         cmp cvsrc
         bne :ok
         tay
         ldx #0
:sc      lda pathbuf+4,x
         and #$00FF
         jsr upc
         sta tch
         lda cvsrc+2,x
         and #$00FF
         jsr upc
         cmp tch
         bne :ok
         inx
         dey
         bne :sc
         lda #A_CVSAME
         jmp alert
:ok      jsr wait
         jsr cvrun
         php
         jsr arrow
         plp
         bcc :done
         jmp cvfail
:done    lda #cvsub             ; *0 = the new file's name
         sta subs
         lda pbank
         sta subs+2
         inc nsubs
         ldx #0
:dn      cpx namebuf+2
         bcs :dz
         lda namebuf+4,x
         sta cvsub,x
         inx
         bra :dn
:dz      sep #$20
         lda #0
         sta cvsub,x
         rep #$20
         stz cvdb
         lda cvfrom
         jsr cvistab
         bcs :tab
         lda cvloss
         bne *+5
         jmp :d0
         jsr cvdec              ; *1 = characters that became ?
         lda #sub0
         sta subs+4
         lda pbank
         sta subs+6
         inc nsubs
         lda #A_CVLOSS
         jmp alerts
:d0      lda #A_CVDONE
         bra :d1
:tab     lda cvcut              ; a table: *1 cells cut, *2 formulas that
         ora cvform             ; became values, *3 characters
         ora cvloss
         bne *+5
         jmp :d0
         ldx #0
:ts      phx
         lda cvcnts,x
         tax
         lda: 0,x
         jsr cvdec
         plx
         txa
         asl
         tay
         lda cvdb
         clc
         adc #sub0
         sta subs+4,y
         lda pbank
         sta subs+6,y
         inc nsubs
         lda cvdb
         clc
         adc #8
         sta cvdb
         inx
         inx
         cpx #6
         bcc :ts
         lda #A_CVTAB
:d1      jsr alerts
         lda cvnov              ; formulas that had no value: AppleWorks GS
         beq :d2                ; does not calculate them by itself
         lda #A_CVCALC
         jmp alert
:d2      rts
cvcnts   dw cvcut,cvform,cvloss
cvdb     dw 0                   ; where in sub0 cvdec writes

* A in decimal, a C string in sub0
cvdec    sta num
         ldx #0                 ; X the digit's place, Y its value
         stz tch                ; (no zeros in front)
:d       ldy #0
:s       lda num
         cmp cvten,x
         bcc :o
         sbc cvten,x
         sta num
         iny
         bra :s
:o       tya
         bne :p
         ldy tch
         bne :p
         cpx #8
         bne :n
:p       ora #'0'
         pha
         lda tch
         clc
         adc cvdb
         tay
         pla
         sep #$20
         sta sub0,y
         lda #0
         sta sub0+1,y
         rep #$20
         inc tch
:n       inx
         inx
         cpx #10
         bcc :d
         rts
cvten    dw 10000,1000,100,10,1

* cverr: a GS/OS error, or $FFFF not a text, $FFFE not AppleWorks
cvfail   lda cverr
         cmp #$FFFF
         bne :1
         lda #A_CVBIN
         jmp alert
:1       cmp #$FFFE
         bne :2
         lda #A_CVBAD
         jmp alert
:2       cmp #$FFFC
         bne :2b
         lda #A_CVMANY
         jmp alert
:2c      lda #A_CVBIG
         jmp alert
:2b      cmp #$FFFB
         beq :2c
:2d      cmp #$0201             ; no memory
         bne :2e
         lda #1
         jmp alert
:2e      cmp #$FFFD
         bne :3
         lda cvkind             ; its name
         ldx #sub0
         jsr string
         lda #sub0
         sta subs
         lda pbank
         sta subs+2
         inc nsubs
         lda #A_CVNOT
         jmp alerts
:3       ldx #sub0
         jsr hex4
         lda #sub0
         sta subs
         lda pbank
         sta subs+2
         inc nsubs
         lda #A_CVERR
         jmp alerts

* ---- what the file is -> cvfrom; C set: cverr ----
* AppleWorks and Teach files by their type; the others by what is in the
* first 8 KB: no zero bytes; line ends; which set makes letters and lines of
* the bytes over $80
cvguess  stz cvcs
         lda #$2C
         sta cvsep
         stz cvcom
         jsr cvtext
         bcs :r
         lda cvfrom
         cmp #4
         bcc :t
:ok      clc
:r       rts
:t       lda sfgood+2           ; Teach: no table
         cmp #$0050
         beq :ok
         lda cvfrom
         sta cvcs
         jsr cvcsv
         bcs :ok
         lda #7
         sta cvfrom
         clc
         rts
* CSV? The first lines must have the same number of ; or tabs or commas; if
* the name ends in .CSV the most frequent one is taken. C clear: yes
cvcsv    ldx #0
         stz cvbest
         stz cvlns
:s       phx
         lda cvseps,x
         jsr :count             ; A = how many in the first line, C clear:
         plx                    ; the same in the others
         bcs :s1
         cmp #0
         beq :s1
         lda cvseps,x
         sta cvsep
         jsr :dec
         clc
         rts
:s1      inx
         inx
         cpx #6
         bcc :s
         jsr :dec
         lda cvname             ; .CSV ?
         and #$00FF
         cmp #5
         bcc :no
         tax
         ldy #3
:e       lda cvname,x
         and #$00FF
         jsr upc
         sep #$20
         cmp cvcsvn,y
         rep #$20
         bne :no
         dex
         dey
         bpl :e
         clc
         rts
:no      sec
         rts
* the separator A: how many in each line, out of quotes
:count   sta cvnb
         stz csvq
         stz cvcnt
         stz cvlns
         ldy #0
         ldx #0
:c       cpx cvil
         bcs :ce
         lda cfbuf,x
         inx
         and #$00FF
         cmp #13
         beq :nl
         cmp #10
         beq :nl
         cmp #'"'
         bne :c1
         lda csvq
         eor #1
         sta csvq
         bra :c
:c1      cmp cvnb
         bne :c
         lda csvq
         bne :c
         iny
         bra :c
:nl      lda csvq
         bne :c
         lda cfbuf,x            ; CR LF
         and #$00FF
         cmp #10
         bne :nl1
         inx
:nl1     lda cvlns
         bne :nl2
         sty cvcnt              ; the first line
         cpy cvbest             ; (the best one so far, for .CSV)
         bcc :nl3
         beq :nl3
         sty cvbest
         lda cvnb
         sta cvsep
         bra :nl3
:nl2     cpy cvcnt
         bne :cn
:nl3     ldy #0
         inc cvlns
         lda cvlns
         cmp #20
         bcc :c
:ce      lda cvlns
         cmp #2
         bcc :cn
         lda cvcnt
         clc
         rts
:cn      sec
         rts
* decimal commas? Digit, comma, digit somewhere (not if commas separate)
:dec     lda cvsep
         cmp #$2C
         beq :dr
         ldx #1
:d       cpx cvil
         bcs :dr
         lda cfbuf,x
         and #$00FF
         cmp #$2C
         bne :dn
         lda cfbuf-1,x
         jsr :dig
         bcc :dn
         lda cfbuf+1,x
         jsr :dig
         bcc :dn
         inc cvcom
         rts
:dn      inx
         bra :d
:dr      rts
:dig     and #$00FF
         cmp #'0'
         bcc :g
         cmp #'9'+1
         bcs :gn
         sec
         rts
:gn      clc
:g       rts
cvseps   dw $3B,9,$2C
cvcsvn   asc '.CSV'
cvbest   dw 0
cvlns    dw 0
cvcnt    dw 0
* the text formats
cvtext   stz cverr
         lda sfgood+2
         cmp #$001A
         bne :1
         lda #4
         sta cvfrom
         clc
         rts
:1       cmp #$0050
         bne :2
         lda sfgood+4
         cmp #$5445
         bne :2
         lda #3
         sta cvfrom
         clc
         rts
:2       ldx #14                ; WordPerfect for the IIgs, AppleWorks GS
         lda sfgood+2
         cmp #$00A0
         beq :kt
         inx
         cmp #$0050
         bne :2a
         lda sfgood+4
         cmp #$8010
         bne :2a
:kt      stx cvfrom
         clc
         rts
:2a      jsr cvopen
         bcs :e
         jsr cvfill
         jsr cvclose
         lda cverr
         beq :3
:e       sec
         rts
:3       stz cvsc
         stz cvsc+2
         stz cvsc+4
         stz cvlf
         stz cvws
         stz cvcrlf
         stz cvwe
         stz cvwd
         stz cv437
         jsr cvmagic            ; a format known by how it starts
         bcs :kn
         lda cfbuf              ; WordStar 5 to 7: the header sequence
         cmp #$7D1D
         bne :3a
         lda #6
         jmp :ws
:kn      sec
         rts
:3a      lda sfgood+2           ; WordPerfect 4: its codes close
         cmp #$0004
         beq :3b
         jsr wp4is
         bcc :3b
         lda #14
         jmp :ws
:3b      ldx #0
:l       cpx cvil
         bcs :ld
         jsr cvscan
         lda cfbuf,x
         and #$00FF
         beq :bin
:l1      cmp #$80
         bcc :nx
         tay
         lda cvwt-$80,y
         and #$0003
         clc
         adc cvsc
         sta cvsc
         lda cvwt-$80,y
         and #$000C
         lsr
         lsr
         clc
         adc cvsc+2
         sta cvsc+2
         lda cvwt-$80,y
         and #$0030
         lsr
         lsr
         lsr
         lsr
         clc
         adc cvsc+4
         sta cvsc+4
:nx      inx
         bra :l
:bin     lda #$FFFF             ; a program, a picture...
         sta cverr
         sec
         rts
:ld      lda cvwe               ; WordStar 3, 4: most words end with bit 7
         cmp #3
         bcc :ld1
         asl
         cmp cvwd
         bcs :ws4
:ld1     lda cvws               ; or there are soft returns (an i with a grave
         beq :l3                ; accent of code page 850 before a lone LF
         lda cvcrlf             ; looks the same: WordStar has CR LF too)
         beq :l3
:ws4     lda #5
:ws      sta cvfrom
         clc
         rts
:l3      lda cvlf               ; a line feed: not of the IIgs
         beq :l2
         stz cvsc+4
:l2      lda cvsc               ; none for sure: DOS, or with a TXT type
         ora cvsc+2             ; and no line feeds the IIgs
         ora cvsc+4
         bne :sc
         lda cvlf
         bne :dos
         lda sfgood+2
         cmp #$0004
         beq :gs
:dos     stz cvfrom             ; 850, or 437 by its lines and signs
         lda cv437
         beq :850
         inc cvfrom
:850     clc
         rts
:sc      lda cvsc
         cmp cvsc+2
         bcc :wm
         cmp cvsc+4
         bcs :dos
         bra :gs
:wm      lda cvsc+2
         cmp cvsc+4
         bcc :gs
         lda #2
         sta cvfrom
         clc
         rts
:gs      lda #3
         sta cvfrom
         clc
         rts

* what the byte at X of the buffer says, with the next one; X is kept
cvscan   lda cfbuf+1,x
         and #$00FF
         sta cvnb
         lda cfbuf,x
         and #$00FF
         cmp #13
         bne :1
         lda cvnb
         cmp #10
         bne :r
         sta cvcrlf
:r       rts
:1       cmp #10
         bne :2
         inc cvlf
         rts
:2       cmp #$8D               ; WordStar's soft return: $8D, LF
         bne :3
         lda cvnb
         cmp #10
         bne :r
         inc cvws
         rts
:3       cmp #$21               ; the end of a word?
         bcc :r
         tay
         lda cvnb
         cmp #' '
         beq :w
         cmp #13
         beq :w
         cmp #$8D
         bne :b
:w       inc cvwd
         cpy #$E1               ; a small letter with bit 7
         bcc :b
         cpy #$FB
         bcs :b
         inc cvwe
:b       cpy #$F2               ; signs only 437 has: >= <= square root ~
         beq :4
         cpy #$F3
         beq :4
         cpy #$F7
         beq :4
         cpy #$FB
         beq :4
         cpy #$B5               ; corners of single and double lines, next to
         bcc :r2                ; a line: letters in 850
         cpy #$DF
         bcs :r2
         lda cvmix-$B5,y
         and #$00FF
         beq :r2
         lda cvnb
         cmp #$C4
         beq :4
         cmp #$CD
         beq :4
         cpx #0
         beq :r2
         lda cfbuf-1,x
         and #$00FF
         cmp #$C4
         beq :4
         cmp #$CD
         bne :r2
:4       inc cv437
:r2      rts
*              B5B6B7B8B9BABBBCBDBEBFC0C1C2C3C4C5C6C7C8C9CACBCCCDCECF
cvmix    hex 010101010000000001010000000000000001010000000000000001
*              D0D1D2D3D4D5D6D7D8D9DADBDCDDDE
         hex 010101010101010101000000000000

* a format that is known but not converted yet: C set, cverr = $FFFD and its
* name in cvkind
cvmagic  lda sfgood+4           ; by the file type: AppleWorks GS's
         cmp #$8010
         bne :aw
         lda sfgood+2
         ldx #16
         cmp #$0051
         beq :kc
         ldx #S_KIND+5
         cmp #$0052
         beq :kn
         inx
         cmp #$0053             ; page layout, drawings, communications
         bcc :aw
         cmp #$0056
         bcs :aw
:kn      stx cvkind
         jmp :y1
:aw      lda sfgood+2           ; and AppleWorks's
         ldx #10
         cmp #$0019
         beq :kc
         inx
         cmp #$001B
         beq :kc
         lda cfbuf              ; Lotus: a record 0, 2 bytes, version 4xx
         bne :mg
         lda cfbuf+2
         cmp #2
         bne :mg
         lda cfbuf+4
         and #$FF00
         cmp #$0400
         bne :mg
         ldx #9
:kc      stx cvfrom
         pla                    ; (out of cvguess too)
         clc
         rts
:mg      jsr cvnew              ; the formats of the later years, some others
         bcs :kc
         lda cfbuf              ; RTF: {\rt
         cmp #$5C7B
         bne :m5
         lda cfbuf+2
         cmp #$7472
         bne :m5z
         ldx #12
         bra :kc
:m5z     lda cfbuf
:m5      cmp #$57FF             ; WordPerfect 5: a document, version 0, no
         bne :m6                ; password
         lda cfbuf+2
         cmp #$4350
         bne :m6
         lda cfbuf+9
         cmp #$000A
         bne :m6
         lda cfbuf+12
         bne :m6
         ldx #13
         bra :kc
:m6      cmp #$CFD0             ; Word, Excel: a compound file
         bne :m7
         lda cfbuf+2
         cmp #$E011
         bne :m7
         jsr cvole
         bcs :kc
:m7      ldx #0                 ; by the first bytes
:t       lda cvmags,x
         beq :dbf
         sta cvkind
         lda cvmags+2,x
         cmp cfbuf
         bne :n
         lda cvmags+4,x
         cmp cfbuf+2
         beq :y1
:n       txa
         clc
         adc #6
         tax
         bra :t
:dbf     lda cfbuf              ; dBASE, FoxPro: a version, then a date
         and #$00FF
         cmp #$03
         beq :df
         cmp #$83
         beq :df
         cmp #$8B
         beq :df
         cmp #$F5
         beq :df
         cmp #$30
         bne :no
:df      lda cfbuf+8            ; (and the header's length: 32 for each field
         and #$001F             ; and 1 or more at the end)
         beq :no
         lda cfbuf+2
         and #$00FF
         beq :no
         cmp #13
         bcs :no
         lda cfbuf+3
         and #$00FF
         beq :no
         cmp #32
         bcs :no
         ldx #8
         brl :kc
:y1      lda #$FFFD
         sta cverr
         sec
         rts
:no      clc
         rts
* X = 19-26, C set, if it is one of these
cvnew    lda cfbuf
         cmp #$4B50             ; an archive: ZIP
         bne :dif
         lda cfbuf+2
         cmp #$0403
         bne :dif
         lda cfbuf+30           ; OpenDocument: first of all, not compressed,
         cmp #$696D             ; mimetypeapplication/vnd.oasis.opendocument.
         bne :off
         lda cfbuf+73
         ldx #20
         cmp #$6574             ; text, spreadsheet
         beq :y
         ldx #22
         cmp #$7073
         beq :y
:off     jmp cvoff
:y       sec
         rts
:dif     cmp #$4154             ; TABLE, 0,1
         bne :mw
         lda cfbuf+2
         cmp #$4C42
         beq *+5
         jmp :no
         ldx #6
         lda cfbuf+6
         and #$00FF
         cmp #10
         bne :d1
         inx
:d1      lda cfbuf,x
         cmp #$2C30
         bne :no
         ldx #23
         bra :y
:mw      cmp #$574D             ; Mouse Write: how long its lines are
         bne :mc
         lda cfbuf+$41
         and #$00FF
         cmp #10
         bcc :no
         cmp #133
         bcs :no
         ldx #26
         bra :y
:mc      lda sfgood+2           ; Mouse Calc: its type, some of its variables
         cmp #$00F8
         bne :vc
         lda cfbuf+$E7
         cmp #$0504
         bne :no
         lda cfbuf+$E9
         cmp #$0706
         bne :no
         ldx #25
         bra :y
:vc      lda cfbuf              ; VisiCalc: >A1:
         and #$007F
         cmp #'>'
         bne :no
         lda cfbuf+1
         and #$007F
         cmp #'A'
         bcc :no
         cmp #'Z'+1
         bcs :no
         ldx #2
:v       lda cfbuf,x
         and #$007F
         cmp #':'
         beq :v1
         cmp #'0'
         bcc :no
         cmp #'Z'+1
         bcs :no
         inx
         cpx #7
         bcc :v
:no      clc
         rts
:v1      cpx #3
         bcc :no
         ldx #24
         sec
         rts
* Word or Excel of 2007 and later? By the names at the end of the archive
cvoff    jsr cvopen
         bcc *+5
         jmp :no
         lda cvso+2
         sta cfeof+2
         sta cfmk+2
         GSOS $2019;cfeof       ; GetEOF
         lda cfeof+4
         sec
         sbc #CVBUF
         sta cfmk+6
         lda cfeof+6
         sbc #0
         sta cfmk+8
         bcs :1
         stz cfmk+6
         stz cfmk+8
:1       GSOS $2016;cfmk        ; SetMark
         jsr cvfill
         jsr cvclose
         ldy #0
         ldx #0
:l       cpx cvil
         bcs :e
         lda cfbuf,x
         cmp #$6F77             ; word/document.xml
         bne :x
         lda cfbuf+4,x
         cmp #$642F
         bne :n
         ldy #19
         bra :e
:x       cmp #$6C78             ; xl/workbook.xml
         bne :n
         lda cfbuf+2,x
         cmp #$772F
         bne :n
         ldy #21
         bra :e
:n       inx
         bra :l
:e       jsr cvopen             ; (the first 8 KB again)
         bcs :no
         phy
         jsr cvfill
         jsr cvclose
         plx
         beq :no
         sec
         rts
:no      clc
         rts
cfeof    dw 2
         dw 0
         adrl 0
* which one: X = 17 or 18, C set, by the names in its directory
cvole    lda cfbuf+$30          ; (the sector it is in) * 512
         inc
         stz cfmk+6
         stz cfmk+8
         sta cfmk+7
         asl cfmk+6
         rol cfmk+8
         jsr cvopen
         bcs :no
         lda cvso+2
         sta cfmk+2
         GSOS $2016;cfmk        ; SetMark
         jsr cvfill
         jsr cvclose
         ldx #0
:l       cpx cvil
         bcs :no
         lda cfbuf,x
         cmp #'W'
         bne :n
         ldy #17
         lda cfbuf+8,x
         cmp #'D'               ; WordDocument
         beq :y
         iny
         cmp #'b'               ; Workbook
         beq :y
:n       txa
         clc
         adc #128
         tax
         bra :l
:y       tyx
         sec
         rts
:no      stz cverr              ; (another kind)
         clc
         rts
cvmags   dw S_KIND,$57FF,$4350   ; WordPerfect 6
         dw S_KIND+1,$0000,$0002 ; Quattro Pro, Symphony
         dw S_KIND+2,$BE31,$0000 ; Word for DOS
         dw S_KIND+2,$BE32,$0000
         dw S_KIND+3,$CFD0,$E011 ; Word, Excel for Windows
         dw S_KIND+4,$4B50,$0403 ; ZIP
         dw 0
* ---- the window: from, to, join lines; C set: cancelled ----
cvwin    lda #1
         ldx #cvdraw
         jsr newwin
         bcc :ok
         rts
:ok
         lda cvfrom             ; (the lists are in another order)
         ldx #cvflst
         jsr cvidx
         clc
         adc #P_FROM
         ldx #35
         jsr setval
         lda #P_TO              ; the two lists: texts, tables (Word and
         ldx #36                ; Excel are the first ones; from these:
         jsr setval             ; AppleWorks GS)
         lda #P_TAB
         ldx #44
         jsr setval
         ldx cvfrom
         lda cvdef,x
         and #$00FF
         beq :def
         ora #$0300
         ldx #36
         cmp #P_TAB
         bcc *+5
         ldx #44
         jsr setval
:def
         lda #1
         ldx #45
         jsr setval
         lda #0
         ldx #37
         jsr setval
         ldx #0                 ; (they are all there)
:cs      lda #1
         sta cvctls+4,x
         txa
         clc
         adc #6
         tax
         cpx #42
         bcc :cs
:loop    jsr cvcp
         jsr modal
         sta hit
         cmp #2
         beq :end
         cmp #1
         beq :go
         cmp #3
         bne :loop
         jsr cvhelp
         bra :loop
:go
         ldx #35
         jsr getval
         sec
         sbc #P_FROM
         asl
         tax
         lda cvflst,x
         sta cvfrom
         ldx #36
         jsr getval
         sec
         sbc #P_TO
         asl
         tax
         lda cvtlst,x
         sta cvto
         ldx #37
         jsr getval
         sta cvjoin
         ldx #45
         jsr getval
         sta cvhdr
         lda cvfrom
         jsr cvistab
         bcc :end
         ldx #44
         jsr getval
         sec
         sbc #P_TAB
         asl
         tax
         lda cvblst,x
         sta cvto
:end     lda swin+2
         pha
         lda swin
         pha
         TOOL $0B0E             ; CloseWindow
         lda hit
         cmp #2                 ; C set: Cancel
         rts
* the help: a window over the other one, until its button
cvhelp   lda swin
         pha
         lda swin+2
         pha
         lda #2
         ldx #cvhdrw
         jsr newwin
         bcs :x
:l       jsr modal
         cmp #1
         bne :l
         lda swin+2
         pha
         lda swin
         pha
         TOOL $0B0E             ; CloseWindow
:x       pla
         sta swin+2
         pla
         sta swin
setwin   lda swin+2
         pha
         lda swin
         pha
         TOOL $1B04             ; SetPort
         rts
cvhdrw   pha
         pha
         TOOL $1C04             ; GetPort
         TOOL $1010             ; DrawControls
         rtl
* the window of the resource A, X what draws it -> swin; C set: an error
newwin   sta aid
         pha
         pha
         pea 0
         pea 0
         pea 0
         pea 0
         lda pbank
         pha
         phx
         pea 0
         pea 0
         pea 2                  ; rWindParam1
         pea 0
         lda aid
         pha
         pea $800E
         TOOL $610E             ; NewWindow2
         pla
         sta swin
         pla
         sta swin+2
         bcs :r
         jsr setwin
         clc
:r       rts
* show what goes with the kind of file chosen: texts have one list of what
* can be made, tables another; the note on the code pages is for 850 and 437
cvcp     ldx #35
         jsr getval
         sec
         sbc #P_FROM
         asl
         tax
         lda cvflst,x
         sta cvnb
         jsr cvistab
         bcc :l0
         lda #7                 ; a table
         bra :l1
:l0      cmp #2                 ; (a text: 0, 1 DOS, 2 others)
         bcc :l1
         lda #2
:l1      sta cvnb
         ldx #0
:l       lda cvctls,x
         beq :r
         ldy #0
         lda cvctls+2,x         ; 0 texts, 1 tables, 2 DOS texts
         beq :tx
         cmp #1
         beq :tb
         lda cvnb
         cmp #2
         bcs :s
         iny
         bra :s
:tx      lda cvnb
         cmp #7
         bcs :s
         iny
         bra :s
:tb      lda cvnb
         cmp #7
         bcc :s
         iny
:s       tya
         cmp cvctls+4,x         ; as it is already?
         beq :n
         sta cvctls+4,x
         phx
         pha
         pha                    ; the result
         pha
         lda swin+2
         pha
         lda swin
         pha
         pea 0
         lda cvctls,x
         pha
         TOOL $3010             ; GetCtlHandleFromID
         lda 5,s                ; (the handle stays on the stack)
         beq :h
         TOOL $0F10             ; ShowControl
         bra :d
:h       TOOL $0E10             ; HideControl
:d       pla
         plx
:n       txa
         clc
         adc #6
         tax
         bra :l
:r       rts
* where the code A is in the list at X
cvidx    sta cvnb
         ldy #0
:l       lda: 0,x
         cmp cvnb
         beq :y
         inx
         inx
         iny
         cpy #cvflen
         bcc :l
         ldy #0
:y       tya
         rts
* the lists' lines: what cvfrom and cvto are for each
cvflst   dw 17,19,20,12,0,1,5,6,14,13,2,3,4,15,26
         dw 18,21,22,7,8,9,23,24,10,11,16,25
cvflen   = *-cvflst/2
cvtlst   dw 14,17,18,10,3,4,5,13,0,1,2,11,12
cvblst   dw 15,19,20,16,8,9,21,6,7,22
* cvto that is what cvfrom is already
cvsame   ds 17,$FF
         dfb 14,15,17,18,19,20,21,$FF,22,$FF
* the first items that are chosen: from Office and OpenDocument, AppleWorks GS
cvdef    ds 17
         dfb P_TO+11,P_TAB+3,P_TO+11,P_TO+11,P_TAB+3,P_TAB+3,0,0,0,0
cvctls   dw 36,0,1
         dw 37,0,1
         dw 46,0,1
         dw 38,2,1
         dw 44,1,1
         dw 45,1,1
         dw 47,1,1
         dw 0
cvdraw   phb
         phk
         plb
         jsr frame
         pea 212
         pea 16
         TOOL $3A04             ; MoveTo
         lda pbank
         pha
         pea cvname
         TOOL $A504             ; DrawString
         plb
         rtl

* a name for the new file: the old one without its extension, and ours;
* 15 characters at most (8 before the dot for DOS)
cvoname  lda cvname
         and #$00FF
         sta cnt
         tax                    ; the last dot, not the first character
:d       cpx #2
         bcc :nd
         lda cvname,x
         and #$00FF
         cmp #'.'
         beq :dot
         dex
         bra :d
:dot     dex
         stx cnt
:nd      lda cvto               ; the extension
         clc
         adc #S_EXT
         ldx #cvext
         jsr string             ; (X: its end)
         txa
         sec
         sbc #cvext
         sta cvnb
         lda cvto
         tax
         lda cvmax,x
         and #$00FF
         sec
         sbc cvnb
         cmp #8                 ; (8 characters at least)
         bcs :m
         lda #8
:m       cmp cnt
         bcs :c0
         sta cnt
:c0      lda #cvext
         sta sdst
         ldx #0
:c       cpx cnt
         bcs :x
         lda cvname+1,x
         and #$00FF
         cmp #' '               ; a space: a dot (none for DOS)
         bne :c1
         lda #'.'
:c1      sep #$20
         sta cvonm+2,x
         rep #$20
         inx
         bra :c
:x       ldy sdst
:x1      lda: 0,y
         and #$00FF
         beq :xd
         sep #$20
         sta cvonm+2,x
         rep #$20
         inx
         iny
         bra :x1
:xd      stx cvonm
         rts
cvmax    dfb 15,15,15,12,12,12,15,15,12,12,12,15,15,11,12,12,15,15,15,15,15,15,15
cvext    ds 260

* ---- who does it: this segment, or one of the others, that is loaded only
* then: 3 (rev.s) reads Word and Excel and writes AppleWorks GS spreadsheets, 4
* (sheets.s) and 5 (texts.s) have the formats of the later years. If a table is
* read by one and written by another, the cell store stays in memory between
* the two (cvphas = 1: read only; 2: write only). ----
cvrun    stz cverr
         stz cvnov
         stz cvphas
         lda cvfrom
         jsr cvistab
         bcs :tab
         lda cvto
         cmp #17
         bcs :5
         lda cvfrom
         cmp #19
         bcs :5
         cmp #17
         bcs :3
:1       jmp cvrun1
:3       lda #3
         brl cvseg
:5       lda #5
         brl cvseg
:tab     lda cvto
         cmp #19
         bcs :new
         lda cvfrom
         cmp #21
         bcs :two
         cmp #18
         beq :3
         lda cvto
         cmp #16
         bne :1
         bra :3
:new     lda cvfrom
         cmp #21
         bcs :4
:two     lda cvfrom             ; first who reads it
         sta cvfro0
         lda cvto
         sta cvto0
         inc cvphas
         ldx cvfrom
         cpx #21
         bcs :4
         ldy #8                 ; (DIF: values; the others: formulas as Excel's
         cmp #21                ; tokens)
         beq :t1
         ldy #15
         cpx #18
         bne :t1
         iny
:t1      sty cvto
         cpx #18
         beq :r3
         jsr cvrun1
         bra :rd
:r3      jsr :3
         bra :rd
:4       lda #4
         jsr cvseg
         ldx cvphas
         beq :r
:rd      bcs :x
         inc cvphas             ; then who writes it
         lda cvto0
         sta cvto
         cmp #19
         bcs :w4
         ldx #18                ; (a file of today that has its columns'
         ldy cvfrom             ; widths; DIF has none: as CSV)
         cpy #23
         bne :w1
         ldx #7
:w1      stx cvfrom
         stz cvcom
         cmp #16
         beq :w3
         jsr cvrun1
         bra :x
:w3      jsr :3
         bra :x
:w4      lda #4
         jsr cvseg
:x       php
         lda cvto0
         sta cvto
         lda cvfro0
         sta cvfrom
         stz cvphas
         plp
:r       rts
* the segment A does it: it gets what is in rvlst, it gives back what is from
* rvback on. C set: cverr
cvseg    sta cvsegn
         pha
         pha
         lda userid
         pha
         pea 1
         lda cvsegn
         pha
         TOOL $0B11             ; LoadSegNum
         pla
         plx
         bcs :no
         sta :jsl+1
         txa
         sep #$20
         sta :jsl+3
         rep #$20
         ldx #rvlst
         ldy pbank
         lda userid
:jsl     jsl $FFFFFF
         lda userid
         pha
         pea 1
         lda cvsegn
         pha
         TOOL $0C11             ; UnloadSegNum
         bra :r
:no      lda #$0201             ; out of memory
         sta cverr
         lda cvphas
         cmp #2
         bcc :r
         jsr stdone             ; (the table that was read)
:r       lda cverr
         cmp #1                 ; C set: an error
         rts
cvsegn   dw 0
cvfro0   dw 0
cvto0    dw 0
         FIN
rvlst    dw cvfrom,2,cvto,2,cvjoin,2,cvsep,2,cvcom,2,cvcs,2,cvphas,2
         dw cvsrc,260,pathbuf,260,sfgood,10
         dw stfld,1300
rvback   dw cverr,2,cvloss,2,cvcut,2,cvform,2,cvkind,2,cvhdr,2,cvnov,2
         dw stnh,STEND-stnh,wkcw,256,0,0

* C set: the kind A is a table
cvistab  cmp #26                ; (MouseWrite, Word, Word again, ODT)
         beq :no
         cmp #21
         bcs :r
         cmp #19
         bcs :no
         cmp #17
         beq :no
         cmp #16
         bcs :r
         cmp #12
         bcs :no
         cmp #7
:r       rts
:no      clc
         rts

* the Unicode character A as the IIgs has it (or ?, counted); C set: none (an
* accent that goes on the letter before)
cvunic   cmp #$80
         bcc :r
         sta cvunn
         ldx #0
:u       lda cvuni,x
         beq :u0
         cmp cvunn
         beq :uf
         inx
         inx
         inx
         bra :u
:u0      lda cvunn              ; Latin 1: as Windows's
         cmp #$A0
         bcc :uq
         cmp #$100
         bcs :uq
         tax
         lda cvtin+256-$80,x
         and #$00FF
         bne :ok
:uq      lda cvunn
         cmp #$0300
         bcc :uq1
         cmp #$0370
         bcs :uq1
         sec
         rts
:uq1     inc cvloss
         lda #'?'
         bra :ok
:uf      lda cvuni+2,x
         and #$00FF
:ok      clc
:r       rts
cvunn    dw 0

* ---- files ----
cvopen   lda #cvsrc
         sta cvso+4
         lda pbank
         sta cvso+6
         stz cvip
         stz cvil
         GSOS $2010;cvso        ; OpenGS, to read
         bcs :e
         lda cvso+2
         sta cvrd+2
         sta cvscl+2
         clc
         rts
:e       sta cverr
         rts
cvclose  GSOS $2014;cvscl
         rts
* fill the buffer; at the end cvil = 0
cvfill   stz cvip
         DO REV
         lda olon               ; a stream of a compound file (ole.s)
         beq *+5
         jmp olfill
         FIN
         stz cvil
         GSOS $2012;cvrd
         bcc :ok
         cmp #$004C             ; the end of the file
         beq :r
         sta cverr
:r       rts
:ok      lda cvrd+12
         sta cvil
         rts
* the next byte in A; C set: the end
cvget    ldx cvip
         cpx cvil
         bcc :h
         jsr cvfill
         ldx #0
         lda cvil
         beq :end
:h       lda cfbuf,x
         and #$00FF
         inx
         stx cvip
         clc
         rts
:end     sec
         rts
* create and open the new file (one of that name is replaced: Standard File
* has asked)
cvmake   lda #pathbuf+2
         sta dspath
         sta cvcrp+2
         sta cvoo+4
         lda pbank
         sta dspath+2
         sta cvcrp+4
         sta cvoo+6
         GSOS $2002;dsparm      ; DestroyGS
         bcc :c
         cmp #$0046             ; there was none
         bne :e
:c       lda cvto
         asl
         tax
         lda cvtyp,x
         sta cvcrp+8
         lda cvaux,x
         sta cvcrp+10
         lda #1                 ; Teach: a file with two forks
         cpx #0
         bne :s
         lda #5
:s       sta cvcrp+14
         GSOS $2001;cvcrp       ; CreateGS
         bcs :e
         stz cvoo+10
         GSOS $2010;cvoo        ; OpenGS, to write
         bcs :e
         lda cvoo+2
         sta cvwr+2
         sta cvocl+2
         lda #cfout
         sta cvwr+4
         lda pbank
         sta cvwr+6
         clc
         rts
:e       sta cverr
         rts
cvoclose GSOS $2014;cvocl
         bcc :r
         ldx cverr              ; (the first error counts)
         bne :r
         sta cverr
:r       rts
cvput    ldx cvop
         sep #$20
         sta cfout,x
         rep #$20
         inx
         stx cvop
         cpx #CVOUT
         bcs cvflush
         rts
cvflush  lda cvop
         beq :r
         sta cvwr+8
         clc
         adc cvtot
         sta cvtot
         bcc :n
         inc cvtot+2
:n       stz cvop
         lda cverr
         bne :r
         GSOS $2013;cvwr        ; WriteGS
         bcc :r
         sta cverr
:r       rts

* ---- data ----
* Teach, text, AppleWorks; DOS and Windows texts are BIN: in a TXT file
* PRODRIVE would turn the line ends once more
cvtyp    dw $50,$04,$1A,$06,$06,$06,$1B,$19,$06,$06,$06,$50,$A0,$06,$06,$06,$51
         dw $06,$06,$06,$06,$04,$F8
cvaux    dw $5445,0,0,0,0,0,0,0,0,0,0,$8010,0,0,0,0,$8010,0,0,0,0,0,0
cvso     dw 3
         dw 0
         adrl 0
         dw 1
cvoo     dw 4
         dw 0
         adrl 0
         dw 2
         dw 0                   ; +10: which fork (set before each open)
cvrd     dw 4
         dw 0
         adrl cfbuf
         adrl CVBUF
         adrl 0
cvwr     dw 4
         dw 0
         adrl 0
         adrl 0
         adrl 0
cvscl    dw 1
         dw 0
cvocl    dw 1
         dw 0
cvcrp    dw 5
         adrl 0
         dw $C3
         dw 0
         adrl 0
         dw 1
cvphas   dw 0                   ; 1 read only, 2 write only
cvfrom   dw 0                   ; 850, 437, Windows, IIgs, AppleWorks, WordStar
cvto     dw 0                   ; Teach, text, AppleWorks, 850, 437, Windows
cvjoin   dw 0
cvpar    dw 0                   ; a Return ends a paragraph, not a line
cvws     dw 0
cvcrlf   dw 0
cvwe     dw 0                   ; words that end with bit 7, all words
cvwd     dw 0
cv437    dw 0
cvnb     dw 0
cvkind   dw 0
wsbol    dw 0                   ; line start: 1 after a Return, 2 a soft one
wslast   dw 0
wshy     dw 0
wsn      dw 0
wst      dw 0
cverr    dw 0
cvloss   dw 0
cvnov    dw 0                   ; formulas for AppleWorks GS without a value
cvsc     dw 0,0,0
cvlf     dw 0
cvcr     dw 0
cvback   dw 0
cvbk     dw 0
cvll     dw 0
cvlast   dw 0
cvip     dw 0
cvil     dw 0
cvop     dw 0
cvtot    adrl 0
awv3     dw 0
awleft   dw 0
awcr     dw 0
awb      dw 0
awch     dw 0
awacc    dw 0
awlen    dw 0
awmax    dw 0
awcut    dw 0
awbuf    ds 90
cvname   ds 36
cvonm    ds 20
cvsub    ds 70
cvsrc    ds 260
stfld    ds 260
stsht    ds 260
stpap    ds 260
stna     ds 260
sterr    ds 260
