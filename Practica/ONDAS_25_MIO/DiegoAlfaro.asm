;*******************************************************************************
;                              PROGRAMA EXAMEN PARCIAL 2
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 8/11/2025
;               Programa:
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
tA:             EQU 200
tB:             EQU 5
                                Org $1000
CONT_INT:       ds 1

;===============================================================================
;                           PROGRAMA ONDAS
;===============================================================================
                              Org $2000
                              
;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                Movb #$80,DDRB
                Movb #$80,PORTB
                Bset DDRJ,$02
                Bclr PTJ,$02
                Movb #$0F,DDRP
                Movb #$0F,PTP

;===================================== RTI =====================================
                Movb #$80,CRGFLG
                Movb #$54,RTICTL
                Movb #$80,CRGINT

;================================ OUTPUT COMPARE ===============================
                Movb #$0D,TSCR2
                Movb #$80,TIOS
                ;Movb #$90,TSCR1
                ;Movw #37500,TC7
                
;================================ KEYWAKEUP H ==================================
                Movb #$01,PIEH
                Bset PIFH,$01
                Bclr PPSH,$01
                
;===============================================================================
;                                PROGRAMA PRINCIPAL
;===============================================================================
                Lds #$3BFF
                Movb #tA,CONT_INT
                Cli
                Bra *
                
;*******************************************************************************
;                       SUBRUTINA DE ATENCION A ECT
;*******************************************************************************
ECT_ISR:
                Tst CONT_INT
                Beq ECT_ISR_CONT
                Dec CONT_INT
                Bra ECT_ISR_FIN
ECT_ISR_CONT:   Ldaa PORTB
                Eora #$80
                Staa PORTB
                Bset CRGINT,$80
                Bclr TSCR1,$80
                Bclr TIE,$80
                Movb #tA,CONT_INT
ECT_ISR_FIN:
                Bset TFLG1,$80
                RTI                                 ; Retornar

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A RTI
;*******************************************************************************
RTI_ISR:        Tst CONT_INT
                Beq RTI_ISR_CONT
                Dec CONT_INT
                Bra RTI_ISR_FIN
RTI_ISR_CONT:   Ldaa PORTB
                Eora #$80
                Staa PORTB
                Bclr CRGINT,$80
                Bset TSCR1,$80             
                Bset TIE,$80
                Movw #37500,TC7 
                Movb #tB,CONT_INT
RTI_ISR_FIN:
                Bset CRGFLG,$80
                RTI                                 ; Retornar
                
;*******************************************************************************
;                       SUBRUTINA DE ATENCION A PORTH_ISR
;*******************************************************************************
PORTH_ISR:      Brset CRGINT,$80,PORTH_ISR_TOGGLE
                Bra PORTH_ISR_FIN
PORTH_ISR_TOGGLE:
                Ldaa PORTB
                Eora #$80
                Staa PORTB
PORTH_ISR_FIN:  Bset CRGINT,$80
                ;Bclr TSCR1,$80
                Bclr TIE,$80
                Movb #tA,CONT_INT
                Bset PIFH,$01
                RTI                                 ; Retornar
