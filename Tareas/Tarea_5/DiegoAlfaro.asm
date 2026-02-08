;*******************************************************************************
;                              PROGRAMA TAREA 5
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 8/11/2025
;               Programa: MANEJO DE PANTALLAS
;
;  Descripcion: Programa para la tarjeta Dragon12 que utiliza las pantallas de
;               7 segmentos, LEDs y la pantalla LCD para mostrar informacion del
;               programa y un contador decreciente en vivo. Se desplega un
;               un mensaje en la pantalla LCD, patron de LEDs inicial y el valor
;               inicial del contador en los 7 segmentos. Estas pantallas cambian
;               al presionar el boton PH3 a mensaje/patron temporal y el
;               contador decrementa en tiempo real hasta llegar a 0 y volver al
;               estado inicial.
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

;======================== ESTRUCTURAS DE TAREA TECLADO =========================
tSuprRebTCL:    EQU 10    ; Cantidad de ms de supresion de rebote en TCL

                                ORG $1000
MAX_TCL:        db 4      ; Cantidad maxima de teclas a aceptar
Tecla:          ds 1      ; Tecla detectada por Leer_Teclado
Tecla_IN:       ds 1      ; Temporal para guardar tecla ingresada
Cont_TCL:       ds 1      ; Contador de teclas ingresadas en Num_Array
Patron:         ds 1      ; Patron de barrido de teclado matricial
Funcion:        ds 1      ; Patron indicante de tecla de funcion presionada
Est_Pres_TCL:   ds 2      ; Vector de estado presente de TCL

                                ORG $1010
Num_Array:      ds 1      ; Array de numeros ingresados por teclado matricial

;======================== ESTRUCTURAS DE TAREA PANTALLAMUX =====================
tTimerDigito:   EQU 2     ; Valor de slot time de digito en ms
MaxCountTicks:  EQU 100   ; Cantidad maxima de ticks
DIG1:           EQU $01   ; Mascara para multiplexar DISP1
DIG2:           EQU $02   ; Mascara para multiplexar DISP2
DIG3:           EQU $04   ; Mascara para multiplexar DISP3
DIG4:           EQU $08   ; Mascara para multiplexar DISP4

                                ORG $1020
EstPres_PantallaMUX:
                ds 2      ; Estado de maquina PantallaMUX
Dsp1:           ds 1      ; Valor a escribir a DISP1
Dsp2:           ds 1      ; Valor a escribir a DISP2
Dsp3:           ds 1      ; Valor a escribir a DISP3
Dsp4:           ds 1      ; Valor a escribir a DISP4
LEDS:           ds 1      ; Valor a escribir a LEDs
Cont_Dig:       ds 1      ; Contador de pantalla a multiplexar
Brillo:         ds 1      ; Brillo de pantallas
BIN1:           ds 1      ; Parte alta de binaria a mostrar
BIN2:           ds 1      ; Parte baja de binaria a mostrar
BCD:            ds 1      ; Resultado de conversion BCD de binarios
Cont_BCD:       ds 1      ; Contador de desplazamiento para algoritmo XS3
BCD1:           ds 1      ; Parte alta de BCD a mostrar en display
BCD2:           ds 1      ; Parte baja de BCD a mostrar en display

;======================== ESTRUCTURAS DE TAREA LCD =============================
tTimer2mS:      EQU 2     ; Valor de timer en escala de ms
tTimer260uS:    EQU 13    ; Valor de timer en escala 20 us
tTimer40uS:     EQU 2     ; Valor de timer en escala 20 us
EOB:            EQU $FF   ; Indicador de fin de mensaje
Clear_LCD:      EQU $01   ; Byte para limpiar pantalla LCD
ADD_L1:         EQU $80   ; Direccion de linea 1 en memoria del LCD
ADD_L2:         EQU $C0   ; Direccion de linea 2 en memoria del LCD

IniDSP:         db $28,$06,$0C,EOB  ; Secuencia de comandos de configuracion LCD
Punt_LCD:       ds 2      ; Puntero a mensaje a enviar al LCD
CharLCD:        ds 1      ; Byte a enviar al LCD
Msg_L1:         ds 2      ; Direccion de mensaje a enviar a linea 1 del LCD
Msg_L2:         ds 2      ; Direccion de mensaje a enviar a linea 2 del LCD
EstPres_SendLCD:
                ds 2      ; Estado de maquina SendLCD
EstPres_TareaLCD:
                ds 2      ; Estado de maquina Tarea_LCD

;======================== ESTRUCTURAS DE TAREA LEER PB1 ========================
tSupRebPB1:     EQU 10    ; Cantidad de ms de supresion de rebote en PB
tShortP1:       EQU 25    ; Cantidad de 10ms para considerar SHP
tLongP1:        EQU 2     ; Cantidad de s para considerar LP
PortPB:         EQU PTIH  ; Puerto para PB
MaskPB1:        EQU $08   ; Mascara a boton PH3

