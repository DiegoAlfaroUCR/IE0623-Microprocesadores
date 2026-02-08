;*******************************************************************************
;                             PROGRAMA PROBLEMA 1 TAREA 2
;*******************************************************************************
;             V1.0
;             AUTOR: DAlfaro
;
; Descripcion: Programa que recorre valores de una tabla "Datos" de longitud
;              "Long" y guarda los numeros con signo divisibles entre 4 en el
;              array "Div_4" y la longitud del mismo en la variable "Cant_4".
;...............................................................................
;...............................................................................
;                             DECLARACION DE ESTRUCTURAS DE DATOS
;...............................................................................

                ORG $1000
Long:              ds 1
Cant_4:            ds 1

                ORG $1100
Datos:             db $00,$01,$02,$03,$04,$05,$06,$07,$08,$09

                ORG $1200
Div_4:             ds 10

;...............................................................................

;*******************************************************************************
;                             DEFINICION DE VARIABLES
;*******************************************************************************
                ORG $2000
                   Movb #11,Long       ; Escribir valor a variable Long

;*******************************************************************************
;                             PROGRAMA DIVISOR
;*******************************************************************************
                   Ldx #Datos           ; Usar X para recorrer Datos
                   Ldy #Div_4           ; Usar Y para guardar resultados
                   Clra                 ; Limpiar A para usarlo como offset
                   Ldab Long            ; Cargar longitud en B para decrementar
For:               Brclr 1,X+,#$03,Div  ; Aplica máscara a dato, salta si = 0
                   Bra Next
Div:               Movb -1,X,A,Y        ; Si mascara dió 0 es divisible, guarda
                   Inca                 ; Aumenta offset de resultados
Next:              Dbne B,For           ; Decrementa B, si es 0 ya terminó
                   Staa Cant_4          ; Guardar cantidad de resultados
                   Bra *
