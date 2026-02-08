;*******************************************************************************
;                              PROGRAMA TAREA 6
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 21/11/2025
;               Programa: Control ON/OFF de Nivel
;
;  Descripcion: Programa para la tarjeta Dragon12 que lee el valor
;               del potenciometro con el convertidor analogico digital
;               como el nivel de un tanque de radio 1.5m, con valores
;               de hasta 13 m de altura. Se envia por medio de la
;               terminal un mensaje indicando el volumen de agua medido
;               y se activan alarmas en caso de mucho o poco volumen.
;               Cuando es mucho volumen, se apaga la bomba (con el rele).
;               Sino, se mantiene encendida.
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTOR DE INTERRUPCION
;*******************************************************************************
                                Org $3E4A
                                dw Maquina_Tiempos

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************

                                ORG $1000
Alarma:         EQU $01
Vaciado:        EQU $02
Banderas:       ds 1

;======================== ESTRUCTURAS DE TAREA TERMINAL ========================
tTimerTerminal:  EQU 1
tTimerTerminal5s:EQU 5

Est_Pres_Terminal:
                ds 2
Ptr_MSG:        ds 2
ASCII:          ds 2
BCD:            ds 1
Cont_BCD:       ds 1

;======================== ESTRUCTURAS DE TAREA ATD =============================
tTimerATD:      EQU 5

Est_Pres_ATD:   ds 2
NivelProm:      ds 2
Nivel:          ds 1
Volumen:        ds 1

;======================== ESTRUCTURAS DE COUNT DOWN ============================
Recarga_TC:     EQU 30     ; 30 cuentas para lograr T_MC = 50 kHz


;===============================================================================
;                                  TABLAS
;===============================================================================

;============================== TABLA MENSAJES =================================
EOM:            EQU $FF
CR:             EQU $0D
LF:             EQU $0A
NEW_PAGE:       EQU $0C

                                ORG $1200
MSG_OP:         dB NEW_PAGE
                FCC "         UNIVERSIDAD DE COSTA RICA"
                db CR,LF
                FCC "       ESCUELA DE INGENIERÍA ELECTRICA"
                db CR,LF
                FCC "           MICROPROCESADORES"
                db CR,LF
                FCC "                 IE0623"
                db CR,LF, CR, LF
                FCC "VOLUMEN CALCULADO: "
                db EOM

MSG_ALRM:       db CR, LF, CR, LF
                FCC "Alarma: El Nivel esta Bajo"
                db EOM

MSG_VACIADO:    db CR, LF, CR, LF
                FCC "Vaciando Tanque, Bomba Apagada"
MSG_NULL:       db EOM

;============================== TABLA TIMERS ===================================
                                ORG $1500
tTimer1mS:      EQU 50     ; Base de tiempo de 1 mS (20 us x 50)
tTimer10mS:     EQU 500    ; Base de tiempo de 10 mS (20 us x 500)
tTimer100mS:    EQU 5000   ; Base de tiempo de 100 mS (20 us x 5000)
tTimer1S:       EQU 50000  ; Base de tiempo de 1 segundo (20 us x 50000)

Tabla_Timers_BaseT:
Timer1mS:       ds 2       ; Timer 1 ms con base a tiempo de interrupcion
Timer10mS:      ds 2       ; Timer para generar la base de tiempo 10 mS
Timer100mS:     ds 2       ; Timer para generar la base de tiempo de 100 mS
Timer1S:        ds 2       ; Timer para generar la base de tiempo de 1 Seg
Fin_BaseT:      dW $FFFF

Tabla_Timers_Base1mS:
Fin_Base1mS:    dB $FF

Tabla_Timers_Base10mS:
Fin_Base10ms:   dB $FF

Tabla_Timers_Base100mS:
TimerATD:       ds 1
Fin_Base100mS:  dB $FF

Tabla_Timers_Base1S:
TimerTerminal:  ds 1
Fin_Base1S:     dB $FF