EstPres_LeerPB1:
                ds 2      ; Estado de maquina LeerPB1

;======================== ESTRUCTURAS DE TAREA TCM =============================
tMinutosTCM:    EQU 1     ; Valor inicial de minutos de contador decreciente
tSegundosTCM:   EQU 15    ; Valor inicial de segundos de contador decreciente


Est_Pres_TCM:   ds 2      ; Estado de maquina TCM
MinutosTCM:     ds 1      ; Contador de minutos en tiempo real de contador

;================================ BANDERAS =====================================
ShortP0:        EQU $01    ; Bandera para indicar un ShortP
LongP0:         EQU $02    ; Bandera para indicar un LongP
ShortP1:        EQU $04    ; Bandera para indicar un ShortP
LongP1:         EQU $08    ; Bandera para indicar un LongP
ArrayOK:        EQU $10    ; Bandera para indicar un array ingresado con enter

RS:             EQU $01    ; Indica valor RS para SendLCD
LCD_Ok:         EQU $02    ; Indica si hay que enviar un mensaje al LCD (0)
FinSendLCD:     EQU $04    ; Indica si se termino de enviar un byte al LCD
Second_Line:    EQU $08    ; Indica si se procesa la segunda linea de mensaje

                                ORG $1070
Banderas_1:     ds 1       ; Variable con banderas de uso de programa
Banderas_2:     ds 1       ; Variable con banderas de uso de programa


;======================== ESTRUCTURAS DE TAREA LED TESTIGO =====================
tTimerLDTst:    EQU 5      ; Tiempo de parpadeo de LED testigo en segundos
LD_Red:         EQU $10    ; Mascara con posicion de pin para LED rojo
LD_Green:       EQU $20    ; Mascara con posicion de pin para LED verde
LD_Blue:        EQU $40    ; Mascara con posicion de pin para LED azul

                        ORG $1080
Est_Pres_LDTst: ds 2       ; Estado de maquina LDTst

;======================== ESTRUCTURAS DE DATOS GENERALES =======================
Recarga_TC:     EQU 30     ; 30 cuentas para lograr T_MC = 50 kHz
InicioLD:       EQU $AA    ; Valor inicial de LEDs
TemporalLD:     EQU $55    ; Valor temporal de LEDs

;===============================================================================
;                                  TABLAS
;===============================================================================

;============================== TABLA SEGMENT ==================================
                                ORG $1100
Segment:        ; Valores para mostrar digitos en displays de 7 segmentos
                db $3F,$06,$5B,$4F,$66,$6D,$7D,$07,$7F,$6F

;============================== TABLA TECLAS ===================================
                                ORG $1110
Teclas:         ; Tabla con teclas permitidas (sin las de funcion)
                db $01,$02,$03,$04,$05,$06,$07,$08,$09,$B,$00,$E

;============================== TABLA MENSAJES =================================
                                ORG $1200
Msg_Inicial_L1: FCC "   ESCUELA DE   "
                db EOB
Msg_Inicial_L2: FCC " ING. ELECTRICA "
                db EOB

Msg_Temp_L1:    FCC " uPROCESADORES  "
                db EOB
Msg_Temp_L2:    FCC "    TAREA #5    "
                db EOB

;============================== TABLA TIMERS ===================================
                                ORG $1500
tTimer1mS:      EQU 50     ; Base de tiempo de 1 mS (20 us x 50)
tTimer10mS:     EQU 500    ; Base de tiempo de 10 mS (20 us x 500)
tTimer100mS:    EQU 5000   ; Base de tiempo de 100 mS (20 us x 5000)
tTimer1S:       EQU 50000  ; Base de tiempo de 1 segundo (20 us x 50000)
tTimer20uS:     EQU 1      ; Base de tiempo de 20 us (20 us x 1)

Tabla_Timers_BaseT:
Counter_Ticks:  ds 2       ; Contador de ticks para manejo de brillo
Timer260uS:     ds 2       ; Timer para generar base de 260 us
Timer40uS:      ds 2       ; Timer para generar base de 40 us
Timer1mS:       ds 2       ; Timer 1 ms con base a tiempo de interrupcion
Timer10mS:      ds 2       ; Timer para generar la base de tiempo 10 mS
Timer100mS:     ds 2       ; Timer para generar la base de tiempo de 100 mS
Timer1S:        ds 2       ; Timer para generar la base de tiempo de 1 Seg
Fin_BaseT:      dW $FFFF

Tabla_Timers_Base1mS:
TimerDigito:    ds 1       ; Timer para slot time de un digito en mux
Timer_RebPB1:   ds 1       ; Timer de supresion de rebotes de push-button1
Timer_RebTCL:   ds 1       ; Timer de supresion de rebotes de teclas
Fin_Base1mS:    dB $FF

Tabla_Timers_Base10mS:
Timer_SHP1:     ds 1       ; Timer para determinar short-press1
Timer2mS:       ds 1       ; Timer para esperar clr de pantalla LCD
Fin_Base10ms:   dB $FF

