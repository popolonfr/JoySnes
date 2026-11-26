;-----------------------------------------------------------------------------
; MIT License
;
; Copyright (c) 2017 Popolon (fr)
;
; Permission is hereby granted, free of charge, to any person obtaining a copy
; of this software and associated documentation files (the "Software"), to deal
; in the Software without restriction, including without limitation the rights
; to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
; copies of the Software, and to permit persons to whom the Software is
; furnished to do so, subject to the following conditions:
;
; The above copyright notice and this permission notice shall be included in
; all copies or substantial portions of the Software.
;
; THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
; IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
; FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
; AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
; LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
; FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
; IN THE SOFTWARE.
;
;-----------------------------------------------------------------------------


;-----------------------------------------------------------------------------
; Hardware Naming Convention:
;
; In this project, the terms SFC (Super Famicom) and
; SNES (Super Nintendo Entertainment System) refer to
; the exact same device.
;-----------------------------------------------------------------------------

;-----------------------------------------------------------------------------
; PIC16F630 (14 Pins):
;                       +---------v---------+
;  Power supply (+5V) --| 1  VDD     VSS 14 |-- GND
;  Not connected -------| 2  RA5     RA0 13 |-- SFC Clock
;  Not connected -------| 3  RA4     RA1 12 |-- SFC Latch
;  SFC Serial Data -----| 4  RA3     RA2 11 |-- MSX Strobe
;  MSX Button A --------| 5  RC5     RC0 10 |-- MSX UP D-pad
;  MSX Button B --------| 6  RC4     RC1  9 |-- MSX DONW D-pad
;  MSX RIGHT D-pad -----| 7  RC3     RC2  8 |-- MSX LEFT D-pad
;                       +-------------------+
;
; PIC programming pins:
;
;   Pin  4 : MCLR
;   Pin 12 : ICSPCLK
;   Pin 13 : ICSPDAT
;-----------------------------------------------------------------------------
	    
;-----------------------------------------------------------------------------
; SNES controller serial data format.
;
; During each read operation, the controller shifts out one bit per clock
; cycle. The bit assignments differ depending on the connected device.
; A standard joypad outputs 16 bits, whereas the SNES mouse outputs
; 32 bits: a 16-bit status word followed by a 16-bit movement packet.
;
;-----------------------------------------------------------------------------
; JOYSTICK
;-----------------------------------------------------------------------------
; SNES joypad serial data format (16 clock cycles)
;
; The controller shifts out one bit on each clock pulse.
;
; Cycles 1-8  -> sfc_joySta_H
;   Bit 7 : B
;   Bit 6 : Y
;   Bit 5 : Select
;   Bit 4 : Start
;   Bit 3 : Up
;   Bit 2 : Down
;   Bit 1 : Left
;   Bit 0 : Right
;
; Cycles 9-16 -> sfc_joySta_L
;   Bit 7 : A
;   Bit 6 : X
;   Bit 5 : L
;   Bit 4 : R
;   Bit 3-0 : Always set to 1
;
;-----------------------------------------------------------------------------
; MOUSE (STATUS WORD)
;-----------------------------------------------------------------------------
; SNES mouse status format (first 16 clock cycles)
;
; The first status word identifies the mouse state.
;
; Cycles 1-8   -> sfc_joySta_H
;   Unused (always ignored)
;
; Cycles 9-10  -> Right and Left button states
; Cycles 11-12 -> Mouse speed setting
; Cycles 13-16 -> Device ID
;
;-----------------------------------------------------------------------------
; MOUSE (MOVEMENT DATA)
;-----------------------------------------------------------------------------
; SNES mouse movement data (last 16 clock cycles)
;
; The mouse returns two signed 8-bit movement values following the status word.
;
; Cycles 17-24 -> sfc_mouSta_Y
;   Y-axis movement delta
;
; Cycles 25-32 -> sfc_mouSta_X
;   X-axis movement delta
;
; The X and Y values represent relative movement since the previous read.
;-----------------------------------------------------------------------------

errorlevel  -302

;-----------------------------------------------------------------------------
; PIC type (The source file was assembled using MPLAB version v5.30).
;-----------------------------------------------------------------------------
LIST    p=16F630
include "P16F630.inc"

;-----------------------------------------------------------------------------
; Configuration settings.
;
; _CPD_ON ( Data Code Protection enabled ):
;   Protects the internal EEPROM memory from being read.
;   It prevents anyone from extracting data stored in the
;   EEPROM using a programmer.
;
; _CP_ON ( Code Protection enabled ):
;   Locks the program memory (Flash). It prevents anyone
;   from reading or copying your compiled program from the
;   chip.
;-----------------------------------------------------------------------------
__CONFIG   _CPD_ON & _CP_ON & _BODEN_OFF & _MCLRE_OFF & _PWRTE_ON & _WDT_OFF & _INTRC_OSC_NOCLKOUT

;-----------------------------------------------------------------------------
; This macro increases the polling frequency comSFCpared to a
; hardware interrupt and allows for better management of
; strobe pulses given the low speed of the microcontroller.
;
; The simplified name, indicated by two underscores, allows
; for continuous reading of the program it intersperses.
;-----------------------------------------------------------------------------
__	    macro
	    btfsc   PORTA, MSX_DSTROB
	    call    strob_high
	    endm

;-----------------------------------------------------------------------------
; Set file register bank to 0.
;-----------------------------------------------------------------------------
bank_0	    macro
	    bcf     STATUS, RP0
	    endm

;-----------------------------------------------------------------------------
; Set file register bank to 1.
;-----------------------------------------------------------------------------
bank_1	    macro
	    bsf     STATUS, RP0
	    endm

;-----------------------------------------------------------------------------
; Variables for Port A of the PIC microcontroller.
;-----------------------------------------------------------------------------
SFC_DATA1   EQU	    0x3			; PIC pin  4 to sfc pin 4
SFC_DATA2   EQU	    0x4			; Unused
SFC_DATA3   EQU	    0x5			; Unused
SFC_LATCH   EQU	    0x1			; PIC pin 12 to sfc pin 5
SFC_CLOCK   EQU	    0x0			; PIC pin 13 to D pin 6
MSX_DSTROB  EQU	    0x2			; PIC pin 11 to DB9 pin 8

;-----------------------------------------------------------------------------
; Variables for Port C of the PIC microcontroller.
;-----------------------------------------------------------------------------
MSX_UP	    EQU	    0x0			; PIC pin 10 to DB9 pin 1
MSX_DOWN    EQU	    0x1			; PIC pin  9 to DB9 pin 2
MSX_LEFT    EQU	    0x2			; PIC pin  8 to DB9 pin 3
MSX_RIGHT   EQU	    0x3			; PIC pin  7 to DB9 pin 4
MSX_B	    EQU	    0x4			; PIC pin  6 to DB9 pin 6
MSX_A	    EQU	    0x5			; PIC pin  5 to DB9 pin 7

MSX_B_NMASK EQU	    b'11101111'		; PIC pin  6 to DB9 pin 6
MSX_A_NMASK EQU	    b'11011111'		; PIC pin  5 to DB9 pin 7
;-----------------------------------------------------------------------------
; Variables for the SFC SFC Controller.
;-----------------------------------------------------------------------------
SFC_B	    EQU	    0x7
SFC_Y	    EQU	    0x6
SFC_SELECT  EQU	    0x5
SFC_START   EQU	    0x4
SFC_UP	    EQU	    0x3
SFC_DOWN    EQU	    0x2
SFC_LEFT    EQU	    0x1
SFC_RIGHT   EQU	    0x0
SFC_A	    EQU	    0x7
SFC_X	    EQU	    0x6
SFC_L	    EQU	    0x5
SFC_R	    EQU	    0x4

