;*******************************************************************************
;                              PROGRAMA EXAMEN PARCIAL 2
;               V1.0
;               AUTOR: Diego Alfaro Segura
;               Fecha: 8/11/2025
;               Programa: ONDAS
;
;  Descripcion: Programa para la tarjeta Dragon12 que genera, por medio de
;               interrupciones, dos ondas distintas en los LEDs PB7 y PB0,
;               cuyas frecuencias/ciclos de trabajo se cambian segun la presion
;               del boton PH0. El led PB7 alterna los periodos de 1800 ms y
;               250 ms entre su estado alto y bajo segun la presiOn del PH0.
;               En cambio, el led PB0 cambia su frecuencia de parpadeo de 2 Hz
;               a 7 Hz segun la presion del PH0.
;...............................................................................
;*******************************************************************************
#include registers.inc
;*******************************************************************************
;                 RELOCALIZACION DE VECTORES DE INTERRUPCION
;*******************************************************************************
                                Org $3E4C
                dw PORTH_ISR ; Interrupcion de PH0 para cambiar WFLG1

                                Org $3E70
                dw RTI_ISR   ; Interrupcion RTI para controlar el PB0

                                Org $3E60
                dw ECT_ISR   ; Interrupcion ECT para controlar el PB7

;*******************************************************************************
;                       DEFINICION DE VALORES
;*******************************************************************************
tTC7H:          Equ 56250 ; Valor de TC7 para periodo de 1800 ms
tTC7L:          Equ 7812  ; Valor de TC7 para periodo de 250 ms
tCONT_7:        Equ 12    ; Valor de CONT_RTI para frecuencia de 7 Hz
tCONT_2:        Equ 42    ; Valor de CONT_RTI para frecuencia de 2 Hz

;*******************************************************************************
;                       DECLARACION DE LAS ESTRUCTURAS DE DATOS
;*******************************************************************************
WFLG1:          Equ $01   ; Variable tipo bit (dentro de banderas)
WFLG2:          Equ $02   ; Variable tipo bit (dentro de banderas)

                                Org $1000
BANDERAS:       ds 1      ; Variable tipo byte para definir banderas
CONT_RTI:       ds 1      ; Variable tipo byte para conteo de interrupciones RTI

;===============================================================================
;                           PROGRAMA ONDAS
;===============================================================================
                              Org $2000

;===============================================================================
;                           CONFIGURACION DE HARDWARE
;===============================================================================
                Bclr CLKSEL,#$80        ; PLLSEL=0 -> BUS_CLK = OSC_CLK

;================================ KEYWAKEUP H ==================================
                Bset PIEH,$01           ; Habilitar Key-Wakeup de PH0
                Bclr PPSH,$01           ; Configurar para ver flanco decreciente
                Movb #$FF,DDRB          ; Configurar puerto B como salidas
                Clr PORTB               ; Borrar puerto B
                Bset DDRJ,$02           ; Habilitar PTJ.1 como salida
                Bclr PTJ,$02            ; PTJ.1 <- 0 para colocar GND de LEDs
                Movb #$0F,DDRP          ; Habilitar parte baja de PTP
                Movb #$0F,PTP           ; Colocar unos para apagar 7-segmentos

;================================ OUTPUT COMPARE ===============================
                Movb #$80,TIOS          ; Configurar canal 7 de OC
                Movb #$90,TSCR1         ; Encender modulo de timer y TFFCA
                Movb #$0F,TSCR2         ; Encender TCRE y usar prescalador = 128
                Movb #$80,TIE           ; Habilitar interrupci�n de canal 7
                Movw #tTC7L,TC7         ; Cargar TC7 con periodo de 250 ms

;===================================== RTI =====================================
                Movb #$80,CRGINT        ; Habilitar RTI
                Movb #$63,RTICTL        ; Configurar T_RTI = 12 ms