;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                Bset DDRB,$FF     ; Habilitacion de LEDs
                Bset DDRJ,$02     ; Habilitar terminal comun en puerto J
                Bset PTJ,$02      ; Apagar LEDs
                Bset DDRE,$04
                Bset PORTE,$04
                Movb #$0F,DDRP    ; Configurar 7 Segmentos como salidas
                Movb #$0F,PTP     ; Por defecto deshabilitar los 7 Segmentos

                Movb #$E3,MCCTL        ; Configurar module count-down
                Bset MCCTL,$04         ; Hacer enable
                Movw #Recarga_TC,MCCNT ; Colocar valor para 50 kHz en contadorT

                Movw #39,SC1BDH
                Movb #00,SC1CR1
                Movb #$08,SC1CR2
                Ldaa SC1SR1
                Movb #NEW_PAGE,SC1DRL

                Movb #$C0,ATD0CTL2
                Ldaa #160
                Dbne A,*
                Movb #$20,ATD0CTL3
                Movb #$10,ATD0CTL4 ; 16.14 de PRS

;===============================================================================
;                           INICIALIZACION DE ESTRUCTURAS DE DATOS
;===============================================================================
                ; ---- Timers BaseT ----
                Movw #tTimer1mS,Timer1mS
                Movw #tTimer10mS,Timer10mS
                Movw #tTimer100mS,Timer100mS
                Movw #tTimer1S,Timer1S

                ; --- Vectores de estado inicial ---
                Movw #Terminal_Est1,Est_Pres_Terminal
                Movw #ATD_Est1,Est_Pres_ATD

                ; ---- Contadores/Timers  ----
                Clr TimerTerminal
                Clr TimerATD

                ; --- Variables Generales ---
                Movw #MSG_OP,Ptr_MSG
                Clr Banderas

                ; ---- Habilitar interrupciones ----
                Cli

                ; ---- Colocar puntero de pila ----
                Lds #$3BFF

;===============================================================================
;                               DESPACHADOR DE TAREAS
;===============================================================================
Despachador_Tareas:
                Jsr Tarea_Decre_TablaTimers
                Jsr Tarea_Terminal
                Jsr Tarea_ATD
                Bra Despachador_Tareas


;*******************************************************************************
;                               TAREA TERMINAL
;*******************************************************************************
Tarea_Terminal:
                Ldx Est_Pres_Terminal                 ; Cargar estado presente
                Jsr 0,X
Fin_Tarea_Terminal:
                Rts
;=========================== TERMINAL ESTADO 1 ==============================
Terminal_Est1:  Tst TimerTerminal
                Bne Terminal_Est1_Fin                 ; Esperar a fin de timer
                Brclr SC1SR1,$80,Terminal_Est1_Fin    ; Esperar a TDRE
                Ldaa SC1SR1                           ; Habilitar escritura
                Ldx Ptr_MSG                           ; Cargar mensaje
                Ldaa 1,X+
                Cmpa #EOM                             ; Si es fin de mensaje
                Beq Terminal_Est1_Fin_MSG
                Stx Ptr_MSG
                Staa SC1DRL                           ; Enviar caracter
                Bra Terminal_Est1_Fin
Terminal_Est1_Fin_MSG:
                Movw #Terminal_Est2,Est_Pres_Terminal
                Ldaa Volumen                          ; Cargar volumen en A
                Jsr BIN_ASCII   ; Pasar Volumen a ascii y ponerlo en var ASCII
Terminal_Est1_Fin:
                Rts

;=========================== TERMINAL ESTADO 2 ==============================
Terminal_Est2:  Brclr SC1SR1,$80,Terminal_Est2_Fin    ; Esperar a TDRE
                Ldaa SC1SR1
                Ldd ASCII                             ; Enviar mensaje ASCII
                Staa SC1DRL
                Brclr SC1SR1,$80,*
                Stab SC1DRL
                Brclr SC1SR1,$80,*

                Brclr Banderas,#Alarma,Terminal_Est2_NoAlarma
                Movw #MSG_ALRM,Ptr_MSG                ; Cargar mensaje de alarma
                Bra Terminal_Est2_Est3
Terminal_Est2_NoAlarma:
                Brclr Banderas,#Vaciado,Terminal_Est2_NoVaciado
                Movw #MSG_VACIADO,Ptr_MSG             ; Cargar mensaje vaciado
                Bra Terminal_Est2_Est3
Terminal_Est2_NoVaciado:
                Movw #MSG_NULL,Ptr_MSG                ; Cargar EOM en mensaje
Terminal_Est2_Est3:
                Movw #Terminal_Est3,Est_Pres_Terminal
Terminal_Est2_Fin:
                Rts

