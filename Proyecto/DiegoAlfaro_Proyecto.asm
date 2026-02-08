;*******************************************************************************
;                              PROGRAMA PROYECTO
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 5/12/2025
;               Programa: Velodromo 623
;
;  Descripcion: Programa para la tarjeta Dragon12 que da el funcionamiento
;               de un sistema para el despliegue de informacion en un
;               velodromo para entrenamiento de ciclistas. Por medio de un
;               RTOS controlado por un despachador de tareas y tareas hechas
;               a base de maquinas de estado, se genera la interfaz de dicho
;               sistema y se permite la interaccion con este por medio de los
;               botones y el teclado matricial. Se emplean las pantallas y
;               LEDs como fuentes de informacion hacia el usuario.
;               Se poseen 4 modos de operacion:
;                       - Espera : Espera a un cambio de modo (por defecto).
;                       - Configurar: Configurar cantidad de vueltas de ciclo.
;                       - Correr: Ejecutar un ciclo de entrenamiento.
;                       - Resumen: Mostrar resultados de ciclo de entrenamiento.
;
;  Tareas utilizadas:
;       - Tarea_Modo_Espera
;       - Tarea_Modo_Configurar
;       - Tarea_Modo_Correr
;       - Tarea_Modo_Resumen
;       - Tarea_Brillo
;       - Tarea_Teclado
;       - Tarea_Led_Testigo
;       - LeerPB1
;       - LeerPB2
;       - PantallaMUX
;       - Tarea_LCD
;       - Tarea_SendLCD
;       - Tarea_Decre_TablaTimers
;
;  Subrutinas utilizadas:
;       - BCD_BIN
;       - Calcula
;       - Bin_BCD_MuxP
;       - BCD_7Seg
;       - Borrar_Num_Array
;       - Leer_Teclado
;       - Decre_Timers
;       - Decre_Timers_BaseT
;
;  Subrutina de atencion a interrupcion:
;       - Maquina_Tiempos
;
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 INICIALIZACION DE VECTOR DE INTERRUPCION
;*******************************************************************************
                                Org $3E4A
                                dw Maquina_Tiempos

;*******************************************************************************
;                       DEFINICION DE VALORES
;*******************************************************************************

;======================== VALORES DE TAREA TECLADO =============================
tSuprRebTCL:    EQU 10     ; Cantidad de ms de supresion de rebote en TCL

;======================== VALORES DE TAREA PANTALLAMUX =========================
tTimerDigito:   EQU 2      ; Valor de slot time de digito en ms
MaxCountTicks:  EQU 100    ; Cantidad maxima de ticks
OFF:            EQU $BB    ; Offset para valor de apagado en tabla Segment
GUIONES:        EQU $AA    ; Offset para valor de guiones en tabla Segment
DIG1:           EQU $01    ; Mascara para multiplexar DISP1
DIG2:           EQU $02    ; Mascara para multiplexar DISP2
DIG3:           EQU $04    ; Mascara para multiplexar DISP3
DIG4:           EQU $08    ; Mascara para multiplexar DISP4

;======================== VALORES DE TAREA LCD =================================
tTimer2mS:      EQU 3      ; Valor de timer en escala de ms
tTimer260uS:    EQU 13     ; Valor de timer en escala 20 us
tTimer40uS:     EQU 2      ; Valor de timer en escala 20 us
EOB:            EQU $FF    ; Indicador de fin de mensaje
Clear_LCD:      EQU $01    ; Byte para limpiar pantalla LCD
ADD_L1:         EQU $80    ; Direccion de linea 1 en memoria del LCD
ADD_L2:         EQU $C0    ; Direccion de linea 2 en memoria del LCD

;======================== VALORES DE TAREA LEER PB1 ============================
PortPB:         EQU PTIH   ; Puerto para PB
tSupRebPB1:     EQU 10     ; Cantidad de ms de supresion de rebote en PB
tShortP1:       EQU 25     ; Cantidad de 10ms para considerar SHP
tLongP1:        EQU 2      ; Cantidad de segundos para considerar LP
MaskPB1:        EQU $08    ; Mascara a boton PH3

;======================== VALORES DE TAREA LEER PB2 ============================
tSupRebPB2:     EQU 10     ; Cantidad de ms de supresion de rebote en PB
tShortP2:       EQU 25     ; Cantidad de 10ms para considerar SHP
tLongP2:        EQU 2      ; Cantidad de segundos para considerar LP
MaskPB2:        EQU $01    ; Mascara a boton PH0

;======================== VALORES DE TAREA CONFIGURAR ==========================
FuncConfigurar: EQU $20    ; Bit de Funcion para modo configurar
LDConfigurar:   EQU $02    ; Posicion de LED de modo configurar
MinNumVueltas:  EQU 3      ; Valor de numero de vueltas minimo
MaxNumVueltas:  EQU 20     ; Valor de numero de vueltas maximo

;======================== VALORES DE TAREA ESPERA ==============================
FuncEspera:     EQU $10    ; Bit de Funcion para modo espera
LDEspera:       EQU $01    ; Posicion de LED de modo espera

;======================== VALORES DE TAREA CORRER ==============================
FuncCorrer:     EQU $40    ; Bit de Funcion para modo correr
LDCorrer:       EQU $04    ; Posicion de LED de modo correr
tTimerCal:      EQU 100    ; Valor por defecto de timer de calcula (x100 ms)
tTimerError:    EQU 30     ; Valor por defecto de timer de error (x100 ms)
DeltaS:         EQU 50     ; Distancia entre sensores S1 y S2 (metros)
DeltaM:         EQU 150    ; Distancia entre S2 e inicio de mensaje (metros)
DeltaP:         EQU 250    ; Distancia entre S2 y pantalla (metros)
PortRele:       EQU PORTE  ; Puerto conectado a rele en la Dragon12
Rele:           EQU $04    ; Pin de PortRele que conecta al rele en la Dragon12
VMin:           EQU 35     ; Valor minimo de velocidad permitida
VMax:           EQU 90     ; Valor maximo de velocidad permitida