SFC_LE_MSK  EQU	    b'00000010'
SFC_RI_MSK  EQU	    b'00000001'

;-----------------------------------------------------------------------------
; Variables for the SFC mouse.
;-----------------------------------------------------------------------------
SFC_MOUSEID EQU	    b'00001110'
SFC_MOUSE_R EQU	    0x7			; MSX button B
SFC_MOUSE_L EQU	    0x6			; MSX button A

;-----------------------------------------------------------------------------
; Variables for the SFC device type.
;-----------------------------------------------------------------------------
MODE_JOYEMU EQU	    b'00000001'
MODE_MOUSE  EQU	    b'00000010'

COUNTER_INI EQU	    d'16'

;-----------------------------------------------------------------------------
; General purpose registers.
;-----------------------------------------------------------------------------
            cblock  0x20
		    loop_count		; Used by various loops and routines
		    portC_buffer	; Working variable before PortC update
		    portA_copy		; Working variable without PortA update
		    sfc_joySta_H	; State of the SFC controller buttons
		    sfc_joySta_L
		    cpy_joySta_H	; Copy of the controller button states
		    cpy_joySta_L
		    autofire_rate	; Delay between each button press
		    hold_duration_H	; Duration buttons are held
		    hold_duration_L
		    sfc_swap_LR		; Preserves the controller layout
		    sfc_swap_AX_BY
		    sfc_swap_AY
		    sfc_btnSta_src	; Selects mapped or unmapped states
		    sfc_mouSta_Y	; Mouse movement deltas
		    sfc_mouSta_X
		    msx_mouSta_X
		    msx_mouSta_Y
		    mouse_initialized	; 0 = not initialized, 1 = initialized
		    mouse_timeout_cnt	; MSX protocol timeout counter
		    speed_timeout_cnt	; SFC protocol timeout counter
		    device_flags	; bit 0 = joystick emulation mode
					; bit 1 = mouse present
		    current_byte	; Used by multiple routines
		    typ_joySta_H	; Contains combinations or fixed
		    typ_joySta_L
		    jsn_ver_ptr		; Pointer to the version information
		    jsn_current_mode	; 0 = Default mode, 1 = Extended mode
		    cpy_current_mode
		    w_reg_backup	; Working register backup
		    status_reg_backup	; Backup of the Status Register
	    endc

;-----------------------------------------------------------------------------
; Reset Vector.
;-----------------------------------------------------------------------------
	    org     0x000
	    goto    system_init

;-----------------------------------------------------------------------------
; Interrupt Vector.
;-----------------------------------------------------------------------------
	    org     0x004
	    retfie

;-----------------------------------------------------------------------------
; Initialization and start of the program.
;-----------------------------------------------------------------------------
system_init

	    ;-----------------------------------------------------------------
	    ; Factory calibration value.
	    ;-----------------------------------------------------------------
	    call    0x3FF
	    bank_1
	    movwf   OSCCAL

	    ;-----------------------------------------------------------------
	    ; Loads the registers with the information saved in the EEPROM.
	    ;-----------------------------------------------------------------
	    movlw   ee_swap_LR			; Restore the last state of L<->R
	    call    ee_read
	    movwf   sfc_swap_LR

	    movlw   ee_swap_AXB			; Restore the last state of AX<->BY
	    call    ee_read
	    movwf   sfc_swap_AX_BY

	    movlw   ee_swap_AY			; Restore the last state of A<->Y
	    call    ee_read
	    movwf   sfc_swap_AY

	    movlw   ee_btn_src			; Restore SFC source button states
	    call    ee_read
	    movwf   sfc_btnSta_src

	    movlw   ee_afr_rate			; Restore the auto-fire rate
	    call    ee_read
	    movwf   autofire_rate

	    ;-----------------------------------------------------------------
	    ; I/O Port configuration.
	    ;-----------------------------------------------------------------
	    movlw   b'00001100'			; set Port A all inputs  OOIIOO
	    movwf   TRISA
	    movlw   b'00111111'			; set Port C all outputs OOOOOO
	    movwf   TRISC

	    ;-----------------------------------------------------------------
	    ; Resets the predivider, global pull-ups, etc.
	    ;-----------------------------------------------------------------
	    clrf    OPTION_REG

	    ;-----------------------------------------------------------------
	    ; Activates internal pull-up resistors (bits 0~5).
	    ;-----------------------------------------------------------------	    
	    movlw   b'00111111'
	    movwf   WPUA

	    ;-----------------------------------------------------------------
	    ; Disable interrupts on state change of Port A.
	    ;-----------------------------------------------------------------
	    clrf    IOCA

	    ;-----------------------------------------------------------------
	    ; Disables device interrupts.
	    ;-----------------------------------------------------------------
	    clrf    PIE1


	    ;-----------------------------------------------------------------
	    ; Disable interruptions.
	    ;-----------------------------------------------------------------
	    bank_0
	    clrf    INTCON

	    ;-----------------------------------------------------------------
	    ; Initialize the timers.
	    ;-----------------------------------------------------------------
	    clrf    TMR1L
	    clrf    TMR1H

	    ;-----------------------------------------------------------------
	    ; Sets the port outputs to 0.
	    ;-----------------------------------------------------------------
	    clrf    PORTA
	    clrf    PORTC

	    ;-----------------------------------------------------------------
	    ; Pins in digital mode.
	    ;-----------------------------------------------------------------
	    movlw   07h				; set RA<2:0> to
	    movwf   CMCON			; digital I/O

	    ;-----------------------------------------------------------------
	    ; Timer1 configuration and sets the auto-fire speed.
	    ;-----------------------------------------------------------------
	    movlw   (1<<T1OSCEN) | (1<<NOT_T1SYNC) | (1<<TMR1ON)
	    iorwf   autofire_rate, w
	    movwf   T1CON

	    ;-----------------------------------------------------------------
	    ; Check if a SFC mouse is connected.
	    ;-----------------------------------------------------------------
	    clrf    mouse_initialized
	    clrf    device_flags

	    call    read_sfc_ms_sta		; Obtain the sfc controller ID in W

	    xorlw   SFC_MOUSEID
	    btfss   STATUS, Z			; Z=0?
	    goto    ldr_jsn_mod			; No mouse

	    movlw   d'1'
	    movwf   mouse_initialized
    	    movlw   MODE_MOUSE			; Init Port C
	    
	    ;-----------------------------------------------------------------
	    ; If mouse button A is held down while booting the MSX,
	    ; the mouse emulates a joystick.
	    ;-----------------------------------------------------------------	    
	    btfss   sfc_joySta_L, SFC_MOUSE_L
	    iorlw   MODE_JOYEMU			; If the button is held down.

	    movwf   device_flags

	    ;-----------------------------------------------------------------
	    ; Mouse speed selection.
	    ;-----------------------------------------------------------------
	    call    sfc_ms_spd_select
	    goto    continue_init

	    ;-----------------------------------------------------------------
	    ; Loads the current JSN mode number from the EEPROM.
	    ;-----------------------------------------------------------------
ldr_jsn_mod
	    bank_1
	    movlw   ee_cur_mod			;
	    call    ee_read
	    bank_0
	    movwf   jsn_current_mode
	    movwf   cpy_current_mode

	    ;-----------------------------------------------------------------
	    ; If button X or Y is held down while booting the MSX,
	    ; it selects either extended mode or default mode.
	    ;-----------------------------------------------------------------
	    movlw   0x80
	    btfss   sfc_joySta_L, SFC_X
	    movlw   0x01			; Extended mode
	    btfss   sfc_joySta_H, SFC_Y
	    clrw				; Default mode

	    ;-----------------------------------------------------------------
	    ; If the mode hasn't changed, no action is taken,
	    ; and execution continues.
	    ;-----------------------------------------------------------------
	    addlw   0x80
	    btfsc   STATUS, C
	    goto    continue_init

	    xorwf   cpy_current_mode, f
	    btfsc   STATUS, Z
	    goto    continue_init

	    movwf   jsn_current_mode

	    ;-----------------------------------------------------------------
	    ; Saves the current mode number to the EEPROM.
	    ;-----------------------------------------------------------------
	    bank_1
	    movlw   ee_cur_mod			;
	    movwf   EEADR			; Address to write
	    movf    jsn_current_mode, w		; Move data to W
	    call    ee_write
	    bank_0

