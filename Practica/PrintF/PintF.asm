  ;*****************************************************************************
  ;                             PROGRAMA PROBLEMA 1 TAREA 2
  ;*****************************************************************************
  ;             V1.0
  ;             AUTOR: DAlfaro
  ;
  ; Descripcion: Programa para usar subrutinas de print y getchar.
  ;.............................................................................
  ;.............................................................................
  ;                             DECLARACION DE ESTRUCTURAS DE DATOS
  ;.............................................................................

CR:               EQU $0D
LF:               EQU $0A
PrintF:           EQU $EE88
GetChar:          EQU $EE84
NULL:             EQU $00

                ORG $1000
MSG1:             FCC "Seleccione el mensaje (1,2)"
                  dB CR,LF,CR,LF,NULL

MSG2:             FCC "Se selecciono el mensaje: %i"
                  dB CR,LF,CR,LF, NULL

MSG3:             FCC "ERROR! Presione cualquier tecla"
                  dB CR,LF,CR,LF,NULL

  ;.............................................................................
  ;*****************************************************************************
  ;                             PROGRAMA
  ;*****************************************************************************
                ORG $2000
                  Lds #$3BFF
Loop:             Ldx #0
                  Ldd #MSG1
                  Jsr [PrintF,X]
                  Ldx #0
                  Jsr [GetChar,X]
                  Subd #$30
                  Cmpb #1
                  Beq InputOk
                  Cmpb #2
                  Beq InputOk
                  Ldx #0
                  Ldd #MSG3
                  Bra Print
InputOk:          Pshd
                  Ldx #0
                  Ldd #MSG2
Print:            Jsr [PrintF,X]
                  Ldx #0
                  Jsr [GetChar,X]
                  Bra Loop