;======================== VALORES DE TAREA RESUMEN =============================
FuncResumen:    EQU $80    ; Bit de Funcion para modo resumen
LDResumen:      EQU $08    ; Posicion de LED de modo resumen

;======================== VALORES DE TAREA BRILLO ==============================
tTimerBrillo:   EQU 4      ; Valor por defecto de timer para brillo (x100 ms)
MaskSCF:        EQU $80    ; Mascara para bandera SCF de convertidor ATD

;======================== VALORES DE TAREA LED TESTIGO =========================
LD_Red:         EQU $10    ; Mascara con posicion de pin para LED rojo
LD_Green:       EQU $20    ; Mascara con posicion de pin para LED verde
LD_Blue:        EQU $40    ; Mascara con posicion de pin para LED azul
tTimerLDTst:    EQU 5      ; Tiempo de parpadeo de LED testigo en segundos

;======================== VALORES DE BANDERAS ==================================
ShortP1:        EQU $01    ; Bandera para indicar un ShortP
LongP1:         EQU $02    ; Bandera para indicar un LongP
ShortP2:        EQU $04    ; Bandera para indicar un ShortP
LongP2:         EQU $08    ; Bandera para indicar un LongP
ArrayOK:        EQU $10    ; Bandera para indicar un array ingresado con enter

RS:             EQU $01    ; Indica valor RS para SendLCD
LCD_Ok:         EQU $02    ; Indica si hay que enviar un mensaje al LCD (0)
FinSendLCD:     EQU $04    ; Indica si se termino de enviar un byte al LCD
Second_Line:    EQU $08    ; Indica si se procesa la segunda linea de mensaje

;======================== VALORES DATOS GENERALES ==============================
Recarga_TC:     EQU 30     ; 30 cuentas para lograr T_MC = 50 kHz


;*******************************************************************************
;                       DEFINICION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************

;======================== ESTRUCTURAS DE TAREA TECLADO =========================
                                ORG $1000
MAX_TCL:        db 2       ; Cantidad maxima de teclas a aceptar
Tecla:          ds 1       ; Tecla detectada por Leer_Teclado
Tecla_IN:       ds 1       ; Temporal para guardar tecla ingresada
Cont_TCL:       ds 1       ; Contador de teclas ingresadas en Num_Array
Patron:         ds 1       ; Patron de barrido de teclado matricial
Funcion:        ds 1       ; Patron indicante de tecla de funcion presionada
Est_Pres_TCL:   ds 2       ; Vector de estado presente de TCL

                                ORG $1010
Num_Array:      ds 1       ; Array de numeros ingresados por teclado matricial

;======================== ESTRUCTURAS DE TAREA PANTALLAMUX =====================
                                ORG $1020
EstPres_PantallaMUX:
                ds 2       ; Estado de maquina PantallaMUX
Dsp1:           ds 1       ; Valor a escribir a DISP1
Dsp2:           ds 1       ; Valor a escribir a DISP2
Dsp3:           ds 1       ; Valor a escribir a DISP3
Dsp4:           ds 1       ; Valor a escribir a DISP4
LEDS:           ds 1       ; Valor a escribir a LEDs
Cont_Dig:       ds 1       ; Contador de pantalla a multiplexar
Brillo:         ds 1       ; Brillo de pantallas

;======================== ESTRUCTURAS DE TAREA CONVERSION ======================
BCD:            ds 1       ; Resultado de conversion BCD de binarios
Cont_BCD:       ds 1       ; Contador de desplazamiento para algoritmo XS3
BCD1:           ds 1       ; Parte alta de BCD a mostrar en display
BCD2:           ds 1       ; Parte baja de BCD a mostrar en display

;======================== ESTRUCTURAS DE TAREA LCD =============================
; Secuencia de comandos de configuracion LCD
IniDSP:         db $28,$28,$06,$0C,EOB
Punt_LCD:       ds 2       ; Puntero a mensaje a enviar al LCD
CharLCD:        ds 1       ; Byte a enviar al LCD
Msg_L1:         ds 2       ; Puntero al mensaje de la línea 1 del LCD
Msg_L2:         ds 2       ; Puntero al mensaje de la línea 2 del LCD
EstPres_SendLCD:
                ds 2       ; Estado de maquina SendLCD
EstPres_TareaLCD:
                ds 2       ; Estado de maquina Tarea_LCD

;======================== ESTRUCTURAS DE TAREA LEER PB1 ========================
EstPres_LeerPB1:
                ds 2       ; Estado de maquina LeerPB1

;======================== ESTRUCTURAS DE TAREA LEER PB2 ========================
EstPres_LeerPB2:
                ds 2       ; Estado de maquina LeerPB2

;======================== ESTRUCTURAS DE TAREA CONFIGURAR ======================
Est_Pres_TConfig:
                ds 2       ; Estado de maquina Tarea_Modo_Configurar
ValorNumVueltas:
                ds 1       ; Valor de vueltas ingresadas
NumVueltas:     ds 1       ; Valor de vueltas guardadas

;======================== ESTRUCTURAS DE TAREA CORRER ==========================
Est_Pres_TCorrer:
                ds 2       ; Estado de maquina Tarea_Modo_Correr
DeltaT:         ds 1       ; Diferencia de tiempo entre S1 y S2 (x100 ms)
Velocidad:      ds 1       ; Velocidad calculada (km/h)
AcumVelocidad:  ds 2       ; Valor acumulado de velocidades de ciclo (km/h)
Vueltas:        ds 1       ; Cantidad de vueltas realizadas en ciclo

;======================== ESTRUCTURAS DE TAREA BRILLO ==========================
Est_Pres_TBrillo:
                ds 2       ; Estado de maquina Tarea_Brillo

;======================== ESTRUCTURAS DE TAREA LED TESTIGO =====================
Est_Pres_TLedTestigo:
                ds 2       ; Estado de maquina Tarea_Led_Testigo

;================================ BANDERAS =====================================
                                ORG $1070
Banderas_1:     ds 1       ; Variable con banderas de uso de programa
Banderas_2:     ds 1       ; Variable con banderas de uso de programa

;======================== ESTRUCTURAS DE DATOS GENERALES =======================
                                ORG $1080

