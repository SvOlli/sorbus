;
; Copyright 2023-2024 Sven Oliver ("SvOlli") Moll
; Distributed unter the terms: GPL-3.0-or-later
;

; Registers of JAM Core I/O
;
; (V): vector
; (R): read-only
; (W): write-only
; (S): strobe, write value does not matter

; used zeropage addresses
ASAVE  := $07
PSAVE  := $06
TMP16  := $04

; UART and miscellaneous stuff
BANK   := $DF00     ; ROM bank
SBCID  := $DF01     ; (R) version information
TRAP   := $DF01     ; (S) output debug messages and drop to meta mode
RANDOM := $DF02     ; (R) get a random value
UARTCF := $DF07     ; config: bit 0: turn on/off crlf conversion
                    ;         bit 1: turn on/off flow control
                    ;         bit 2-3: select UTF-8 charset conversion
                    ;         bit 7: patch BIOS to use VGAterm(?)
UARTRD := $DF08     ; (R) read from serial input queue (read only)
UARTRS := $DF09     ; (R) get serial input queue size (read only, up to 127, >127: error)
UARTWR := $DF0A     ; (W) write to serial output queue (write only)
UARTWS := $DF0B     ; (R) get serial output queue size (read only, up to 127, >127: error)
UTF8MP := $DF0C     ; page of custom UTF-8 character map
CPUID  := $DF0D     ; (R) CPU features:
                    ; $01 NMOS, $02 CMOS, $04 BIT (RE)SET, $08 Z reg, $10 16 bit
                    ; known CPUs:
                    ; $01 6502, $02 65SC02, $06 65C02, $0E 65CE02, $12 65816
                    ; $21 6502 Rev.A (no ROR)
                    ; $80 is writeable: $80=3MHz $00=2MHz
XRAMSW := $DF0E     ; (W) save/restore/swap pages $00-$03
                    ; bits 0-3 -> pages 0-3 affected
                    ; $40 RAM -> buffer, $80 RAM <- buffer, $c0 RAM <-> buffer

IDBASE := $DF10     ; internal drive
IDLBAL := IDBASE+$0 ; LBA low
IDLBAH := IDBASE+$1 ; LBA high
ID_LBA := IDBASE+$0 ; alternative notation: ID_LBA+0/ID_LBA+1
IDMEML := IDBASE+$2 ; DMA memory low
IDMEMH := IDBASE+$3 ; DMA memory high
ID_MEM := IDBASE+$2 ; alternative notation: ID_MEM+0/ID_MEM+1
IDREAD := IDBASE+$4 ; (S) read sector (adjusts DMA memory and LBA)
                    ; (R) error code from last read ($00=ok)
IDWRT  := IDBASE+$5 ; (S) write sector (adjusts DMA memory and LBA)
                    ; (R) error code from last write ($00=ok)
IDTRIM := IDBASE+$7 ; sector discard (strobe)

TMBASE := $DF18     ; timers
TMIMRL := TMBASE+$0 ; repeating IRQ timer low
TMIMRH := TMBASE+$1 ; repeating IRQ timer high, both $00 stop timer
TM_IMR := TMIMRL    ; alternative notation
TMNMRL := TMBASE+$2 ; repeating NMI timer low
TMNMRH := TMBASE+$3 ; repeating NMI timer high, both $00 stop timer
TM_NMR := TMNMRL    ; alternative notation
TMIMSL := TMBASE+$4 ; single shot IRQ timer low
TMIMSH := TMBASE+$5 ; single shot IRQ timer high, both $00 stop timer
TM_IMS := TMIMRL    ; alternative notation
TMNMSL := TMBASE+$6 ; single shot NMI timer low
TMNMSH := TMBASE+$7 ; single shot NMI timer high, both $00 stop timer
TM_NMS := TMNMRL    ; alternative notation

TM_ACK := $DF20     ; timer acknowledges
TMACK0 := TM_ACK+$0 ; writing to acknowledges the matching timer above
TMACK1 := TM_ACK+$1 ; reading from indicates if timer is running ($80)
TMACK2 := TM_ACK+$2
TMACK3 := TM_ACK+$3

WDBASE := $DF24     ; watchdog
WDRUN  := WDBASE+$0 ; (re-)starts watchdog timer
WDCL   := WDBASE+$1 ; stop, set milliseconds low byte
WDCM   := WDBASE+$2 ; stop, set milliseconds mid byte
WDCH   := WDBASE+$3 ; stop, set milliseconds high byte
WDC    := WDCL      ; alternative notation
; reading WDxxx indicates if watchdog is enabled ($80)

CYCNTR := $DF28     ; get access to internal cycle counter (4 bytes)
; writing to any of these 4 addresses copies counter to shadow register
; then register can be read from that area in little endian uint32_t


MONREG := $DF68     ; system monitor shadow registers
MON_PC := MONREG+$0 ; program counter
MON_BK := MONREG+$2 ; bank (shadow of $DF01)
MON_A  := MONREG+$3 ; accumulator
MON_X  := MONREG+$4 ; X register
MON_Y  := MONREG+$5 ; Y register
MON_SP := MONREG+$6 ; stack pointer
MON_P  := MONREG+$7 ; processor status

BRK_SZ := $DF73     ; 65CE02 only: application saves Z before INT here
IRQSVB := $DF74     ; shadow registers for IRQ/BRK handling PRELIMINARY!
BRK_SB := IRQSVB+$0 ; bank
BRK_SA := IRQSVB+$1 ; accumulator
BRK_SX := IRQSVB+$2 ; X index
BRK_SY := IRQSVB+$3 ; Y index
; this is just RAM space used by the kernel BRK routine

UVBRK  := $DF78     ; if UVIRQ handles BRK, vector to BRK $00 routine
UVNMI  := $DF7A     ; NMI does JMP (UVNMI)
UVNBI  := $DF7C     ; if UVIRQ handles BRK, vector to non-BRK routine
UVIRQ  := $DF7E     ; IRQ does JMP (UVIRQ)
