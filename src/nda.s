* AWGS Convert - a new desk accessory that converts files of MS-DOS programs,
* AppleWorks and AppleWorks GS to Word 97, Excel 97, RTF, CSV...
* This is the part that stays in memory: it opens the resource fork and loads
* the other segment (code.s) only while it is used, because that is 62 KB.
* (C) 2026 Michele Di Paola - MIT License
* All the text is in the resource fork, made from ../res/strings_xx.py: a
* translation needs no change here (the name in the menu is the program's).

         mx %00
TOOL     MAC
         ldx #]1
         jsl $E10000
         <<<
A_NDMEM  = 1                    ; alerts, as in ../res/app.py
A_ND640  = 2

header   adrl open
         adrl close
         adrl action
         adrl init
         dw 0                   ; period, events: nothing to do meanwhile
         dw 0
         asc '  AWGS Convert\H**'
         dfb 0

* All happens here, in windows that wait for an answer: no window stays open,
* so what is given back is 0. The stack: RTL (3), the window (4)
open     phb
         phk
         plb
         phd
         stz ndapp
         pha
         TOOL $0202             ; MMStartUp: our user ID
         pla
         sta ndid
         pha
         pha
         TOOL $1C04             ; GetPort
         pla
         sta ndport
         pla
         sta ndport+2
         jsr ndres
         bcs :beep
         pha
         TOOL $1704             ; GetMasterSCB: 640 dots?
         pla
         bit #$0080
         bne :640
         lda #A_ND640
         jsr ndalert
         bra :end
:640     TOOL $0A12             ; WaitCursor
         pha                    ; the other segment
         pha
         lda ndid
         pha
         pea 1
         pea 2
         TOOL $0B11             ; LoadSegNum
         pla
         plx
         bcc :go
         TOOL $CA04             ; InitCursor
         lda #A_NDMEM
         jsr ndalert
         bra :end
:go      sta :jsl+1
         txa
         sep #$20
         sta :jsl+3
         rep #$20
         lda ndid
:jsl     jsl $FFFFFF            ; (C set: not enough memory)
         bcc :un
         lda #A_NDMEM
         jsr ndalert
:un      lda ndid
         pha
         pea 1
         pea 2
         TOOL $0C11             ; UnloadSegNum
         bra :end
:beep    TOOL $2C03             ; SysBeep
:end     jsr ndrend
         jsr unhil
         lda ndport+2
         pha
         lda ndport
         pha
         TOOL $1B04             ; SetPort
         pld
         lda #0
         sta 5,s
         sta 7,s
         plb
close    rtl
init     rtl
action   lda #0                 ; (Edit commands: not ours)
         rtl

* The Apple menu's title back to normal: AppleWorks GS leaves that to the
* window that a desk accessory opens, and we have none. It is the first menu of
* the system bar: its handle is at +$28 of the bar, its number at the start
unhil    lda #0                 ; (SetMenuBar: the system's)
         pha
         pha
         TOOL $390F
         pha
         pha
         TOOL $110F             ; GetSysBar
         lda 1,s
         ora 3,s
         bne :1
         pla
         pla
         rts
:1       tsc
         phd
         tcd
         lda [1]                ; the bar
         tax
         ldy #2
         lda [1],y
         stx 1
         sta 3
         ldy #$2A
         lda [1],y
         tax
         ldy #$28
         lda [1],y              ; the first menu
         stx 3
         sta 1
         ora 3
         beq :no
         lda [1]
         tax
         ldy #2
         lda [1],y
         stx 1
         sta 3
         lda [1]                ; its number
         pea 0                  ; not highlighted
         pha
         TOOL $2C0F             ; HiliteMenu
:no      pld
         pla
         pla
         rts

* our resource fork, beside the program's own; C set: it cannot be opened
ndres    pha
         TOOL $141E             ; GetCurResourceApp
         pla
         sta ndapp
         lda ndid
         pha
         TOOL $021E             ; ResourceStartUp
         bcs :no
         inc ndrs
         pha                    ; the result of OpenResourceFile
         pea 1                  ; to read
         pea 0
         pea 0
         pha                    ; the file we come from
         pha
         lda ndid
         pha
         pea 1
         TOOL $2211             ; LGetPathname2
         bcs :no2
         TOOL $0A1E             ; OpenResourceFile
         pla
         rts
:no2     pla
         pla
         pla
         pla
         pla
         pla
         sec
:no      rts
ndrend   lda ndrs
         beq :r
         stz ndrs
         TOOL $031E             ; ResourceShutDown
         lda ndapp
         pha
         TOOL $131E             ; SetCurResourceApp
:r       rts
ndalert  tax
         pha
         pea 4                  ; a resource, no substitutions
         pea 0
         pea 0
         pea 0
         phx
         TOOL $590E             ; AlertWindow
         pla
         rts

ndid     dw 0
ndapp    dw 0
ndrs     dw 0
ndport   adrl 0
