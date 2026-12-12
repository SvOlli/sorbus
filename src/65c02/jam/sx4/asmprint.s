
.include "jam_bios.inc"
.include "jam.inc"

; A small program that implements printing a maze-like structure.
; Implementations in C and BASIC exists also.

.define  TABLE $0200

.segment "CODE"
   ldx   #$00
:
   lda   #$80
:
   sta   TABLE,x
   inc
   cmp   #$8c
   bcs   :--
   inx
   bne   :-

:
   ldx   RANDOM
   lda   TABLE,x
   jsr   CHROUT
   jsr   CHRIN
   cmp   #$03
   bne   :-
   jmp   ($FFFC)
