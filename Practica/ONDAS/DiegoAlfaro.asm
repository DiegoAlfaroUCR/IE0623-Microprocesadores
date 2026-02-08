;*******************************************************************************
;                              PROGRAMA EXAMEN PARCIAL 2
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 8/11/2025
;               Programa: ONDAS
;
;  Descripcion: Programa para la tarjeta Dragon12 que
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTORES DE INTERRUPCION
;*******************************************************************************
                                Org $3E4C
                dw PORTH_ISR

                                Org $3E70
                dw RTI_ISR
                                
                                Org $3E60
                dw ECT_ISR

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************
WFLG1:          Equ $01
WFLG2:          Equ $02
                                Org $1000
BANDERAS:       ds 1
CONT_RTI:       ds 1

;===============================================================================
;                           PROGRAMA ONDAS
;===============================================================================
                              Org $2000
                              
;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                Bclr CLKSEL,$01
                
;================================ KEYWAKEUP H ==================================
                Bset PIEH,$01
                Bclr PPSH,$01
                Movb #$FF,DDRB
                Clr PORTB
                Bset DDRJ,$02
                Bclr PTJ,$02
                Movb #$0F,DDRP
                Movb #$0F,PTP
                
;================================ OUTPUT COMPARE ===============================
                Movb #$80,TIOS
                Movb #$90,TSCR1
                Movb #$0F,TSCR2
                Movb #$80,TIE
                Movb #7812,TC7

;===================================== RTI =====================================
                Movb #$80,CRGINT
                Movb #$63,RTICTL

;===============================================================================
;                                PROGRAMA PRINCIPAL
;===============================================================================
                Lds #$3BFF
                Cli
                Bclr BANDERAS,WFLG1
                Bclr BANDERAS,WFLG2
                Movb #12,CONT_RTI
                Bra *
                
;*******************************************************************************
;                       SUBRUTINA DE ATENCION A ECT
;*******************************************************************************
ECT_ISR:
                Ldd TCNT
                Brclr BANDERAS,WFLG2,ECT_ISR_FLG2_0
                Bclr PORTB,$80
                Bclr BANDERAS,WFLG2
                Bra ECT_ISR_FLG2_1_FLG1
ECT_ISR_FLG2_0: Bset PORTB,$80
                Bset BANDERAS,WFLG2
                Brset BANDERAS,WFLG1,ECT_ISR_FLG2_0_FLG1_1
                Movw #28125,TC7
                Rti
ECT_ISR_FLG2_0_FLG1_1:
                Movw #7812,TC7
                Rti
ECT_ISR_FLG2_1_FLG1:
                Brclr BANDERAS,WFLG1,ECT_ISR_FLG2_1_FLG1_0
                Movw #28125,TC7
                Rti
ECT_ISR_FLG2_1_FLG1_0:
                Movw #7812,TC7
ECT_ISR_FIN:
                RTI                                 ; Retornar

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A RTI
;*******************************************************************************
RTI_ISR:        Dec CONT_RTI
                Bne RTI_ISR_FIN
                Brclr BANDERAS,WFLG1,RTI_ISR_CONT_0
                Movb #12,CONT_RTI
                Bra RTI_ISR_PORTB
RTI_ISR_CONT_0:
                Movb #42,CONT_RTI
RTI_ISR_PORTB:  Ldaa PORTB
                Eora #$01
                Staa PORTB
RTI_ISR_FIN:
                Movb #$80,CRGFLG
                RTI                                 ; Retornar
                
;*******************************************************************************
;                       SUBRUTINA DE ATENCION A PORTH_ISR
;*******************************************************************************
PORTH_ISR:
                Ldd #13000
PORTH_ISR_DEC:  Dbne D,PORTH_ISR_DEC
                Brset BANDERAS,WFLG1,PORTH_ISR_ES1
                Bset BANDERAS,WFLG1
                Bra PORTH_ISR_FIN
PORTH_ISR_ES1:  Bclr BANDERAS,WFLG1
PORTH_ISR_FIN:  Movb #$01,PIFH
                RTI                                 ; Retornar