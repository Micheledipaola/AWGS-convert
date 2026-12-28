* AWGS Convert - the third segment: Word 97 and Excel 97 files, reading, and
* AppleWorks GS spreadsheets, writing. It is made from the same sources as
* code.s, without the windows and what writes Word and Excel files, and it is
* loaded only for these (cvrun, convert.s).
* (C) 2026 Michele Di Paola - MIT License

         mx %00
REV      = 1                    ; which parts of the sources
UI       = 0                   ; the windows
TBL      = 1                   ; the tables of the first version
XLW      = 0                   ; writing Excel workbooks
BIF      = 1                   ; reading them
NWT      = 0                   ; Word 2007, OpenDocument texts
CVBUF    = 8192                 ; how much is read at a time
CVOUT    = 8192                ; how much is written at a time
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
         put seghead.s
* what common.s has in the other one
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

         put convert.s
         put txteng.s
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
cfout    ds CVOUT+256
