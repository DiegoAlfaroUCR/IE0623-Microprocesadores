  ;*****************************************************************************
  ;                             PROGRAMA TAREA 3
  ;*****************************************************************************
  ;             V1.0
  ;             AUTOR: Diego Alfaro Segura
  ;             Fecha: 4/10/2025
  ;
  ; Descripcion: Programa que
  ;.............................................................................
  ;.............................................................................
  ;                             DECLARACION DE ESTRUCTURAS DE DATOS
  ;.............................................................................

Flag:           EQU $01
Valor1:         EQU 63
Valor2:         EQU 40


                ORG $1000
Banderas:         ds 1
Offset:           ds 1

                ORG $1030
Destino:          ds 7

                ORG $1010
Fuente:           dw $3837,$3435,$3735,$3333,$3234
                  dw $3934,$3731,$3632,$3331,$3035
                  dw $3430,$FFFF

 ;..............................................................................

  ;*****************************************************************************
  ;                             PROGRAMA PRINCIPAL
  ;*****************************************************************************
                ORG $2000
                  Lds #$4000              ; Colocar pila para uso de programa
                  Ldy #Destino
                  Ldx #Fuente
                  Bset Banderas,#Flag
Recorrer:         Clr Offset
Loop:             Ldaa Offset
                  Ldab A,X
                  Cmpb #$FF
                  Bne Proc
                  Brclr Banderas,#Flag,*
                  Bclr Banderas,#Flag
                  Bra Recorrer
Proc:             Ldd A,X
                  Inc Offset
                  Inc Offset
                  Jsr Conversion
                  Brset Banderas,#Flag,esImpares
                  Cmpa #Valor2
                  Bhs Loop
                  Bra Guardar
esImpares:        Bita #$01
                  Beq Loop
                  Cmpa #Valor1
                  Blo Loop
Guardar:          Staa 1,Y+
                  Bra Loop
                  

  ;*****************************************************************************
  ;                             SUBRUTINA Conversion
  ;*****************************************************************************
Conversion:       Pshd
                  Ldab #10
                  Suba #$30
                  Mul
                  Ldaa 1,SP
                  Suba #$30
                  Aba
                  Leas 2,SP
                  Rts