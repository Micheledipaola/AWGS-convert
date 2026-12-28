* AWGS Convert - the tests' program (../build.sh test): the converter alone,
* that does what a list says (batch.s). (C) 2026 Michele Di Paola - MIT License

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

start    phk
         plb
         phb                    ; our bank, for long pointers to our data
         phb
         pla
         and #$00FF
         sta pbank
         sta userid             ; GS/OS gives the user ID in A
         TOOL $0201             ; TLStartUp
         pha
         TOOL $0202             ; MMStartUp
         pla
         sta userid
         pha                    ; StartUpTools: the tools in rToolStartup 1,
         pha                    ; the Resource Manager and our resource fork
         lda userid
         pha
         pea 2                  ; ref is a resource ID
         pea 0
         pea 1
         TOOL $1801
         sta err
         pla
         sta ssref
         pla
         sta ssref+2
         bcc :ok
         lda err
         brl fatal
:ok      jsr cvstrs
         jmp batch              ; (it does not come back)
fatal    pha                    ; no tools: a system death message,
         pea 0                  ; with the error number
         pea 0
         TOOL $1503             ; SysFailMgr
         brk $00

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
         put batch.s

ssref    adrl 0
err      dw 0
cfbuf    ds 8192
cfout    ds CVOUT+256
