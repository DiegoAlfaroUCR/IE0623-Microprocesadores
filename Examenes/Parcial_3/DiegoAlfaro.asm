;*******************************************************************************
;                              PROGRAMA EXAMEN PARCIAL 3
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 2/12/2025
;               Programa: Parcial 3
;
;  Descripcion: Programa para la tarjeta Dragon12 que genera una interfaz
;               en la terminal serial y controla la conversion y despliegue de
;               los resultados de un sensor de temperatura en los LEDs
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTORES DE INTERRUPCION
;*******************************************************************************

;*******************************************************************************
;                       DEFINICION DE VALORES
;*******************************************************************************
CR:             EQU $0D         ; Caracter ASCII Carriage Return
LF:             EQU $0A         ; Caracter ASCII Line Feed
NP:             EQU $0C         ; Caracter ASCII New Page
EOM:            EQU $FF         ; Marca de fin de mensaje
i:              EQU $69         ; Caracter ASCII i
p:              EQU $70         ; Caracter ASCII p
f:              EQU $66         ; Caracter ASCII f

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************
                                Org $1000
CntrATD:        ds 1            ; Variable tipo byte que contiene caracter ASCII
Punt_Com:       ds 2            ; Puntero tipo word para transmitir mensaje
EP_TareaCom:    ds 2            ; Variable de Estado tipo word para la TareaCom
EP_LeerATD:     ds 2            ; Variable de Estado tipo word para LeerATD

                                Org $1020
Msg:                            ; Mensaje ASCII a ser enviado al Terminal
                FCC "           UNIVERSIDAD DE COSTA RICA               "
                db CR,LF
                FCC "          Escuela de Ingenieria Electrica          "
                db CR,LF
                FCC "              Microprocesadores                    "
                db CR,LF
                FCC "                    IE0623                         "
                db CR,LF
                FCC "Ingrese una (I) para iniciar o una (P) para parar  "
                db CR,LF
                FCC "Si desea terminar ingrese una (F):   "
                db EOM


;===============================================================================
;                           PROGRAMA PRINCIPAL
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                ; Configurar Interfaz SCI
                Movw #26,SC1BDH         ; Comunicacion a 56700 bps
                Movb #$00,SC1CR1        ; A 8 bits sin paridad
                Movb #$08,SC1CR2        ; Encender transmisor de SCI

                Ldaa SC1SR1
                Movb #$00,SC1DRL

                ; Configurar Puerto LEDs
                Movb #$FF,DDRB          ; Habilitar LEDs
                Clr PORTB               ; Iniciarlos apagados
                Movb #$02,DDRJ          ; Habilitar puerto de GND de LEDs
                Bclr PTJ,$02            ; Colocar GND

                ; Configurar ATD
                Movb #$C0,ATD0CTL2      ; Encender, usar AFFC para borrar flags
                Ldaa #160
Retardo10uS:    Dbne A,Retardo10uS      ; Esperar 10 us a que encienda ATD0
                Movb #$08,ATD0CTL3      ; 1 muestreo por ciclo de conversion
                Movb #$93,ATD0CTL4      ; 8 bits de resolucion, 2 ciclos de clk
                                        ; y PRS = 19 (600 kHz)
;===============================================================================
;                                PROGRAMA PRINCIPAL
;===============================================================================
                ; Colocar PILA considerando el debugger
                Lds #$3BFF

                ; Inicializar variables de estado
                Movw #TareaCom_Est1,EP_TareaCom
                Movw #Tarea_LeerATD_Est1,EP_LeerATD

                ; Borrar CntrATD
                Clr CntrATD

;===============================================================================
;                                Despachador de tareas
;===============================================================================
Despachador:
                Jsr TareaCom
                Jsr Tarea_LeerATD
                Bra Despachador

;*******************************************************************************
;                               Tarea TareaCom
;*******************************************************************************
TareaCom:
                Ldx EP_TareaCom         ; Obtener estado actual
                Jsr 0,X                 ; Llamar estado
                Rts