continue_init

	    movlw   b'00111111'			; set Port C all inputs  xxIIIIII
	    movwf   portC_buffer

;-----------------------------------------------------------------------------
; mode1
;-----------------------------------------------------------------------------
strob_low

	    ;-----------------------------------------------------------------
	    ;Initialize the button-hold counter.
	    ;-----------------------------------------------------------------
	    clrf    hold_duration_L
	    movlw   COUNTER_INI			; Default value
	    movwf   hold_duration_H

	    ;-----------------------------------------------------------------
	    ; Reading the first 16 bits of the SFC device
	    ;-----------------------------------------------------------------
strbL_loop  __
	    bsf	    PORTA, SFC_LATCH		; 1 latch pulse set
	    nop
	    bcf	    PORTA, SFC_LATCH
	    __

	    movlw   d'16'			; 16 bits to collect
	    movwf   loop_count

get16_high  __
	    bcf	    STATUS, C
	    btfsc   PORTA, SFC_DATA1
	    bsf	    STATUS, C
	    __
	    rlf	    sfc_joySta_L, f		; Data from SFC controller
	    rlf	    sfc_joySta_H, f
	    __
	    bsf	    PORTA, SFC_CLOCK		; 1 clock pulse set (Next bit)
	    bcf	    PORTA, SFC_CLOCK
	    __
	    decfsz  loop_count
	    goto    get16_high
	    __

	    ;-----------------------------------------------------------------
	    ; Check whether it is a mouse or a controller
	    ; and verifies data validity.
	    ;-----------------------------------------------------------------
	    movf    sfc_joySta_L, w		; device identifier
	    andlw   b'00001111'
	    __
	    xorlw   SFC_MOUSEID
	    btfss   STATUS, Z			; Z=0?
	    goto    joypad_management			; It's a controller
	    __
	    incfsz  sfc_joySta_H, w		; =0?
	    goto    invalid_result
	    __
	    movf    sfc_joySta_L, w		; Mouse speed value
	    andlw   b'00110000'
	    __
	    btfsc   STATUS, Z			; Z=1?
	    goto    invalid_result
	    __

	    ;-----------------------------------------------------------------
	    ; Reading the next 16 bits of the SFC device ( for SFC mouse)
	    ;-----------------------------------------------------------------
	    movlw   d'16'			; 16 bits to collect
	    movwf   loop_count

get32_high  __
	    bcf	    STATUS, C
	    btfsc   PORTA, SFC_DATA1
	    bsf	    STATUS, C
	    __
	    rlf	    sfc_mouSta_X, f		; Data from SFC controller
	    rlf	    sfc_mouSta_Y, f
	    __
	    bsf	    PORTA, SFC_CLOCK		; Next bit
	    bcf	    PORTA, SFC_CLOCK
	    __
	    decfsz  loop_count
	    goto    get32_high
	    __

	    ;-----------------------------------------------------------------
	    ; Check if the mouse needs to be initialized.
	    ;-----------------------------------------------------------------
	    btfsc   mouse_initialized, 0x0
	    goto    mouse_jstk_emu		; No mouse initialization.

	    btfss   sfc_joySta_L, SFC_MOUSE_R
	    goto    invalid_result

	    call    sfc_ms_spd_select		; Select speed 2
	    btfss   STATUS, Z
	    goto    invalid_result

	    ;-----------------------------------------------------------------
	    ; Mouse initialization.
	    ;-----------------------------------------------------------------
    	    movlw   MODE_MOUSE			; Set mouse mode
	    btfss   sfc_joySta_L, SFC_MOUSE_L	; Is the left button pressed?
	    iorlw   MODE_JOYEMU			; Then enter joyemu mode
	    movwf   device_flags

	    movlw   d'1'
	    movwf   mouse_initialized

;-----------------------------------------------------------------------------
; Controller emulation using the MSX mouse.
;-----------------------------------------------------------------------------
mouse_jstk_emu

	    ;-----------------------------------------------------------------
	    ;  Check if in joystick emulation mode
	    ;-----------------------------------------------------------------
	    btfss   device_flags, 0x0
	    goto    mouse_management		; No
	    __

	    ;-----------------------------------------------------------------
	    ; SFC mouse buttons are mapped to MSX mouse buttons.
	    ;-----------------------------------------------------------------
	    movlw   b'00111111'
	    movwf   portC_buffer
	    __
	    btfss   sfc_joySta_L, SFC_MOUSE_L
	    bcf     portC_buffer, MSX_A
	    __
	    btfss   sfc_joySta_L, SFC_MOUSE_R
	    bcf     portC_buffer, MSX_B
	    __

	    ;-----------------------------------------------------------------
	    ; Y displacement conversion.
    	    ;-----------------------------------------------------------------
ms_jstk_emu_Y

	    movf    sfc_mouSta_Y, w
	    iorlw   b'10000000'
	    __
	    xorlw   b'11111111'
	    btfsc   STATUS, Z			; Z=1?
	    goto    ms_jstk_emu_X		; No mouse movement.
	    __
	    btfss   sfc_mouSta_Y, 0x7
	    bcf     portC_buffer, 0x0		; UP
	    __
	    btfsc   sfc_mouSta_Y, 0x7
	    bcf     portC_buffer, 0x1		; DOWN

    	    ;-----------------------------------------------------------------
	    ; X displacement conversion.
	    ;-----------------------------------------------------------------
ms_jstk_emu_X
	    __
	    movf    sfc_mouSta_X, w
	    iorlw   b'10000000'
	    __
	    xorlw   b'11111111'
	    btfsc   STATUS, Z			; Z=1?
	    goto    ms_js_emu_portC_upd		; No mouse movement
	    __
	    btfss   sfc_mouSta_X, 0x7
	    bcf     portC_buffer, 0x2		; LEFT
	    __
	    btfsc   sfc_mouSta_X, 0x7
	    bcf     portC_buffer, 0x3		; RIGHT

	    ;-----------------------------------------------------------------
	    ; Port C update.
	    ;-----------------------------------------------------------------
ms_js_emu_portC_upd
	    __
	    movf    portC_buffer, w
	    ; movwf   PORTC			; W -> PORT
	    __
	    bank_1
	    movwf   TRISC
	    bank_0
	    __
	    goto    strbL_loop
	    __

;-----------------------------------------------------------------------------
; Mouse (without controller emulation).
;-----------------------------------------------------------------------------
mouse_management

	    ;-----------------------------------------------------------------
	    ; Check the buttons A and B.
	    ;-----------------------------------------------------------------
	    bank_1
	    movf    TRISC, w
	    bank_0
	    iorlw   b'00110000'			; Buttons A and B released
	    __
	    btfss   sfc_joySta_L, SFC_MOUSE_L
	    andlw   MSX_A_NMASK			; Buttons A pressed
	    __
	    btfss   sfc_joySta_L, SFC_MOUSE_R
	    andlw   MSX_B_NMASK			; Buttons B pressed
	    __
	    bank_1
	    movwf   TRISC			; C Port MSX buttons update
	    bank_0
	    __

    	    ;-----------------------------------------------------------------
	    ; Y displacement conversion.
	    ;-----------------------------------------------------------------
	    movlw   b'01111111'			; No movement (Y=0)
	    __
	    btfss   sfc_mouSta_Y, 0x7
	    xorwf   sfc_mouSta_Y, w		; Moving "up"
	    __
	    btfsc   sfc_mouSta_Y, 0x7
	    incf    sfc_mouSta_Y, w		; Moving "down"

	    movwf   msx_mouSta_Y		; MSX mouse Y-axis update

    	    ;-----------------------------------------------------------------
	    ; X displacement conversion.
	    ;-----------------------------------------------------------------
	    movlw   b'01111111'			; No movement (X=0)
	    __
	    btfss   sfc_mouSta_X, 0x7		; Bit 7=0?
	    xorwf   sfc_mouSta_X, w		; Moving "left"
	    __
	    btfsc   sfc_mouSta_X, 0x7		; Bit 7=1?
	    incf    sfc_mouSta_X, w		; Moving "right"

	    movwf   msx_mouSta_X
	    __
	    goto    strbL_loop			; MSX mouse X-axis update
	    __

