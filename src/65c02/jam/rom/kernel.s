; IMPORTANT NOTE
; ==============
;
; This ROM for the native mode is in very early development.

.define SORBUS_JAM_VERSION "0.9A"
.segment "CODE"

; zeropage addresses used by this part of ROM


SECTOR_BUFFER := $DF80
TRAMPOLINE    := $0100

.include "jam.inc"
.include "jam_bios.inc"
.include "jam_kernel.inc"
.include "jam_cpmfs.inc"
.include "jumptable.inc"
.include "fb32x32_regs.inc"

.import  BIOS           ; bios.s
.import  IRQCHECK       ; bios.s
.import  NMIROM         ; bios.s
.import  bankrti        ; bios.s
.import  bankstart      ; bios.s
.import  banksubgo      ; bios.s
.import  banksubret     ; bios.s
.import  sweet16        ; sweet16.s

.export  brkjump
.export  reset
.export  _mon_nmi

; set to 65c02 code
; ...best not make use of opcode that are not supported by 65816 CPUs
.PC02

; reasons to use 65C02 instead of NMOS:
; - CPU can be stopped
; - fixes:
;   - D flag after interrupt
;   - jmp ($xxFF)
;   - BRK and IRQ at the same time
; - opcodes:
;   - phx, phy, plx, ply
;   - lda (zp), ora (zp)
;   - stz
; however, 6502 still should be capable of running WozMon

; NMOS 6502 compatible code start

.segment "ROMSTART"
ROMSTART:
   jmp   reset
_mon_nmi:
   jmp   mon_nmi

.segment "CODE"

