#!/bin/bash

# Pongo a disposición pública este script bajo el término de "software de dominio público".
# Puedes hacer lo que quieras con él porque es libre de verdad; no libre con condiciones como las licencias GNU y otras patrañas similares.
# Si se te llena la boca hablando de libertad entonces hazlo realmente libre.
# No tienes que aceptar ningún tipo de términos de uso o licencia para utilizarlo o modificarlo porque va sin CopyLeft.

# ----------
# Script de NiPeGun para instalar y configurar los controladores de NVIDIA en Debian
# de forma que se pueda dar uso a los núcleos CUDA de la tarjeta gráfica
#
# Ejecución remota (puede requerir permisos sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/PostInstDebian/Controladores/Graficas-NVIDIA-Controladores-DeWeb-Instalar-TeslaV100.sh | bash
#
# Ejecución remota como root (para sistemas sin sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/PostInstDebian/Controladores/Graficas-NVIDIA-Controladores-DeWeb-Instalar-TeslaV100.sh | sed 's-sudo--g' | bash
#
# Para ver el número de la última versión disponible:
#  https://www.nvidia.com/es-es/drivers/unix/
# ----------

# Determinar la última versión estable
  # Comprobar si el paquete curl está instalado. Si no lo está, instalarlo.
    if [[ $(dpkg-query -s curl 2>/dev/null | grep installed) == "" ]]; then
      echo ""
      echo -e "${cColorRojo}  El paquete curl no está instalado. Iniciando su instalación...${cFinColor}"
      echo ""
      sudo apt-get -y update
      sudo apt-get -y install curl
      echo ""
    fi
  #vNroUltVersEstable=$(curl -fsSL https://download.nvidia.com/XFree86/Linux-x86_64/latest.txt | cut -d' ' -f1)
  vNroUltVersEstable='580.196.11'

# Definir constantes de color
  cColorAzul="\033[0;34m"
  cColorAzulClaro="\033[1;34m"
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