;===============================================================================
;                                  TABLAS
;===============================================================================

;============================== TABLA SEGMENT ==================================
                                ORG $1100
Segment:        ; Valores para mostrar digitos en displays de 7 segmentos
                db $3F,$06,$5B,$4F,$66,$6D,$7D,$07,$7F,$6F,$40,$00

;============================== TABLA TECLAS ===================================
                                ORG $1110
Teclas:         ; Tabla con teclas permitidas (sin las de funcion)
                db $01,$02,$03
                db $04,$05,$06
                db $07,$08,$09
                db $0B,$00,$0E

;============================== TABLA MENSAJES =================================
                                ORG $1200
; En adelante se muestran los mensajes con nombres indicativos de su uso.
Mensaje_Modo_Espera_L1:
                FCC "*VELODROMO  623*"
                db EOB
Mensaje_Modo_Espera_L2:
                FCC "**MODO  ESPERA**"
                db EOB

Mensaje_Modo_Configurar_L1:
                FCC "MODO  CONFIGURAR"
                db EOB
Mensaje_Modo_Configurar_L2:
                FCC "*  NUM VUELTAS *"
                db EOB

Mensaje_Esperando_Inicio_L1:
                FCC "* MODO  CORRER *"
                db EOB
Mensaje_Esperando_Inicio_L2:
                FCC "ESPERANDO INICIO"
                db EOB
Mensaje_Esperando_S1_L2:
                FCC "ESPERANDO S1... "
                db EOB
Mensaje_Esperando_S2_L2:
                FCC "ESPERANDO S2... "
                db EOB

Mensaje_TimerPant_L1:
                FCC "**MODO  CORRER**"
                db EOB
Mensaje_TimerPant_L2:
                FCC "TIniP      TFinP"
                db EOB
Mensaje_de_Resultados_L1:
                FCC "* MODO  CORRER *"
                db EOB
Mensaje_de_Resultados_L2:
                FCC "VELOC.   VUELTAS"
                db EOB
Mensaje_de_Alerta_L1:
                FCC "**  VELOCIDAD **"
                db EOB
Mensaje_de_Alerta_L2:
                FCC "*FUERA DE RANGO*"
                db EOB
Mensaje_Fin_de_Ciclo_L1:
                FCC "* MODO  CORRER *"
                db EOB
Mensaje_Fin_de_Ciclo_L2:
                FCC "**FIN DE CICLO***"
                db EOB

Mensaje_Modo_Resumen_L1:
                FCC "  MODO  RESUMEN  "
                db EOB
Mensaje_Modo_Resumen_L2:
                FCC "VUELTAS    VELOC"
                db EOB

;============================== TABLA DE TIMERS ================================
                                ORG $1500
tTimer1mS:      EQU 50     ; Base de tiempo de 1 mS (20 us x 50)
tTimer10mS:     EQU 500    ; Base de tiempo de 10 mS (20 us x 500)
tTimer100mS:    EQU 5000   ; Base de tiempo de 100 mS (20 us x 5000)
tTimer1S:       EQU 50000  ; Base de tiempo de 1 segundo (20 us x 50000)
tTimer20uS:     EQU 1      ; Base de tiempo de 20 us (20 us x 1)

Tabla_Timers_BaseT:
Timer1mS:       ds 2       ; Timer 1 ms con base a tiempo de interrupcion
Timer10mS:      ds 2       ; Timer para generar la base de tiempo 10 mS
Timer100mS:     ds 2       ; Timer para generar la base de tiempo de 100 mS
Timer1S:        ds 2       ; Timer para generar la base de tiempo de 1 Seg
Counter_Ticks:  ds 2       ; Contador de ticks para manejo de brillo
Timer260uS:     ds 2       ; Timer para generar base de 260 us
Timer40uS:      ds 2       ; Timer para generar base de 40 us
Fin_BaseT:      dW $FFFF

Tabla_Timers_Base1mS:
Timer_RebPB1:   ds 1       ; Timer de supresion de rebotes de push-button1
Timer_RebPB2:   ds 1       ; Timer de supresion de rebotes de push-button2
Timer_RebTCL:   ds 1       ; Timer de supresion de rebotes de teclas
TimerDigito:    ds 1       ; Timer para slot time de un digito en mux
Timer2mS:       ds 1       ; Timer para esperar clr de pantalla LCD
Fin_Base1mS:    dB $FF

Tabla_Timers_Base10mS:
Timer_SHP1:     ds 1       ; Timer para determinar short-press1
Timer_SHP2:     ds 1       ; Timer para determinar short-press2
Fin_Base10ms:   dB $FF

Tabla_Timers_Base100mS:
TimerCal:       ds 1       ; Timer para calcular ticks de 100ms desde S1
TimerError:     ds 1       ; Timer para mostrar mensaje de error por 3 segundos
TimerIniPant:   ds 1       ; Timer para tiempo hasta mostrar mensaje en pantalla
TimerFinPant:   ds 1       ; Timer para tiempo hasta quitar mensaje en pantalla
TimerBrillo:    ds 1       ; Timer para separar ciclos de sampling del brillo
Timer_LED_Testigo:
                ds 1       ; Timer de parpadeo de led testigo
Fin_Base100mS:  dB $FF

Tabla_Timers_Base1S:
Timer_LP1:      ds 1       ; Timer para determinar long-press1
Timer_LP2:      ds 1       ; Timer para determinar long-press2
Fin_Base1S:     dB $FF