;-----------------------------------------------------------------------------
; SFC joypad management.
;-----------------------------------------------------------------------------
joypad_management

	    ;-----------------------------------------------------------------
	    ; Filters out invalid combinations.
	    ;-----------------------------------------------------------------
	    movf    sfc_joySta_H, w
	    andlw   b'00000011'			; Right & left
	    __
	    btfsc   STATUS, Z
	    goto    invalid_result
	    __
	    movf    sfc_joySta_H, w
	    andlw   b'00001100'			; Up & down
	    __
	    btfsc   STATUS, Z
	    goto    invalid_result
	    __
	    clrf    mouse_initialized
	    clrf    device_flags
	    __

	    ;-----------------------------------------------------------------
	    ; Saves button states for extended mode and hold counter.
	    ;-----------------------------------------------------------------
	    movf    sfc_joySta_H, w
	    movwf   cpy_joySta_H
	    __
	    movf    sfc_joySta_L, w
	    movwf   cpy_joySta_L

	    ;-----------------------------------------------------------------
	    ; Swap the SFC button A with Y.
	    ;-----------------------------------------------------------------
swp_A_with_Y
	    __
	    btfss   sfc_swap_AY, 0x00		; Swap ?
	    goto    swp_AX_with_BY		; No
	    __
	    movf    sfc_joySta_H, w
	    bsf	    sfc_joySta_H, SFC_Y		; Y=1
	    __
	    btfss   sfc_joySta_L, SFC_A		; If A=0 then Y=0
	    bcf	    sfc_joySta_H, SFC_Y
	    __
	    andlw   b'01000000'
	    bsf	    sfc_joySta_L, SFC_A		; A=1
	    btfsc   STATUS, Z			; If Y²=0 then A=0
	    bcf	    sfc_joySta_L, SFC_A

	    ;-----------------------------------------------------------------
	    ; Swap the SFC button A with B and Y with X.
	    ;-----------------------------------------------------------------
swp_AX_with_BY
	    __
	    btfss   sfc_swap_AX_BY, 0x00	; Swap ?
	    goto    comb_or_fix_btns		; No
	    __
	    movf    sfc_joySta_H, w
	    bsf	    sfc_joySta_H, SFC_B		; B=1
	    __
	    btfss   sfc_joySta_L, SFC_A		; If A=0 then B=0
	    bcf	    sfc_joySta_H, SFC_B
	    __
	    andlw   b'10000000'
	    bsf	    sfc_joySta_L, SFC_A		; A=1
	    btfsc   STATUS, Z			; If B=0 then A=0
	    bcf	    sfc_joySta_L, SFC_A
	    __
	    movf    sfc_joySta_H, w
	    bsf	    sfc_joySta_H, SFC_Y		; Y=1
	    __
	    btfss   sfc_joySta_L, SFC_X		; If X=0 then Y=0
	    bcf	    sfc_joySta_H, SFC_Y
	    __
	    andlw   b'01000000'
	    bsf	    sfc_joySta_L, SFC_X		; X=0
	    btfsc   STATUS, Z			; If Y=0 then X=0
	    bcf	    sfc_joySta_L, SFC_X

	    ;-----------------------------------------------------------------
	    ; Use the combinations or fixed buttons, with Extended mode.
	    ;-----------------------------------------------------------------
comb_or_fix_btns
	    __
	    btfsc   sfc_btnSta_src, 0x00
	    goto    en_combinations		; =1
	    __
	    movf    cpy_joySta_H, w		; Type = Fixed buttons
	    movwf   typ_joySta_H
	    movf    cpy_joySta_L, w
	    movwf   typ_joySta_L
	    __
	    goto    cmb_sets_pins_prtC		; =0

en_combinations
	    movf    sfc_joySta_H, w		; Type = Combinations buttons
	    movwf   typ_joySta_H
	    movf    sfc_joySta_L, w
	    movwf   typ_joySta_L

	    ;-----------------------------------------------------------------
	    ; Set the pins of Port C to the MSX port as inputs.
	    ;-----------------------------------------------------------------
cmb_sets_pins_prtC
	    __
	    movlw   b'00111111'			; set xxBARLDU
	    movwf   portC_buffer
	    __

	    ;-----------------------------------------------------------------
	    ; The SFC A and B buttons are mapped to the MSX A and B buttons.
	    ;-----------------------------------------------------------------
	    btfss   sfc_joySta_H, SFC_B		; Is the SFC b pressed?
	    bcf     portC_buffer, MSX_B		; SFC B for MSX B
	    __
	    btfss   sfc_joySta_L, SFC_A		; Is the SFC A pressed?
	    bcf     portC_buffer, MSX_A		; SFC A for MSX A
	    __

	    ;-----------------------------------------------------------------
	    ; The SFC X button with auto-fire is mapped to the MSX A button.
	    ;-----------------------------------------------------------------
	    btfsc   sfc_joySta_L, SFC_X		; Is the SFC X pressed?
	    goto    sfc_Y_autofire		; No
	    __
	    bsf     portC_buffer, MSX_A		; Auto-Fire for MSX A
	    btfss   TMR1H, 0x6
	    bcf     portC_buffer, MSX_A

	    ;-----------------------------------------------------------------
	    ; The SFC Y button with auto-fire is mapped to the MSX B button.
	    ;-----------------------------------------------------------------
sfc_Y_autofire
	    __
	    btfsc   sfc_joySta_H, SFC_Y		; Is the SFC Y pressed?
	    goto    sfc_LR_mapped_AB		; No
	    __
	    bsf     portC_buffer, MSX_B		; Auto-Fire for MSX A
	    btfss   TMR1H, 0x6
	    bcf     portC_buffer, MSX_B

	    ;-----------------------------------------------------------------
	    ; The SFC L and R buttons are mapped to the MSX A and B buttons.
	    ;-----------------------------------------------------------------
sfc_LR_mapped_AB
	    __
	    btfss   sfc_swap_LR, 0x00		; Are the SFC L and R swapped?
	    goto    sfc_LR_mapped_BA		; No
	    __
	    btfss   sfc_joySta_L, SFC_L		; Is the SFC L pressed?
	    bcf     portC_buffer, MSX_A		; SFC L for MSX A
	    __
	    btfss   sfc_joySta_L, SFC_R		; Is the SFC R pressed?
	    bcf     portC_buffer, MSX_B		; SFC R for MSX B
	    __
	    goto    sfc_DPAD_map_msx_DPAD

	    ;-----------------------------------------------------------------
	    ; The SFC L and R buttons are mapped to the MSX B and A buttons.
	    ;-----------------------------------------------------------------
