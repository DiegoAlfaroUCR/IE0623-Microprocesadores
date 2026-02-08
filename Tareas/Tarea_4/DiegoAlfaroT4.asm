;*******************************************************************************
;                              PROGRAMA TAREA 4
;              V1.0
;              AUTOR: Diego Alfaro Segura
;              Fecha: 21/10/2025
;              Programa: LECTURA DE UN TECLADO MATRICIAL
;
; Descripcion: Programa para la tarjeta Dragon12 que utiliza el teclado
;              matricial para ingresar numeros, por medio de una maquina de
;              estado integrada en un RTOS. Se permiten hasta MAX_TCL numeros,
;              permitiendo borrar o ingresar (enter) la secuencia dada. Ademas,
;              se puede borrar el arreglo con un push-button y utilizar 4
;              teclas de funcion para encender LEDs especificos.
;...............................................................................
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

tTimer1mS:        EQU 2     ; Base de tiempo de 1 mS (0.5 ms x 2)
tTimer10mS:       EQU 20    ; Base de tiempo de 10 mS (0.5 mS x 20)
tTimer100mS:      EQU 200   ; Base de tiempo de 100 mS (0.5 mS x 200)
tTimer1S:         EQU 2000  ; Base de tiempo de 1 segundo (0.5 mS x 2000)

;--- Aqui se colocan los valores de carga para los timers de la aplicacion  ----

tSuprRebTCL       EQU 10    ; Cantidad de ms de supresion de rebote en TCL
tSupRebPB:        EQU 10    ; Cantidad de ms de supresion de rebote en PB
tShortP:          EQU 25    ; Cantidad de 10ms para considerar SHP
tLongP:           EQU 2     ; Cantidad de s para considerar LP

;tTimerLongP       EQU 2    ; No utilizado
tTimerLDTst       EQU 1     ; Tiempo de parpadeo de LED testigo en segundos

; --- Máscaras ----

ShortP:           EQU $01   ; Bandera para indicar un ShortP
LongP:            EQU $02   ; Bandera para indicar un LongP
ArrayOK:          EQU $04   ; Bandera para indicar un array ingresado con enter

PortPB:           EQU PTIH  ; Puerto para PB
MaskPB:           EQU $01   ; PB a utilizar

;--- Aqui se colocan las estructuras de datos de la aplicacion  ----
                                ORG $1000
MAX_TCL:          db 4      ; Cantidad maxima de teclas a aceptar
Tecla:            ds 1      ; Tecla detectada por Leer_Teclado
Tecla_IN:         ds 1      ; Temporal para guardar tecla ingresada
Cont_TCL:         ds 1      ; Contador de teclas ingresadas en Num_Array
Patron:           ds 1      ; Patron de barrido de teclado matricial
Funcion:          ds 1      ; Patron indicante de tecla de funcion presionada
Est_Pres_TCL:     ds 2      ; Vector de estado presente de TCL

                                ORG $1010
Num_Array:        ds 1      ; Array de numeros ingresados por teclado matricial

                                ORG $100C
Banderas:         ds 1      ; Variable con banderas de uso de programa


Est_Pres_LeerPB:  ds 2      ; Vector de estado presente de PB


;===============================================================================
;                              TABLA DE TECLAS
;===============================================================================
                                Org $1020
Teclas                      ; Tabla con teclas permitidas (sin las de funcion)
                  db $01,$02,$03,$04,$05,$06,$07,$08,$09,$B,$00,$E
;===============================================================================
;                              TABLA DE TIMERS
;===============================================================================
                                Org $1040
Tabla_Timers_BaseT:
Timer1mS          ds 2       ; Timer 1 ms con base a tiempo de interrupcion
Timer10mS:        ds 2       ; Timer para generar la base de tiempo 10 mS
Timer100mS:       ds 2       ; Timer para generar la base de tiempo de 100 mS
Timer1S:          ds 2       ; Timer para generar la base de tiempo de 1 Seg.
Fin_BaseT         dW $FFFF

Tabla_Timers_Base1mS
Timer_RebPB:      ds 1       ; Timer de supresion de rebotes de push-button
Timer_RebTCL:     ds 1       ; Timer de supresion de rebotes de teclas
Fin_Base1mS:      dB $FF

Tabla_Timers_Base10mS
Timer_SHP:        ds 1       ; Timer para determinar short-press
Fin_Base10ms      dB $FF

Tabla_Timers_Base100mS
Fin_Base100mS     dB $FF

Tabla_Timers_Base1S
Timer_LP:         ds 1       ; Timer para determionar long-press
Timer_LED_Testigo:ds 1       ; Timer de parpadeo de led testigo
Fin_Base1S        dB $FF