;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE PERIFERICOS
;===============================================================================
                ; ------------------------- LEDs -------------------------------
                Movb #$FF,DDRB    ; Habilitacion de LEDs
                Bset DDRJ,$02     ; Habilitar terminal comun en puerto J
                Bset PTJ,$02      ; Apagar LEDs

                ; ------------------------- 7 Segmentos ------------------------
                Movb #$FF,DDRP    ; Configurar 7 Segmentos como salidas
                Movb #$0F,PTP     ; Por defecto deshabilitar los 7 Segmentos

                ; ------------------------- Teclado ----------------------------
                Movb #$F0,DDRA    ; Habilitar teclado
                Movb #$01,PUCR    ; Habilitar pull-up resistors

                ; ---------------------------- Rele ----------------------------
                Bset DDRE,Rele    ; Habilitar el puerto del Rele

                ; ----------------------------- ATD ----------------------------
                Movb #$C0,ATD0CTL2     ; Encender y habilitar
                Ldaa #160            ; Generar retardo de 10 uS
                Dbne A,*               ; Esperar retardo
                Movb #$20,ATD0CTL3     ; 4 ciclos de conversión
                Movb #$90,ATD0CTL4     ; 16.14 de PRS

                ; ------------------------- Count-Down -------------------------
                Movb #$E3,MCCTL        ; Configurar module count-down
                Bset MCCTL,$04         ; Hacer enable
                Movw #Recarga_TC,MCCNT ; Colocar valor para 50 kHz en contadorT

;===============================================================================
;                      INICIALIZACION DE ESTRUCTURAS DE DATOS
;===============================================================================
                ; ------------------------ Timers BaseT ------------------------
                Movw #tTimer1mS,Timer1mS
                Movw #tTimer10mS,Timer10mS
                Movw #tTimer100mS,Timer100mS
                Movw #tTimer1S,Timer1S
                Movw #$0000,Counter_Ticks
                Movw #$0000,Timer260uS
                Movw #$0000,Timer40uS

                ; --------------------- Contadores/Timers  ---------------------
                Clr TimerDigito
                Clr Timer_RebPB1
                Clr Timer_RebPB2
                Clr Timer_RebTCL
                Clr Timer_SHP1
                Clr Timer_SHP2
                Clr Timer2mS
                Clr Timer_LED_Testigo
                Clr Timer_LP1
                Clr Timer_LP2
                Clr TimerBrillo
                Clr TimerIniPant
                Clr TimerFinPant
                Clr TimerCal
                Clr TimerError

                ; -------------------- Variables generales ---------------------
                Movb #$EF,Funcion               ; Iniciar en modo Espera
                Clr Cont_TCL                    ; Borrar contador de teclas
                Movb #MinNumVueltas,NumVueltas  ; Iniciar con vueltas minimas
                Clr Vueltas                     ; Iniciar sin vueltas hechas
                Clr Velocidad                   ; Iniciar con velocidad en 0
                Movw #0000,AcumVelocidad      ; Iniciar sin velociadad acum

                ; -------------------------- Banderas --------------------------
                Clr Banderas_1
                Clr Banderas_2

                ; ------------------ Habilitar interrupciones ------------------
                Cli

                ; ------------------- Colocar puntero de pila ------------------
                Lds #$3BFF

;===============================================================================
;                      INICIALIZACION DE MAQUINAS DE ESTADO
;===============================================================================
                Movw #TareaLCD_Est1,EstPres_TareaLCD
                Movw #SendLCD_Est1,EstPres_SendLCD
                Movw #LED_Testigo_Est1,Est_Pres_TLedTestigo
                Movw #PantallaMUX_Est1,EstPres_PantallaMUX
                Movw #LeerPB1_Est1,EstPres_LeerPB1
                Movw #LeerPB2_Est1,EstPres_LeerPB2
                Movw #Teclado_Est1,Est_Pres_TCL
                Movw #TareaBrillo_Est1,Est_Pres_TBrillo
                Movw #Modo_Configurar_Est1,Est_Pres_TConfig

;===============================================================================
;                           INICIALIZACION DE LA PANTALLA LCD
;===============================================================================
                Movw #tTimer260uS,Timer260uS        ; Cargar Timers
                Movw #tTimer40uS,Timer40uS          ; Cargar Timers
                Movb #$3F,DDRK                      ; Habilitar pines de LCD
                Movw #IniDSP,Punt_LCD               ; Cargar bytes de config
                Bclr Banderas_2,RS                  ; Son comandos RS<-0
                Bclr Banderas_2,Second_Line         ; Solo una linea
                Movw #Mensaje_Modo_Espera_L1,Msg_L1 ; Preparar mensaje inicial
                Movw #Mensaje_Modo_Espera_L2,Msg_L2 ; Preparar mensaje inicial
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
                Jsr PantallaMUX
                Jsr LeerPB1
                Jsr LeerPB2
                Jsr Tarea_Teclado
                Jsr Tarea_Brillo
                Jsr Tarea_Modo_Espera
                Jsr Tarea_Modo_Configurar
                Jsr Tarea_Modo_Correr
                Jsr Tarea_Modo_Resumen
                Bra Despachador_Tareas

;*******************************************************************************
;                               TAREA MODO ESPERA
;       El modo espera cumple la función de ser el modo por defecto al iniciar
;       el sistema y no realizar ninguna acción más que desplegar el mensaje de
;       espera en la pantalla LCD.
;*******************************************************************************
Tarea_Modo_Espera:
                Brset Funcion,FuncEspera,Tarea_Modo_Espera_Fin
                Movw #Mensaje_Modo_Espera_L1,Msg_L1     ; Configurar LCD con
                Movw #Mensaje_Modo_Espera_L2,Msg_L2     ; mensaje de espera
                Bclr Banderas_2,LCD_Ok                  ; Enviar mensaje
                Movb #OFF,BCD1
                Movb #OFF,BCD2                          ; Apagar 7 segmentos
                Jsr BCD_7Seg
                Movb #LDEspera,LEDS
                Movb #$FF,Funcion
Tarea_Modo_Espera_Fin:
                Rts

;*******************************************************************************
;                               TAREA CONFIGURAR
;       El modo configurar se encarga de dar la interfaz para permitir que el
;       usuario configure cuantas vueltas se hacen por ciclo.
;*******************************************************************************
Tarea_Modo_Configurar:  ; Verificar si se selecciono el modo
                Brclr Funcion,FuncConfigurar,Tarea_Modo_Configurar_Escogida
                Movw #Modo_Configurar_Est1,Est_Pres_TConfig
                Bra Tarea_Modo_Configurar_Fin
Tarea_Modo_Configurar_Escogida:
                Movb #LDConfigurar,LEDS         ; Encender LED de modo
                Ldx Est_Pres_TConfig
                Jsr 0,X
