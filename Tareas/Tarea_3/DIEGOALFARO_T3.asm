;*******************************************************************************
;                             PROGRAMA TAREA 3
;*******************************************************************************
;             V1.0
;             AUTOR: DAlfaro
;
; Descripcion: Programa que recibe de la terminal una cantidad de 1 a 50 y
;              procesa dicha cantidad de datos tomados de una tabla en ASCII.
;              Pasa los números de la tabla (4 bytes en ASCII) a su valor
;              binario y lo separa en 3 nibbles. Finalmente, los muestra en el
;              orden en el que se obtuvieron por la terminal.
;...............................................................................
;...............................................................................
;                             DECLARACION DE ESTRUCTURAS DE DATOS
;...............................................................................

Get_Char  equ $EE84
Put_Char  equ $EE86
PrintF    equ $EE88
NULL:     equ $00
CR:       equ $0D
LF:       equ $0A

                ORG $1000
CANT:             ds 1
CONT:             ds 1
Offset:           ds 1
ACC:              ds 2

                ORG $1010
Nibble_UP:        ds 2
Nibble_MED:       ds 2
Nibble_LOW:       ds 2

                ORG $1030
MSG_menu:         FCC "INGRESE EL VALOR DE CANT (ENTRE 1 Y 50): "
                  db NULL

MSG_proc:         db CR,CR,LF,CR,LF
                  FCC "CANTIDAD DE VALORES PROCESADOS: %i"
                  db CR,CR,LF,CR,LF,NULL

MSG_UP:           FCC "Nibble_UP :"
                  dB NULL
MSG_MED:          FCC "Nibble_MED:"
                  dB NULL
MSG_LOW:          FCC "Nibble_LOW:"
                  dB NULL
MSG_Nib:          FCC "%X,"
                  db NULL
MSG_NibF:         FCC "%X"
                  db CR,CR,LF,CR,LF,NULL

                ORG $1500
Datos_IoT:        fcc "0129" ; Acomodados en 4 bytes para procesarlos facilmente
                  fcc "0729"
                  fcc "3954"
                  fcc "1875"
                  fcc "0075"

                  fcc "1536"
                  fcc "0534"
                  fcc "2755"
                  fcc "2021"
                  fcc "0389"

                  fcc "0000"
                  fcc "1329"
                  fcc "1783"
                  fcc "0009"
                  fcc "2804"

                  fcc "0064"
                  fcc "0128"
                  fcc "0256"
                  fcc "0512"
                  fcc "4095"

                ORG $1600
Datos_BIN:        ds 75       ; 50 bloques max, cada uno de 12 bits -> 75 bytes
;...............................................................................

;*******************************************************************************
;                             PROGRAMA PRINCIPAL
;*******************************************************************************
                ORG $2000
                  Lds #$3BFF              ; Colocar pila para uso de programa
                  Jsr GET_CANT            ; Llamar subrutina GET_CANT
                  Ldx #Datos_BIN          ; Guardar punteros en pila
                  Ldy #Datos_IoT
                  Pshx
                  Pshy
                  Jsr ASCII_BIN           ; Llamar subrutina ASCII_BIN
                  Ldx #Datos_BIN          ; Cargar punteros para subrutina Mover
                  Movw #$1630,Nibble_UP
                  Movw #$1660,Nibble_MED
                  Movw #$1690,Nibble_LOW
                  Jsr Mover               ; Llamar subrutina Mover
                  Jsr IMPRIMIR            ; Llamar subrutina IMPRIMIR
                  Bra *                   ; Fin del programa


;*******************************************************************************
;                             SUBRUTINA GET_CANT
;*******************************************************************************
GET_CANT:         Ldx #0
                  Ldd #MSG_menu
                  Jsr [PrintF,X]          ; Mostrar MSG_menu
Char1:            Ldx #0
                  Jsr [Get_Char,X]        ; Leer input del usuario
                  Cmpb #$30
                  Blt Char1               ; Volverlo a pedir si no es numero
                  Cmpb #$35
                  Bgt Char1               ; Volverlo a pedir si es mayor a 5
                  Ldx #0
                  Jsr [Put_Char,X]        ; Es valido, se pone en pantalla
                  Subb #$30               ; En D se puso de nuevo D, pasa a bin
                  Ldaa #10
                  Mul                     ; Se multiplica por 10 (decena)
                  Stab CANT               ; Guardar en CANT
Char2:            Ldx #0
                  Jsr [Get_Char,X]        ; Volver a leer caracter
                  Tba                     ; Guardar temporalmente en A
                  Suba #$30               ; Pasar a binario en A
                  Blt Char2               ; Volver a pedirlo si no era num
                  Cmpa #9
                  Bgt Char2               ; Volver a pedirlo si no era num
                  Adda CANT               ; Es num, sumar a CANT
                  Beq Char2               ; Si resulta 00, volver a pedir
                  Cmpa #50
                  Bgt Char2               ; Si mayor a 50, volver a pedir
                  Staa CANT               ; Es valido, guardar en CANT
                  Clra                    ; Limpiar A, en B sigue el num ASCII
                  Ldx #0
                  Jsr [Put_Char,X]        ; Mostrar num en pantalla
                  Rts                     ; Retornar a main

;*******************************************************************************
;                             SUBRUTINA ASCII_BIN
;*******************************************************************************
ASCII_BIN:        Leas 2,SP               ; Saltarse ra
                  Pulx                    ; X <- Datos_IOT
                  Clr Offset              ; Limpiar Offset y CONT
                  Clr CONT
