;*******************************************************************************
;                             PROGRAMA PARTE 2 EXAMEN PARCIAL 1
;*******************************************************************************
;             V1.0
;             AUTOR: Diego Alfaro Segura
;             Fecha: 4/10/2025
;             Programa: ORDENA
;
; Descripcion: Programa que toma una tabla de valores en BCD y evalua sus
;	         valores binarios. Guarda estos en un array ORDENADOS,
;              almacenando primero los valores que sean pares mayores o
;              iguales a 50, y luego los que sean impares y menores a 50.
;
; Variables:
;              Datos_BCD: Tabla de datos a ordenar.
;              ORDENADOS: Arreglo para colocar datos ordenados.
;              PAR:       Variable tipo bit, que es el bit 0 de la variable
;              BANDERAS:
;              OFFSET:    Variable de 1 byte usada como almacenamiento
;                         temporal.
;...............................................................................
;...............................................................................
;                             DECLARACION DE LAS ESTRUCTURAS DE DATOS
;...............................................................................
                ORG $1000
BANDERAS:         ds 1                          ; Byte con banderas de programa
OFFSET:           ds 1                          ; Byte para guardar OFFSET

PAR:            EQU $01                         ; Posicion de bit en BANDERAS

                ORG $1010
Datos_BCD:        db $78,$96,$67,$55,$23,$31    ; Tabla de datos a procesar
                  db $25,$46,$18,$50,$15,$FF

                ORG $1020
ORDENADOS:                                      ; Posicion de array ORDENADOS


;...............................................................................

;*******************************************************************************
;                             PROGRAMA ORDENA
;*******************************************************************************
                ORG $2000
                  Lds #$4000                    ; Acomodar pila para uso
                  Ldy #ORDENADOS                ; Apuntar a ORDENADOS con Y
                  Ldx #Datos_BCD                ; Apuntar a Datos_BCD con X
                  Clrb                          ; Limpiar B, usar como offset
                  Bset BANDERAS,#PAR            ; PAR<-1 para procesar pares

Loop:             Ldaa B,X                      ; Cargar dato actual
                  Incb                          ; Aumentar offset para siguiente
                  Stab OFFSET                   ; Guardar offset nuevo
                  Cmpa #$FF                     ; Comparar con fin de tabla
                  Beq ChkFin                    ; Si es igual, pasa a ChkFin

                  Jsr BCDaBIN                   ; No es $FF, pasar a BIN
                  Brset BANDERAS,#PAR,buscaPAR  ; Saltar si PAR = 1 a buscarPAR

buscaIMPAR:       Bita #01                      ; Actualizar Z según LSB de A
                  Beq LoadOFFSET                ; Si es 0, es par, no guardar
                  Cmpa #50                      ; Compara dato con 50
                  Bhs LoadOFFSET                ; Si valor >= 50, no guardar
                  Bra Guardar                   ; Sino guardar

buscaPAR:         Bita #$01                     ; Actualizar Z según LSB de A
                  Bne LoadOFFSET                ; Si 1, es impar, no guardar
                  Cmpa #50                      ; Comparar dato con 50
                  Blo LoadOFFSET                ; Si valor < 50, no guardar

Guardar:          Staa 1,Y+                     ; Guardar valor en ORDENADOS
LoadOFFSET:       Ldab OFFSET                   ; Volver a cargar OFFSET
                  Bra Loop                      ; Volver al Loop

ChkFin:           Brset BANDERAS,#PAR,Restart   ; Si PAR es 1, reiniciar
                  Bra *                         ; Si es 0, terminar algoritmo

Restart:          Bclr BANDERAS,#PAR            ; PAR<-0, ahora busca impares
                  Clrb                          ; Reiniciar OFFSET
                  Bra Loop                      ; Volver al Loop

;*******************************************************************************
;                             SUBRUTINA BCDaBIN
;*******************************************************************************
BCDaBIN:          Psha                          ; Apilar dato temporalmente
                  Anda #$F0                     ; Aislar nibble de decenas
                  Lsra                          ; Val/2, se tiene 8*decenas
                  Tab                           ; Copiar en B
                  Lsrb                          ; Val/2, se tiene 4*decenas
                  Lsrb                          ; Val/2, se tiene 2*decenas
                  Aba                           ; Sumar, se tiene 10*decenas
                  Pulb                          ; Restaurar valor en B
                  Andb #$0F                     ; Aislar nibble de unidades
                  Aba                           ; Sumar decenas+unidades
                  Rts                           ; Retornar