;===============================================================================
;                                PROGRAMA PRINCIPAL
;===============================================================================
                Lds #$3BFF              ; Colocar PILA considerando el debugger
                Cli                     ; Habilitar interrupciones mascarables
                Bclr BANDERAS,WFLG1     ; Borrar WFLG1
                Bclr BANDERAS,WFLG2     ; Borrar WFLG2
                Movb #tCONT_7,CONT_RTI  ; Configurar frecuencia de RTI a 7 Hz
                Bra *                   ; Loop de espera

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A ECT
;*******************************************************************************
ECT_ISR:        Ldd TCNT                ; Borrar bandera de interrupcion
                Brclr BANDERAS,WFLG2,ECT_ISR_FLG2_0 ; Saltar si WFLG2 = 0
                Bclr PORTB,$80          ; Sino, apagar PB7
                Bclr BANDERAS,WFLG2     ; WFLG2 <- 0, siguiente ciclo de OC7
                Bra ECT_ISR_FLG2_1_FLG1 ; Evaluar WFLG1
ECT_ISR_FLG2_0: Bset PORTB,$80          ; Encender PB7
                Bset BANDERAS,WFLG2     ; WFLG2 <- 1, siguiente ciclo de OC7
                Brset BANDERAS,WFLG1,ECT_ISR_FLG2_0_FLG1_1 ; Saltar si WFLG1 = 1
                Movw #tTC7H,TC7         ; Cargar TC7 para periodo de 1800 ms
                Bra ECT_ISR_FIN         ; Fin
ECT_ISR_FLG2_0_FLG1_1:
                Movw #tTC7L,TC7         ; Cargar TC7 para periodo de 250 ms
                Bra ECT_ISR_FIN         ; Fin
ECT_ISR_FLG2_1_FLG1:
                Brclr BANDERAS,WFLG1,ECT_ISR_FLG2_1_FLG1_0 ; Saltar si WFLG1 = 0
                Movw #tTC7H,TC7         ; Cargar TC7 para periodo de 1800 ms
                Bra ECT_ISR_FIN         ; Fin
ECT_ISR_FLG2_1_FLG1_0:
                Movw #tTC7L,TC7         ; Cargar TC7 para periodo de 250 ms
ECT_ISR_FIN:
                RTI                     ; Retornar

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A RTI
;*******************************************************************************
RTI_ISR:        Dec CONT_RTI            ; Decrementar contador RTI
                Bne RTI_ISR_FIN         ; Si no es 0, saltar a Fin
                Brclr BANDERAS,WFLG1,RTI_ISR_FLG1_0 ; Si WFLG1 = 0, saltar
                Movb #tCONT_7,CONT_RTI  ; Sino, cargar frecuencia de 7 Hz
                Bra RTI_ISR_TOGGLE      ; Ir a toggle
RTI_ISR_FLG1_0:
                Movb #tCONT_2,CONT_RTI  ; Cargar frecuencia de 2 Hz
RTI_ISR_TOGGLE: Ldaa PORTB              ; Cargar valor actual de LEDs
                Eora #$01               ; Hacer toggle de PB0
                Staa PORTB              ; Actualizar valor de LEDs
RTI_ISR_FIN:
                Bset CRGFLG,$80         ; Borrar bandera de interrupcion
                RTI                     ; Retornar

;*******************************************************************************
;                       SUBRUTINA DE ATENCION A PORTH_ISR
;*******************************************************************************
PORTH_ISR:      Ldd #13000              ; Cargar retardo de supresion de rebotes
PORTH_ISR_DEC:  Dbne D,PORTH_ISR_DEC    ; Esperar retardo
                Ldaa BANDERAS           ; Cargar valor actual de banderas
                Eora #WFLG1             ; Hacer toggle a WFLG1
                Staa BANDERAS           ; Actualizar valor de banderas
PORTH_ISR_FIN:  Bset PIFH,#$01          ; Borrar bandera de interrupcion
                RTI                     ; Retornar