Tabla_Timers_Base100mS:
Timer_LED_Testigo:
                ds 1       ; Timer de parpadeo de led testigo
Fin_Base100mS:  dB $FF

Tabla_Timers_Base1S:
SegundosTCM:    ds 1       ; Timer para decrementar segundos en reloj temporals
Timer_LP1:      ds 1       ; Timer para determinar long-press1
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

                Movb #$FF,DDRP    ; Configurar 7 Segmentos como salidas
                Movb #$0F,PTP     ; Por defecto deshabilitar los 7 Segmentos

                Movb #$F0,DDRA    ; Habilitar teclado
                Movb #$01,PUCR    ; Habilitar pull-up resistors

                Movb #$E3,MCCTL        ; Configurar module count-down
                Bset MCCTL,$04         ; Hacer enable
                Movw #Recarga_TC,MCCNT ; Colocar valor para 50 kHz en contadorT

;===============================================================================
;                           INICIALIZACION DE ESTRUCTURAS DE DATOS
;===============================================================================
                ; ---- Timers BaseT ----
                Movw #tTimer1mS,Timer1mS
                Movw #tTimer10mS,Timer10mS
                Movw #tTimer100mS,Timer100mS
                Movw #tTimer1S,Timer1S
                Movw #$0000,Counter_Ticks
                Movw #$0000,Timer260uS
                Movw #$0000,Timer40uS

                ; ---- Contadores/Timers  ----
                Clr TimerDigito
                Clr Timer_RebPB1
                Clr Timer_RebTCL
                Clr Timer_SHP1
                Clr Timer2mS
                Clr Timer_LED_Testigo
                Clr SegundosTCM
                Clr Timer_LP1

                ; ---- Vectores de estado inicial ----
                Movw #TareaLCD_Est1,EstPres_TareaLCD
                Movw #SendLCD_Est1,EstPres_SendLCD
                Movw #LED_Testigo_Est1,Est_Pres_LDTst
                Movw #TareaTCM_Est1,Est_Pres_TCM
                Movw #PantallaMUX_Est1,EstPres_PantallaMUX
                Movw #LeerPB1_Est1,EstPres_LeerPB1
                Movw #Teclado_Est1,Est_Pres_TCL

                ; ---- Variables generales ----
                Movb #$FF,Funcion
                Clr Cont_TCL
                Movb #90,Brillo
                Movb #tMinutosTCM,BIN2
                Movb #tSegundosTCM,BIN1
                Movb #InicioLD,LEDS

                ; ---- Banderas ----
                Clr Banderas_1
                Clr Banderas_2

                ; ---- Habilitar interrupciones ----
                Cli

                ; ---- Colocar puntero de pila ----
                Lds #$3BFF

;===============================================================================
;                           INICIALIZACION DE LA PANTALLA LCD
;===============================================================================
                Movw #tTimer260uS,Timer260uS        ; Cargar Timers
                Movw #tTimer40uS,Timer40uS          ; Cargar Timers
                Bset DDRK,$3F                       ; Habilitar pines de LCD
                Movw #IniDSP,Punt_LCD               ; Cargar bytes de config
                Bclr Banderas_2,RS                  ; Son comandos RS<-0
                Bclr Banderas_2,Second_Line         ; Solo una linea
                Movw #Msg_Inicial_L1,Msg_L1         ; Preparar mensaje inicial
                Movw #Msg_Inicial_L2,Msg_L2         ; Preparar mensaje inicial
                Bclr Banderas_2,LCD_Ok              ; Se pondrá mensaje inicial

                Ldy Punt_LCD                        ; Cargar secuencia config
Ini_LCD_Loop:   Movb 1,Y+,CharLCD                   ; Cargar byte de config
                Brset CharLCD,EOB,Ini_LCD_EOB       ; Si es EOB terminar
Ini_LCD_Send_IniDSP:
                Jsr Tarea_SendLCD                   ; Enviar byte de config
                Brclr Banderas_2,FinSendLCD,Ini_LCD_Send_IniDSP ; Repetir
                Bclr Banderas_2,FinSendLCD          ; Termino, borrar bandera
                Bra Ini_LCD_Loop                    ; Ir a siguiente byte
Ini_LCD_EOB:    Movb #Clear_LCD,CharLCD             ; Termino config, clear
Ini_LCD_Send_Clr:
                Jsr Tarea_SendLCD                   ; Enviar clear
                Brclr Banderas_2,FinSendLCD,Ini_LCD_Send_Clr ; Repetir
                Movb #tTimer2mS,Timer2mS            ; Termino, esperar 2 ms
Ini_LCD_2mS:    Jsr Tarea_Decre_TablaTimers         ; Decrementar timers
                Tst Timer2mS
                Bne Ini_LCD_2mS                     ; Si pasaron 2 ms, seguir

;===============================================================================
;                               DESPACHADOR DE TAREAS
;===============================================================================

