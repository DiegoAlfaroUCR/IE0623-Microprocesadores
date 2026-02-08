  ;*****************************************************************************
  ;                             PROGRAMA EJEMPLO
  ;*****************************************************************************
  ;             V1.0
  ;             AUTOR: DAlfaro
  ;
  ; Descripcion: Programa
  ;.............................................................................
  ;.............................................................................
  ;                             DECLARACION DE ESTRUCTURAS DE DATOS
  ;.............................................................................

                ORG $1010
CANT:             ds 1

                ORG $1020
TABLA1:           ds 32

                ORG $1020
TABLA2:           ds 32

                ORG $1060
RESULT:           ds 32
 ;..............................................................................

  ;*****************************************************************************
  ;                             PROGRAMA SELECT
  ;*****************************************************************************
                ORG $2000
                  Ldx #TABLA1
                  Ldy #RESULT
                  Pshy
                  Ldy #TABLA2
Loop:             Ldaa 1,X+
                  Bgt BranchSi
                  Iny
                  Bra BranchCANT
BranchSi:         Ldab 1,Y+
                  Beq BranchCANT
                  Bgt BranchR2
                  Aba
                  Bra BranchR2R1
BranchR2:         Sba
BranchR2R1:       Pshy
                  Leas 2,SP
                  Puly
                  Staa 1,Y+
                  Pshy
                  Leas -2,SP
                  Puly
BranchCANT:       Dec CANT
                  Beq Fin
                  Bra Loop
Fin:              Bra *
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
                  