* AWGS Convert - Standard File, alerts, the window's frame and controls, the
* strings of the resource fork, small things.
* From GS Transporter Tools (github.com/Micheledipaola/pct-tools), MIT License
* an alert from rAlertString A; returns the button in A
alert    sta aid
         pha                    ; result
         pea 4                  ; awResource: the ref is a resource ID
         pea 0                  ; no substitution strings
         pea 0
         pea 0                  ; the ID
         lda aid
         pha
         TOOL $590E             ; AlertWindow
         pla
         rts

* SFPutFile2: prompt rPString A, the name at X (class 1); C set: cancelled
putfile  sta pf_prompt
         stx pf_name
         lda #260
         sta pathbuf
         pea 120                ; where
         pea 40
         pea 2                  ; the prompt is a resource
         pea 0
         lda pf_prompt
         pha
         pea 0                  ; the name: a pointer (class 1)
         lda pbank
         pha
         lda pf_name
         pha
         lda pbank
         pha
         pea sfreply
         TOOL $0F17
         lda sfgood
         beq :c
         clc
         rts
:c       sec
         rts
* SFGetFile2: prompt rPString A; C set: cancelled
getfile  sta pf_prompt
         lda #260
         sta pathbuf
         pea 120
         pea 40
         pea 2
         pea 0
         lda pf_prompt
         pha
         pea 0                  ; no filter
         pea 0
         pea 0                  ; no type list: every file can be chosen,
         pea 0                  ; and readbpb says if it is not a PC disk
         lda pbank
         pha
         pea sfreply
         TOOL $0E17
         lda sfgood
         beq :c
         clc
         rts
:c       sec
         rts
wait     TOOL $0A12             ; WaitCursor
         rts
arrow    TOOL $CA04             ; InitCursor
         rts

* AlertWindow with substitution strings (C strings, subs); nsubs cleared
alerts   sta aid
         pha
         pea 4                  ; awResource, C strings
         lda pbank
         pha
         pea subs
         pea 0
         lda aid
         pha
         TOOL $590E
         pla
         stz nsubs
         rts

* A in hex (4 digits) -> C string at X
hex4     sta lt
         ldy #4
:l       lda lt
         and #$F000
         xba
         lsr
         lsr
         lsr
         lsr
         cmp #10
         bcc :d
         adc #6
:d       adc #'0'
         sep #$20
         sta: 0,x
         rep #$20
         inx
         asl lt
         asl lt
         asl lt
         asl lt
         dey
         bne :l
         sep #$20
         stz: 0,x
         rep #$20
         rts
* the frame of the window: controls, big icon, a line
frame    pha
         pha
         TOOL $1C04             ; GetPort
         TOOL $1010             ; DrawControls
         lda pbank
         pha
         pea seticon
         pea 0                  ; normal
         pea 6                  ; x, y
         pea 8
         TOOL $0B12             ; DrawIcon
         pea 126
         pea 4
         TOOL $3A04             ; MoveTo
         pea 126
         pea 168
         TOOL $3C04             ; LineTo
         rts

* the value of control X: set to A / get into A (System 6 has calls that take
* the number, but this must run on 5.0.4 too)
setval   sta stp
         jsr ctlhdl
         lda stp
         pha
         lda sctl+2
         pha
         lda sctl
         pha
         TOOL $1910             ; SetCtlValue
         rts
getval   jsr ctlhdl
         pha
         lda sctl+2
         pha
         lda sctl
         pha
         TOOL $1A10             ; GetCtlValue
         pla
         rts
ctlhdl   stx sid
         pha
         pha
         lda swin+2
         pha
         lda swin
         pha
         pea 0
         lda sid
         pha
         TOOL $3010             ; GetCtlHandleFromID
         pla
         sta sctl
         pla
         sta sctl+2
         rts
* the window's events until a control is used: its number in A. The menus
* wait. (DoModalWindow is in System 6 only)
modal    lda #$EFE6             ; no menus, no menu keys, no desk accessories
         sta tmask
:l       pha
         pea $FFFF
         lda pbank
         pha
         pea taskrec
         TOOL $1D0E             ; TaskMaster
         pla
         cmp #$0021             ; wInControl
         bne :l
         lda #$FFFF
         sta tmask
         lda tctl               ; (taskData4)
         rts

* string A of the resource fork, as a C string at X (260 bytes at most)
string   stx strd
         pha
         pha
         pea $8006              ; rPString
         pea 0
         pha
         TOOL $0E1E             ; LoadResource
         pla
         sta STQ
         pla
         sta STQ+2
         ldx strd
         bcs :no
         ldy #2
         lda [STQ],y
         pha
         lda [STQ]
         sta STQ
         pla
         sta STQ+2
         lda [STQ]
         and #$00FF
         sta strn
         beq :no
         ldy #1
:c       lda [STQ],y
         sep #$20
         sta: 0,x
         rep #$20
         inx
         iny
         dec strn
         bne :c
:no      sep #$20
         stz: 0,x
         rep #$20
         rts

upc      cmp #'a'
         bcc :r
         cmp #'z'+1
         bcs :r
         and #$DF
:r       rts
* ---- their data ----
pf_prompt dw 0
pf_name  dw 0
nsubs    dw 0
subs     adrl 0,0,0,0,0,0,0,0,0,0
sub0     ds 260
sfreply
sfgood   dw 0
         dw 0                   ; file type
         adrl 0                 ; aux type
         dw 0                   ; name: into namebuf
         adrl namebuf
         dw 0                   ; path: pointer to our buffer
         adrl pathbuf           ; (relocated)
namebuf  dw 68
         ds 66
pathbuf  dw 260                 ; buffer size
         dw 0                   ; length (pathbuf+2), the path from +4
         ds 256
dsparm   dw 1
dspath   adrl 0
lt       dw 0
swin     adrl 0
sctl     adrl 0
strd     dw 0
strn     dw 0
stp      dw 0
sid      dw 0
hit      dw 0
tch      dw 0
cnt      dw 0
num      dw 0
sdst     dw 0
aid      dw 0
userid   dw 0
pbank    dw 0
taskrec  dw 0                   ; what
         adrl 0                 ; message
         adrl 0                 ; when
         adrl 0                 ; where
         dw 0                   ; modifiers
tdata    adrl 0                 ; taskData: item, menu
tmask    adrl $001FFFFF         ; taskMask
         adrl 0                 ; lastClickTick
         dw 0                   ; clickCount
         adrl 0                 ; taskData2
         adrl 0                 ; taskData3
tctl     adrl 0                 ; taskData4: the control's number
         adrl 0                 ; lastClickPt
