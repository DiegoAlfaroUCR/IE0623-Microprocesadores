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

PAR:           EQU $01

                ORG $1000
Banderas:         ds 1
OFFSET:           ds 1

                ORG $1030
RESULTADOS:          ds 7

                ORG $1010
Datos_RIOS:          dB $68,$31,$40,$11,$FF

 ;..............................................................................

  ;*****************************************************************************
  ;                             PROGRAMA CONTROL
  ;*****************************************************************************
                ORG $2000
                  Lds #$4000              ; Colocar pila para uso de programa
                  Ldx #Datos_RIOS
                  Ldy #RESULTADOS
                  Bset Banderas,#PAR
Recorrer:         Clr OFFSET
Loop:             Ldab OFFSET
                  Inc OFFSET
                  Ldaa B,X
                  Cmpa #$FF
                  Bne Proc
                  Brclr Banderas,#PAR,*
                  Bclr Banderas,#PAR
                  Bra Loop
Proc:             Jsr BCDaBIN
                  Brclr Banderas,#PAR,esImpar
                  Bita #$01
                  Bne Loop
                  Cmpa #50
                  Blo Loop
                  Bra Guardar
esImpar:          Bita #$01
                  Beq Loop
                  Cmpa #50
                  Bhs Loop
Guardar:          Staa 1,Y+
                  Bra Loop

  ;*****************************************************************************
  ;                             SUBRUTINA BCDaBIN
  ;*****************************************************************************
BCDaBIN:          Psha
                  Anda #$F0
                  Lsra
                  Tab
                  Lsrb
                  Lsrb
                  Aba
                  Pulb
                  Andb #$0F
                  Aba
                  Rts