Tarea_Modo_Configurar_Fin:
                Rts

;============================== CONFIGURAR ESTADO 1 ============================
Modo_Configurar_Est1:
                Movw #Mensaje_Modo_Configurar_L1,Msg_L1
                Movw #Mensaje_Modo_Configurar_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok          ; Mostrar menu de config
                Ldaa NumVueltas
                Jsr Bin_BCD_MuxP
                Movb BCD,BCD1
                Movb #OFF,BCD2
                Jsr BCD_7Seg                    ; Mostrar NumVueltas actual
                Jsr Borrar_Num_Array            ; Borrar arrays previos
                Movw #Modo_Configurar_Est2,Est_Pres_TConfig
Modo_Configurar_Est1_Fin:
                Rts

;============================== CONFIGURAR ESTADO 2 ============================
Modo_Configurar_Est2:
                Brclr Banderas_1,ArrayOK,Modo_Configurar_Est2_Fin
                Jsr BCD_BIN                     ; Obtener binario de array
                Ldaa ValorNumVueltas            ; Verificar si es valido
                Cmpa #MinNumVueltas
                Blo Modo_Configurar_Est2_Borrar ; No es valido borrar
                Cmpa #MaxNumVueltas
                Bhi Modo_Configurar_Est2_Borrar ; No es valido borrar
                Jsr Bin_BCD_MuxP                ; Es valido, se va a mostrar
                Movb BCD,BCD1
                Movb #OFF,BCD2
                Jsr BCD_7Seg                    ; Mostrar nuevo valor
                Movb ValorNumVueltas,NumVueltas ; Guardarlo globalmente
Modo_Configurar_Est2_Borrar:
                Jsr Borrar_Num_Array            ; Borrar array
Modo_Configurar_Est2_Fin:
                Rts
;*******************************************************************************
;                               TAREA MODO CORRER
;       Esta es la tarea principal para controlar la logica de la aplicación del
;       Velodromo. Se encarga de gestionar las vueltas al sensar el inicio de un
;       ciclo, y la pasada de un ciclista por los sensores S1 y S2.
;*******************************************************************************
Tarea_Modo_Correr:
                Brclr Funcion,FuncCorrer,Tarea_Modo_Correr_Escogida
                Movw #Modo_Correr_Est1,Est_Pres_TCorrer
                Bra Tarea_Modo_Correr_Fin
Tarea_Modo_Correr_Escogida:
                Ldx Est_Pres_TCorrer                ; Cargar estado presente
                Jsr 0,X
Tarea_Modo_Correr_Fin:
                Rts

;============================== CORRER ESTADO 1 ================================
Modo_Correr_Est1:
                Bclr Banderas_1,LongP2
                Movb #LDCorrer,LEDS                 ; Activar LED modo correr
                Movw #Mensaje_Esperando_Inicio_L1,Msg_L1
                Movw #Mensaje_Esperando_Inicio_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Mostrar esperar inicio
                Movb #OFF,BCD1
                Movb #OFF,BCD2
                Jsr BCD_7Seg                        ; Apagar 7 segmentos
                Movw #Modo_Correr_Est2,Est_Pres_TCorrer
Modo_Correr_Est1_Fin:
                Rts

;============================== CORRER ESTADO 2 ================================
Modo_Correr_Est2:
                Brclr Banderas_1,LongP2,Modo_Correr_Est2_Fin
                Bclr PortRele,Rele                  ; Apagar rele
                Clr DeltaT                          ; Borrar variables de correr
                Clr Velocidad
                Movw #0000,AcumVelocidad
                Clr Vueltas
                Bclr Banderas_1,ShortP2             ; Evitar S2 pasados
                Movw #Modo_Correr_Est3,Est_Pres_TCorrer
Modo_Correr_Est2_Fin:
                Rts

;============================== CORRER ESTADO 3 ================================
Modo_Correr_Est3:
                Movw #Mensaje_Esperando_S1_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok             ; Editar mensaje a S1
                Movb #OFF,BCD1
                Movb #OFF,BCD2
                Jsr BCD_7Seg                       ; Apagar 7 segmentos
                Movw #Modo_Correr_Est4,Est_Pres_TCorrer
Modo_Correr_Est3_Fin:
                Rts

;============================== CORRER ESTADO 4 ================================
Modo_Correr_Est4:
                Brclr Banderas_1,ShortP1,Modo_Correr_Est4_Fin
                Movb #tTimerCal,TimerCal            ; Cargar timer de calculo
                Bclr Banderas_1,ShortP1             ; Quitar S1
                Movw #Mensaje_Esperando_S2_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Editar mensaje a S2
                Movw #Modo_Correr_Est5,Est_Pres_TCorrer
Modo_Correr_Est4_Fin:
                Rts

;============================== CORRER ESTADO 5 ================================
Modo_Correr_Est5:
                Brset Banderas_1,ShortP2,Modo_Correr_Est5_Continuar
                Rts                                 ; Se ocupa por long branch
Modo_Correr_Est5_Continuar:
                Bclr Banderas_1,ShortP2
                Jsr Calcula                         ; Calcular velocidad
                Ldaa Velocidad
                Cmpa #VMin
                Blo Modo_Correr_Est5_Invalida       ; Verificar si es valida
                Cmpa #Vmax
                Bhi Modo_Correr_Est5_Invalida       ; Verificar si es valida
                Movw #Mensaje_TimerPant_L1,Msg_L1
                Movw #Mensaje_TimerPant_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Enviar mensaje de TimerPant
                Clra
                Ldab TimerIniPant
                Ldx #10
                Idiv                                ; Obtener IniPant [segundos]
                XGDX
                Tba
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD2
                Clra
                Ldab TimerFinPant
                Ldx #10
                Idiv                                ; Obtener IniPant [segundos]
                XGDX
                Tba
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD1
                Jsr BCD_7Seg                        ; Mostrar timers en 7 seg
                Movw #Modo_Correr_Est6,Est_Pres_TCorrer
                Rts