;=========================== TERMINAL ESTADO 3 ==============================
Terminal_Est3:  Brclr SC1SR1,$80,Terminal_Est3_Fin    ; Esperar a TDRE
                Ldaa SC1SR1
                Ldx Ptr_MSG                           ; Cargar mensaje
                Ldaa 1,X+
                Cmpa #EOM
                Beq Terminal_Est3_Fin_MSG             ; Terminar si EOM
                Stx Ptr_MSG
                Staa SC1DRL                           ; Enviar mensaje
                Bra Terminal_Est3_Fin
Terminal_Est3_Fin_MSG:
                Brclr Banderas,#Vaciado,Terminal_Est3_NoVaciado
                Bclr PORTE,$04                        ; Apagar rele
                Movb #tTimerTerminal5s,TimerTerminal  ; Cargar timer de 5 s
                Bra Terminal_Est3_Est1
Terminal_Est3_NoVaciado:
                Bset PORTE,$04                        ; Encender rele
                Movb #tTimerTerminal,TimerTerminal    ; Cargar timer de 1 s
Terminal_Est3_Est1:
                Movw #MSG_OP,Ptr_MSG                  ; Cargar mensaje operacion
                Movw #Terminal_Est1,Est_Pres_Terminal
Terminal_Est3_Fin:
                Rts

;*******************************************************************************
;                               TAREA ATD
;*******************************************************************************
Tarea_ATD:      Ldx Est_Pres_ATD                 ; Cargar estado presente
                Jsr 0,X
Fin_Tarea_ATD:
                Rts

;=========================== ATD ESTADO 1 ======================================
ATD_Est1:       Tst TimerATD
                Bne ATD_Est1_Fin                      ; Esperar a fin timer
                Movb #$87,ATD0CTL5  ; Justificado der, sin scan/mult, canal 7
                Movw #ATD_Est2,Est_Pres_ATD
ATD_Est1_Fin:
                Rts

;=========================== ATD ESTADO 2 ======================================
ATD_Est2:       Brclr ATD0STAT0,$80,ATD_Est2_Fin      ; Esperar a fin conversion
                Jsr Calcula                           ; Actualizar valores
                Movb #tTimerATD,TimerATD              ; Cargar timer
                Movw #ATD_Est1,Est_Pres_ATD
ATD_Est2_Fin:
                Rts

;*******************************************************************************
;                       Subrutina Calcula
;*******************************************************************************
Calcula:        Ldd ADR00H                            ; Calcular NivelProm
                Addd ADR01H
                Addd ADR02H
                Addd ADR03H
                Lsrd
                Lsrd

                Cpd #666                              ; Si es mayor a 13 m
                Blo Calcula_Max                       ; Restringir a 13 m
                Ldd #666
Calcula_Max:
                Std NivelProm                         ; Guardar nivel promedio

                Ldy #20                               ; Calcular nivel en metros
                Emul
                Ldx #1023
                Idiv
                XGDX
                Stab Nivel

                Ldy #7068                             ; Calcular volumen
                Ldx #1000
                Emul
                Ediv
                XGDY
                Stab Volumen

                Bclr Banderas,#Vaciado                ; Borrar vaciado (temp)
                Brclr Banderas,Alarma,Calcula_No_Alarma
                Cmpb #27
                Blo Calcula_Fin
                Bclr Banderas,Alarma                  ; Si >30% borrar alarma
Calcula_No_Alarma:
                Cmpb #13
                Bhi Calcula_No_Menor_15
                Bset Banderas,Alarma                  ; Si <15% activar alarma
Calcula_No_Menor_15:
                Cmpb #82
                Blo Calcula_Fin
                Bset Banderas,Vaciado                 ; Si >90% alarma vaciado
Calcula_Fin:
                Rts

;*******************************************************************************
;                       Subrutina BIN_ASCII
;*******************************************************************************
BIN_ASCII:      Clr BCD                             ; Evitar basura en BCD
                Movb #7,Cont_BCD                    ; Cargar 7 checks
Bin_BCD_Loop:
                Lsla                                ; Rotar segun XS3
                Rol BCD
                Ldab BCD
                Andb #$0F
                Cmpb #$05                           ; Revisar nibble inferior
                Blo Bin_BCD_Nib2                    ; Si es menor a 5, seguir
                Ldab BCD
                Addb #3
                Stab BCD                            ; Sino, sumarle 3