;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
        Bset DDRB,$CF     ; Habilitacion de LEDs
        Bset DDRJ,$02     ; Habilitar terminal comun en puerto J
        BClr PTJ,$02      ; Escribir GND por puerto J

        Movb #$0F,DDRP    ; Bloquear los display de 7 Segmentos
        Movb #$0F,PTP

        Movb #$F0,DDRA    ; Habilitar teclado
        Movb #$01,PUCR    ; Habilitar pull-up resistors para leer teclado


        Movb #$13,RTICTL  ; Se configura RTI con un periodo de 0.5 mS
        Bset CRGINT,$80

;===============================================================================
;                           INICIALIZACION DE ESTRUCTURAS DE DATOS
;===============================================================================
        Movw #tTimer1mS,Timer1mS
        Movw #tTimer10mS,Timer10mS          ; Inicia los timers de baseT
        Movw #tTimer100mS,Timer100mS
        Movw #tTimer1S,Timer1S

        Movb #tTimerLDTst,Timer_LED_Testigo ; Inicia timer parpadeo led testigo
        Movb #0,Timer_LP                    ; Clear timer long-press
        Movb #tSuprRebTCL,Timer_RebTCL      ; Preestablecer timer de rebote TCL

        Clr Banderas                        ; Limpiar banderas
        Movw #LeerPB_Est1,Est_Pres_LeerPB   ; Inicializar vector de estado PB
        Movw #Teclado_Est1,Est_Pres_TCL     ; Inicializar vector de estado TCL

        Movb #$FF,Funcion                   ; Limpiar Funcion
        Clr Cont_TCL                        ; Limpiar Cont_TCL

;===============================================================================
;                           COLOCAR PUNTERO DE PILA Y HABILITAR RTI
;===============================================================================
        Lds #$3BFF                          ; Cargar pila
        Cli                                 ; Habilitar interrupciones
        Jsr Borrar_Num_Array                ; Limpiar Array y ArrayOK

;===============================================================================
;                               DESPACHADOR DE TAREAS
;===============================================================================
Despachador_Tareas
                Jsr Tarea_Decre_TablaTimers
                Jsr Tarea_Led_Testigo
                Jsr Tarea_LeerPB
                Jsr Tarea_Teclado
                Jsr Tarea_Leds
                Bra Despachador_Tareas

;*******************************************************************************
;                               TAREA LEER_PB
;*******************************************************************************
Tarea_LeerPB
                Ldx Est_Pres_LeerPB         ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
FinTareaPB      Rts

;=========================== LEER PB ESTADO 1 ==================================
LeerPB_Est1     Brset PortPB,MaskPB,LeerPB_Est1_Fin ; Si botón no presionado rts
                Movb #tSupRebPB,Timer_RebPB         ; Cargar timer de rebote
                Movb #tShortP,Timer_SHP             ; Cargar timer de SHP
                Movb #tLongP,Timer_LP               ; Cargar timer de LP
                Movw #LeerPB_Est2,Est_Pres_LeerPB   ; Pasar a estado 2
LeerPB_Est1_Fin Rts
;=========================== LEER PB ESTADO 2 ==================================
LeerPB_Est2     Tst Timer_RebPB
                Bne LeerPB_Est2_Fin                 ; Si timer rebotes !=0 rts
                Brclr PortPB,MaskPB,LeerPB_T_2_3    ; Si sigue presionado ->Est3
                Movw #LeerPB_Est1,Est_Pres_LeerPB   ; Sino, era ruido, ->Est1
                Bra LeerPB_Est2_Fin
LeerPB_T_2_3    Movw #LeerPB_Est3,Est_Pres_LeerPB   ; Pasar a estado 3
LeerPB_Est2_Fin Rts
;=========================== LEER PB ESTADO 3 ==================================
LeerPB_Est3     Tst Timer_SHP
                Bne LeerPB_Est3_Fin                 ; Si timer SHP !=0 rts
                Brclr PortPB,MaskPB,LeerPB_T_3_4    ; Si sigue presionado ->Est4
                Bset Banderas,ShortP                ; Sino es SHP, ShortP<-1
                Movw #LeerPB_Est1,Est_Pres_LeerPB   ; Pasar a estado 1
                Bra LeerPB_Est3_Fin
LeerPB_T_3_4    Movw #LeerPB_Est4,Est_Pres_LeerPB   ; Pasar a estado 4
LeerPB_Est3_Fin Rts
;=========================== LEER PB ESTADO 4 ==================================
LeerPB_Est4     Tst Timer_LP
                Beq LeerPB_Est4_LP                  ; Si termino timer LP=0 br
                Brclr PortPB,MaskPB,LeerPB_Est4_Fin ; Sino, ni ha levantado, rts
                Bset Banderas,ShortP                ; Sino, es SHP, ShortP<-1
                Bra LeerPB_T_4_1
