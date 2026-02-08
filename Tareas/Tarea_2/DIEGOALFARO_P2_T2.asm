;*******************************************************************************
;                             PROGRAMA PROBLEMA 2 TAREA 2
;*******************************************************************************
;             V1.0
;             AUTOR: DAlfaro
;
; Descripcion: Programa que toma un array de datos, y le aplica a cada dato
; (en orden de ultimo a primero) la operación XOR con la máscara
; correspondiente de un array de máscaras.
;...............................................................................
;...............................................................................
;                             DECLARACION DE ESTRUCTURAS DE DATOS
;...............................................................................

                ORG $1000
Puntero:             ds 2

                ORG $1050
Mascaras:            db $F0,$0F,$0F,$FE

                ORG $1150
Datos:               db $00,$10,$A0,$B2,$C4,$80
;...............................................................................

;*******************************************************************************
;                             PROGRAMA  SELECTOR
;*******************************************************************************

                ORG $2000
                   Movw #$1250,Puntero  ; Definir posición de tabla resultados
                   Ldx #Mascaras        ; Usar X para recorrer Mascaras
                   Ldy #Datos           ; Usar Y para recorrer Datos
                   Clra                 ; Limpiar A para usarlo como offset
Loop_80:           Ldab A,Y
                   Cmpb #$80            ; Comparar con valor final de Datos
                   Beq Fin_encontrado
                   Inca                 ; Si es un dato regular, incrementar A
                   Bra Loop_80
Fin_encontrado:    Tbeq A,Fin           ; Si A=0 no hay datos en array
                   Deca                 ; Decrementar para usar primer valor
Loop_xor:          Ldab 1,X+            ; Cargar dato en B, incrementa X
                   Cmpb #$FE            ; Verificar si es dato final de Mascaras
                   Beq Fin
                   Eorb A,Y             ; XOR
                   Bpl No_neg           ; Si XOR no es negativa salta guardado
                   Ldy Puntero          ; Cargar puntero a resultados en Y
                   Stab 1,Y+            ; Guardar valor de XOR y editar puntero
                   Sty Puntero          ; Actualizar puntero en memoria
                   Ldy #Datos           ; Restaurar Y
No_neg:            Deca                 ; A--
                   Bge Loop_xor         ; Si A<0 ya se recorrieron los valores
Fin:               Bra *