; reset routine must be running with NMOS as common basis
.P02
reset:
   cld                  ; only required for "soft reset"
   sei                  ; no IRQs used in kernel

   .byte $e2,$30        ; an 65816 will set MX to 8 bit (SEP #$30)
                        ; everything else does NOP #$30
                        ; (well 65CE02 will do an LDA ($30,S),Y)

   lda   #$05           ; default: enable utf8 and crlf
   sta   UARTCF         ; reset USB UART configuration

   ldx   #$07
:
   lda   vectab,x
   sta   UVBRK,x        ; setup user vectors
   dex
   bpl   :-

   txs                  ; initialize stack to $FF

   lda   #$dd           ; $DD00 contains default glyphset
   sta   UTF8MP

   ; instead of trying to detect the CPU here, rely on the CPU dectection
   ; core that was run before
   ; code here needs to be run on NMOS 6502 Rev.A, as this is the "lowest"
   lda   #$7f
   and   CPUID          ; set to 2MHz mode (only bit 7 is relevant)
   sta   CPUID
   ldx   #<(cpunames-knownids)
:
   dex
   beq   :+
   cmp   knownids,x
   bne   :-
:
   txa
   asl
   tax
   lda   cpuinits+1,x
   pha
   lda   cpuinits+0,x
   pha
   txa
   asl
   tax
   jsr   PRINT
   .byte 10,10,"Sorbus JAM V", SORBUS_JAM_VERSION, ": 65",0

   ldy   #$04
:
   lda   cpunames,x
   beq   :+
   jsr   CHROUT
   inx
   dey
   bne   :-
:
   lda   #$0a
   jmp   CHROUT      ; jsr+rts rolled into one to jump to init via stack

init_nmos6502:
   jsr   PRINT
   .byte 13, "NMOS 6502 not supported, 2) for NMOS toolkit ", 0
:
   iny
   bne   :-
   inx
   bne   :-
   jsr   CHRIN
   cmp   #'2'
   bne   init_nmos6502

   lda   #$01
   jmp   boota


; 65CE02 gets a bit of special treatment
.P4510
init_65ce02:
   ldy   #$01
   tys
   ldz   #$00

.if 0
   bra   init_65c02

.P816
init_65816:
   ; make sure all registers are initialized
   ; switch to native mode and 16-bit mode
   clc
   xce
   rep   #$30
.A16
.I16

   ; set stack to 8-bit mode equivalent in 16-bit mode
   lda   #$01ff
   tcs

   ; clear out registers, so upper nibbles are also initialized
   lda   #$0000
   tax
   tay
   ; set direct page to $0000 as in emulation mode
   tcd

   ; switch back to 8-bit mode
   sep   #$31
.A8
.I8

   ; also clear out data bank register
   pha
   pld

   ; switch back to emulation mode
   sec                  ; done with the sep
   xce
.else
   .byte $2c            ; skip next two bytes (1 byte shorter than bra)
.P816
init_65816:
   ; other code does not work for some reason, also just filling up ROM
   ; so just make sure that emulation mode is on even after soft reset
   ; set up of 16 bit mode needs to be done by the user
   sec                  ; done with the sep
   xce
.endif
   ; fall through for 65c02 init

.PC02
init_65c02:
   ; TODO: reset fb32x32 without destroying memory
   lda   #$00
   ldx   #$CC
   tay
   jsr   fb32x32        ; set framebuffer to $CC00-$CFFF

   ; TODO: reset audio

@iloop:
   jsr   PRINT          ;       2         3         4         5         6         7         8
   ;         12345678901234567890123456789012345678901234567890123456789012345678901234567890
   .byte 10,"Reset Options: 1-4)Bootsector, 0)Exec RAM @ $E000,"
   .byte 10,"F)ilebrowser, B)ASIC, System M)onitor, T)IM, W)ozMon?",10,0
:
   jsr   chrinuc        ; wait for keypress and make it uppercase
   bcs   :-

   ldx   #<(@jmps-@keys-1)
:
   cmp   @keys,x
   beq   @found
   dex
   bpl   :-
   jmp   @iloop
@found:
   pha                  ; save selected option by input
   txa
   asl
   tax
   pla
   jmp   (@jmps,x)

@keys:
   .byte "01234BFMTW_"
@jmps:
   .word execram        ; 0
   .word boot           ; 1 -> boot block @ sector $0000 (offset $0000)
   .word boot           ; 2 -> boot block @ sector $0040 (offset $2000)
   .word boot           ; 3 -> boot block @ sector $0080 (offset $4000)
   .word boot           ; 4 -> boot block @ sector $00c0 (offset $6000)
   .word basic          ; B
   .word filebrowser    ; F
   .word mon_init       ; M
   .word timstart       ; T
   .word woz            ; W
   .word forth          ; _

boot:
   dec
boota:
   ; boottrack is 32k, memory at $E000 is 8k
   ; starting at boota can load other 8k offsets from internal drive
   ; this code can be run by NMOS 6502
   jsr   PRINT ; preserves all registers... spooky.
   .byte 10,"Checking bootblock ",0
   and   #$03
   pha
   clc                  ; add one extra for bootblock starting with 1
   adc   #$01
   jsr   prhex4
   pla
   asl
   asl
   asl
   asl
   asl
   asl
   sta   ID_LBA+0
   lda   #$00
   sta   ID_LBA+1
   lda   #<SECTOR_BUFFER
   sta   ID_MEM+0
   lda   #>SECTOR_BUFFER
   sta   ID_MEM+1

   stx   IDREAD
:
   lda   IDREAD
   bpl   :-
   bvs   bootfailed

   dec   ID_LBA+0       ; reset LBA for re-reading to $E000
.if SECTOR_BUFFER <> $DF80
   ; when SECTOR_BUFFER is $DF80, then it's advanced to $E000 already
   stz   ID_MEM+0       ; adjust target memory to
   lda   #$E0           ; $E000 following
   sta   ID_MEM+1
.endif

   ldx   #$04
:
   lda   SECTOR_BUFFER+3,x
   cmp   signature,x    ; verify if signature matches
   bne   bootfailed     ; throw error if not
   dex
   bpl   :-

   jsr   PRINT
   .byte ": found.",10,"Loading... ",0

   ldy   #$40           ; banksize ($2000) / sectorsize ($80)
:
   sty   IDREAD         ; yep, it's really that easy to load a boot block
:
   lda   IDREAD
   bpl   :-
   bvs   bootfailed
   dey
   bne   :--

   jsr   PRINT
   .byte "Go",10,0
   beq   execram        ; will be run using NMOS 6502

filebrowser:
   ldx   #TOOLS_BANK
   lda   #<B2BROWSER
   jmp   bankjmp

forth:
   ldx   #FORTH_BANK    ; select FORTH bank
   .byte $2c
basic:
   ldx   #BASIC_BANK    ; select BASIC bank
   jmp   bankstart

execram:
   ; execute previously loaded boot block in RAM at $E000
   ldy   #(@trampolineend-@trampoline-1)
:
   lda   @trampoline,y  ; this requires bankswitching code written to RAM
   sta   TRAMPOLINE,y
   dey
   bpl   :-
   jmp   TRAMPOLINE+@jmpbank0-@trampoline

@trampoline:
   inc   BANK           ; this routine may only be called from bank 0 (RAM)
   int   COPYBIOS       ; copy $FF00-$FFFF to RAM
   ;jsr   copybios       ; copy $FF00-$FFFF to RAM
   stz   BANK           ; set BANK back to $00 (RAM)
   rts
@jmpbank0:
   stz   BANK
   jmp   $E000
@trampolineend:

bootfailed:
   jsr   PRINT
   .byte ": failed",0
   lda   ID_LBA+0
   and   #$c0
   cmp   #$40           ; trying to boot NMOS toolkit?
   beq   :+
   jmp   init_65c02     ; no, go to message
:
   jsr   PRINT
   .byte ", dropping to WozMon",10,0

woz:
   lda   #$0a           ; start WozMon port
   jsr   CHROUT
:  ; workaround for WozMon not handling RTS when executing external code
   jsr   wozstart
   ; will be reached if own code run within WozMon exits using rts
   jmp   :-             ; no bra here: NMOS 6502 fallback mode

copybiossetram:
   stz   BRK_SB
copybios:
   ; copy the BIOS page to RAM
   ; from here to "rts" code should work with NMOS 6502
   ldx   #$00
:
   lda   BIOS,x
   sta   BIOS,x
   inx
   bne   :-
   rts

brkjump:
   cmp   #<((@jumptableend - @jumptable)/2)
   bcc   @okay          ; sanity check: if BRK operand out of scope
   ; user defined BRK can lda (TMP16) to get BRK operand
.if 0
   ; for debugging: an out-of-scope IRQ also triggers meta-menu
   sta   TRAP
.endif
   lda   #<((@jumptableend - @jumptable)/2)
@okay:
   asl                  ; BRK >=$80 will always be =$00
   tax
   lda   @jumptable+1,x ; get address from jump table
   pha
   lda   @jumptable+0,x
   pha
   tsx
   lda   $0105,x        ; get processor state from stack
   pha                  ; and save it for rti below
   ldx   BRK_SX         ; get stored X
   lda   BRK_SA         ; get stored A
   rti                  ; jump to handling subroutine

@user:
   jmp   (UVBRK)

.if 0
@mon_brk:
   stz   TRAP
   jmp   mon_brk
.endif

.segment "DATA"

@jumptable:
   .word mon_brk        ; BRK #$00
   .word chrinuc        ; BRK #$01
   .word chrcfg         ; BRK #$02
   .word prhex8         ; BRK #$03
   .word prhex16        ; BRK #$04
   .word cpmname        ; BRK #$05
   .word cpmload        ; BRK #$06
   .word cpmsave        ; BRK #$07
   .word cpmerase       ; BRK #$08
   .word cpmdir         ; BRK #$09
   .word vt100          ; BRK #$0a
   .word copybiossetram ; BRK #$0b
   .word xinputline     ; BRK #$0c
   .word j2gensine      ; BRK #$0d
   .word ascending      ; BRK #$0e
   .word fb32x32        ; BRK #$0f
   .word sweet16        ; BRK #$10
   .word prdec8         ; BRK #$11
   .word prdec16        ; BRK #$12
@jumptableend:
   .word @user          ; must be last

.segment "CODE"

j2gensine:
   jsr   gensine
   ; must not be shortend to jmp, because gensine reads from stack
   rts

chrinuc:
   ; wait for character from UART and make it uppercase
   jsr   CHRIN
   bcs   chrinuc
   jsr   uppercase
   sta   BRK_SA         ; when called via BRK, this is required
   rts

chrcfg:
   ; this function manipulates the configuration bits of CHRIN/CHROUT
   ; A = bits to set
   ; X = bits to clear
   ; return previous value is return in A
   pha                  ; write bits to set
   lda   UARTCF         ; get configration value
   sta   BRK_SA         ; store it for return
   txa                  ; now get bits to clean
   eor   #$ff           ; invert them
   and   UARTCF         ; clear them
   tsx
   ora   $0101,x        ; set bits directly from stack
   sta   UARTCF         ; write configuration register
   pla                  ; drop value from stack
   rts

prhex16:
   ; output 16 bit value in X,A
   pha
   txa
   jsr   prhex8
   pla
   ; fall through
prhex8:
   ; output 8 bit value in A
   pha                  ; save A for LSD
   lsr                  ; move MSD down to LSD
   lsr
   lsr
   lsr
   jsr   prhex4         ; print MSD
   pla                  ; restore A for LSD
prhex4:
   and   #$0f           ; mask LSD for hex PRINT
   ora   #'0'           ; add ascii "0"
   cmp   #':'           ; is still powof10
   bcc   :+             ; yes -> output
   adc   #$06           ; adjust offset for letters A-F
:
   jmp   CHROUT

; code for powof10 print inspired by bemi from Forum64.de:
; https://github.com/kumakyoo64/BASIC_Profiler
prdec8:
   ldx   #$00           ; configure for 8bit output
   ldy   #$02           ; no hibyte, start on 100s instead of 10000s
   .byte $2c            ; BIT to skip following ldy #$04
prdec16:
   ldy   #$04
   stx   TMP16+1
   sta   TMP16+0
@loop1:
   ldx   #$00
@loop2:
   lda   TMP16+1
   cmp   powof10hi,y
   bcc   @prout
   bne   :+
   lda   TMP16+0
   cmp   powof10lo,y
   bcc   @prout
:
   inx
   ;sec                 ; carry always set here due to bcc @prout
   lda   TMP16+0
   sbc   powof10lo,y
   sta   TMP16+0
   lda   TMP16+1
   sbc   powof10hi,y
   sta   TMP16+1
   bra   @loop2         ; can also be bcs for NMOS, sbc doesn't underflow

@prout:
   txa
   ora   #'0'
   jsr   CHROUT
   dey
   bpl   @loop1
   rts

ascending:
   stz   TMP16+0
   stx   TMP16+1
   ldy   #$00
:
   tya
   sta   (TMP16),y
   iny
   bne   :-
   rts

xinputline:
   bit   BRK_SY
   bmi   :+
   jmp   inputline
:
   jmp   inputline      ; replace this with inputlinecfg, once implemented

fb32x32:
   cpy   #$02
   bcs   @noinit
   sta   FB32X32_SRC+0
   stx   FB32X32_SRC+1
   sta   TMP16+0        ; might be required for clear
   stx   TMP16+1        ; might be required for clear
   ldx   #(fb32x32defaultsend-fb32x32defaults)
:
   lda   fb32x32defaults,x
   sta   $D306,x
   dex
   bpl   :-
   tya                  ; cpy #$00
   beq   @noclear
   dey                  ; Y=$00
   tya                  ; A=$00
   ldx   #$04
:
   sta   (TMP16),y
   iny
   bne   :-
   inc   TMP16+1
   dex
   bne   :-
   stz   FB32X32_COPY   ; clear also target framebuffer
@noclear:
@noinit:
   rts

   ; these entry functions need to align with jumptable
firstbankjsr:
gensine:
   nop
disass816:
   nop
ass816:
   sta   ASAVE
   php
   pla
   ; stack now contains: RETL RETH
   sta   PSAVE
   phx
   ; stack now contains: X RETL RETH
   ; we want to get these: ^^^^ ^^^^
   ; RET points at "yy" the the byte sequence 20 xx yy
   ; however, we want "xx", so decrement by 1
   tsx
   lda   $0103,x
   sta   TMP16+1
   lda   $0102,x
   bne   :+
   dec   TMP16+1
:
   dec
   sta   TMP16+0

   ; now we know where the call originated from
   lda   (TMP16)
   sec
   sbc   #(<firstbankjsr)-1 ; adjust for start of nopslide and JSR "offset"
.if 0
   ; here some further evaluation could take place, if a jsr to a bank other
   ; than TOOLS_BANK is required
   cmp   #bank3_start
   bcc   :+
   sbc   #bank3_start
   inx
   ; even better: this can be done more than a single time
:
.endif
   sta   TMP16+0
   asl                  ; A needs to be < $FF/3 = $55, so no clc needed
   adc   TMP16+0
   dec
   sta   TMP16+0        ; TMP16+0 now holds $ff,$02,...
   plx
   ; stack now contains: RETL RETH

   lda   #>(banksubret-1)
   pha
   lda   #<(banksubret-1)
   pha
   ; stack now contains:  banksubretL banksubretH RETL RETH

   lda   #>ROMSTART
   pha
   lda   TMP16+0
   pha

   ; stack now contains: banksubL banksubH banksubretL banksubretH RETL RETH
   lda   PSAVE
   pha
   ; stack now contains: P banksubL banksubH banksubretL banksubretH RETL RETH

   phx
   ; stack now contains: X P banksubL banksubH banksubretL banksubretH RETL RETH

   ldx   #TOOLS_BANK
   lda   ASAVE
   jmp   banksubgo

bankjmp:
   ; A=entrypoint: $E0xx : xx = A
   ; X=bank
   ; ASAVE=A on entry
   ; PSAVE=X on entry
   php
   ; stack now contains: P
   sta   TMP16+0        ; saving A=entrypoint-1
   pla
   ; stack now contains: (nothing)
   sta   TMP16+1        ; saving P

   lda   #>ROMSTART
   pha
   ; stack now contains: JMPH
   lda   TMP16+0
   dec                  ; adjusting for RTS
   pha
   ; stack now contains: JMPL JMPH
   lda   TMP16+1        ; getting P
   pha
   ; stack now contains: P JMPL JMPH
   lda   PSAVE          ; getting X for function call
   pha
   ; stack now contains: X P JMPL JMPH
   lda   ASAVE          ; getting A for function call
   jmp   banksubgo
   ; banksubgo: stx BANK : plx : plp : rts


.segment "DATA"

knownids:
   .byte $00,$01,$02,$06,$0E,$12,$21
cpunames:
   .byte "??",0,0
   .byte "02",0,0
   .byte "SC02"
   .byte "C02",0
   .byte "CE02"
   .byte "816",0
   .byte "02RA"
cpuinits:
   .word init_nmos6502-1
   .word init_nmos6502-1
   .word init_65c02-1
   .word init_65c02-1
   .word init_65ce02-1
   .word init_65816-1
   .word init_nmos6502-1

fb32x32defaults:
   .byte $00,$00,$1f,$1f,$1f,$00,$00 ; fbX,fbY,width,height,step,tcol,colmap
fb32x32defaultsend:

powof10lo:
   .byte <1,<10,<100,<1000,<10000
powof10hi:
   .byte >1,>10,>100,>1000,>10000

.if 0
   ; order is important here
   ; 1) jsrs into tools bank (2)
   ; 2) jmps into tools bank (2)
   ; 3) jmps into basic bank (3)
   ; 4) jmps into forth bank (4)
toolslo:
   .lobyte  browser-1
   .lobyte  gensine-1
   .lobyte  run6502asm-1
basiclo:
   .lobyte  msbasic-1
   .lobyte  msbasicrun-1
forthlo:
   .lobyte  forth-1

toolshi:
   .hibyte  unhandled65816-1
   .hibyte  browser-1
   .hibyte  gensine-1
   .hibyte  run6502asm-1

   .hibyte  msbasic-1
   .hibyte  msbasicrun-1

   .hibyte  forth01
.endif

signature:
   .byte "SBC23"
signatureend:

vectab:
   .word mon_brk        ; UVBRK: IRQ handler dispatches BRK
   .word NMIROM         ; UVNMI: hardware NMI handler
   .word mon_irq        ; UVNBI: IRQ handler dispatches non-BRK
   .word IRQCHECK       ; UVIRQ: hardware IRQ handler
