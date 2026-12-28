* AWGS Convert - the third segment: Word 97 and Excel 97 files, reading, and
* AppleWorks GS spreadsheets, writing. It is made from the same sources as
* code.s, without the windows and what writes Word and Excel files, and it is
* loaded only for these (cvrun, convert.s).
* (C) 2026 Michele Di Paola - MIT License

         mx %00
REV      = 1                    ; which parts of the sources
FMTO     = 16                   ; the spreadsheet written with formulas
FBOP     = $03                  ; its ( and )
FBCL     = $04
GSOS     MAC
         jsl $E100A8
         dw ]1
         adrl ]2
         <<<
TOOL     MAC
         ldx #]1
         jsl $E10000
         <<<
RVP      = $60                  ; dp: the caller's list, a variable of it
RVQ      = $64

* A the user ID, Y:X the list of the caller's variables (rvlst, then rvback),
* that is the same as ours but for the addresses
start    phb
         phk
         plb
         sta userid
         stx RVP
         sty RVP+2
         sty RVQ+2
         phb                    ; our bank, for long pointers to our data
         phb
         pla
         and #$00FF
         sta pbank
         ldx #0
:l       lda rvlst,x
         beq :go
         txy
         lda [RVP],y
         sta RVQ
         lda rvlst+2,x
         sta rvn
         lda rvlst,x
         phx
         tax
         ldy #0
:c       lda [RVQ],y
         sta: 0,x
         inx
         inx
         iny
         iny
         cpy rvn
         bcc :c
         plx
         inx
         inx
         inx
         inx
         bra :l
:go      lda cvfrom             ; (a compound file)
         stz olon
         jsr cvrun1
         lda RVP+2              ; (docrd.s has used it)
         sta RVQ+2
         ldx #rvback-rvlst
:b       lda rvlst,x
         beq :r
         txy
         pha
         lda [RVP],y
         sta RVQ
         ply
         lda: 0,y               ; (all words)
         sta [RVQ]
         inx
         inx
         inx
         inx
         bra :b
:r       plb
         rtl
* what common.s has in the other one
upc      cmp #'a'
         bcc :r
         cmp #'z'+1
         bcs :r
         and #$DF
:r       rts
rvn      dw 0
userid   dw 0
pbank    dw 0
sfgood   ds 10
pathbuf  ds 260
dsparm   dw 1
dspath   adrl 0
tch      dw 0
cnt      dw 0

         put convert.s
         put cvtabs.s
         put tables.s
         put awgs.s
         put formula.s
         put styles.s
         put out.s
         put gsswr.s
         put ole.s
         put xlsrd.s
         put docrd.s

dcput                           ; (Word files are written by the other one)
dcstart
dcend    rts
cfbuf    ds 8192
cfout    ds 8448