Despachador_Tareas:                                 ; Si hay un nuevo Msg_LCD
                Brset Banderas_2,LCD_Ok,Despachador_Tareas_No_LCD
                Jsr Tarea_LCD                       ; Enviar mensaje
Despachador_Tareas_No_LCD:                          ; Otras tareas
                Jsr Tarea_Decre_TablaTimers
                Jsr Tarea_Led_Testigo
                Jsr TareaTCM
                Jsr Conversion
                Jsr PantallaMUX
                Jsr LeerPB1
                Jsr Tarea_Teclado
                Bra Despachador_Tareas

;*******************************************************************************
;                               TAREA TECLADO
;*******************************************************************************
Tarea_Teclado:
                Ldx Est_Pres_TCL                    ; Cargar estado presente
                Jsr 0,X                             ; Llamar estado presente
Teclado_Fin:    Rts

;=========================== TECLADO ESTADO 1 ==================================
Teclado_Est1:   Jsr Leer_Teclado                    ; Obtener tecla presionada
                Brset Tecla,#$FF,Teclado_Est1_Fin   ; Si es $FF rts
                Movb Tecla,Tecla_IN                 ; Sino, Tecla_IN<-Tecla
                Movb #tSuprRebTCL,Timer_RebTCL      ; Cargar timer de rebote
                Movw #Teclado_Est2,Est_Pres_TCL     ; Pasar a estado 2
Teclado_Est1_Fin:
                Rts
;=========================== TECLADO ESTADO 2 ==================================
Teclado_Est2:   Tst Timer_RebTCL
                Bne Teclado_Est2_Fin                ; Si timer !=0 rts
                Jsr Leer_Teclado                    ; Sino, leer tecla
                Ldaa Tecla_IN                       ; A <- Tecla_IN
                Cmpa Tecla
                Bne Teclado_Est2_No_Mantenida       ; Si Tecla!=TeclaIN es ruido
                Movw #Teclado_Est3,Est_Pres_TCL     ; Sino pasar a estado 3
                Bra Teclado_Est2_Fin                ; Rts
Teclado_Est2_No_Mantenida:
                Movw #Teclado_Est1,Est_Pres_TCL     ; Pasar a estado 1
Teclado_Est2_Fin:
                Rts
;=========================== TECLADO ESTADO 3 ==================================
Teclado_Est3:   Jsr Leer_Teclado                    ; Leer tecla
                Ldaa Tecla_IN
                Cmpa Tecla
                Beq Teclado_Est3_Fin                ; Si Tecla=Tecla_IN rts
                Cmpa #15                            ; Sino verificar si es Func
                Bhi Teclado_Est3_Es_Funcion
                Movw #Teclado_Est4,Est_Pres_TCL     ; Sino, pasar a estado 4
                Bra Teclado_Est3_Fin
Teclado_Est3_Es_Funcion:
                Movb Tecla_IN,Funcion               ; Es func, mover a Funcion
                Movw #Teclado_Est1,Est_Pres_TCL     ; Volver a estado 1
Teclado_Est3_Fin:
                Rts
;=========================== TECLADO ESTADO 4 ==================================
Teclado_Est4:   Ldx #Num_Array                      ; X <- Num_Array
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
Teclado_Est4_Borrar:                                ; Es borrar
                Tbeq A,Teclado_Est4_Fin             ; Si es primera tecla rts
                Deca                                ; Sino, apuntar a previa
                Movb #$FF,A,X                       ; Borrar tecla
                Dec Cont_TCL                        ; Reducir contador
                Bra Teclado_Est4_Fin
Teclado_Est4_Enter:                                 ; Es enter
                Tbeq A,Teclado_Est4_Fin             ; Si es primera tecla rts
                Clr Cont_TCL                        ; Sino, reiniciar contador
                Bset Banderas_1,ArrayOK             ; ArrayOK <- 1
Teclado_Est4_Fin:
                Movw #Teclado_Est1,Est_Pres_TCL     ; Volver a estado 1
                Movb #$FF,Tecla_IN                  ; Borrar Tecla_IN
                Rts

;*******************************************************************************
;                               TAREA PANTALLAMUX
;*******************************************************************************
PantallaMUX:
                Ldx EstPres_PantallaMUX     ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
FinPantallaMUX: Rts

;=========================== PANTALLAMUX ESTADO 1 ==============================
PantallaMUX_Est1:
                Tst TimerDigito
                Bne PantallaMUX_Est1_Fin            ; Slot time previo, rts
                Movb #tTimerDigito,TimerDigito      ; Sino, cargar el nuevo
                Ldaa Cont_Dig                       ; Verificar cual pantalla es
                Cmpa #1                             ; Disp4
                Bne PantallaMUX_Est1_Chk2
                Bclr PTP,DIG1                       ; Habilitar pantalla
                Movb Dsp1,PORTB                     ; Cargar valor
                Bra PantallaMUX_Est1_Incr           ; Incrementar y estado<-2