if [ $cVerSO == "13" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 13 (x)...${cFinColor}"
  echo ""

  # Instalar paquetes para compilar
    echo ""
    echo "    Instalando paquetes para compilar..."
    echo ""
    sudo apt-get -y update
    sudo apt-get -y install build-essential
    sudo apt-get -y install linux-headers-$(dpkg --print-architecture)
    sudo apt-get -y install dkms
    sudo apt-get -y install pkg-config
    sudo apt-get -y install libglvnd-dev
    sudo apt-get -y install initramfs-tools

  # Blacklistear nouveau
    echo ""
    echo "    Blacklistear nouveau..."
    echo ""
    echo "blacklist nouveau"         | sudo tee    /etc/modprobe.d/blacklist-nouveau.conf
    echo "options nouveau modeset=0" | sudo tee -a /etc/modprobe.d/blacklist-nouveau.conf
    sudo update-initramfs -u -k all
    #sudo reboot

  # Descargar el instalador
    echo ""
    echo "    Descargando el instalador..."
    echo ""
    rm -f /tmp/nVidiaWebDriverInstall.run
    curl -L https://es.download.nvidia.com/XFree86/Linux-x86_64/"$vNroUltVersEstable"/NVIDIA-Linux-x86_64-"$vNroUltVersEstable".run -o /tmp/nVidiaWebDriverInstall.run
    chmod +x /tmp/nVidiaWebDriverInstall.run

  # Parar entorno gráfico
    echo ""
    echo "    Parando entorno gráfico..."
    echo ""
    sudo systemctl stop gdm
    sudo systemctl stop sddm
    sudo systemctl stop lightdm

  # Ejecutar el instalador
    echo ""
    echo "    Ejecutando el instalador..."
    echo ""

    echo ""
    echo "  Instalando el driver propietario..."
    echo ""
    sudo rmmod nouveau
    sudo sh /tmp/nVidiaWebDriverInstall.run --ui=none --no-questions --accept-license --disable-nouveau --rebuild-initramfs --dkms --no-install-compat32-libs --kernel-module-type=proprietary

  # Comprobar la gráfica
    nvidia-smi

  # Instalar CUDA Toolkit
    cVers='12.9.2'
    sudo apt-get -y update
    sudo apt-get -y install curl
    sudo apt-get -y gnupg
    sudo apt-get -y build-essential
    curl -L "https://developer.download.nvidia.com/compute/cuda/${cVers}/local_installers/cuda-repo-debian12-12-9-local_12.9.2-575.57.08-1_amd64.deb" -o /tmp/CudaRepo.deb
    sudo apt -y install /tmp/CudaRepo.deb
    sudo cp -v /var/cuda-repo-debian12-12-9-local/cuda-*-keyring.gpg /usr/share/keyrings/
    sudo apt-get -y update
    sudo apt-get -y install cuda-toolkit-12-9
    # Agregar al path
      sudo echo 'export PATH=/usr/local/cuda-12.9/bin${PATH:+:${PATH}}'                                     > /etc/profile.d/cuda-12-9.sh
      sudo echo 'export LD_LIBRARY_PATH=/usr/local/cuda-12.9/lib64${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}' >> /etc/profile.d/cuda-12-9.sh
    source /etc/profile.d/cuda-12-9.sh
    nvcc --version

  # Compilar la última versión de llama.cpp
    # .
      sudo apt-get -y update
      sudo apt-get -y install cmake
      sudo apt-get -y install build-essential
      sudo apt-get -y install libssl-dev
      sudo apt-get -y install libcurl4-openssl-dev
      sudo apt-get -y install ccache
      sudo apt-get -y install libncurses-dev
      sudo apt-get -y install git
    # Instalar NCCL
      sudo apt-get -y update
      sudo apt-get -y install libnccl2
      sudo apt-get -y install libnccl-dev
    # Crear carpeta de Git
      mkdir -p "$HOME/Git/" 2> /dev/null
    # Clonar Git
      cd "$HOME/Git/"
    # Borrar versión ya instalada
      rm -rf "$HOME/Git/llama.cpp/"
      git clone --depth 1 https://github.com/ggerganov/llama.cpp.git
    # Agregar CUDA compiler al path
      export PATH="/usr/local/cuda/bin:$PATH"
      export LD_LIBRARY_PATH="/usr/local/cuda/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    # Modificar math_functions.h (respaldo único en .bak y ajuste de sinpi/sinpif/cospi/cospif)
      MATH_H="/usr/local/cuda/targets/x86_64-linux/include/crt/math_functions.h"
      if [ ! -f "${MATH_H}.bak" ]; then
        cp "$MATH_H" "${MATH_H}.bak"
      fi
      cp "${MATH_H}.bak" "$MATH_H"
      sed -i -E \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ double[[:space:]]+sinpi\(double x\));/\1 noexcept(true);/' \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ float[[:space:]]+sinpif\(float x\));/\1 noexcept(true);/' \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ double[[:space:]]+cospi\(double x\));/\1 noexcept(true);/' \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ float[[:space:]]+cospif\(float x\));/\1 noexcept(true);/' \
        "$MATH_H"
    # Limpiar build
      rm -rf "$HOME/Git/llama.cpp/build/" 2> /dev/null
    # Preparar
      mkdir -p "$HOME/Git/llama.cpp/build/"
      cd "$HOME/Git/llama.cpp/build/"
      cmake .. \
        -DCMAKE_BUILD_TYPE=Release                       \
        -DCMAKE_BUILD_RPATH_USE_ORIGIN=ON                \
        -DCMAKE_C_COMPILER=/usr/bin/gcc                  \
        -DCMAKE_CXX_COMPILER=/usr/bin/g++                \
        -DCMAKE_CUDA_HOST_COMPILER=/usr/bin/g++          \
        -DCMAKE_CUDA_FLAGS="-allow-unsupported-compiler" \
        -DGGML_RPC=ON                                    \
        -DGGML_NATIVE=ON                                 \
        -DGGML_CUDA_NCCL=ON                              \
        -DCMAKE_CUDA_ARCHITECTURES=70                    \
        -DGGML_CUDA=ON                                   \
        -DCMAKE_CUDA_COMPILER=/usr/local/cuda/bin/nvcc
    # Compilar
      cmake --build . --config Release -j"$(nproc)"
    # Crear carpeta
      mkdir -p $HOME/IA/Apps/llama.cpp/ 2> /dev/null
      rm -rf $HOME/IA/Apps/llama.cpp/* 2> /dev/null
      cp -f $HOME/Git/llama.cpp/build/bin/* $HOME/IA/Apps/llama.cpp/
    # Descargar modelos
      mkdir -p $HOME/IA/Modelos/GGUF/Dense/
      cd $HOME/IA/Modelos/GGUF/Dense/
      curl -L https://huggingface.co/mradermacher/Huihui-Qwen3.5-2B-abliterated-GGUF/resolve/main/Huihui-Qwen3.5-2B-abliterated.Q8_0.gguf -O

elif [ $cVerSO == "12" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 12 (Bookworm)...${cFinColor}"
  echo ""

  echo ""
  echo -e "${cColorRojo}    Comandos para Debian 12 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
  echo ""

elif [ $cVerSO == "11" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 11 (Bullseye)...${cFinColor}"
  echo ""

  echo ""
  echo -e "${cColorRojo}    Comandos para Debian 11 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
  echo ""

elif [ $cVerSO == "10" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 10 (Buster)...${cFinColor}"
  echo ""

  echo ""
  echo -e "${cColorRojo}    Comandos para Debian 10 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
  echo ""

elif [ $cVerSO == "9" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 9 (Stretch)...${cFinColor}"
  echo ""

  echo ""
  echo -e "${cColorRojo}    Comandos para Debian 9 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
  echo ""

elif [ $cVerSO == "8" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 8 (Jessie)...${cFinColor}"
  echo ""

  echo ""
  echo -e "${cColorRojo}    Comandos para Debian 8 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
  echo ""

elif [ $cVerSO == "7" ]; then

  echo ""
  echo -e "${cColorAzulClaro}  Iniciando el script de instalación de los controladores NVIDIA para Debian 7 (Wheezy)...${cFinColor}"
  echo ""

  echo ""
  echo -e "${cColorRojo}    Comandos para Debian 7 todavía no preparados. Prueba ejecutarlo en otra versión de Debian.${cFinColor}"
  echo ""

fi
