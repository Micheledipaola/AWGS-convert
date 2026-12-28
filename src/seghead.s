* AWGS Convert - how a segment that is loaded only when it is needed begins:
* the variables of the caller come here, what changes goes back.
* (C) 2026 Michele Di Paola - MIT License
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
:go
         DO REV
         stz olon               ; (a compound file)
         FIN
         lda RVP                ; (the direct page is for the formats)
         pha
         lda RVP+2
         pha
         jsr cvrun1
         pla
         sta RVP+2
         sta RVQ+2
         pla
         sta RVP
         ldx #rvback-rvlst
:b       lda rvlst,x
         beq :r
         txy
         lda [RVP],y
         sta RVQ
         lda rvlst+2,x
         sta rvn
         lda rvlst,x
         phx
         tax
         ldy #0
:bc      lda: 0,x
         sta [RVQ],y
         inx
         inx
         iny
         iny
         cpy rvn
         bcc :bc
         plx
         inx
         inx
         inx
         inx
         bra :b
:r       plb
         rtl
rvn      dw 0