LeerPB_Est4_LP  Brclr PortPB,MaskPB,LeerPB_Est4_Fin ; Es LP, pero mantiene press
                Bset Banderas,LongP                 ; Sino, LongP<-1
LeerPB_T_4_1    Movw #LeerPB_Est1,Est_Pres_LeerPB   ; Pasar a estado 1
LeerPB_Est4_Fin Rts

;*******************************************************************************
;                               TAREA TECLADO
;*******************************************************************************
Tarea_Teclado
                Ldx Est_Pres_TCL                    ; Cargar estado presente
                Jsr 0,X                             ; Llamar estado presente
Teclado_Fin     Rts

;=========================== TECLADO ESTADO 1 ==================================
Teclado_Est1    Jsr Leer_Teclado                    ; Obtener tecla presionada
                Brset Tecla,#$FF,Teclado_Est1_Fin   ; Si es $FF rts
                Movb Tecla,Tecla_IN                 ; Sino, Tecla_IN<-Tecla
                Movb #tSuprRebTCL,Timer_RebTCL      ; Cargar timer de rebote
                Movw #Teclado_Est2,Est_Pres_TCL     ; Pasar a estado 2
Teclado_Est1_Fin
                Rts
;=========================== TECLADO ESTADO 2 ==================================
Teclado_Est2    Tst Timer_RebTCL
                Bne Teclado_Est2_Fin                ; Si timer !=0 rts
                Jsr Leer_Teclado                    ; Sino, leer tecla
                Ldaa Tecla_IN                       ; A <- Tecla_IN
                Cmpa Tecla
                Bne Teclado_Est2_No_Mantenida       ; Si Tecla!=TeclaIN es ruido
                Movw #Teclado_Est3,Est_Pres_TCL     ; Sino pasar a estado 3
                Bra Teclado_Est2_Fin                ; Rts
Teclado_Est2_No_Mantenida
                Movw #Teclado_Est1,Est_Pres_TCL     ; Pasar a estado 1
Teclado_Est2_Fin
                Rts
;=========================== TECLADO ESTADO 3 ==================================
Teclado_Est3    Jsr Leer_Teclado                    ; Leer tecla
                Ldaa Tecla_IN
                Cmpa Tecla
                Beq Teclado_Est3_Fin                ; Si Tecla=Tecla_IN rts
                Cmpa #15                            ; Sino verificar si es Func
                Bhi Teclado_Est3_Es_Funcion
                Movw #Teclado_Est4,Est_Pres_TCL     ; Sino, pasar a estado 4
                Bra Teclado_Est3_Fin
Teclado_Est3_Es_Funcion
                Movb Tecla_IN,Funcion               ; Es func, mover a Funcion
                Movw #Teclado_Est1,Est_Pres_TCL     ; Volver a estado 1
Teclado_Est3_Fin
                Rts
;=========================== TECLADO ESTADO 4 ==================================
Teclado_Est4    Ldx #Num_Array                      ; X <- Num_Array
                Ldaa Cont_TCL                       ; A <- Cont_TCL
                Ldab Tecla_IN                       ; B <- Tecla_IN
                Cmpb #$B
                Beq Teclado_Est4_Borrar             ; Si tecla=$B, es borrar
                Cmpb #$E
                Beq Teclado_Est4_Enter              ; Si tecla=$E, es enter
                Cmpa MAX_TCL                        ; Sino, ver si es ultima
                Beq Teclado_Est4_Fin                ; Si Cont_TCL=MAX_TCL rts
                Stab A,X                            ; Sino, guardar num
                Inc Cont_TCL                        ; Cont_TCL++
                Bra Teclado_Est4_Fin
Teclado_Est4_Borrar                                 ; Es borrar
                Tbeq A,Teclado_Est4_Fin             ; Si es primera tecla rts
                Deca                                ; Sino, apuntar a previa
                Movb #$FF,A,X                       ; Borrar tecla
                Dec Cont_TCL                        ; Reducir contador
                Bra Teclado_Est4_Fin
Teclado_Est4_Enter                                  ; Es enter
                Tbeq A,Teclado_Est4_Fin             ; Si es primera tecla rts
                Clr Cont_TCL                        ; Sino, reiniciar contador
                Bset Banderas,ArrayOK               ; ArrayOK <- 1
Teclado_Est4_Fin
                Movw #Teclado_Est1,Est_Pres_TCL     ; Volver a estado 1
                Movb #$FF,Tecla_IN                  ; Borrar Tecla_IN
                Rts

