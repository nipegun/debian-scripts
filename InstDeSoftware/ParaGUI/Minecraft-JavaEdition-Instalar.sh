#!/bin/bash

# Pongo a disposición pública este script bajo el término de "software de dominio público".
# Puedes hacer lo que quieras con él porque es libre de verdad; no libre con condiciones como las licencias GNU y otras patrañas similares.
# Si se te llena la boca hablando de libertad entonces hazlo realmente libre.
# No tienes que aceptar ningún tipo de términos de uso o licencia para utilizarlo o modificarlo porque va sin CopyLeft.

# ----------
# Script de NiPeGun para instalar y configurar Minecraft Java Edition en Debian
#
# Ejecución remota (puede requerir permisos sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/InstDeSoftware/ParaGUI/Minecraft-JavaEdition-Instalar.sh | bash
#
# Ejecución remota como root (para sistemas sin sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/InstDeSoftware/ParaGUI/Minecraft-JavaEdition-Instalar.sh | sed 's-sudo--g' | bash
#
# Ejecución remota sin caché:
#   curl -sL -H 'Cache-Control: no-cache, no-store' https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/InstDeSoftware/ParaGUI/Minecraft-JavaEdition-Instalar.sh | bash
#
# Ejecución remota con parámetros:
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/InstDeSoftware/ParaGUI/Minecraft-JavaEdition-Instalar.sh | bash -s Parámetro1 Parámetro2
#
# Bajar y editar directamente el archivo en nano
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/InstDeSoftware/ParaGUI/Minecraft-JavaEdition-Instalar.sh | nano -
# ----------

# Definir constantes de color
  cColorAzul='\033[0;34m'
  cColorAzulClaro='\033[1;34m'
  cColorVerde='\033[1;32m'
  cColorRojo='\033[1;31m'
  # Para el color rojo también:
    #echo "$(tput setaf 1)Mensaje en color rojo. $(tput sgr 0)"
  cFinColor='\033[0m'

# Determinar la versión de Debian
  if [ -f /etc/os-release ]; then             # Para systemd y freedesktop.org.
    . /etc/os-release
    cNomSO=$NAME
    cVerSO=$VERSION_ID
  elif type lsb_release >/dev/null 2>&1; then # Para linuxbase.org.
    cNomSO=$(lsb_release -si)
    cVerSO=$(lsb_release -sr)
  elif [ -f /etc/lsb-release ]; then          # Para algunas versiones de Debian sin el comando lsb_release.
    . /etc/lsb-release
    cNomSO=$DISTRIB_ID
    cVerSO=$DISTRIB_RELEASE
  elif [ -f /etc/debian_version ]; then       # Para versiones viejas de Debian.
    cNomSO=Debian
    cVerSO=$(cat /etc/debian_version)
  else                                        # Para el viejo uname (También funciona para BSD).
    cNomSO=$(uname -s)
    cVerSO=$(uname -r)
  fi

# Ejecutar comandos dependiendo de la versión de Debian detectada

  if [ $cVerSO == "13" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 13 (x)...${cFinColor}"
    echo ""

    # Instalar dependencias
      sudo apt-get -y update
      sudo apt-get -y install libgdk-pixbuf-2.0-0
      sudo apt-get -y install wget
      sudo apt-get -y install tar
      sudo apt-get -y install ca-certificates
      sudo apt-get -y install libgdk-pixbuf-2.0-0
      sudo apt-get -y install libnss3
      sudo apt-get -y install libatk1.0-0t64
      sudo apt-get -y install libatk-bridge2.0-0t64
      sudo apt-get -y install libcups2t64
      sudo apt-get -y install libdrm2
      sudo apt-get -y install libxkbcommon0
      sudo apt-get -y install libxcomposite1
      sudo apt-get -y install libxdamage1
      sudo apt-get -y install libxfixes3
      sudo apt-get -y install libxrandr2
      sudo apt-get -y install libgbm1
      sudo apt-get -y install libasound2t64

    # Descargar y extraer el lanzador oficial para Linux
      cd ~/Descargas
      wget -O Minecraft.tar.gz https://launcher.mojang.com/download/Minecraft.tar.gz
      mkdir -p ~/.local/share/minecraft-launcher
      tar -xzf Minecraft.tar.gz -C ~/.local/share/minecraft-launcher --strip-components=1

    # Crear un enlace en el PATH y lanzar el juego desde una sesión gráfica
      mkdir -p ~/.local/bin
      ln -sf ~/.local/share/minecraft-launcher/minecraft-launcher ~/.local/bin/minecraft-launcher

    # Crear el acceso directo en el menú de aplicaciones
      mkdir -p ~/.local/share/applications
      echo '[Desktop Entry]'                                               | tee    ~/.local/share/applications/minecraft-launcher.desktop
      echo 'Name=Minecraft Launcher'                                       | tee -a ~/.local/share/applications/minecraft-launcher.desktop
      echo 'Comment=Official Minecraft Java Edition Launcher'              | tee -a ~/.local/share/applications/minecraft-launcher.desktop
      echo "Exec=$HOME/.local/share/minecraft-launcher/minecraft-launcher" | tee -a ~/.local/share/applications/minecraft-launcher.desktop
      echo 'Terminal=false'                                                | tee -a ~/.local/share/applications/minecraft-launcher.desktop
      echo 'Type=Application'                                              | tee -a ~/.local/share/applications/minecraft-launcher.desktop
      echo 'Categories=Game;'                                              | tee -a ~/.local/share/applications/minecraft-launcher.desktop
      chmod +x ~/.local/share/applications/minecraft-launcher.desktop

  elif [ $cVerSO == "12" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 12 (Bookworm)...${cFinColor}"
    echo ""

    curl -L https://launcher.mojang.com/download/Minecraft.deb -o /tmp/MinecraftJavaEdition.deb

  elif [ $cVerSO == "11" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 11 (Bullseye)...${cFinColor}"
    echo ""

    echo ""
    echo -e "${cColorRojo}    Comandos para Debian 11 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
    echo ""

  elif [ $cVerSO == "10" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 10 (Buster)...${cFinColor}"
    echo ""

    echo ""
    echo -e "${cColorRojo}    Comandos para Debian 10 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
    echo ""

  elif [ $cVerSO == "9" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 9 (Stretch)...${cFinColor}"
    echo ""

    echo ""
    echo -e "${cColorRojo}    Comandos para Debian 9 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
    echo ""

  elif [ $cVerSO == "8" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 8 (Jessie)...${cFinColor}"
    echo ""

    echo ""
    echo -e "${cColorRojo}    Comandos para Debian 8 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
    echo ""

  elif [ $cVerSO == "7" ]; then

    echo ""
    echo -e "${cColorAzulClaro}  Iniciando el script de instalación de Minecraft Java Edition para Debian 7 (Wheezy)...${cFinColor}"
    echo ""

    echo ""
    echo -e "${cColorRojo}    Comandos para Debian 7 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
    echo ""

  fi