PantallaMUX_Est1_Chk2:
                Cmpa #2                             ; Disp3
                Bne PantallaMUX_Est1_Chk3
                Bclr PTP,DIG2                       ; Habilitar pantalla
                Movb Dsp2,PORTB                     ; Cargar valor
                Bra PantallaMUX_Est1_Incr           ; Incrementar y estado<-2
PantallaMUX_Est1_Chk3:
                Cmpa #3                             ; Disp2
                Bne PantallaMUX_Est1_Chk4
                Bclr PTP,DIG3                       ; Habilitar pantalla
                Movb Dsp3,PORTB                     ; Cargar valor
                Bra PantallaMUX_Est1_Incr           ; Incrementar y estado<-2
PantallaMUX_Est1_Chk4:
                Cmpa #4                             ; Disp1
                Bne PantallaMUX_Est1_Leds
                Bclr PTP,DIG4                       ; Habilitar pantalla
                Movb Dsp4,PORTB                     ; Cargar valor
                Bra PantallaMUX_Est1_Incr           ; Incrementar y estado<-2
PantallaMUX_Est1_Leds:
                Bclr PTJ,$02                        ; LEDs
                Movb LEDS,PORTB                     ; Cargar valor
                Clr Cont_Dig                        ; Devolver Cont_Dig
PantallaMUX_Est1_Incr:
                Inc Cont_Dig                        ; Cont_Dig++
PantallaMUX_Est1_Fin:
                Movw #MaxCountTicks,Counter_Ticks   ; Cargar Ticks
                Movw #PantallaMUX_Est2,EstPres_PantallaMUX
                Rts

;=========================== PANTALLAMUX ESTADO 2 ==============================
PantallaMUX_Est2:
                Ldd Counter_Ticks                   ; Cargar Ticks
                Ldaa #MaxCountTicks
                Sba                                 ; 100-Counter_Ticks
                Cmpa Brillo                         ; 100-Counter_Ticks < Brillo
                Blo PantallaMUX_Est2_Fin            ; Si es menor, esperar Ticks
                Bset PTJ,$02                        ; Sino, apagar todo
                Bset PTP,$0F
                Movw #PantallaMUX_Est1,EstPres_PantallaMUX ; Retornar a Est1
PantallaMUX_Est2_Fin:
                Rts

;*******************************************************************************
;                               TAREA LCD
;*******************************************************************************
Tarea_LCD:
                Ldx EstPres_TareaLCD        ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
FinLCD:         Rts

;============================= Tarea LCD ESTADO 1 ==============================
TareaLCD_Est1:  Bclr Banderas_2,FinSendLCD          ; Borrar FinSendLCD
                Bclr Banderas_2,RS                  ; Se envian comandos
                Brset Banderas_2,Second_Line,TareaLCD_Est1_Msg2 ; Ver linea
                Movb #ADD_L1,CharLCD                ; Cargar address linea 1
                Movw Msg_L1,Punt_LCD                ; Cargar mensaje linea 1
                Bra TareaLCD_Est1_Fin
TareaLCD_Est1_Msg2:
                Movb #ADD_L2,CharLCD                ; Cargar address linea 2
                Movw Msg_L2,Punt_LCD                ; Cargar mensaje linea 2
TareaLCD_Est1_Fin:
                Jsr Tarea_SendLCD                   ; Enviar mensaje
                Movw #TareaLCD_Est2,EstPres_TareaLCD ; Ir a Est2
                Rts
;============================= Tarea LCD ESTADO 2 ==============================
TareaLCD_Est2:  Brclr Banderas_2,FinSendLCD,TareaLCD_Est2_FinSend ; Ver si fin
                Bclr Banderas_2,FinSendLCD          ; Borrar FinSendLCD
                Bset Banderas_2,RS                  ; Se envian datos
                Ldx Punt_LCD                        ; Cargar mensaje
                Movb 1,X+,CharLCD                   ; Cargar byte
                Stx Punt_LCD                        ; Preservar puntero
                Ldaa CharLCD
                Cmpa #EOB                           ; Comparar con EOB
                Bne TareaLCD_Est2_FinSend           ; Si EOB, termino mensaje
                Brset Banderas_2,Second_Line,TareaLCD_Est2_SecondLine ; Si L2
                Bset Banderas_2,Second_Line         ; Sino, pasar a L2
                Bra TareaLCD_Est2_Return1           ; Volver a estado 1
TareaLCD_Est2_SecondLine:
                Bclr Banderas_2,Second_Line         ; Si era L2, volver a L1
                Bset Banderas_2,LCD_Ok              ; Volver a LCD_Ok
                Bra TareaLCD_Est2_Return1           ; Volver a estado 1
TareaLCD_Est2_FinSend:
                Jsr Tarea_SendLCD                   ; Si no era EOB, enviar
                Bra TareaLCD_Est2_Fin
TareaLCD_Est2_Return1:
                Movw #TareaLCD_Est1,EstPres_TareaLCD
TareaLCD_Est2_Fin:
                Rts

