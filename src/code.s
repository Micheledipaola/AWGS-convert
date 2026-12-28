* AWGS Convert - the converter, the segment that nda.s loads and calls with JSL:
* A the user ID, the resource fork open; C set: not enough memory.
* (C) 2026 Michele Di Paola - MIT License

         mx %00
REV      = 0                    ; which parts of the sources (rev.s has 1)
UI       = 1                   ; the windows
TBL      = 1                   ; the tables of the first version
XLW      = 1                   ; writing Excel workbooks
BIF      = 0                   ; reading them
NWT      = 0                   ; Word 2007, OpenDocument texts
CVBUF    = 8192                 ; how much is read at a time
CVOUT    = 4096                ; how much is written at a time
FMTO     = 15                   ; the spreadsheet written with formulas
FBOP     = $F9                  ; AppleWorks's ( and )
FBCL     = $F4
GSOS     MAC
         jsl $E100A8
         dw ]1
         adrl ]2
         <<<
TOOL     MAC
         ldx #]1
         jsl $E10000
         <<<

start    phb
         phd
         phk
         plb
         sta userid
         phb                    ; our bank, for long pointers to our data
         phb
         pla
         and #$00FF
         sta pbank
         stz nsubs
         pha                    ; direct pages: ours, SANE's, Standard File's
         pha
         pea 0
         pea $0300
         lda userid
         pha
         pea $C005              ; locked, fixed, page aligned, in bank 0
         pea 0
         pea 0
         TOOL $0902             ; NewHandle
         pla
         sta dph
         pla
         sta dph+2
         bcc :dp
         pld
         plb
         sec
         rtl
:dp      ldx dph
         sep #$20
         lda dph+2
         pha
         rep #$20
         plb
         lda: 0,x               ; where they are
         phk
         plb
         sta dpp
         tcd
         ldx #0                 ; the folder of the program we are in
         jsr prefix0
         jsr tools
         bcs :no
         jsr cvstrs
         TOOL $CA04             ; InitCursor
         jsr convert
         jsr untools
         ldx #1
         jsr prefix0
         clc
:no      php
         lda dph+2
         pha
         lda dph
         pha
         TOOL $1002             ; DisposeHandle
         plp
         pld
         plb
         rtl

* prefixes 0 and 8, that Standard File changes: X 0 get, 1 set them back
prefix0  txa
         bne :s
         GSOS $200A;pfg8
         GSOS $200A;pfg0
         rts
:s       GSOS $2009;pfs8
         GSOS $2009;pfs0
         rts

* The Desk Manager asks a program for the tools that windows need; these
* others we start if the program has not. C set: they are not there
tools    stz tlon
         ldx #0
:l       lda tlst,x             ; its number, 0: all done
         beq :ok
         stx tlx
         pha
         lda tlst,x
         ora #$0600             ; the tool's Status
         tax
         jsl $E10000
         pla
         bcs :start             ; (not even loaded)
         bne :n
:start   ldx tlx
         lda tlst,x
         pha
         pea 0                  ; any version
         TOOL $0F01             ; LoadOneTool
         bcs :no
         ldx tlx
         jsr (tlst+4,x)
         bcs :no
         ldx tlx
         lda tlst+2,x
         tsb tlon
:n       lda tlx
         clc
         adc #6
         tax
         bra :l
:ok      clc
         rts
:no      jsr untools
         sec
         rts
untools  lda tlon
         lsr
         bcc :1
         TOOL $030A
:1       lda tlon
         and #2
         beq :2
         TOOL $0312
:2       lda tlon
         and #4
         beq :3
         TOOL $0317
:3       stz tlon
         rts
tlst     dw $0A,1,tlsane        ; SANE
         dw $12,2,tlqdaux       ; QuickDraw II Auxiliary
         dw $17,4,tlsf          ; Standard File
         dw 0
tlsane   lda dpp
         clc
         adc #$0100
         pha
         TOOL $020A
         rts
tlqdaux  TOOL $0212
         rts
tlsf     lda userid
         pha
         lda dpp
         clc
         adc #$0200
         pha
         TOOL $0217
         rts
tlon     dw 0
tlx      dw 0
dph      adrl 0
dpp      dw 0
pfg8     dw 2,8
         adrl pf8
pfg0     dw 2,0
         adrl pf0
pfs8     dw 2,8
         adrl pf8+2
pfs0     dw 2,0
         adrl pf0+2
pf8      dw 260
         ds 258
pf0      dw 260
         ds 258

         put common.s
         put convert.s
         put txteng.s
         put cvtabs.s
         put tables.s
         put awgs.s
         put formula.s
         put styles.s
         put out.s
         put office.s
         put excel.s
         put offtabs.s
         put setico.s

cfbuf    ds 8192                ; the file read, a row being made
cfout    ds CVOUT+256                ; the file written, a record being read
