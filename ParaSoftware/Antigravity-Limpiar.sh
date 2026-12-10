#!/bin/bash

# Pongo a disposición pública este script bajo el término de "software de dominio público".
# Puedes hacer lo que quieras con él porque es libre de verdad; no libre con condiciones como las licencias GNU y otras patrañas similares.
# Si se te llena la boca hablando de libertad entonces hazlo realmente libre.
# No tienes que aceptar ningún tipo de términos de uso o licencia para utilizarlo o modificarlo porque va sin CopyLeft.

# ----------
# Script de NiPeGun para limpiar Antigravity en Debian
#
# Ejecución remota (puede requerir permisos sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/ParaSoftware/Antigravity-Limpiar.sh | bash
# Ejecución remota como root (para sistemas sin sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/ParaSoftware/Antigravity-Limpiar.sh | sed 's-sudo--g' | bash
#
# Bajar y editar directamente el archivo en nano
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/ParaSoftware/Antigravity-Limpiar.sh | nano -
# ----------

# Definir la constante con la carpeta base
  cBaseDir="$HOME/.config"

# Borrado de carpetas
  # Definir el array con el nombre de las carpetas a borrar
    aCarpetasABorrar=(
      "antigravity"
      "Antigravity"
    )
  # Ejecutar el bucle de borrado
    for vCarpeta in "${aCarpetasABorrar[@]}"; do
      vRutaALaCarpeta="$cBaseDir/$vCarpeta"
      if [ -d "$vRutaALaCarpeta" ]; then
        rm -rfv "$vRutaALaCarpeta"
      fi
    done


# Definir la constante con la carpeta base
  cBaseDir="$HOME/.gemini"

# Borrado de carpetas
  # Definir el array con el nombre de las carpetas a borrar
    aCarpetasABorrar=(
      "antigravity"
      "antigravity-backup"
      "antigravity-browser-profile"
      "antigravity-cli"
      "antigravity-ide"
      "config"
      "history"
      "tmp"
    )
  # Ejecutar el bucle de borrado
    for vCarpeta in "${aCarpetasABorrar[@]}"; do
      vRutaALaCarpeta="$cBaseDir/$vCarpeta"
      if [ -d "$vRutaALaCarpeta" ]; then
        rm -rfv "$vRutaALaCarpeta"
      fi
    done

# Borrado de archivos
  # Definir el array con el nombre de los archivos a borrar
    aArchivosABorrar=(
      "GEMINI.md"
      "installation_id"
    )
  # Ejecutar el bucle de borrado
    echo ""
    echo "  Ejecutando el bucle de borrado..."
    echo ""
    for vArchivo in "${aArchivosABorrar[@]}"; do
      vRutaAlArchivo="$cBaseDir/$vArchivo"
      if [ -f "$vRutaAlArchivo" ]; then
        rm -fv "$vRutaAlArchivo"
      fi
    done

# Listar los archivos remanentes de la carpeta
  echo ""
  echo "  Archivos remanentes en la carpeta $cBaseDir/ :"
  echo ""
  ls -lha "$cBaseDir"/
  echo ""

# Volver a crear el archivo settings.json
  mkdir "$cBaseDir"/antigravity-cli/
  echo '{'                                   | tee    "$cBaseDir"/antigravity-cli/settings.json
  echo '  "colorScheme": "dark",'            | tee -a "$cBaseDir"/antigravity-cli/settings.json
  echo '  "model": "Gemini 4 Carbon (High)"' | tee -a "$cBaseDir"/antigravity-cli/settings.json
  echo '}'                                   | tee -a "$cBaseDir"/antigravity-cli/settings.json
# Volver a crear el archivo onboarding.json
  mkdir "$cBaseDir"/antigravity-cli/cache/
  echo '{'                                       | tee    "$cBaseDir"/antigravity-cli/cache/onboarding.json
  echo '  "consumerOnboardingComplete": true,'   | tee -a "$cBaseDir"/antigravity-cli/cache/onboarding.json
  echo '  "enterpriseOnboardingComplete": true,' | tee -a "$cBaseDir"/antigravity-cli/cache/onboarding.json
  echo '  "onboardingComplete": true'            | tee -a "$cBaseDir"/antigravity-cli/cache/onboarding.json
  echo '}'                                       | tee -a "$cBaseDir"/antigravity-cli/cache/onboarding.json

# Volver a crear el archivo config.json
  mkdir "$cBaseDir"/config/
  echo '{'                     | tee    "$cBaseDir"/config/config.json
  echo '  "plugins": {'        | tee -a "$cBaseDir"/config/config.json
  echo '    "swarm": {'        | tee -a "$cBaseDir"/config/config.json
  echo '      "enabled": true' | tee -a "$cBaseDir"/config/config.json
  echo '    }'                 | tee -a "$cBaseDir"/config/config.json
  echo '  }'                   | tee -a "$cBaseDir"/config/config.json
  echo '}'                     | tee -a "$cBaseDir"/config/config.json
# Volver a crear el archivo default-cli-project.json
#  mkdir "$cBaseDir"/config/projects/
#  echo '{'                             | tee    "$cBaseDir"/config/projects/default-cli-project.json
#  echo '"id":  "default-cli-project",' | tee -a "$cBaseDir"/config/projects/default-cli-project.json
#  echo '"name":  "CLI Project",'       | tee -a "$cBaseDir"/config/projects/default-cli-project.json
#  echo '"projectResources":  {}'       | tee -a "$cBaseDir"/config/projects/default-cli-project.json
#  echo '}'                             | tee -a "$cBaseDir"/config/projects/default-cli-project.json

