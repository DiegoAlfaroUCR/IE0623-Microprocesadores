;*******************************************************************************
;                              PROGRAMA COM SERIE
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 7/11/2025
;               Programa:
;
;  Descripcion: Programa para la tarjeta Dragon12 que utiliza comunicación por
;               protocolo SCI a una terminal externa utilizando el conector
;               RS232.
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTOR DE INTERRUPCION
;*******************************************************************************
                                Org $3E54
                                dw SC1_ISR

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************
EOM:            EQU $FF ; Marcador de final de mensaje
CR:             EQU $0D ; Retornar cursor al inicio
LF:             EQU $0A ; Saltar a siguiente linea

                             ORG $1000
Puntero:        ds 2    ; Puntero a mensaje a enviar

; ============================== Mensajes ======================================
MSG1:           FCC "           UNIVERSIDAD DE COSTA RICA"
                db CR,LF
                FCC "       Escuela de Ingenieria Electrica"
                db CR,LF
                FCC "             Microprocesadores"
                db CR,LF
                FCC "                  IE0623"
                db EOM

;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
        Movw #39,SC1BDH  ; Escribir SBR para 38400 bps (DEBE ser WORD)
        Movb #0,SC1CR1   ; M = 0 (8 bits), PE = PT = 0 (sin bit de paridad)
        Movb #$88,SC1CR2 ; TIE (Interrupcion de TDRE), TE (transmitir)

        ; Poner TDRE en 1 por medio de read(SC1SR1) y write(SC1DRL)
        Ldaa SC1SR1
        Clr SC1DRL

;===============================================================================
;                           Main
;===============================================================================
        Lds #$3BFF
        Cli
        Ldx #MSG1        ; Cargar mensaje 1
        Stx Puntero
        Ldaa SC1SR1
        Movb #$0C,SC1DRL ; Enviar un new page para borrar pantalla
        Bra *

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A SC1
;*******************************************************************************
SC1_ISR:
        Ldaa SC1SR1     ; read(SC1SR1) para condición de borrar TDRE
        Ldx Puntero
        Ldaa 1,X+       ; Cargar caracter
        Cmpa #EOM
        Beq SC1_ISR_EOM ; Si es EOM terminar
        Staa SC1DRL     ; Sino escribir a registro de transmision
        Stx Puntero     ; Mantener puntero
        Bra SC1_ISR_FIN ; Salir
SC1_ISR_EOM:
        Bclr SC1CR2,$08 ; TEN = 0 parar transmision
SC1_ISR_FIN:
        RTI