;*******************************************************************************
;                               TAREA SEND LCD
;*******************************************************************************
Tarea_SendLCD:
                Ldx EstPres_SendLCD         ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
Fin_SendLCD:    Rts

;============================= SEND LCD ESTADO 1 ===============================
SendLCD_Est1:   Ldaa CharLCD
                Anda #$F0                           ; Cargar nibble alto
                Lsra
                Lsra
                Staa PORTK                          ; Colocar en bits 5-2
                Brclr Banderas_2,RS,SendLCD_Est1_Es_Comando
                Bset PORTK,RS                       ; Es dato, RS<-1
                Bra SendLCD_Est1_Enable
SendLCD_Est1_Es_Comando:
                Bclr PORTK,RS                       ; Es comando, RS<-0
SendLCD_Est1_Enable:
                Bset PORTK,#$02                     ; Habilitar LCD
                Movw #tTimer260uS,Timer260uS        ; Cargar 260 us
                Movw #SendLCD_Est2,EstPres_SendLCD  ; Ir a Est2
SendLCD_Est1_Fin:
                Rts
;============================= SEND LCD ESTADO 2 ===============================
SendLCD_Est2:   Ldd Timer260uS
                Tbne B,SendLCD_Est2_Fin             ; Si no ha pasado 260 us rts
                Bclr PORTK,#$02                     ; Deshabilitar LCD
                Ldaa CharLCD
                Anda #$0F                           ; Cargar nibble bajo
                Lsla
                Lsla
                Staa PORTK                          ; Colocar en bits 5-2
                Brclr Banderas_2,RS,SendLCD_Est2_Es_Comando
                Bset PORTK,RS                       ; Es dato, RS<-1
                Bra SendLCD_Est2_Enable
SendLCD_Est2_Es_Comando:
                Bclr PORTK,RS                       ; Es comando, RS<-0
SendLCD_Est2_Enable:
                Bset PORTK,#$02                     ; Habilitar LCD
                Movw #tTimer260uS,Timer260uS        ; Cargar 260 us
                Movw #SendLCD_Est3,EstPres_SendLCD  ; Ir a Est3
SendLCD_Est2_Fin:
                Rts
;============================= SEND LCD ESTADO 3 ===============================
SendLCD_Est3:   Ldd Timer260uS
                Tbne B,SendLCD_Est3_Fin             ; Si no ha pasado 260 us rts
                Bclr PORTK,#$02                     ; Deshabilitar LCD
                Movw #tTimer40uS,Timer40uS          ; Esperar 40 us
                Movw #SendLCD_Est4,EstPres_SendLCD  ; Ir a Est4
SendLCD_Est3_Fin:
                Rts
;============================= SEND LCD ESTADO 4 ===============================
SendLCD_Est4:   Ldd Timer40uS
                Tbne B,SendLCD_Est4_Fin             ; Si no ha pasado 40 us, rts
                Bset Banderas_2,FinSendLCD          ; Se completo el envio
                Movw #SendLCD_Est1,EstPres_SendLCD  ; Volver a Est1
SendLCD_Est4_Fin:
                Rts

;*******************************************************************************
;                               TAREA LEER_PB1
;*******************************************************************************
LeerPB1:
                Ldx EstPres_LeerPB1         ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
FinTareaPB1:    Rts

;=========================== LEER PB1 ESTADO 1 =================================
LeerPB1_Est1:   Brset PortPB,MaskPB1,LeerPB1_Est1_Fin ; Boton no presionado? rts
                Movb #tSupRebPB1,Timer_RebPB1        ; Cargar timer de rebote
                Movb #tShortP1,Timer_SHP1            ; Cargar timer de SHP
                Movb #tLongP1,Timer_LP1              ; Cargar timer de LP
                Movw #LeerPB1_Est2,EstPres_LeerPB1   ; Pasar a estado 2
LeerPB1_Est1_Fin:
                Rts
;=========================== LEER PB1 ESTADO 2 =================================
LeerPB1_Est2:   Tst Timer_RebPB1
                Bne LeerPB1_Est2_Fin                 ; Si timer rebotes !=0 rts
                Brclr PortPB,MaskPB1,LeerPB1_T_2_3   ; Si sigue presionado->Est3
                Movw #LeerPB1_Est1,EstPres_LeerPB1   ; Sino, era ruido, ->Est1
                Bra LeerPB1_Est2_Fin
LeerPB1_T_2_3:  Movw #LeerPB1_Est3,EstPres_LeerPB1  ; Pasar a estado 3
LeerPB1_Est2_Fin:
                Rts
;=========================== LEER PB1 ESTADO 3 =================================
LeerPB1_Est3:   Tst Timer_SHP1
                Bne LeerPB1_Est3_Fin                ; Si timer SHP !=0 rts
                Brclr PortPB,MaskPB1,LeerPB1_T_3_4  ; Si sigue presionado ->Est4
                Bset Banderas_1,ShortP1             ; Sino es SHP, ShortP<-1
                Movw #LeerPB1_Est1,EstPres_LeerPB1  ; Pasar a estado 1
                Bra LeerPB1_Est3_Fin
