;*******************************************************************************
;                              PROGRAMA EXAMEN PARCIAL 3
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 2/12/2025
;               Programa: 
;
;  Descripcion: Programa para la tarjeta Dragon12 que 
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTORES DE INTERRUPCION
;*******************************************************************************

;*******************************************************************************
;                       DEFINICION DE VALORES
;*******************************************************************************
CR:             EQU $0D
LF:             EQU $0A
NP:             EQU $0C
EOM:            EQU $FF
i:              EQU $69
p:              EQU $70
f:              EQU $66

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************
                                Org $1000
CntrATD:        ds 1
Punt_Com:       ds 2
EP_TareaCom:    ds 2
EP_LeerATD:     ds 2

                                Org $1010
Msg:            FCC "           UNIVERSIDAD DE COSTA RICA               "
                db CR,LF
                FCC "          Escuela de Ingenieria Electrica          "
                db CR,LF
                FCC "              Microprocesadores                    "
                db CR,LF
                FCC "                    IE0623                         "
                db CR,LF,CR,LF
                FCC "Ingrese una (i) para iniciar o una (p) para parar  "
                db CR,LF,CR,LF
                FCC "Si desea terminar ingrese una (f):"
                db EOM


;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000
                              
;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                Movw #39,SC1BDH
                Clr SC1CR1
                Movb #$08,SC1CR2

                Movb #$FF,DDRB
                Clr PORTB
                Movb #$02,DDRJ
                Movb #$02,PTJ

                Movb #$C0,ATD0CTL2
                Ldaa #160
Retardo10uS:    Dbne A,Retardo10uS
                Movb #$08,ATD0CTL3
                Movb #$97,ATD0CTL4
                
                Movw #TareaCom_Est1,EP_TareaCom
                Movw #Tarea_LeerATD_Est1,EP_LeerATD
                Clr CntrATD
;===============================================================================
;                                PROGRAMA PRINCIPAL
;===============================================================================
                Lds #$3BFF              ; Colocar PILA considerando el debugger
                ;Cli                     ; Habilitar interrupciones mascarables

Despachador:
                Jsr TareaCom
                Jsr Tarea_LeerATD
                Bra Despachador

;*******************************************************************************
;                               Tarea TareaCom
;*******************************************************************************
TareaCom:
                Ldx EP_TareaCom
                Jsr 0,X
                Rts

;=============================== TAREA COM ESTADO 1 ============================
TareaCom_Est1:
                Ldx #Msg
                Stx Punt_Com
                Ldaa SC1SR1
                Movb #NP,SC1DRL
                Movw #TareaCom_Est2,EP_TareaCom
                Rts

;=============================== TAREA COM ESTADO 2 ============================
TareaCom_Est2:
                Ldaa SC1SR1
                Brclr SC1SR1,#$80,TareaCom_Est2_Fin
                Ldx Punt_Com
                Ldaa 1,X+       ; Creo que profe olvido aumentar puntero
                Cmpa #EOM
                Beq TareaCom_Est2_EOM
                Staa SC1DRL 
                Stx Punt_Com
                Bra TareaCom_Est2_Fin
TareaCom_Est2_EOM:
                ;Clr SC1CR2
                Movb #$04,SC1CR2
                Movw #TareaCom_Est3,EP_TareaCom
TareaCom_Est2_Fin:
                Rts

;=============================== TAREA COM ESTADO 3 ============================
TareaCom_Est3:
                Ldaa SC1SR1
                Brclr SC1SR1,$20,TareaCom_Est3_Fin
                Ldaa SC1DRL
                Cmpa #i
                Beq TareaCom_Est3_PonerCntr
                Cmpa #p
                Beq TareaCom_Est3_PonerCntr
                Cmpa #f
                Bne TareaCom_Est3_Fin
                Clr CntrATD
                Bra TareaCom_Est3_Fin

TareaCom_Est3_PonerCntr:
                Staa CntrATD
                ;Clr SC1CR2
                Movb #$08,SC1CR2
                Movw #TareaCom_Est1,EP_TareaCom

TareaCom_Est3_Fin:
                Rts

;*******************************************************************************
;                               Tarea Tarea_LeerATD
;*******************************************************************************
Tarea_LeerATD:
                Ldx EP_LeerATD
                Jsr 0,X
                Rts

;=============================== TAREA CLeerATD ESTADO 1 =======================
Tarea_LeerATD_Est1:
                Ldaa CntrATD
                Cmpa #i
                Beq Tarea_LeerATD_Est1_i
                Cmpa #p
                Beq Tarea_LeerATD_Est1_Fin
                Clr PORTB
                Bra Tarea_LeerATD_Est1_Fin
Tarea_LeerATD_Est1_i:
                Movb #$85,ATD0CTL5
                Movw #Tarea_LeerATD_Est2,EP_LeerATD
Tarea_LeerATD_Est1_Fin:
                Rts

;=============================== TAREA CLeerATD ESTADO 2 =======================
Tarea_LeerATD_Est2:
                Brclr ATD0STAT0,$80,Tarea_LeerATD_Est2_Fin
                Ldaa ADR00H
                Staa PORTB
                Movw #Tarea_LeerATD_Est1,EP_LeerATD
Tarea_LeerATD_Est2_Fin:
                Rts