;=============================== TAREA COM ESTADO 1 ============================
TareaCom_Est1:
                Ldx #Msg                ; Obtener puntero a mensaje
                Stx Punt_Com            ; Guardarlo en Punt_Com
                Ldaa SC1SR1             ; Leer SC1SR1 como condicion de write
                Movb #NP,SC1DRL         ; Enviar un NewPage a la pantalla
                Movw #TareaCom_Est2,EP_TareaCom
                Rts

;=============================== TAREA COM ESTADO 2 ============================
TareaCom_Est2:
                Brclr SC1SR1,#$80,TareaCom_Est2_Fin ; Transmisor disponible?
                Ldaa SC1SR1             ; Leer SC1SR1 como condicion de write
                Ldx Punt_Com            ; Cargar puntero a caracter a enviar
                Ldaa 1,X+               ; Aumentar puntero????
                Cmpa #EOM               ; Comparar con EOM
                Beq TareaCom_Est2_EOM   ; Si es EOM finalizar transmision
                Staa SC1DRL             ; Enviar caracter actual
                Stx Punt_Com            ; Guardar puntero
                Bra TareaCom_Est2_Fin
TareaCom_Est2_EOM:
                Bclr SC1CR2,#$08         ; Apaga transmisor
                Bset SC1CR2,#$04         ; Encender receptor
                Movw #TareaCom_Est3,EP_TareaCom
TareaCom_Est2_Fin:
                Rts

;=============================== TAREA COM ESTADO 3 ============================
TareaCom_Est3:
                Brclr SC1SR1,#$20,TareaCom_Est3_Fin ; RDRE? Si 0 no hay caracter
                Ldaa SC1DRL             ; Cargar caracter recibido
                Cmpa #i                 ; Comparar con i
                Beq TareaCom_Est3_PonerCntr
                Cmpa #p                 ; Comparar con p
                Beq TareaCom_Est3_PonerCntr
                Cmpa #f                 ; Comparar con f
                Bne TareaCom_Est3_Fin   ; Si no es ninguno salir
                Clr CntrATD             ; Es f, borrar CntrATD
                Bra TareaCom_Est3_Fin

TareaCom_Est3_PonerCntr:
                Staa CntrATD            ; Poner caracter en CntrATD
                Bclr SC1CR2,$04         ; Apaga receptor
                Bset SC1CR2,$08         ; Encender transmisor
                Movw #TareaCom_Est1,EP_TareaCom

TareaCom_Est3_Fin:
                Rts

;*******************************************************************************
;                               Tarea Tarea_LeerATD
;*******************************************************************************
Tarea_LeerATD:
                Ldx EP_LeerATD          ; Obtener estado actual
                Jsr 0,X                 ; Llamar estado
                Rts

;=============================== TAREA LeerATD ESTADO 1 =======================
Tarea_LeerATD_Est1:
                Ldaa CntrATD            ; Cargar caracter en contador
                Cmpa #i                 ; Comparar con i
                Beq Tarea_LeerATD_Est1_i
                Cmpa #p                 ; Comparar con p, si es retorna
                Beq Tarea_LeerATD_Est1_Fin
                Clr PORTB               ; No es i ni p, borrar LEDs
                Bra Tarea_LeerATD_Est1_Fin
Tarea_LeerATD_Est1_i:
                Movb #$85,ATD0CTL5      ; Es i, se inicia ciclo de conversion
                Movw #Tarea_LeerATD_Est2,EP_LeerATD
Tarea_LeerATD_Est1_Fin:
                Rts

;=============================== TAREA LeerATD ESTADO 2 =======================
Tarea_LeerATD_Est2:
                Brclr ATD0STAT0,$80,Tarea_LeerATD_Est2_Fin ; Termino conversion?
                Ldaa ADR00H             ; Cargar valor medido
                Lsrd                    ; Dividirlo entre 2
                Stab PORTB              ; Enviarlo a los LEDs
                Movw #Tarea_LeerATD_Est1,EP_LeerATD
Tarea_LeerATD_Est2_Fin:
                Rts
