  ;*****************************************************************************
  ;                             PROGRAMA ORDENE 3
  ;*****************************************************************************
  ;             V1.0
  ;             AUTOR: DAlfaro
  ;
  ; Descripcion: Este es un programa que ordena tres datos, de mayor a menor,
  ; ubicados en las variables U, V y W. Los datos ordenados quedan en las
  ; direcciones R, S y T, siendo que el mayor queda en T. Se requiere de una
  ; posicion temporal denominada TEMP.
  ;.............................................................................
  ;.............................................................................
  ;                             DECLARACION DE ESTRUCTURAS DE DATOS
  ;.............................................................................

                ORG $1000
U:                 ds 1       ;variables con los datos a ordenar
V:                 ds 1
W:                 ds 1
Temp:              ds 1

                ORG $1010
R:                 ds 1         ;Variables ordenadas en el orden RST
S:                 ds 1
T:                 ds 1
  ;.............................................................................

  ;*****************************************************************************
  ;                             PROGRAMA PRINCIPAL
  ;*****************************************************************************

                ORG $2000
                   Ldaa U
                   Cmpa V           ;se compara U con V
                   Blt U_Menor
                   Movb U,S           ;U es mayor: se guarda (U) en S
                   Movb V,R     ;U es mayor: se guarda (V) en R
                   Bra W_con_S
U_menor            Movb U,R           ;U es menor: se guarda (U) en R
                   Movb V,S           ;U es menor: se guarda (V) en S
W_con_S            Ldaa W
                   Cmpa S           ;Se compara W con S
                   Ble W_menor
                   Movb W,T           ;W es mayor: se guarda (W) en T
                   Bra Fin
W_Menor            Movb S,T           ;W es menor: se guarda (S) en T
                   Movb W,S        ;W es menor: se guarda (W) en S
                   Cmpa R           ;Se compara S con R
                   Bge Fin
                   Movb R,Temp         ;R es mayor: se guarda R en TEMP
                   Staa R       ;R es mayor: se guarda S en R
                   Movb Temp,S  ;R es mayor: se guarda TEMP en S

Fin                Bra *