Modo_Correr_Est5_Invalida:                          ; No era valido
                Movw #Mensaje_de_Alerta_L1,Msg_L1
                Movw #Mensaje_de_Alerta_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Mostrar msg de error
                Ldaa Velocidad
                Cmpa #99                            ; Ver si se puede mostrar v
                Bhi Modo_Correr_Est5_Invalida_Mas_99
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD1                       ; Mostrar velocidad lenta
                Movb #OFF,BCD2
                Bra Modo_Correr_Est5_Invalida_Fin
Modo_Correr_Est5_Invalida_Mas_99:
                Movb #GUIONES,BCD1                  ; Si no, se ponen guiones
                Movb #GUIONES,BCD2
Modo_Correr_Est5_Invalida_Fin:
                Jsr BCD_7Seg
                Clr TimerIniPant
                Clr TimerFinPant
                Movb #tTimerError,TimerError        ; Cargar timer de error
                Movw #Modo_Correr_Est7,Est_Pres_TCorrer
                Rts

;============================== CORRER ESTADO 6 ================================
Modo_Correr_Est6:
                Tst TimerIniPant
                Bne Modo_Correr_Est6_Fin            ; Esperar fin de IniPant
                Inc Vueltas
                Ldx AcumVelocidad
                Ldab Velocidad
                Abx
                Stx AcumVelocidad                   ; Actualizar acum velocidad
                Ldaa Velocidad
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD2
                Ldaa Vueltas
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD1
                Jsr BCD_7Seg                        ; Mostrar velocidad, vueltas
                Movw #Mensaje_de_Resultados_L1,Msg_L1
                Movw #Mensaje_de_Resultados_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Mostrar mensaje de results
                Movw #Modo_Correr_Est8,Est_Pres_TCorrer
Modo_Correr_Est6_Fin:
                Rts

;============================== CORRER ESTADO 7 ================================
Modo_Correr_Est7:
                Tst TimerError                      ; Esperar timer de error
                Bne Modo_Correr_Est7_Fin
                Movw #Modo_Correr_Est3,Est_Pres_TCorrer ; Volver a vueltas
Modo_Correr_Est7_Fin:
                Rts

;============================== CORRER ESTADO 8 ================================
Modo_Correr_Est8:
                Tst TimerFinPant
                Bne Modo_Correr_Est8_Fin            ; Esperar fin de FinPant
                Ldaa Vueltas
                Cmpa NumVueltas
                Beq Est8_Completas                  ; Si era ultima vuelta bra
                Movw #Modo_Correr_Est3,Est_Pres_TCorrer ; Sino, ir a siguiente
                Bra Modo_Correr_Est8_Fin
Est8_Completas:
                Bset PortRele,Rele                  ; Era ultima, activar rele
                Bclr Banderas_1,LongP2              ; Borrar S2
                Movw #Mensaje_Fin_de_Ciclo_L1,Msg_L1
                Movw #Mensaje_Fin_de_Ciclo_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok              ; Enviar msg de fin ciclo
                Movw #Modo_Correr_Est2,Est_Pres_TCorrer
Modo_Correr_Est8_Fin:
                Rts

;*******************************************************************************
;                               TAREA MODO RESUMEN
;       Modo en el que se muestran las vueltas y promedio de velocidad obtenido
;       hasta el punto en el que se entra al modo resumen.
;*******************************************************************************
Tarea_Modo_Resumen:
                Brset Funcion,FuncResumen,Tarea_Modo_Resumen_Fin
                Movw #Mensaje_Modo_Resumen_L1,Msg_L1
                Movw #Mensaje_Modo_Resumen_L2,Msg_L2
                Bclr Banderas_2,LCD_Ok          ; Enviar mensaje de resumen
                Ldab Vueltas                    ; Mostrar vueltas
                Tbeq B,Tarea_Modo_Resumen_Div_0 ; Evitar div por 0
                Clra
                XGDX
                Ldd AcumVelocidad
                Idiv                            ; Obtener promedio de velocidad
                XGDX
Tarea_Modo_Resumen_Div_0:
                Tba
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD1
                Ldaa Vueltas
                Jsr BIN_BCD_MUXP
                Movb BCD,BCD2
                Jsr BCD_7Seg                    ; Mostrar en 7 segmentos
                Movb #LDResumen,LEDS
                Movb #$FF,Funcion               ; Apagar funcion
Tarea_Modo_Resumen_Fin:
                Rts

;*******************************************************************************
;                               TAREA BRILLO
;       Tarea encargada de leer el valor del potenciómetro por medio del
;       convertidor analógico-digital y usar su valor para determinar el brillo
;       de las pantallas de 7 segmentos y los LEDs
;*******************************************************************************
Tarea_Brillo:   Ldx Est_Pres_TBrillo                ; Cargar estado presente
                Jsr 0,X                             ; Llamar estado presente
Tarea_Brillo_Fin:
                Rts

;=========================== BRILLO ESTADO 1 ===================================
TareaBrillo_Est1:
                Movb #tTimerBrillo,TimerBrillo
                Movw #TareaBrillo_Est2,Est_Pres_TBrillo
TareaBrillo_Est1_Fin:
                Rts

;=========================== BRILLO ESTADO 2 ===================================
TareaBrillo_Est2:
                Tst TimerBrillo                     ; Esperar a fin de timer
                Bne TareaBrillo_Est2_Fin
                Movb #$87,ATD0CTL5                  ; Iniciar ciclo ATD
                Movw #TareaBrillo_Est3,Est_Pres_TBrillo
TareaBrillo_Est2_Fin:
                Rts

;=========================== BRILLO ESTADO 3 ===================================
TareaBrillo_Est3:
                ; Esperar a fin conversion
                Brclr ATD0STAT0,MaskSCF,TareaBrillo_Est3_Fin
                Ldd ADR00H                          ; Obtener valores de ATD
                Addd ADR01H
                Addd ADR02H
                Addd ADR03H
                Lsrd
                Lsrd                                ; Calcular promedio

                ; Se usa una regresion lineal para asignarle valor
                ; entre 0 y 100
                ; y = 20x/51
                Ldaa #20
                Mul
                Ldx #51
                Idiv
                XGDX

                Stab Brillo
                Movw #TareaBrillo_Est1,Est_Pres_TBrillo
