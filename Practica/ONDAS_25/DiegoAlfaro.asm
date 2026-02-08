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
                dw OC7_ISR

;*******************************************************************************
;                       DEFINICION DE VALORES
;*******************************************************************************
PeriodoRTI:     EQU $54
Hab_RTI:        EQU $80
PowON_ECT:      EQU $80
PRS_ECT:        EQU $0D
Hab_O7:         EQU $80
Hab_PTH:        EQU $01
Carga_RTI:      EQU 200
Carga_OC7:      EQU 5
Carga_TC7:      EQU 37500
LD_PB7:         EQU $80

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************
                                Org $1000
CONT_INT:       ds 1

;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                Bset DDRB,#LD_PB7
                Bset DDRJ,$02
                Bclr PTJ,$02
                Movb #$0F,DDRP
                Movb #$0F,PTP

;===================================== RTI =====================================
                Movb #PeriodoRTI,RTICTL
                Bset CRGINT,#Hab_RTI

;================================ OUTPUT COMPARE ===============================
                Movb #PRS_ECT,TSCR2
                Movb #Hab_O7,TIOS

; BORRAR LOS TITULOS USADOS 
;================================ KEYWAKEUP H ==================================
                ; Bclr DDRH,#Hab_PTH
                Movb #Hab_PTH,PIEH
                
;===============================================================================
;                            CONFIGURACION DE VARIABLES Y PILA
;===============================================================================
                Movb #Carga_RTI,CONT_INT                         
                Lds #$3BFF
                Cli
                Bset PORTB,#LD_PB7
                Bra *
                
;*******************************************************************************
;                       SUBRUTINA DE ATENCION A PORTH
;*******************************************************************************
PORTH_ISR:      Ldd #13000
PORTH_ISR_DEC:  Dbne D,PORTH_ISR_DEC
                Brset CRGINT,#Hab_RTI,PORTH_ISR_RTI_ON
                Bset CRGINT,#Hab_RTI
                Bclr TSCR1,#PowON_ECT
                Bclr TIE,#Hab_O7
                Movb #Carga_RTI,CONT_INT
                Bra PORTH_ISR_FIN
PORTH_ISR_RTI_ON:
                Bclr CRGINT,#Hab_RTI
                Movb #PowON_ECT,TSCR1
                Bset TIE,#Hab_O7
                Movw #Carga_TC7,TC7
                Movb #Carga_OC7,CONT_INT                
PORTH_ISR_FIN:  Bset PIFH,#Hab_PTH
                RTI                                 ; Retornar
                

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A OC7
;*******************************************************************************
OC7_ISR:        Dec CONT_INT
                Bne OC7_ISR_FIN
                Bclr TSCR1,#PowON_ECT
                Bclr TIE,#Hab_O7
                Bset CRGINT,#Hab_RTI
                Ldaa PORTB
                Eora #LD_PB7
                Staa PORTB
                Movb #Carga_RTI,CONT_INT
OC7_ISR_FIN:    Bset TFLG1,#Hab_O7
                RTI                                 ; Retornar

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A RTI_ISR
;*******************************************************************************
RTI_ISR:        Dec CONT_INT
                Bne RTI_ISR_FIN
                Bclr CRGINT,#Hab_RTI
                Movb #PowON_ECT,TSCR1
                Bset TIE,#Hab_O7
                Movw #Carga_TC7,TC7
                Ldaa PORTB
                Eora #LD_PB7
                Staa PORTB
                Movb #Carga_OC7,CONT_INT
RTI_ISR_FIN:
                Bset CRGFLG,#Hab_RTI              
                RTI                                 ; Retornar
