;*******************************************************************************
;                              PROGRAMA SPI
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 14/11/2025
;               Programa: SPI
;
;  Descripcion: Programa para la tarjeta Dragon12 que envia una señal de diente
;               de sierra al convertidor digital analogico y lo lee por el
;               convertidor analogico digital, para mostrarla en los LEDs.
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTOR DE INTERRUPCION
;*******************************************************************************
                                Org $3E70
                                dw RTI_ISR

				Org $3E52
                                dw ATD0_ISR

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************

                             ORG $1000
Cont_DA:        ds 2
Leds:           ds 1
Comparador:     ds 1

;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
        Movb #$49,RTICTL        ; Configurar frecuencia RTI
        Movb #$80,CRGINT        ; Encender RTI

        Movb #$FF,DDRB          ; Habilitar LEDs
        Clr PORTB
        Bset DDRJ,$02
        Bclr PTJ,$02
        Movb #$0F,DDRP          ; Deshabilitar 7 segmentos
        Movb #$0F,PTP

        Movb #$C2,ATD0CTL2      ; ADPU (ON), AFFC (flags), ASCIE (Interrupt)
        Ldaa #160             ; Cargar retardo de 10 ms
Loop10mS:
        Dbne A,Loop10mS         ; Retardo para encender ATD
        Movb #$08,ATD0CTL3      ; S1C (1 conversion por ciclo de conversion)
        Movb #$97,ATD0CTL4      ; SRES8 (8 bits), PRS = 23 (fs = 500 kHz)

        Movb #$50,SPI0CR1       ; SPE (Encender), MSTR (Modo master)
        Clr SPI0CR2             ; SPC0 = BIDIROE = 0 (No es bidireccional)
        Movb #$45,SPI0BR        ; SPPR = 4, SPR = 5 -> Bitrate = 75 kbps

        Bset DDRM,$40           ; Chip select de LTC1661 por puerto M bit 6
        Bset PTM,$40            ; CS es activo en bajo, entonces apagar

;===============================================================================
;                           Main
;===============================================================================
                Lds #$3BFF
                Cli
                Movb #32,Comparador
                Movb #$01,Leds
                Clr CONT_DA
                Bra *

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A RTI
;*******************************************************************************
RTI_ISR:
        Ldx Cont_DA
        Inx
        Stx Cont_DA             ; Incrementar contador
        Cpx #1024
        Bne RTI_ISR_CS
        Movw #$0000,Cont_DA     ; Si es 1024 reiniciarlo
RTI_ISR_CS:
        Bclr PTM,$40            ; Encender CS del periferico
        Brclr SPI0SR,$20,*      ; Esperar a SPTEF (buffer de transmision vacio)
        Ldd Cont_DA             ; Cargar valor de contador
        Lsld
        Lsld                    ; Agregar espacio para los dont care
        Anda #$0F               ; Hacer espacio para codigo de control
        Adda #$90               ; Agregar codigo de control Load DAC A
        Staa SPI0DR             ; Escribir byte alto a buffer de transmision
        Brclr SPI0SR,$20,*      ; Esperar a SPTEF (buffer de transmision vacio) 
        Stab SPI0DR             ; Escribir byte bajo a buffer de transmision
        Brclr SPI0SR,$20,*      ; Esperar a SPTEF (buffer de transmision vacio)
        Bset PTM,$40            ; Desactivar CS del periferico
        Bset CRGFLG,$80         ; Borrar interrupcion RTI

        ; Generar otro ciclo de conversion
        Movb #$86,ATD0CTL5      ; DJM (just derecha), canal 6, sin SCAN/MULT
        RTI

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A ATD0
;*******************************************************************************
ATD0_ISR:
        Ldd ADR00H              ; Cargar valor de conversion y borrar interrupt
        Cmpb #31                ; Logica de desplazamiento de bits
        Blo ATD0_ISR_CLR_PRTB
        Cmpb Comparador
        Blo ATD0_ISR_Fin
        Movb Leds,PORTB
        Ldaa Comparador
        Adda #31
        Staa Comparador
        Ldaa Leds
        Lsla
        Oraa Leds
        Staa Leds
        Bra ATD0_ISR_Fin
ATD0_ISR_CLR_PRTB:
        Clr PORTB
        Movb #31,Comparador
        Movb #$01,Leds
ATD0_ISR_Fin:
        RTI