LeerPB1_T_3_4:  Movw #LeerPB1_Est4,EstPres_LeerPB1  ; Pasar a estado 4
LeerPB1_Est3_Fin:
                Rts
;=========================== LEER PB1 ESTADO 4 =================================
LeerPB1_Est4:   Tst Timer_LP1
                Beq LeerPB1_Est4_LP                 ; Si termino timer LP=0 br
                Brclr PortPB,MaskPB1,LeerPB1_Est4_Fin ; No ha levantado, rts
                Bset Banderas_1,ShortP1             ; Sino, es SHP, ShortP<-1
                Bra LeerPB1_T_4_1
LeerPB1_Est4_LP:Brclr PortPB,MaskPB1,LeerPB1_Est4_Fin ; Es LP, sigue press
                Bset Banderas_1,LongP1              ; Sino, LongP<-1
LeerPB1_T_4_1:  Movw #LeerPB1_Est1,EstPres_LeerPB1  ; Pasar a estado 1
LeerPB1_Est4_Fin:
                Rts

;*******************************************************************************
;                               TAREA TCM
;*******************************************************************************
TareaTCM:
                Ldx Est_Pres_TCM            ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
FinTareaTCM:    Rts

;============================== TCM ESTADO 1 ===================================
TareaTCM_Est1:
                Brclr Banderas_1,ShortP1,TareaTCM_Est1_Fin ; Si ShortP1==0 rts
                Movb #tMinutosTCM,MinutosTCM        ; Cargar timer minutos
                Movb #tSegundosTCM,SegundosTCM      ; Cargar timer segundos

                Movw #Msg_Temp_L1,Msg_L1            ; Cargar Msg temporal L1
                Movw #Msg_Temp_L2,Msg_L2            ; Cargar Msg temporal L2
                Bclr Banderas_2,LCD_Ok              ; Pedir enviar mensaje

                Movw #TareaTCM_Est2,Est_Pres_TCM    ; Pasar a Est2
TareaTCM_Est1_Fin:
                Rts
;============================== TCM ESTADO 2 ===================================
TareaTCM_Est2:  Movb MinutosTCM,BIN2                ; Enviar minutos a display
                Movb SegundosTCM,BIN1               ; Enviar segundos a display
                Movb #TemporalLD,LEDS               ; Nuevo patron LEDs
                Tst SegundosTCM
                Bne TareaTCM_Est2_Fin               ; Si segundos != 0, rts
                Tst MinutosTCM
                Beq TareaTCM_Est2_Return1           ; Sino, y minutos == 0, fin
                Dec MinutosTCM                      ; Sino, decrementar minutos
                Movb #59,SegundosTCM                ; Segundos empiezan en 59
                Bra TareaTCM_Est2_Fin
TareaTCM_Est2_Return1:
                Movw #Msg_Inicial_L1,Msg_L1         ; Volver a mensaje inicial
                Movw #Msg_Inicial_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Pedir enviar mensaje

                Movb #tMinutosTCM,BIN2              ; Restaurar tiempos
                Movb #tSegundosTCM,BIN1
                Movb #InicioLD,LEDS                 ; Restaurar LEDs
                Movw #TareaTCM_Est1,Est_Pres_TCM    ; Volver a Est1
                Bclr Banderas_1,ShortP1             ; Borrar ShortP1
TareaTCM_Est2_Fin:
                Rts

;*******************************************************************************
;                               TAREA LED TESTIGO
;*******************************************************************************
Tarea_Led_Testigo:
                Ldx Est_Pres_LDTst                  ; Cargar estado presente
                Jsr 0,X
Fin_Led_Testigo:
                Rts
;=========================== LED TESTIGO ESTADO 1 ==============================
LED_Testigo_Est1:
                Tst Timer_LED_Testigo
                Bne LED_Testigo_Est1_Fin             ; Si timer!=0 rts
                Movb #tTimerLDTst,Timer_LED_Testigo  ; Cargar timer de LED
                Bclr PTP,$F0                         ; Apagar todos los LEDs
                Bset PTP,LD_Red                      ; Encender LED rojo
                Movw #LED_Testigo_Est2,Est_Pres_LDTst
LED_Testigo_Est1_Fin:
                Rts
;=========================== LED TESTIGO ESTADO 2 ==============================
LED_Testigo_Est2:
                Tst Timer_LED_Testigo
                Bne LED_Testigo_Est2_Fin             ; Si timer!=0 rts
                Movb #tTimerLDTst,Timer_LED_Testigo  ; Cargar timer de LED
                Bclr PTP,$F0                         ; Apagar todos los LEDs
                Bset PTP,LD_Green                    ; Encender LED verde
                Movw #LED_Testigo_Est3,Est_Pres_LDTst
LED_Testigo_Est2_Fin:
                Rts