sfc_LR_mapped_BA
	    __
	    btfss   sfc_joySta_L, SFC_L		; Is the SFC L pressed?
	    bcf     portC_buffer, MSX_B		; SFC L for MSX B
	    __

	    btfss   sfc_joySta_L, SFC_R		; Is the SFC R pressed?
	    bcf     portC_buffer, MSX_A		; SFC R for MSX A
	    __

	    ;-----------------------------------------------------------------
	    ; The SFC D-pad is mapped to the MSX D-pad keys.
	    ;-----------------------------------------------------------------
sfc_DPAD_map_msx_DPAD
	    __
	    btfss   sfc_joySta_H, SFC_UP	; Is SFC UP pressed?
	    bcf     portC_buffer, MSX_UP	; Yes
	    __

	    btfss   sfc_joySta_H, SFC_DOWN	; Is SFC DOWN pressed?
	    bcf     portC_buffer, MSX_DOWN	; Yes
	    __

	    btfss   sfc_joySta_H, SFC_LEFT	; Is SFC LEFT pressed?
	    bcf     portC_buffer, MSX_LEFT	; Yes
	    __

	    btfss   sfc_joySta_H, SFC_RIGHT	; Is SFC RIGHT pressed?
	    bcf     portC_buffer, MSX_RIGHT	; Yes
	    __

	    ;-----------------------------------------------------------------
	    ; The SFC SELECT button is mapped to the MSX DOWN and UP buttons.
	    ;-----------------------------------------------------------------
	    btfsc   sfc_joySta_H, SFC_SELECT	; Is SFC SELECT pressed?
	    goto    sfc_STR_map_LFT_RGHT	; No
	    __

	    bcf     portC_buffer, MSX_DOWN	; for MSX DOWN + MSX UP
	    bcf     portC_buffer, MSX_UP

	    ;-----------------------------------------------------------------
	    ; The SFC START button is mapped to the MSX LEFT and RIGHT buttons.
	    ;-----------------------------------------------------------------
sfc_STR_map_LFT_RGHT
	    __
	    btfsc   sfc_joySta_H, SFC_START	; Is SFC START pressed?
	    goto    js_portC_upd		; No
	    __

	    bcf     portC_buffer, MSX_LEFT	; for MSX LEFT + MSX RIGHT
	    bcf     portC_buffer, MSX_RIGHT

	    ;-----------------------------------------------------------------
	    ; Port C update.
	    ;-----------------------------------------------------------------
js_portC_upd
	    __
	    movf    portC_buffer, w		; W <- portC_buffer
	    __
	    bank_1
	    movwf   TRISC
	    bank_0
	    __

;-----------------------------------------------------------------------------
; Handle button combination hold counter.
;-----------------------------------------------------------------------------
	    ;-----------------------------------------------------------------
	    ; Check SFC START + L + R + D-pad
	    ;-----------------------------------------------------------------
    	    btfsc   sfc_joySta_H, SFC_START	; Is SFC START pressed?
	    goto    js_check_SEL_LRY		; No
	    __
	    comf    cpy_joySta_H, w
	    andlw   b'00001111'			; SFC UP DOWN LEFT RIGHT
	    __
	    btfss   STATUS, Z			; Is one SFC D-pad key pressed?
	    goto    counter_run			; Yes

	    ;-----------------------------------------------------------------
	    ; Check SFC SELECT + L + R + Y buttons
	    ;-----------------------------------------------------------------
js_check_SEL_LRY
	    __
	    movf    cpy_joySta_H, w		; Are the SFC SELECT + Y presseds?
	    xorlw   b'10011111'
	    __
	    btfss   STATUS, Z
	    goto    js_check_SEL_LRX		; No
	    __
	    movf    cpy_joySta_L, w		; Are the SFC L + R presseds?
	    xorlw   b'11001111'
	    __
	    btfsc   STATUS, Z
	    goto    counter_run			; yes
	    __
	    goto    js_check_SEL_STR_LR		; No
	    
	    ;-----------------------------------------------------------------
	    ; Check SFC SELECT + L + R + X buttons
	    ;-----------------------------------------------------------------
js_check_SEL_LRX
	    __
	    movf    cpy_joySta_H, w		; Is SFC SELECT pressed?
	    xorlw   b'11011111'
	    __
	    btfss   STATUS, Z
	    goto    js_check_SEL_STR_LR		; No
	    __
	    movf    cpy_joySta_L, w		; Are SFC L + R + X presseds?
	    xorlw   b'10001111'
	    __
	    btfsc   STATUS, Z
	    goto    counter_run			; Yes
	    __
	    movf    cpy_joySta_L, w		; Are SFC L + R + A presseds?
	    xorlw   b'01001111'
	    __
	    btfsc   STATUS, Z
	    goto    counter_run

	    ;-----------------------------------------------------------------
	    ; Check SFC SELECT + START + (L or R) buttons (A/X must not be pressed)
	    ;-----------------------------------------------------------------
js_check_SEL_STR_LR
	    __
	    movf    cpy_joySta_H, w		; Are the SFC SELECT + START presseds?
	    xorlw   b'11001111'
	    __
	    btfss   STATUS, Z
	    goto    counter_reset		; No
	    __
	    comf    cpy_joySta_L, w		; Is SFC A or SFC X pressed
	    andlw   b'11000000'
	    __
	    btfss   STATUS, Z
	    goto    counter_reset		; Yes
	    __
	    comf    cpy_joySta_L, w		; Is SFC L or R pressed
	    andlw   b'00110000'
	    __
	    btfss   STATUS, Z
	    goto    counter_run			; yes

	    ;-----------------------------------------------------------------
	    ; Reset the button-hold counter.
	    ;-----------------------------------------------------------------
counter_reset
	    __
	    clrf    hold_duration_L
	    movlw   COUNTER_INI			; Default value
	    __
	    movwf   hold_duration_H
	    goto    strbL_loop

	    ;-----------------------------------------------------------------
	    ; The counter runs as long as the button combination is held.
	    ;-----------------------------------------------------------------
counter_run
	    __
	    movf    hold_duration_H, f
	    btfsc   STATUS, Z
	    goto    strbL_loop			; Exit if the counter's high byte is 0.
	    __
	    decfsz  hold_duration_L, f		; Is the counter at zero?
	    goto    strbL_loop			; No
	    decfsz  hold_duration_H, f
	    goto    strbL_loop			; No

;-----------------------------------------------------------------------------
; Saves button positions to EEPROM.
;-----------------------------------------------------------------------------

	    ;-----------------------------------------------------------------
	    ; Check the SFC SELECT + Y buttons (Saves JSN default mode).
	    ;-----------------------------------------------------------------
	    movf    cpy_joySta_H, w		; Are SFC SELECT + Y presseds
	    xorlw   b'10011111'
	    btfsc   STATUS, Z
	    goto    sav_default_mode		; Yes

	    ;-----------------------------------------------------------------
	    ; Check the SFC START button with D-pad (Auto-fire rate selection).
	    ;-----------------------------------------------------------------
	    movf    cpy_joySta_H, w		; Is SFC START pressed
	    iorlw   b'00001111'
	    xorlw   b'11101111'
	    btfss   STATUS, Z
	    goto    sv_check_only_SEL		; No

	    btfss   cpy_joySta_H, SFC_UP	; Is SFC D-pad pressed
	    goto    sv_af_UP			; Yes
	    btfss   cpy_joySta_H, SFC_DOWN
	    goto    sv_af_DOWN			; Yes
	    btfss   cpy_joySta_H, SFC_LEFT
	    goto    sv_af_LEFT			; Yes
	    btfss   cpy_joySta_H, SFC_RIGHT
	    goto    sv_af_RIGHT			; Yes

	    ;-----------------------------------------------------------------
	    ; Check the SFC SELECT button first in the high byte.
	    ;-----------------------------------------------------------------
