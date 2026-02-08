;*******************************************************************************
;                              PROGRAMA ADC
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 28/10/2025
;               Programa: ADC
;
;  Descripcion: Programa para simulador de Dragon12 que utiliza el convertidor
;               para leer potenciómetros y obtener su promedio.
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTOR DE INTERRUPCION
;*******************************************************************************
                                Org $FFD2
                                dw ATD0_ISR

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************

                             ORG $1000
RESULT:         ds 1

;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
        Movb #$C2,ATD0CTL2 ; ADPU (encender), AFFC (flags), ASCIE (interrupt)
        Ldaa #160
Loop10mS:
        Dbne A,Loop10mS    ; Esperar 10 us a que encienda
        Movb #$20,ATD0CTL3 ; S4C (cuatro ciclos de conversion)
        Movb #$B7,ATD0CTL4 ; SPRES8 (8 bits), SMP0 (4 ciclos reloj), PRS = 19
        Movb #$93,ATD0CTL5 ; DJM (just derecha), MULT (varios), primer canal = 3

;===============================================================================
;                           Main
;===============================================================================
        Lds #$4000
        Cli
        Bra *

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A ATD0
;*******************************************************************************
ATD0_ISR:
        Ldd ADR00H         ; Leer registros de conversión 0 a 3 (4 conversiones)
        Addd ADR01H
        Addd ADR02H
        Addd ADR03H        ; Se suman para generar un total
        Lsrd
        Lsrd               ; Dividir entre 4, obtiene promedio de las 4
        Stab RESULT        ; Guardar
        Movb #$93,ATD0CTL5 ; Reiniciar el ciclo de conversion de forma manual
        RTI                ; Retornar
