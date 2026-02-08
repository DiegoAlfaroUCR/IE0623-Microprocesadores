;*******************************************************************************
;                              MAQUINA DE TIEMPOS
;                               Y BOTON PULSADOR
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTOR DE INTERRUPCION
;*******************************************************************************
                                Org $3E70
                                dw Maquina_Tiempos
;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************

;--- Aqui se colocan los valores de carga para los timers baseT  ----

tTimer1mS:        EQU 2     ;Base de tiempo de 1 mS (0.5 ms x 2)
tTimer10mS:       EQU 20    ;Base de tiempo de 10 mS (0.5 mS x 20)
tTimer100mS:      EQU 200    ;Base de tiempo de 100 mS (0.5 mS x 200)
tTimer1S:         EQU 2000    ;Base de tiempo de 1 segundo (0.5 mS x 2000)

;--- Aqui se colocan los valores de carga para los timers de la aplicacion  ----

tSupRebPB:        EQU 10
tShortP:          EQU 25
tLongP:           EQU 2
tTimerLDTst       EQU 1     ;Tiempo de parpadeo de LED testigo en segundos


PortPB:           EQU PTIH
MaskPB:           EQU $01

                                Org $1000

;Aqui se colocan las estructuras de datos de la aplicacion
Est_Pres_LeerPB:  ds 2
Banderas_PB:      ds 1

ShortP:           EQU $01
LongP:            EQU $02
;===============================================================================
;                              TABLA DE TIMERS
;===============================================================================
                                Org $1010
Tabla_Timers_BaseT:

Timer1mS        ds 2       ;Timer 1 ms con base a tiempo de interrupcion
Timer10mS:      ds 2       ;Timer para generar la base de tiempo 10 mS
Timer100mS:     ds 2       ;Timer para generar la base de tiempo de 100 mS
Timer1S:        ds 2       ;Timer para generar la base de tiempo de 1 Seg.

Fin_BaseT       dW $FFFF

Tabla_Timers_Base1mS

Timer_RebPB:    ds 1

Fin_Base1mS:    dB $FF

Tabla_Timers_Base10mS

Timer_SHP:      ds 1

Fin_Base10ms    dB $FF

Tabla_Timers_Base100mS

Timer1_100mS:   ds 1

Fin_Base100mS   dB $FF

Tabla_Timers_Base1S

Timer_LP:         ds 1
Timer_LED_Testigo:ds 1   ;Timer para parpadeo de led testigo

Fin_Base1S        dB $FF

;===============================================================================
;                              CONFIGURACION DE HARDWARE
;===============================================================================
                              Org $2000

        Bset DDRB,$81     ;Habilitacion del LED Testigo y el del PB
        Bset DDRJ,$02
        BClr PTJ,$02

        Movb #$0F,DDRP    ;bloquea los display de 7 Segmentos
        Movb #$0F,PTP

        Movb #$13,RTICTL   ;Se configura RTI con un periodo de 0.5 mS
        Bset CRGINT,$80
;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
        Movw #tTimer1mS,Timer1mS
        Movw #tTimer10mS,Timer10mS         ;Inicia los timers de bases de tiempo
        Movw #tTimer100mS,Timer100mS
        Movw #tTimer1S,Timer1S

        Movb #tTimerLDTst,Timer_LED_Testigo  ;inicia timer parpadeo led testigo
        Movb #0,Timer_LP

        Lds #$3BFF
        Cli
        Clr Banderas_PB
        Movw #LeerPB_Est1,Est_Pres_LeerPB

;******************************************************************************
;                               DESPACHADOR DE TAREAS
;******************************************************************************
Despachador_Tareas
        Jsr Tarea_Led_Testigo
        Jsr Tarea_Led_PB
        Jsr Tarea_LeerPB
        Jsr Decre_TablaTimers
        Bra Despachador_Tareas

;******************************************************************************
;                               TAREA LED_PB
;******************************************************************************
Tarea_Led_PB:
        BrSet Banderas_PB,ShortP,ON
        BrSet Banderas_PB,LongP,OFF
        Bra FIN_Led
ON      Bclr Banderas_PB,ShortP
        Bset PORTB,$01
        Bra FIN_Led
OFF     Bclr Banderas_PB,LongP
        Bclr PORTB,$01
FIN_Led Rts

;******************************************************************************
;                               TAREA LED TESTIGO
;******************************************************************************

Tarea_Led_Testigo
                Tst Timer_LED_Testigo
                Bne FinLedTest
                Movb #tTimerLDTst,Timer_LED_Testigo
                Ldaa PORTB
                Eora #$80
                Staa PORTB