sv_check_only_SEL
	    movf    cpy_joySta_H, w		; Is SFC SELECT pressed
	    xorlw   b'11011111'
	    btfss   STATUS, Z
	    goto    sv_check_LR			; No

	    ;-----------------------------------------------------------------
	    ; Then, check the SFC X button (JSN extend mode).
	    ;-----------------------------------------------------------------
	    btfss   cpy_joySta_L, SFC_X		; Is SFC X pressed
	    goto    sav_extend_mode		; Yes

	    ;-----------------------------------------------------------------
	    ; Or check the SFC A button (SFC source button states).
	    ;-----------------------------------------------------------------
	    btfss   cpy_joySta_L, SFC_A		; Is SFC A pressed
	    goto    sv_btnSta_src			; Yes

	    ;-----------------------------------------------------------------
	    ; Check the SFC L + R buttons (SFC A/Y button swap).
	    ;-----------------------------------------------------------------
sv_check_LR
	    movf    cpy_joySta_L, w		; Are SFC L + R presseds
	    xorlw   b'11001111'
	    btfsc   STATUS, Z
	    goto    sv_swp_AY			; Yes

	    ;-----------------------------------------------------------------
	    ; Check the SFC R button (SFC A/X and B/Y button swap).
	    ;-----------------------------------------------------------------
	    btfss   cpy_joySta_L, SFC_R		; Is SFC R pressed
	    goto    sv_swp_AX_BY		; Yes

	    ;-----------------------------------------------------------------
	    ; Save the SFC L/R button swap state to EEPROM.
	    ;-----------------------------------------------------------------
sv_swp_LR
	    decf    sfc_swap_LR, f		; Invert the flag
	    bank_1
	    movlw   ee_swap_LR			; Address
	    movwf   EEADR
	    movf    sfc_swap_LR, w		; Data to W
	    goto    sv_fnl_backup

	    ;-----------------------------------------------------------------
	    ; Save the SFC A/Y button swap state to EEPROM.
	    ;-----------------------------------------------------------------
sv_swp_AY
	    decf    sfc_swap_AY, f		; Invert the flag
	    bank_1
	    movlw   ee_swap_AY			; Address
	    movwf   EEADR
	    movf    sfc_swap_AY, w		; Data to W
	    goto    sv_fnl_backup

	    ;-----------------------------------------------------------------
	    ; Saves JSN mode.
	    ;-----------------------------------------------------------------
sav_extend_mode
	    clrw				; JSN default mode
	    goto    sav_mode
sav_default_mode
	    movlw   b'00000001'			; JSN extended
sav_mode
	    movwf   jsn_current_mode
	    bank_1
	    movlw   ee_cur_mod			; Address
	    movwf   EEADR
	    movf    jsn_current_mode, w		; Data to W
	    goto    sv_fnl_backup

	    ;-----------------------------------------------------------------
	    ; Save the SFC source button states to EEPROM.
	    ;-----------------------------------------------------------------
sv_btnSta_src
	    decf    sfc_btnSta_src, f		; Invert the flag
	    bank_1
	    movlw   ee_btn_src			; Address
	    movwf   EEADR
	    movf    sfc_btnSta_src, w		; Data to W
	    goto    sv_fnl_backup

	    ;-----------------------------------------------------------------
	    ; Save the current auto-fire rate to EEPROM
	    ;-----------------------------------------------------------------
sv_af_UP    clrw
	    goto    sv_afr_rate
sv_af_DOWN  movlw   b'00110000'
	    goto    sv_afr_rate
sv_af_LEFT  movlw   b'00010000'
	    goto    sv_afr_rate
sv_af_RIGHT movlw   b'00100000'

sv_afr_rate
	    movwf   autofire_rate		; automatic firing rate
	    movf    T1CON, w
	    andlw   b'11001111'
	    iorwf   autofire_rate, w
	    movwf   T1CON
	    bank_1
	    movlw   ee_afr_rate			; Address
	    movwf   EEADR
	    movf    autofire_rate, w		; Data to W
	    goto    sv_fnl_backup

	    ;-----------------------------------------------------------------
	    ; Save the SFC A/X and B/Y button swap state to EEPROM.
	    ;-----------------------------------------------------------------
sv_swp_AX_BY
	    decf    sfc_swap_AX_BY, f		; Invert the flag
	    bank_1
	    movlw   ee_swap_AXB			; Address
	    movwf   EEADR
	    movf    sfc_swap_AX_BY, w		; Data to W

	    ;-----------------------------------------------------------------
	    ; Finalize the backup.
	    ;-----------------------------------------------------------------
sv_fnl_backup
	    call    ee_write
	    bank_0
	    __
	    goto    strbL_loop			; go back and do it again

	    ;-----------------------------------------------------------------
	    ; Writing to EEPROM.
	    ;-----------------------------------------------------------------
ee_write
    	    movwf   EEDAT
	    bsf	    EECON1,WREN			; Enable write
	    movlw   0x55			; Unlock write
	    movwf   EECON2
	    movlw   0xAA
	    movwf   EECON2
	    bsf	    EECON1,WR			; Start the write
	    return

	    ;-----------------------------------------------------------------
	    ; Reading from the EEPROM.
	    ;-----------------------------------------------------------------
ee_read
	    movwf   EEADR
	    bsf	    EECON1, RD
	    movf    EEDAT, W
	    return

;-----------------------------------------------------------------------------
; Manages the MSX Strobe signal when it is in the high state.
;-----------------------------------------------------------------------------
strob_high
	    btfss   PORTA, MSX_DSTROB		; Return if STROB is low
	    return

	    btfsc   device_flags, 0x01		; Continue if this is a mouse
	    goto    is_joy_emu

	    btfss   jsn_current_mode, 0x0	; Return if in JSN default mode
	    return
	    
	    goto    Mode_select
is_joy_emu
	    btfsc   device_flags, 0x0		; Return if emulating a joystick
	    return

;-----------------------------------------------------------------------------
; MSX mouse management.
;-----------------------------------------------------------------------------
msx_mouse_mng
	    bank_1
	    movf    TRISC, w
	    bank_0
	    andlw   b'11110000'
	    movwf   portC_buffer

	    ;-----------------------------------------------------------------
	    ; MSX transfer phase 1: X high nibble
	    ;-----------------------------------------------------------------
ms_phase_1
	    movlw   d'32'			; ~32 instruction cycles before abort
	    movwf   mouse_timeout_cnt

	    swapf   msx_mouSta_X, w		; Prepare high nibble of X movement
	    andlw   b'00001111'
	    iorwf   portC_buffer, w

	    bank_1
	    movwf   TRISC			; Drive nibble onto MSX data bus
	    bank_0

	    btfss   PORTA, MSX_DSTROB		; Abort if STROBE already low
	    goto    strob_low
ms_phs1_loop
	    btfss   PORTA, MSX_DSTROB		; Wait for STROBE low
	    goto    ms_phase_2

	    decfsz  mouse_timeout_cnt,f		; Decrement timeout counter
	    goto    ms_phs1_loop

	    goto    strob_low			; Abort

	    ;-----------------------------------------------------------------
	    ; MSX transfer phase 2: X low nibble
	    ;-----------------------------------------------------------------
ms_phase_2
	    btfsc   PORTA, MSX_DSTROB		; Abort if STROBE already high
	    goto    msx_mouse_mng

	    movlw   d'25'			; ~25 instruction cycles before abort
	    movwf   mouse_timeout_cnt

	    movf    msx_mouSta_X, w		; Prepare low nibble of X movement
	    andlw   b'00001111'
	    iorwf   portC_buffer, w

	    bank_1
	    movwf   TRISC			; Drive nibble onto MSX data bus
	    bank_0

	    btfsc   PORTA, MSX_DSTROB		; Abort if STROBE already high
	    goto    msx_mouse_mng