Bin_BCD_Nib2:
                Ldab BCD
                Andb #$F0
                Cmpb #$50                           ; Revisar nibble superior
                Blo Bin_BCD_ChkFin                  ; Si es menor a 5, seguir
                Ldab BCD
                Addb #30
                Stab BCD                            ; Sino, sumarle 3
Bin_BCD_ChkFin:
                Dec Cont_BCD                        ; Ir a siguiente iteracion
                Bne Bin_BCD_Loop                    ; Si es 0, no seguir
                Lsla                                ; Ultima rotacion
                Rol BCD                             ; Sin revisar nibbles
BCD_A_ASCII:
                Ldaa BCD
                Tab
                Lsra
                Lsra
                Lsra
                Lsra
                Adda #$30
                Andb #$0F
                Addb #$30
                Std ASCII
                Rts

;*******************************************************************************
;                       TAREA DECRE_TABLATIMERS
;*******************************************************************************
Tarea_Decre_TablaTimers:
                Ldd Timer1mS                        ; Cargar timer 1 ms
                Bne secTimer10mS                    ; Si timer!=0 ir a siguiente
                Movw #tTimer1mS,Timer1mS            ; Sino, reiniciar timer
                Ldx #Tabla_Timers_Base1mS           ; Cargar tabla del timer
                Jsr Decre_Timers                    ; Decrementar sus contadores
secTimer10mS:   Ldd Timer10mS                       ; Cargar timer 10 ms
                Bne secTimer100mS                   ; Si timer!=0 ir a siguiente
                Movw #tTimer10mS,Timer10mS          ; Sino, reiniciar timer
                Ldx #Tabla_Timers_Base10mS          ; Cargar tabla del timer
                Jsr Decre_Timers                    ; Decrementar sus contadores
secTimer100mS:  Ldd Timer100mS                      ; Cargar timer 100 ms
                Bne secTimer1S                      ; Si timer!=0 ir a siguiente
                Movw #tTimer100mS,Timer100mS        ; Sino, reiniciar timer
                Ldx #Tabla_Timers_Base100mS         ; Cargar tabla del timer
                Jsr Decre_Timers                    ; Decrementar sus contadores
secTimer1S:     Ldd Timer1S                         ; Cargar timer 1 s
                Bne FIN_Decre_TablaTimers           ; Si timer!=0 ir a final
                Movw #tTimer1S,Timer1S              ; Sino, reiniciar timer
                Ldx #Tabla_Timers_Base1S            ; Cargar tabla del timer
                Jsr Decre_Timers                    ; Decrementar sus contadores

FIN_Decre_TablaTimers:
                Rts

;*******************************************************************************
;                       SUBRUTINA DE Decre_Timers
;*******************************************************************************
Decre_Timers:
                Tst 0,X
                Beq Inc_Decre_Timers                ; Si contador actual=0 X++
                Ldab 0,X                            ; Sino cargar
                Cmpb #$FF
                Beq FIN_Decre_Timers                ; Si es final de tabla rts
                Dec 0,X                             ; Sino, decrementar contador
Inc_Decre_Timers:
                Inx                                 ; Pasar a siguiente contador
                Bra Decre_Timers                    ; Volver al loop
FIN_Decre_Timers:
                Rts

;*******************************************************************************
;                       SUBRUTINA DE Decre_Timers_BaseT
;*******************************************************************************
Decre_Timers_BaseT:
                Ldy 2,X+                            ; Cargar timer baseT actual
                Beq Decre_Timers_BaseT              ; Si es 0 ir a siguiente
                Cpy #$FFFF
                Beq FIN_Decre_Timers_BaseT          ; Si es fin de tabla rts
                Dey                                 ; Sino decrementar timer (w)
                Sty -2,X                            ; Guardar en tabla
                Bra Decre_Timers_BaseT              ; Ir a siguiente
FIN_Decre_Timers_BaseT:
                Rts

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A MCD
;*******************************************************************************
Maquina_Tiempos:
                Ldx #Tabla_Timers_BaseT             ; Cargar tabla timers baseT
                Jsr Decre_Timers_BaseT              ; Decrementar timers baseT
                Bset MCFLG,$80                      ; Borrar interrupcion
                RTI                                 ; Retornar