;=========================== LED TESTIGO ESTADO 3 ==============================
LED_Testigo_Est3:
                Tst Timer_LED_Testigo
                Bne LED_Testigo_Est3_Fin             ; Si timer!=0 rts
                Movb #tTimerLDTst,Timer_LED_Testigo  ; Cargar timer de LED
                Bclr PTP,$F0                         ; Apagar todos los LEDs
                Bset PTP,LD_Blue                     ; Encender LED azul
                Movw #LED_Testigo_Est1,Est_Pres_LDTst
LED_Testigo_Est3_Fin:
                Rts

;*******************************************************************************
;                               SUBRUTINA LEER TECLADO
;*******************************************************************************
Leer_Teclado:
                Movb #$EF,Patron                    ; Cargar primera fila
                Ldx #Teclas                         ; Cargar puntero de teclas
                Clra                                ; Limpiar offset de teclas
Leer_Teclado_Loop:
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
Leer_Teclado_Num:
                Movb A,X,Tecla                      ; Guardar tecla seleccionada
                Bra Leer_Teclado_Fin
Leer_Teclado_Func:
                Bset Patron,#$0F                    ; Poner unos en patron
                Movb Patron,Tecla                   ; Mover patron a tecla
                Bra Leer_Teclado_Fin
Leer_Teclado_FF:
                Movb #$FF,Tecla                     ; Si no se presiono borrar
Leer_Teclado_Fin:
                Rts

;*******************************************************************************
;                               SUBRUTINA BORRAR_NUM_ARRAY
;*******************************************************************************
Borrar_Num_Array:
                Ldx #Num_Array                      ; X <- Num_Array
                Ldaa MAX_TCL                        ; A <- (MAX_TCL)
Leds_Loop:      Movb #$FF,1,X+                      ; Borrar elemento de array
                Dbne A,Leds_Loop                    ; A--, Si A!=0 seguir loop
                Bclr Banderas_1,ArrayOK             ; Sino, borrar ArrayOK
                Clr Cont_TCL                        ; Volver a primera posicion
Borrar_Num_FIN: Rts

;*******************************************************************************
;                               TAREA CONVERSION
;*******************************************************************************
Conversion:
                Ldaa BIN1                           ; Convertir BIN1
                Jsr Bin_BCD_MuxP                    ; Obtener BCD
                Movb BCD,BCD1                       ; Pasarlo a BCD_7Seg
                Ldaa BIN2                           ; Convertir BIN2
                Jsr Bin_BCD_MuxP                    ; Obtener BCD
                Movb BCD,BCD2                       ; Pasarlo a BCD_7Seg
                Jsr BCD_7Seg                        ; Pasar a nibbles 7Seg
                Rts

;*******************************************************************************
;                               TAREA BIN_BCD_MUXP
;*******************************************************************************
Bin_BCD_MuxP:
                Clr BCD                             ; Evitar basura en BCD
                Movb #7,Cont_BCD                    ; Cargar 7 checks
Bin_BCD_MuxP_Loop:
                Lsla                                ; Rotar segun XS3
                Rol BCD
                Ldab BCD
                Andb #$0F
                Cmpb #$05                           ; Revisar nibble inferior
                Blo Bin_BCD_MuxP_Nib2               ; Si es menor a 5, seguir
                Ldab BCD
                Addb #3
                Stab BCD                            ; Sino, sumarle 3
Bin_BCD_MuxP_Nib2:
                Ldab BCD
                Andb #$F0
                Cmpb #$50                           ; Revisar nibble superior
                Blo Bin_BCD_MuxP_ChkFin             ; Si es menor a 5, seguir
                Ldab BCD
                Addb #30
                Stab BCD                            ; Sino, sumarle 3
Bin_BCD_MuxP_ChkFin:
                Dec Cont_BCD                        ; Ir a siguiente iteracion
                Bne Bin_BCD_MuxP_Loop               ; Si es 0, no seguir
                Lsla                                ; Ultima rotacion
                Rol BCD                             ; Sin revisar nibbles
Bin_BCD_MuxP_Fin:
                Rts

;*******************************************************************************
;                               TAREA BCD-7SEG
;*******************************************************************************
BCD_7Seg:
                Ldx #Segment                        ; Apuntar a tabla Segment
                Ldaa BCD1                           ; Cargar BCD inferior
                Tab                                 ; B<-A
                Andb #$0F                           ; Obtener nibble bajo
                Lsra
                Lsra
                Lsra
                Lsra                                ; Obtener nibble alto
                Movb B,X,DSP4                       ; Codificar nibble bajo
                Movb A,X,DSP3                       ; Codificar nibble alto
                Ldaa BCD2                           ; Cargar BCD inferior
                Tab                                 ; B<-A
                Andb #$0F                           ; Obtener nibble bajo
                Lsra
                Lsra
                Lsra
                Lsra                                ; Obtener nibble alto
                Movb B,X,DSP2                       ; Codificar nibble bajo
                Movb A,X,DSP1                       ; Codificar nibble alto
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