ms_phs2_loop
	    btfsc   PORTA, MSX_DSTROB		; Wait for STROBE high
	    goto    ms_phase_3

	    decfsz  mouse_timeout_cnt,f		; Decrement timeout counter
	    goto    ms_phs2_loop

	    goto    strob_low			; Abort

	    ;-----------------------------------------------------------------
	    ; MSX transfer phase 3: Y high nibble
	    ;-----------------------------------------------------------------
ms_phase_3
	    btfss   PORTA, MSX_DSTROB		; Abort if STROBE already low
	    goto    strob_low

;	    movlw   d'20'			; ~20 instruction cycles before abort
;	    movwf   mouse_timeout_cnt

	    swapf   msx_mouSta_Y, w		; Prepare high nibble of Y movement
	    andlw   b'00001111'
	    iorwf   portC_buffer, w

	    bank_1
	    movwf   TRISC			; Drive nibble onto MSX data bus
	    bank_0
ms_phs3_loop
	    btfss   PORTA, MSX_DSTROB		; Wait for STROBE low
	    goto    ms_phase_4

;	    decfsz  mouse_timeout_cnt,f		; Decrement timeout counter
	    goto    ms_phs3_loop
;ms_phs3_wt_strb_lw
;	    btfsc   PORTA, MSX_DSTROB
;	    goto    ms_phs3_wt_strb_lw

;	    goto    strob_low			; Abort

	    ;-----------------------------------------------------------------
	    ; MSX transfer phase 4: Y low nibble
	    ;-----------------------------------------------------------------
ms_phase_4
	    movf    msx_mouSta_Y, w		; Prepare low nibble of Y movement
	    andlw   b'00001111'
	    iorwf   portC_buffer, w

	    bank_1
	    movwf   TRISC			; Drive nibble onto MSX data bus
	    bank_0

	    movlw   b'00000000'			; Clear accumulated movement
	    movwf   msx_mouSta_Y
	    movwf   msx_mouSta_X

	    movf    loop_count, w		; Check SFC serial transfer status
	    btfsc   STATUS, Z
	    goto    strob_low			; Yes

	    bsf	    PORTA, SFC_CLOCK		; Generate next SFC clock pulse
	    bsf	    PORTA, SFC_LATCH		; Latch current controller state
	    bcf	    PORTA, SFC_LATCH
	    bcf	    PORTA, SFC_CLOCK

	    goto    strob_low

;-----------------------------------------------------------------------------
; Mode selection (If the SFC device is not a mouse).
;-----------------------------------------------------------------------------
Mode_select

	    ;-----------------------------------------------------------------
	    ; Save registers
	    ;-----------------------------------------------------------------
	    movwf   w_reg_backup		; W
	    movf    STATUS, w
	    movwf   status_reg_backup		; Status
	    bank_1
	    movf    TRISC, w
	    movwf   portC_buffer		; Pin states

	    ;-----------------------------------------------------------------
	    ; Inputs A and B of the MSX port indicate the mode.
	    ;-----------------------------------------------------------------
	    movlw   b'00110000'			; Pins direction
	    movwf   TRISC
	    bank_0
	    nop					; Response time delay

	    ;-----------------------------------------------------------------
	    ; Selects the mode.
	    ;-----------------------------------------------------------------
	    btfsc   PORTC, MSX_A		; A=1?
	    goto    mode3			; Mode3 selection (x1)

	    btfss   PORTC, MSX_B		; B=0?
	    goto    mode4			; Mode4 selection (00)

						; B=1!
						; Mode2 selection (10)

;-----------------------------------------------------------------------------					
; Manual control of the SFC peripheral.
;-----------------------------------------------------------------------------					
md2_loop

	    ;-----------------------------------------------------------------
	    ; The MSX B pin controls the SFC latch pin.
	    ;-----------------------------------------------------------------
	    btfss   PORTC, MSX_B
	    bcf     PORTA, SFC_LATCH
	    btfsc   PORTC, MSX_B
	    bsf     PORTA, SFC_LATCH

	    ;-----------------------------------------------------------------
	    ; The MSX A pin controls the SFC clock pin.
	    ;-----------------------------------------------------------------
	    btfss   PORTC, MSX_A
	    bcf     PORTA, SFC_CLOCK
	    btfsc   PORTC, MSX_A
	    bsf     PORTA, SFC_CLOCK

	    ;-----------------------------------------------------------------
	    ;  Port A Backup
	    ;-----------------------------------------------------------------
	    movf    PORTA, w
	    movwf   portA_copy

	    ;-----------------------------------------------------------------
	    ;  Reports the state of pins A and B to port C.
	    ;-----------------------------------------------------------------
	    bank_1
	    btfss   portA_copy, SFC_DATA1
	    bcf     TRISC, MSX_UP
	    btfsc   portA_copy, SFC_DATA1
	    bsf     TRISC, MSX_UP
	    nop					; Response time delay
	    bank_0

	    btfsc   PORTA, MSX_DSTROB		; =1?
	    goto    md2_loop			; Loop

	    ;-----------------------------------------------------------------
	    ; Exit mode 2 and restore the registers.
	    ;-----------------------------------------------------------------
	    clrf    PORTC
	    movf    portC_buffer, w
	    bank_1
	    movwf   TRISC
	    bank_0
	    nop					; Response time delay
	    goto    strob_low

;-----------------------------------------------------------------------------
; Mode 3 management.
;-----------------------------------------------------------------------------
mode3
	    btfss   PORTC, MSX_B		; B=0?
	    goto    md3_loop			; Yes

	    ;-----------------------------------------------------------------
	    ; Exit mode 3 and restore the registers.
	    ;-----------------------------------------------------------------
    	    clrf    PORTC

    	    movf    portC_buffer, w

	    bank_1
	    movwf   TRISC			; TRISC = portC_buffer
	    bank_0
	    nop					; Response time delay

	    movf    status_reg_backup, w
	    movwf   STATUS
	    movf    w_reg_backup, w
	    return				; Exit the MSX Strob management

	    ;-----------------------------------------------------------------
	    ; The MSX_B&A pins select 4 bits of the SFC controller register.
	    ;-----------------------------------------------------------------
md3_loop
	    movf    typ_joySta_H, w		; B:Y:SL:ST:U:D:L:R (SFC buttons)
	    btfss   PORTC, MSX_A
	    movf    typ_joySta_L, w		; A:X: L: R:1:1:1:1 (SFC buttons)

	    movwf   current_byte

	    btfsc   PORTC, MSX_B		; B=1?
	    swapf   current_byte, w		; Selects the 4 MSB bits

	    andlw   b'00001111'			; Keep only 4 bits
	    movwf   current_byte

	    bank_1

	    movf    TRISC, w			; 4 bits to port C
	    andlw   b'11110000'
	    iorwf   current_byte, w
	    movwf   TRISC
	    bank_0

	    btfsc   PORTA, MSX_DSTROB
	    goto    md3_loop			; Go back and do it again

	    ;-----------------------------------------------------------------
	    ; Exit mode 3 and restore the registers
	    ;-----------------------------------------------------------------
    	    clrf    PORTC

    	    movf    portC_buffer, w
	    bank_1
	    movwf   TRISC
	    bank_0
	    nop					; Response time delay

	    goto    strob_low

;-----------------------------------------------------------------------------
;  Read the hardware version information stored in the EEPROM.
;-----------------------------------------------------------------------------
mode4
	    ;-----------------------------------------------------------------
	    ; Initialize the counter and the start address.
	    ;-----------------------------------------------------------------
	    clrf    jsn_ver_ptr			; Counter
	    bank_1
	    movlw   jsn_version			; Address
	    movwf   EEADR