FinLedTest        Rts

;******************************************************************************
;                       SUBRUTINA DECRE_TABLATIMERS
;******************************************************************************

Decre_TablaTimers
                Ldd Timer1mS
                Bne secTimer10mS
                Movw #tTimer1mS,Timer1mS
                Ldx #Tabla_Timers_Base1mS
                Jsr Decre_Timers
secTimer10mS:   Ldd Timer10mS
                Bne secTimer100mS
                Movw #tTimer10mS,Timer10mS
                Ldx #Tabla_Timers_Base10mS
                Jsr Decre_Timers
secTimer100mS:  Ldd Timer100mS
                Bne secTimer1S
                Movw #tTimer100mS,Timer100mS
                Ldx #Tabla_Timers_Base100mS
                Jsr Decre_Timers
secTimer1S:     Ldd Timer1S
                Bne FIN_Decre_TablaTimers
                Movw #tTimer1S,Timer1S
                Ldx #Tabla_Timers_Base1S
                Jsr Decre_Timers

FIN_Decre_TablaTimers
                Rts

;******************************************************************************
;                       SUBRUTINA DE Decre_Timers
;******************************************************************************
Decre_Timers:
                Tst 0,X
                Beq Inc_Decre_Timers
                Ldab 0,X
                Cmpb #$FF
                Beq FIN_Decre_Timers
                Dec 0,X
Inc_Decre_Timers
                Inx
                Bra Decre_Timers
FIN_Decre_Timers
                Rts
;******************************************************************************
;                       SUBRUTINA DE ATENCION A RTI
;******************************************************************************

Maquina_Tiempos:
               Ldx #Tabla_Timers_BaseT
               Jsr Decre_Timers_BaseT
               Bset CRGFLG,$80
               RTI

;******************************************************************************
;                       SUBRUTINA DE Decre_Timers_BaseT
;******************************************************************************
Decre_Timers_BaseT:
               Ldy 2,X+
               Beq Decre_Timers_BaseT
               Cpy #$FFFF
               Beq FIN_Decre_Timers_BaseT
               Dey
               Sty -2,X
               Bra Decre_Timers_BaseT
FIN_Decre_Timers_BaseT:
               Rts
;******************************************************************************
;                               TAREA LEER_PB
;******************************************************************************
Tarea_LeerPB
                Ldx Est_Pres_LeerPB
                Jsr 0,X
FinTareaPB      Rts

;=========================== LEER PB ESTADO 1 ==================================
LeerPB_Est1     Brset PortPB,MaskPB,LeerPB_Est1_Fin
                Movb #tSupRebPB,Timer_RebPB
                Movb #tShortP,Timer_SHP
                Movb #tLongP,Timer_LP
                Movw #LeerPB_Est2,Est_Pres_LeerPB
LeerPB_Est1_Fin Rts
;=========================== LEER PB ESTADO 2 ==================================
LeerPB_Est2     Tst Timer_RebPB
                Bne LeerPB_Est2_Fin
                Brclr PortPB,MaskPB,LeerPB_T_2_3
                Movw #LeerPB_Est1,Est_Pres_LeerPB
                Bra LeerPB_Est2_Fin
LeerPB_T_2_3    Movw #LeerPB_Est3,Est_Pres_LeerPB
LeerPB_Est2_Fin Rts
;=========================== LEER PB ESTADO 3 ==================================
LeerPB_Est3     Tst Timer_SHP
                Bne LeerPB_Est3_Fin
                Brclr PortPB,MaskPB,LeerPB_T_3_4
                Bset Banderas_PB,ShortP
                Movw #LeerPB_Est1,Est_Pres_LeerPB
                Bra LeerPB_Est3_Fin
LeerPB_T_3_4    Movw #LeerPB_Est4,Est_Pres_LeerPB
LeerPB_Est3_Fin Rts
;=========================== LEER PB ESTADO 4 ==================================
LeerPB_Est4     Tst Timer_LP
                Beq LeerPB_Est4_LP
                Brclr PortPB,MaskPB,LeerPB_Est4_Fin
                Bset Banderas_PB,ShortP
                Bra LeerPB_T_4_1
LeerPB_Est4_LP  Brclr PortPB,MaskPB,LeerPB_Est4_Fin
                Bset Banderas_PB,LongP
LeerPB_T_4_1    Movw #LeerPB_Est1,Est_Pres_LeerPB
LeerPB_Est4_Fin Rts
