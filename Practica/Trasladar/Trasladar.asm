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
Indice:           ds 1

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
                  Clrb
                  Bset Banderas,#Flag
Loop:             Ldaa B,X
                  Incb
                  Cmpa #$FF
                  Beq RevisarFlag
                  Stab Indice
                  Ldab B,X
                  Inc Indice
                  Jsr Conversion
                  Brclr Banderas,#Flag,NoImpares
                  Bita #$01
                  Bne CompValor1
                  Bra CargarIndice
CompValor1:       Cmpa #Valor1
                  Blo CargarIndice
Guardar:          Staa 1,Y+
                  Bra CargarIndice
NoImpares:        Cmpa #Valor2
                  Blo Guardar
CargarIndice:     Ldab Indice
                  Bra Loop
RevisarFlag:      Brclr Banderas,#Flag,*
                  Bclr Banderas,#$01
                  Clrb
                  Bra Loop

  ;*****************************************************************************
  ;                             SUBRUTINA Conversion
  ;*****************************************************************************
Conversion:       Pshd
                  Suba #$30
                  Ldab #10
                  Mul
                  Leas 1,SP
                  Pula
                  Suba #$30
                  Aba
                  Rts