md4_loop
	    ;-----------------------------------------------------------------
	    ; Reads a character.
	    ;-----------------------------------------------------------------
	    bank_1
	    bsf	    EECON1, RD			; EE Read
	    movf    EEDAT, W			; Move data to W

	    ;-----------------------------------------------------------------
	    ; Check for end of string.
	    ;-----------------------------------------------------------------
	    btfsc   jsn_ver_ptr, 0x0		; Is the SFC transfer complete?
	    btfss   STATUS, Z
	    goto    md4_output_chr		; No

	    ;-----------------------------------------------------------------
	    ; Return to the start of the string.
	    ;-----------------------------------------------------------------
	    movlw   jsn_version-1
	    movwf   EEADR
	    clrw

	    ;-----------------------------------------------------------------
	    ; Output half a character to Port C.
	    ;-----------------------------------------------------------------
 md4_output_chr
	    bank_0
	    movwf   current_byte		; Reusing current_byte

	    btfsc   jsn_ver_ptr, 0x0		; Bit0=1?
	    swapf   current_byte, w		; Selects the 4 MSB bits

	    andlw   b'00001111'
	    movwf   current_byte

	    bank_1
	    movf    TRISC, w
	    andlw   b'11110000'
	    iorwf   current_byte, w
	    movwf   TRISC
	    nop					; Response time delay

	    btfsc   jsn_ver_ptr, 0x0		; Bit0=1?
	    incf    EEADR, f			; Point to the next character.

	    bank_0

md4_wait
	    ;-----------------------------------------------------------------
	    ; Exit mode when MSX Strobe is in the low state.
	    ;-----------------------------------------------------------------
	    btfss   PORTA, MSX_DSTROB
	    goto    md4_out			; Go back and do it again

	    ;-----------------------------------------------------------------
	    ; Phase synchronization test
	    ;-----------------------------------------------------------------
	    movf    jsn_ver_ptr, w
	    andlw   b'00000001'			; 0 1 1 0
	    btfsc   PORTC, MSX_A		;   xor
	    xorlw   b'00000001'			; 0 1 0 1
						;    =
						; 0 0 1 1
						; Z Z N N

	    btfsc   STATUS, Z			; Z=1?
	    goto    md4_wait			; Wait for phase synchronization

	    ;-----------------------------------------------------------------
	    ; Toggle nibble phase and continue transmission
	    ;-----------------------------------------------------------------
	    incf    jsn_ver_ptr, f
	    goto    md4_loop

	    ;-----------------------------------------------------------------
	    ; Exit mode 4 and restore the registers
	    ;-----------------------------------------------------------------
md4_out
    	    clrf    PORTC

    	    movf    portC_buffer, w
	    bank_1
	    movwf   TRISC
	    bank_0
	    nop					; Response time delay

	    goto    strob_low

;-----------------------------------------------------------------------------
; Rejects an invalid input to avoid interference when connecting a device.
;-----------------------------------------------------------------------------
invalid_result
	    bsf     PORTC, MSX_A		; Initializes the MSX buttons
	    nop					; Response time delay
	    bsf     PORTC, MSX_B

	    movlw   b'11111111'
	    movwf   sfc_joySta_H
	    movwf   sfc_joySta_L
	    movwf   sfc_mouSta_Y
	    movwf   sfc_mouSta_X

	    ;-----------------------------------------------------------------
	    ; Pause before continuing.
	    ;-----------------------------------------------------------------
	    movlw   d'4'
	    movwf   hold_duration_H		; Initializing the counter
	    clrf    hold_duration_L
inv_rslt_loop
	    decfsz  hold_duration_L, f		; Decrement the counter
	    goto    inv_rslt_loop
	    decfsz  hold_duration_H, f
	    goto    inv_rslt_loop

	    ;-----------------------------------------------------------------
	    ; Returns to mode 1 after the delay
	    ;-----------------------------------------------------------------
	    goto    strob_low

;-----------------------------------------------------------------------------
; Obtain the controller ID and status of the button if the hardware is a mouse
;
; Out: W = device ID.
;
; latch: _|`|_________________________________________________________________
;
; clock: _____|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_|`|_
; mouse:     |            unused             | BR BL | speed |   device ID   |
; register:                                  |          sfc_joySta_L         |
;-----------------------------------------------------------------------------
read_sfc_ms_sta

	    ;-----------------------------------------------------------------
	    ; Generate a latch pulse to capture the current controller state.
	    ;-----------------------------------------------------------------
	    bsf	    PORTA, SFC_LATCH
	    bcf	    PORTA, SFC_LATCH

	    ;-----------------------------------------------------------------
	    ; 16-loop process to retrieve 16 bits.
	    ;-----------------------------------------------------------------
	    movlw   d'16'
	    movwf   loop_count

rd_sfc_inf_loop

	    bcf	    STATUS, C
	    btfsc   PORTA, SFC_DATA1
	    bsf	    STATUS, C
	    rlf	    sfc_joySta_L, f		; Add the 16 bits one by one
	    rlf	    sfc_joySta_H, f

	    ;-----------------------------------------------------------------
	    ; Next clock pulse.
	    ;-----------------------------------------------------------------
	    bsf	    PORTA, SFC_CLOCK
	    bcf	    PORTA, SFC_CLOCK

	    decfsz  loop_count			; count = -1
	    goto    rd_sfc_inf_loop		; Loop as long as count <> 0

	    ;-----------------------------------------------------------------
	    ; Loop complete, keep only the 4-bit ID.
	    ;-----------------------------------------------------------------
	    movf    sfc_joySta_L, w
	    andlw   b'00001111'

	    return

;-----------------------------------------------------------------------------
; Selects the speed 2 of the SFC mouse.
;
; In:  nothing
; Out: overflow W=0
;
; latch: __|````|__|````|______________________________________________________
; clock: ___|`|_____|`|_______________________________________________________
;
;-----------------------------------------------------------------------------
sfc_ms_spd_select
	    clrf    speed_timeout_cnt

ms_retry_sel
	    ;-----------------------------------------------------------------
	    ; First clock pulse set.
	    ;-----------------------------------------------------------------
	    bsf	    PORTA, SFC_LATCH
	    bsf	    PORTA, SFC_CLOCK
	    bcf	    PORTA, SFC_CLOCK
	    bcf	    PORTA, SFC_LATCH

	    ;-----------------------------------------------------------------
	    ; Second clock pulse set.
	    ;-----------------------------------------------------------------
	    bsf	    PORTA, SFC_LATCH
	    bsf	    PORTA, SFC_CLOCK
	    bcf	    PORTA, SFC_CLOCK
	    bcf	    PORTA, SFC_LATCH

	    ;-----------------------------------------------------------------
	    ; Get speed number.
	    ;-----------------------------------------------------------------
	    call    read_sfc_ms_sta
	    
	    decf    speed_timeout_cnt, f
	    btfsc   STATUS, Z
	    retlw   0

	    ;-----------------------------------------------------------------
	    ; Select speed 2.
	    ;-----------------------------------------------------------------
	    movf    sfc_joySta_L, w
	    andlw   b'00110000'
	    xorlw   b'00010000'
	    btfss   STATUS, Z
	    goto    ms_retry_sel

	    retlw   d'1'

;-----------------------------------------------------------------------------
; Read and note the chip's calibration value before writing to avoid losing
; it in case of failure. This allows for reprogramming using the following
; procedure.
;-----------------------------------------------------------------------------
;	    org     0x3FF
;	    retlw   0x44			; Value to replace

;-----------------------------------------------------------------------------
; Information contained in the EEPROM. Button combinations are stored here.
;-----------------------------------------------------------------------------
	    org	    0x2100

ee_cur_mod  de	    0x00
ee_swap_LR  de	    0x00
ee_swap_AXB de	    0x00
ee_swap_AY  de	    0x00
ee_btn_src  de	    0x00
ee_afr_rate de	    b'00010000'
jsn_version de	    "JOYSNES v1.3 - SNES Adapter by Popolon (fr) - 2017",0

	    END