;*******************************************************************************
;                               SUBRUTINA LEER TECLADO
;*******************************************************************************
Leer_Teclado
                Movb #$EF,Patron                    ; Cargar primera fila
                Ldx #Teclas                         ; Cargar puntero de teclas
                Clra                                ; Limpiar offset de teclas
Leer_Teclado_Loop
                Movb Patron,PORTA                   ; Cargar fila actual
                Brclr PORTA,#$01,Leer_Teclado_Num   ; Verificar columna 1
                Inca                                ; A++
                Brclr PORTA,#$02,Leer_Teclado_Num   ; Verificar columna 2
                Inca                                ; A++
                Brclr PORTA,#$04,Leer_Teclado_Num   ; Verificar columna 3
                Inca                                ; A++
                Brclr PORTA,#$08,Leer_Teclado_Func  ; Verificar columna 4
                Brclr Patron,#$0F,Leer_Teclado_FF   ; Verificar si ultima fila
                Lsl Patron                          ; Sino, desplazar
                Bra Leer_Teclado_Loop               ; Volver al loop
Leer_Teclado_Num
                Movb A,X,Tecla                      ; Guardar tecla seleccionada
                Bra Leer_Teclado_Fin
Leer_Teclado_Func
                Bset Patron,#$0F                    ; Poner unos en patron
                Movb Patron,Tecla                   ; Mover patron a tecla
                Bra Leer_Teclado_Fin
Leer_Teclado_FF
                Movb #$FF,Tecla                     ; Si no se presiono borrar
Leer_Teclado_Fin
                Rts

;*******************************************************************************
;                               TAREA LED TESTIGO
;*******************************************************************************
Tarea_Led_Testigo
                Tst Timer_LED_Testigo
                Bne FinLedTest                      ; Si timer!=0 rts
                Movb #tTimerLDTst,Timer_LED_Testigo ; Sino, cargar timer
                Ldaa PORTB                          ; A <- (PROTB)
                Eora #$80                           ; Toggle led testigo
                Staa PORTB                          ; Escribir a leds
FinLedTest      Rts

;*******************************************************************************
;                               TAREA LEDs
;*******************************************************************************
Tarea_Leds
                BrSet Banderas,ShortP,Leds_ShortP   ; Si ShortP, procesar SHP
                BrSet Banderas,LongP,Leds_LongP     ; Si LongP, procesar LP
                Bra Leds_Funcion                    ; Sino, procesar funcion
Leds_ShortP     Bclr Banderas,ShortP                ; ShortP <- 0
                Bset PORTB,$40                      ; Encender LED.6
                Bra Leds_Funcion                    ; Procesar funcion
Leds_LongP      Bclr Banderas,LongP                 ; LongP <- 0
                Bclr PORTB,$40                      ; Apagar LED.6
                Jsr Borrar_Num_Array                ; Borrar Num Array
Leds_Funcion    Brset Funcion,#$FF,Tarea_Leds_Fin   ; Si no hubo funcion rts
                Ldaa Funcion                        ; Sino, A <- (Funcion)
                Movb #$FF,Funcion                   ; Borrar (Funcion)
                Coma                                ; Complementar
                Lsra                                ; Desplazar a parte baja
                Lsra
                Lsra
                Lsra
                Bclr PORTB,#$0F                     ; Apagar los 4 LEDs
                Adda PORTB                          ; Sumar estado de altos en A
                Staa PORTB                          ; Guardar nuevo estado
Tarea_Leds_Fin  Rts

;*******************************************************************************
;                               SUBRUTINA BORRAR_NUM_ARRAY
;*******************************************************************************
Borrar_Num_Array
                Ldx #Num_Array                      ; X <- Num_Array
                Ldaa MAX_TCL                        ; A <- (MAX_TCL)
Leds_Loop       Movb #$FF,1,X+                      ; Borrar elemento de array
                Dbne A,Leds_Loop                    ; A--, Si A!=0 seguir loop
                Bclr Banderas,ArrayOK               ; Sino, borrar ArrayOK
                Clr Cont_TCL                        ; Volver a primera posicion
Borrar_Num_FIN  Rts

;*******************************************************************************
;                       TAREA DECRE_TABLATIMERS
;*******************************************************************************
Tarea_Decre_TablaTimers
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

FIN_Decre_TablaTimers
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
Inc_Decre_Timers
                Inx                                 ; Pasar a siguiente contador
                Bra Decre_Timers                    ; Volver al loop
FIN_Decre_Timers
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
;                       SUBRUTINA DE ATENCION A RTI
;*******************************************************************************
Maquina_Tiempos:
                Ldx #Tabla_Timers_BaseT             ; Cargar tabla timers baseT
                Jsr Decre_Timers_BaseT              ; Decrementar timers baseT
                Bset CRGFLG,$80                     ; Eliminar interrupcion
                RTI                                 ; Retornar