TareaBrillo_Est3_Fin:
                Rts


;*******************************************************************************
;                               TAREA TECLADO
;       Tarea encargada de gestionar el uso del teclado matricial..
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
;                               TAREA LED TESTIGO
;       Tarea encargada de controlare el LED testigo, el cual se utiliza para
;       indicar que el programa está ejecutándose exitosamente. Se encienden de
;       forma alternante el LED rojo, LED verde y LED azul para indicar su
;       funcionamiento.
;*******************************************************************************
Tarea_Led_Testigo:
                Ldx Est_Pres_TLedTestigo             ; Cargar estado presente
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
                Movw #LED_Testigo_Est2,Est_Pres_TLedTestigo
LED_Testigo_Est1_Fin:
                Rts
;=========================== LED TESTIGO ESTADO 2 ==============================
LED_Testigo_Est2:
                Tst Timer_LED_Testigo
                Bne LED_Testigo_Est2_Fin             ; Si timer!=0 rts
                Movb #tTimerLDTst,Timer_LED_Testigo  ; Cargar timer de LED
                Bclr PTP,$F0                         ; Apagar todos los LEDs
                Bset PTP,LD_Green                    ; Encender LED verde
                Movw #LED_Testigo_Est3,Est_Pres_TLedTestigo
LED_Testigo_Est2_Fin:
                Rts
;=========================== LED TESTIGO ESTADO 3 ==============================
LED_Testigo_Est3:
                Tst Timer_LED_Testigo
                Bne LED_Testigo_Est3_Fin             ; Si timer!=0 rts
                Movb #tTimerLDTst,Timer_LED_Testigo  ; Cargar timer de LED
                Bclr PTP,$F0                         ; Apagar todos los LEDs
                Bset PTP,LD_Blue                     ; Encender LED azul
                Movw #LED_Testigo_Est1,Est_Pres_TLedTestigo
LED_Testigo_Est3_Fin:
                Rts

;*******************************************************************************
;                               TAREA LEER_PB1
;       Tarea para manejar el uso del boton en MaskPB1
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
;                               TAREA LEER_PB2
;       Tarea para manejar el uso del boton en MaskPB2
;*******************************************************************************
LeerPB2:
                Ldx EstPres_LeerPB2         ; Cargar vector de estado presente
                Jsr 0,X                     ; Llamar estado actual
FinTareaPB2:    Rts

;=========================== LEER PB2 ESTADO 1 =================================
LeerPB2_Est1:   Brset PortPB,MaskPB2,LeerPB2_Est1_Fin ; Boton no presionado? rts
                Movb #tSupRebPB2,Timer_RebPB2        ; Cargar timer de rebote
                Movb #tShortP2,Timer_SHP2            ; Cargar timer de SHP
                Movb #tLongP2,Timer_LP2              ; Cargar timer de LP
                Movw #LeerPB2_Est2,EstPres_LeerPB2   ; Pasar a estado 2
LeerPB2_Est1_Fin:
                Rts
;=========================== LEER PB2 ESTADO 2 =================================
LeerPB2_Est2:   Tst Timer_RebPB2
                Bne LeerPB2_Est2_Fin                 ; Si timer rebotes !=0 rts
                Brclr PortPB,MaskPB2,LeerPB2_T_2_3   ; Si sigue presionado->Est3
                Movw #LeerPB2_Est1,EstPres_LeerPB2   ; Sino, era ruido, ->Est1
                Bra LeerPB2_Est2_Fin
LeerPB2_T_2_3:  Movw #LeerPB2_Est3,EstPres_LeerPB2  ; Pasar a estado 3
LeerPB2_Est2_Fin:
                Rts
;=========================== LEER PB2 ESTADO 3 =================================
LeerPB2_Est3:   Tst Timer_SHP2
                Bne LeerPB2_Est3_Fin                ; Si timer SHP !=0 rts
                Brclr PortPB,MaskPB2,LeerPB2_T_3_4  ; Si sigue presionado ->Est4
                Bset Banderas_1,ShortP2             ; Sino es SHP, ShortP<-1
                Movw #LeerPB2_Est1,EstPres_LeerPB2  ; Pasar a estado 1
                Bra LeerPB2_Est3_Fin
LeerPB2_T_3_4:  Movw #LeerPB2_Est4,EstPres_LeerPB2  ; Pasar a estado 4
LeerPB2_Est3_Fin:
                Rts
;=========================== LEER PB2 ESTADO 4 =================================
LeerPB2_Est4:   Tst Timer_LP2
                Beq LeerPB2_Est4_LP                 ; Si termino timer LP=0 br
                Brclr PortPB,MaskPB2,LeerPB2_Est4_Fin ; No ha levantado, rts
                Bset Banderas_1,ShortP2             ; Sino, es SHP, ShortP<-1
                Bra LeerPB2_T_4_1
LeerPB2_Est4_LP:Brclr PortPB,MaskPB2,LeerPB2_Est4_Fin ; Es LP, sigue press
                Bset Banderas_1,LongP2              ; Sino, LongP<-1
LeerPB2_T_4_1:  Movw #LeerPB2_Est1,EstPres_LeerPB2  ; Pasar a estado 1
LeerPB2_Est4_Fin:
                Rts

;*******************************************************************************
;                               TAREA PANTALLAMUX
;       Tarea empleada para realizar función de multiplexar entre las pantallas
;       que comparten el mismo puerto.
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
;       Tarea para manejar el envío de datos a la pantalla LCD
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
;       Tarea para controlar el envío de un byte a la pantalla LCD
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
;                               SUBRUTINA BCD_BIN
;       Subrutina encargada de convertir el arreglo de números ingresados por
;       medio del teclado matricial a binario y guardarlo en ValorNumVueltas
;
;       Parametros de entrada
;               - Num_Array: Dirección de arreglo de números ingresados
;       Parametros de Salida
;               - ValorNumVueltas: Valor binario del arreglo ingresado
;*******************************************************************************
BCD_BIN:        Ldd Num_Array           ; Obtener valor
                Cmpb #$FF
                Bne BCD_BIN_2_Nibble    ; Si no es solo un digito, procesar 2
                Staa ValorNumVueltas    ; Sino solo guardar valor
                Bra BCD_BIN_Fin