Loop_ASCII_BIN:   Ldaa Offset             ; A <- Offset
                  Ldab A,X                ; Procesar unidad de millar
                  Subb #$30               ; Pasar a binario
                  Inc Offset
                  Clra
                  Ldy #1000
                  Emul                    ; Multiplicar por 1000
                  Std ACC                 ; Guardar en ACC
                  Ldaa Offset
                  Ldab A,X                ; Procesar centena
                  Subb #$30               ; Pasar a binario
                  Inc Offset
                  Ldaa #100
                  Mul                     ; Multiplicar por 100
                  Addd ACC                ; Sumar con millares
                  Std ACC                 ; Guardar en ACC
                  Ldaa Offset
                  Ldab A,X                ; Procesar decena
                  Subb #$30               ; Pasar a binario
                  Inc Offset
                  Ldaa #10
                  Mul                     ; Multiplicar por 10
                  Addd ACC                ; Sumar con millares y centena
                  Std ACC                 ; Guardar en ACC
                  Ldaa Offset
                  Ldab A,X                ; Procesar unidad
                  Subb #$30               ; Pasar a binario
                  Inc Offset
                  Clra
                  Addd ACC                ; Sumar con resto del numero
                  Std ACC                 ; Guardar en ACC
                  Puly                    ; Y <- Datos_BIN
                  Ldaa CONT               ; A <- CONT
                  Lsla                    ; Multiplicar por 2 pues son words
                  Movw ACC,A,Y            ; Guardar ACC en Datos_BIN actual
                  Pshy                    ; Volver a guardar dir de Datos_BIN
                  Lsra                    ; Volver a CONT
                  Inca                    ; CONT++
                  Staa CONT
                  Cmpa CANT
                  Bne Loop_ASCII_BIN      ; Si CONT != CANT se sigue procesando
                  Leas -4,SP              ; Volver a ra para retornar a main
                  Rts

;*******************************************************************************
;                             SUBRUTINA Mover
;*******************************************************************************
Mover:            Clra                    ; Limpiar A
Loop:             Ldy Nibble_UP           ; Cargar puntero a Nibble_UP
                  Movb 1,X+,A,Y           ; Mover nibble mas alto al Nibble_UP
                  Ldab 0,X                ; Cargar byte bajo, sin incrementar
                  Lsrb                    ; Desplazar nibble med a parte baja
                  Lsrb
                  Lsrb
                  Lsrb
                  Ldy Nibble_MED          ; Cargar puntero a Nibble_MED
                  Stab A,Y                ; Guardar nibble en Nibble_MED
                  Ldab 1,X+               ; Cargar parte baja, y desplazar
                  Andb #$0F               ; Aislar nibble bajo
                  Ldy Nibble_LOW          ; Cargar pubntero a Nibble_LOW
                  Stab A,Y                ; Guardar en Nibble_LOW
                  Inca                    ; Aumentar offset de num actual
                  Cmpa CANT               ; Si A == CANT se procesaron todos
                  Bne Loop
                  Rts                     ; Retornar a main

;*******************************************************************************
;                             SUBRUTINA IMPRIMIR
;*******************************************************************************
IMPRIMIR:         Clra                    ; Limpiar A
                  Ldab CONT               ; B <- CONT
                  Pshd                    ; Pasar CONT a subrutina PrintF
                  Ldx #0
                  Ldd #MSG_proc
                  Jsr [PrintF,X]          ; Mostrar mensaje de cantidad de CONT
                  Puld                    ; Limpiar stack
                  Ldy #MSG_UP
                  Pshy                    ; Guardar puntero a MSG_UP en stack
                  Ldx #Nibble_UP
                  Pshx                    ; Guardar puntero a Nibble_UP en stack
Loop_msg:         Clr CONT                ; Limpiar CONT
                  Ldd 2,SP                ; Cargar Puntero a mensaje actual
                  Ldx #0
                  Jsr [PrintF,X]          ; Imprimir mensaje actual
Loop_nib:         Clra                    ; Limpiar A
                  Ldy [0,SP]              ; Cargar puntero de nibble actual
                  Ldab CONT               ; B <- CONT
                  Ldab B,Y                ; Cargar nibble actual
                  Pshd                    ; Pasar nibble a PrintF
                  Ldx #0
                  Inc CONT                ; Aumentar CONT
                  Ldaa CONT
                  Cmpa CANT               ; Si CONT == CANT es el ultimo nibble
                  Beq Fin_nib
                  Ldd #MSG_Nib            ; Si no es el ultimo imprimir con coma
                  Jsr [PrintF,X]
                  Puld                    ; Limpiarlo del stack
                  Bra Loop_nib
Fin_nib:          Ldd #MSG_NibF           ; Si es el ultimo se imprime sin coma
                  Jsr [PrintF,X]
                  Puld                    ; Limpiarlo del stack
                  Pulx                    ; Sacar puntero a nibble
                  Puly                    ; Sacar puntero a mensaje
                  Cpy #MSG_LOW            ; Si es el ultimo mensaje ya termino
                  Beq Fin
                  Ldab #$0C               ; Desplazar puntero a mensaje por 3C
                  Aby                     ; Esto cambia MSG_UP->MSG_MED->MSG_LOW
                  Pshy                    ; Guardar puntero a mensaje
                  Ldab #2                 ; Sumar 2 al puntero de nibble, cambia
                  Abx                     ; Nibble_UP->Nibble_MED->Nibble_LOW
                  Pshx                    ; Guardar puntero nibble
                  Bra Loop_msg
Fin:              Rts                     ; Retornar a main
