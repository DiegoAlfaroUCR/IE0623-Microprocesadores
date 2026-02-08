;*******************************************************************************
;                             PROGRAMA PROBLEMA 3 TAREA 2
;*******************************************************************************
;             V1.0
;             AUTOR: DAlfaro
;
; Descripcion: Programa que utiliza dos algoritmos distintos para convertir
;              una constante en BCD a su valor binario y guardarlo en Num_BIN,
;              y una constante en binario BIN a BCD y guardarlo en Num_BCD.
;...............................................................................
;...............................................................................
;                             DECLARACION DE ESTRUCTURAS DE DATOS
;...............................................................................

                ORG $1000
BIN:              dw $0FD2 ; 4050
BCD:              dw $1234 ; $04d2

                ORG $1010
Num_BCD:          ds 2

                ORG $1020
Num_BIN:          ds 2

                ORG $1030
Temp:             ds 2

; Definicion de valores para mejor legibilidad
Num_BCD_L:        EQU $1011
Num_BCD_H:        EQU $1010
Num_BIN_L:        EQU $1021
Num_BIN_H:        EQU $1020
;...............................................................................

;*******************************************************************************
;                             PROGRAMA CONVERSIONES
;*******************************************************************************
                ORG $2000
                   Ldd BIN              ; Cargar BIN al acumulador D
                   Bra BIN_BCD          ; Ejecutar algoritmo BIN_BCD
Ret_Main_BIN_BCD:  Ldd BCD              ; Cargar BCD al acumulador D
                   Bra BCD_BIN          ; Ejecutar algoritmo BCD_BIN

;*******************************************************************************
;                             Algoritmo BIN-BCD
;*******************************************************************************
BIN_BCD:           Clr Num_BCD_L        ; Limpiar nibbles para evitar basura
                   Clr Num_BCD_H
                   Ldy #16              ; Carga 2^4 para desplazar 4 veces
                   Emul                 ; Multiplicar para desplazar
                   Ldy #11              ; Usar Y como contador de ciclos
For:               Lsld                 ; Realizar desplazamiento de bits
                   Rol Num_BCD_L
                   Rol Num_BCD_H
                   Std Temp             ; Guardar temporalmente D
                   Ldd Num_BCD          ; Evaluar el nibble 3
                   Anda #$0F
                   Cmpa #$05
                   Blo nibble3
                   Adda #3
nibble3:           Bclr Num_BCD_H,#$0F  ; Sumar nibble 3 procesado
                   Adda Num_BCD_H
                   Staa Num_BCD_H
                   Ldaa Num_BCD_L       ; Evaluar nibble 2
                   Anda #$F0
                   Cmpa #$50
                   Blo nibble2
                   Adda #$30
nibble2:           Andb #$0F            ; Evaluar nibble 1
                   Cmpb #$05
                   Blo nibble1
                   Addb #3
nibble1:           Aba
                   Staa Num_BCD_L       ; Guardar nibbles procesados
                   Ldd Temp             ; Restaurar D
                   Dbne Y,For           ; Decrementar y revisar contador
                   Lsld                 ; Hacer el ultimo shift del algoritmo
                   Rol Num_BCD_L
                   Rol Num_BCD_H
                   Bra Ret_Main_BIN_BCD

;*******************************************************************************
;                             Algoritmo BCD-BIN
;*******************************************************************************
BCD_BIN:           Clr Num_BIN_H        ; Limpiar parte alta pues solo se suma
                   Std Temp             ; Guardar temporalmente el valor
                   Tba                  ; Cargar parte baja en acumulador A
                   Andb #$0F            ; Aislar el primer nibble (unidades)
                   Stab Num_BIN_L       ; Guardarlo en resultado
                   Lsra                 ; Desplazar A para aislar nibble 2
                   Lsra
                   Lsra
                   Lsra
                   Ldab #10
                   Mul                  ; Multiplicar nibble 2 por 10 (decenas)
                   Addd Num_BIN         ; Sumar unidades a acumulador A
                   Std Num_BIN          ; Guardar decenas y unidades
                   Ldaa Temp            ; Cargar parte alta de número
                   Anda #$0F            ; Aislar el nibble 3
                   Ldab #100
                   Mul                  ; Multiplicar nibble 3 por 100
                   Addd Num_BIN         ; Sumar nibbles 3, 2 y 1
                   Std Num_BIN          ; Guardar resultado
                   Clra                 ; Limpiar A
                   Ldab Temp            ; Escribir parte alta a B
                   Lsrb                 ; Aislar el nibble 4
                   Lsrb
                   Lsrb
                   Lsrb
                   Ldy #1000
                   Emul                 ; Multiplicar nibble 4 por 1000
                   Addd Num_BIN         ; Sumar todos los nibbles escalados
                   Std Num_BIN          ; Guardar resultados
                   Bra *
