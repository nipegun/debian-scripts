#!/bin/bash


# Definir fecha de ejecución del script
  cFechaDeEjec=$(date +a%Ym%md%d@%T)          # Imprime: a2026m12d26@01:58:54
  cFechaDeEjec=$(date +a%Ym%md%dh%Hm%Ms%S)    # Imprime: a2026m12d26h01m59s25
  cFechaDeEjec=$(date +%Y-%m-%d@%H-%M-%S.%3N) # Imprime: 2026-10-29@13-59-59.723