BCD_BIN_2_Nibble:
                Stab ValorNumVueltas
                Ldab #10
                Mul                     ; Multiplicar decenas por 10
                Addb ValorNumVueltas    ; Sumar con unidades
                Stab ValorNumVueltas
BCD_BIN_Fin:    Rts

;*******************************************************************************
;                               SUBRUTINA CALCULA
;       Subrutina empleada para calcular la velocidad, tiempo de inicio de
;       pantalla y tiempo de fin de pantalla a partir de la diferencia de
;       tiempo entre S1 y S2.
;
;
;       Parametros de entrada
;               - TimerCal: Timer con cantidad de ticks de 100ms recorridos
;       Parametros de Salida
;               - Velocidad: Valor de velocidad calculado por la subrutina
;               - TimerIniPant: Timer de inicio de pantalla
;               - TimerFinPant: Timer de fin de pantalla
;
;       Formulas:
;               - DeltaT = tTimerCal − TimerCal
;               - Velocidad = (DeltaS · 36) / DeltaT
;               - TimerIniPant = (DeltaM · DeltaT) / DeltaS
;               - TimerFinPant = (DeltaP · DeltaT) / DeltaS
;*******************************************************************************
Calcula:        Ldab #tTimerCal         ; Cargar valor de timer por defecto
                Subb TimerCal           ; En B queda valor en 100 ms
                Stab DeltaT             ; Guardar DeltaT para uso posterior
                Ldx #0
                Abx                     ; X = Delta T
                ; Calcular Velocidad
                Ldaa #DeltaS
                Ldab #36
                Mul                     ; (DeltaS · 36)
                Idiv                    ; (DeltaS · 36) / DeltaT
                XGDX
                Tbeq A,Calcula_Menor_A_256
                Ldab #$FF               ; Evitar valores muy altos con B bajo
Calcula_Menor_A_256:
                Stab Velocidad

                Ldaa DeltaT
                Ldab #DeltaM
                Mul                     ; (DeltaM · DeltaT)
                Ldx #DeltaS
                Idiv                    ; (DeltaM · DeltaT) / DeltaS
                XGDX
                Stab TimerIniPant

                Ldaa DeltaT
                Ldab #DeltaP
                Mul                     ; (DeltaP · DeltaT)
                Ldx #DeltaS
                Idiv                    ; (DeltaP · DeltaT) / DeltaS
                XGDX
                Cmpb #$FF
                Bne Calcula_Evitar_FF
                Ldab #$FE
Calcula_Evitar_FF:
                Stab TimerFinPant

                Rts

;*******************************************************************************
;                               TAREA BIN_BCD_MUXP
;       Subrutina utilizada para convertir un valor binario a su equivalente BCD
;
;       Parametros de entrada
;               - Valor binario: Valor a convertir a BCD
;       Parametros de Salida
;               - BCD: Variable con valor BCD obtenido.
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
;       Subrutina utilizada para convertir un valor en BCD al patrón equivalente
;       que enciende los segmentos de las pantallas de 7 segmento
;       correspondientes.
;
;       Parametros de entrada
;               - BCD1 y BCD2: Valores en BCD a mostrar en los 7 segmentos
;       Parametros de Salida
;               - DSP1, DSP2, DSP3 y DSP4: Variables con patrones a mostrar
;                 en los 7 segmentos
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
;                               SUBRUTINA BORRAR_NUM_ARRAY
;       Subrutina encargada de borrar arreglo de números ingresados por medio
;       del teclado matricial
;
;       Parametros de entrada
;               - MAX_TCL: Cantidad máxima de teclas
;       Parametros de Salida
;               - Arreglo: Se borra el arreglo guardado en memoria
;               - Cont_TCL: Contador de cantidad de teclas,
;               - ArrayOk: Bandera borrada por subrutina, indica arreglo valido.
;*******************************************************************************
Borrar_Num_Array:
                Ldx #Num_Array                      ; X <- Num_Array
                Ldaa MAX_TCL                        ; A <- (MAX_TCL)
Borrar_Array_Loop:
                Movb #$FF,1,X+                      ; Borrar elemento de array
                Dbne A,Borrar_Array_Loop            ; A--, Si A!=0 seguir loop
                Bclr Banderas_1,ArrayOK             ; Sino, borrar ArrayOK
                Clr Cont_TCL                        ; Volver a primera posicion
Borrar_Num_FIN: Rts

;*******************************************************************************
;                               SUBRUTINA LEER TECLADO
;       Subrutina encargada de leer teclado matricial y determinar cual botón
;       está siendo presionado.
;
;       Parametros de entrada
;               - Teclas: Tabla de teclas disponibles en el teclado
;       Parametros de Salida
;               - Tecla: Tecla presionada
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
;                       TAREA DECRE_TABLATIMERS
;       Parte de las rutinas encargadas de actualizar (decrementando) los timers
;       globales de la aplicación para los temas de temporización. Esta, a
;       diferencia de las otras rutinas, es llamada por el despachador.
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
;       Subrutina empleada por la tarea Decre Tabla Timers, la cual se encarga
;       de recorrer una tabla de timers y decrementar cada uno de los timers
;       presentes por uno.
;
;       Parametros de entrada
;               - Puntero a tabla de timers BaseT
;       Parametros de Salida
;               - Valores de tabla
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
;       Subrutina llamada por subrutina de atención a interrupción del sistema.
;       Se encarga de decrementar los timers BaseT
;
;       Parametros de entrada
;               - Puntero a tabla de timers BaseT
;       Parametros de Salida
;               - Valores de tabla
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
;       Subrutina de atencion a interrupcion, maneja la temporizacion.
;*******************************************************************************
Maquina_Tiempos:
                Ldx #Tabla_Timers_BaseT             ; Cargar tabla timers baseT
                Jsr Decre_Timers_BaseT              ; Decrementar timers baseT
                Bset MCFLG,$80                      ; Borrar interrupcion
                RTI                                 ; Retornar
