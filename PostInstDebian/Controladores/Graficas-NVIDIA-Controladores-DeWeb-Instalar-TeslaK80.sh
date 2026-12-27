#!/bin/bash

# Pongo a disposición pública este script bajo el término de "software de dominio público".
# Puedes hacer lo que quieras con él porque es libre de verdad; no libre con condiciones como las licencias GNU y otras patrañas similares.
# Si se te llena la boca hablando de libertad entonces hazlo realmente libre.
# No tienes que aceptar ningún tipo de términos de uso o licencia para utilizarlo o modificarlo porque va sin CopyLeft.

# ----------
# Script de NiPeGun para instalar y configurar los controladores de NVIDIA para la Tesla K80 en Debian
# de forma que se pueda dar uso a los núcleos CUDA de la tarjeta gráfica
#
# Ejecución remota (puede requerir permisos sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/PostInstDebian/Controladores/Graficas-NVIDIA-Controladores-DeWeb-Instalar-TeslaK80.sh | bash
#
# Ejecución remota como root (para sistemas sin sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/debian-scripts/refs/heads/main/PostInstDebian/Controladores/Graficas-NVIDIA-Controladores-DeWeb-Instalar-TeslaK80.sh | sed 's-sudo--g' | bash
#
# La última rama de controladores de NVIDIA para las Tesla K80 es la 470.
# Ya no recibe actualizaciones de seguridad.
#   https://wiki.debian.org/NvidiaGraphicsDrivers#tesla-kepler
#   https://developer.nvidia.com/cuda-11-8-0-download-archive
#   https://github.com/babal35/llamacpp-kepler
# ----------

# Interrumpir la ejecución si falla algún comando
  set -e
  set -o pipefail

# Determinar si es necesario usar sudo
  if [ "$EUID" -eq 0 ]; then
    vSudo=''
    export PATH="/usr/local/sbin:/usr/sbin:/sbin:$PATH"
  else
    vSudo='sudo'
  fi

# Determinar la última versión estable para las Tesla K80
  vNroUltVersEstable='470.256.02'
  cVers='11.8'
  vCarpetaCUDA="/usr/local/cuda-$cVers"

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

  # Comprobar la distribución, la arquitectura y el kernel
    vKernel=$(uname -r)
    echo -e "${cColorAzul}    Sistema operativo: $cNomSO $cVerSO. Kernel: $vKernel${cFinColor}"
    if [ "${ID:-}" != "debian" ] || [ "$(dpkg --print-architecture)" != "amd64" ]; then
      echo -e "${cColorRojo}    Este script está preparado para Debian 13 amd64.${cFinColor}"
      exit 1
    fi
    if [[ "$vKernel" != 6.12.* ]]; then
      echo -e "${cColorRojo}    El kernel en uso es el $vKernel. Arranca con el kernel 6.12 de Debian 13 y vuelve a ejecutar el script.${cFinColor}"
      exit 1
    fi

  # Comprobar que haya alguna Tesla K80 antes de tocar los controladores
    vCantGPUs=0
    for vDispositivo in /sys/bus/pci/devices/*; do
      if [ "$(cat "$vDispositivo/vendor")" == "0x10de" ] && [[ $(cat "$vDispositivo/class") == 0x03* ]]; then
        if [ "$(cat "$vDispositivo/device")" == "0x102d" ]; then
          vCantGPUs=$((vCantGPUs + 1))
        else
          echo -e "${cColorRojo}    Se ha detectado otra gráfica NVIDIA en ${vDispositivo##*/}. Se cancela la instalación para conservar su controlador.${cFinColor}"
          exit 1
        fi
      fi
    done
    if [ "$vCantGPUs" -eq 0 ]; then
      echo -e "${cColorRojo}    No se ha detectado ninguna Tesla K80 (10de:102d).${cFinColor}"
      exit 1
    fi
    echo "    Cantidad de GPUs de Tesla K80 detectadas: $vCantGPUs"
    if [ -f /sys/module/nvidia/version ] && [ "$(cat /sys/module/nvidia/version)" != "$vNroUltVersEstable" ]; then
      echo -e "${cColorRojo}    Ya está cargada otra versión del controlador NVIDIA. Se cancela la instalación.${cFinColor}"
      exit 1
    fi

  # Instalar paquetes para compilar
    echo ""
    echo "    Instalando paquetes para compilar..."
    echo ""
    $vSudo apt-get -o APT::Update::Error-Mode=any update
    $vSudo apt-get -y --no-remove install ca-certificates debian-archive-keyring curl gnupg git
    $vSudo apt-get -y --no-remove install build-essential "linux-headers-$vKernel" dkms pkg-config initramfs-tools
    $vSudo apt-get -y --no-remove install cmake libssl-dev libcurl4-openssl-dev ccache libncurses-dev

  # Instalar el controlador propietario de NVIDIA con los parches de Debian para Linux 6.12
    # Usar el GCC de Debian 13 para el módulo del kernel y GCC 11 para CUDA.
    # Consultar los repositorios de Debian 12 sólo durante esta instalación.
    echo ""
    echo "    Instalando el controlador propietario $vNroUltVersEstable y los compiladores gcc-11 y g++-11..."
    echo ""
    vCarpetaAPT=$($vSudo mktemp -d /var/tmp/TeslaK80-APT-XXXXXXXX)
    trap '$vSudo rm -r -- "$vCarpetaAPT"' EXIT
    $vSudo chmod 755 "$vCarpetaAPT"
    $vSudo mkdir -p "$vCarpetaAPT/listas/partial"

    # Crear la lista de repositorios
      {
        echo "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian trixie main contrib non-free non-free-firmware"
        echo "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware"
        echo "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian-security trixie-security main contrib non-free non-free-firmware"
        echo "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian bookworm-backports non-free"
        echo "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian bookworm main"
      } | $vSudo tee "$vCarpetaAPT/sources.list" > /dev/null

    # Permitir únicamente los paquetes que necesitamos de Debian 12
      {
        echo "Package: *nvidia-tesla-470*"
        echo "Pin: release n=bookworm-backports"
        echo "Pin-Priority: 510"
        echo ""
        echo "Package: *"
        echo "Pin: release n=bookworm-backports"
        echo "Pin-Priority: -1"
        echo ""
        echo "Package: gcc-11 g++-11 gcc-11-base cpp-11 libgcc-11-dev libstdc++-11-dev libasan6 libtsan0"
        echo "Pin: release n=bookworm"
        echo "Pin-Priority: 100"
        echo ""
        echo "Package: *"
        echo "Pin: release n=bookworm"
        echo "Pin-Priority: -1"
      } | $vSudo tee "$vCarpetaAPT/preferences" > /dev/null

    # No modificar los repositorios, las prioridades ni las listas de paquetes del sistema
      vOpcionesAPT=(
        -o "Dir::Etc::sourcelist=$vCarpetaAPT/sources.list"
        -o "Dir::Etc::sourceparts=-"
        -o "Dir::Etc::preferences=$vCarpetaAPT/preferences"
        -o "Dir::Etc::preferencesparts=-"
        -o "Dir::State::lists=$vCarpetaAPT/listas"
        -o "Dir::Cache::pkgcache="
        -o "Dir::Cache::srcpkgcache="
        -o "APT::Update::Error-Mode=any"
      )
      $vSudo apt-get "${vOpcionesAPT[@]}" update
      $vSudo apt-get "${vOpcionesAPT[@]}" -y --no-remove --no-install-recommends install \
        nvidia-tesla-470-driver nvidia-tesla-470-kernel-dkms nvidia-tesla-470-smi \
        libnvidia-tesla-470-cuda1 nvidia-modprobe gcc-11 g++-11
      $vSudo rm -r -- "$vCarpetaAPT"
      trap - EXIT

  # Comprobar que DKMS haya instalado el módulo para el kernel en uso
    if [ "$(/usr/sbin/modinfo -k "$vKernel" -F version nvidia-tesla-470)" != "$vNroUltVersEstable" ]; then
      echo -e "${cColorRojo}    No se ha encontrado el módulo $vNroUltVersEstable para el kernel $vKernel. Revisa la salida de dkms status.${cFinColor}"
      exit 1
    fi

  # El paquete de Debian ya se encarga de blacklistear nouveau
    if [ -d /sys/module/nouveau ]; then
      $vSudo update-initramfs -u -k "$vKernel"
      echo ""
      echo -e "${cColorAzulClaro}    El controlador está instalado, pero nouveau sigue en uso.${cFinColor}"
      echo "    Reinicia Debian y vuelve a ejecutar este script para continuar con CUDA y llama.cpp."
      echo ""
      exit 2
    fi

  # Comprobar las gráficas
    echo ""
    echo "    Comprobando las Tesla K80..."
    echo ""
    if ! $vSudo modprobe nvidia || ! $vSudo modprobe nvidia-uvm; then
      echo -e "${cColorRojo}    No se han podido cargar los módulos de NVIDIA. Revisa los mensajes de dmesg sobre NVIDIA, Secure Boot e IBT.${cFinColor}"
      exit 1
    fi
    $vSudo nvidia-modprobe -u
    nvidia-smi
    vGPUsDetectadas=$(nvidia-smi --query-gpu=name,driver_version --format=csv,noheader)
    if [ "$(echo "$vGPUsDetectadas" | grep -Fc "Tesla K80, $vNroUltVersEstable")" -ne "$vCantGPUs" ]; then
      echo -e "${cColorRojo}    El controlador $vNroUltVersEstable no ha detectado todas las GPUs de las Tesla K80.${cFinColor}"
      exit 1
    fi

  # Instalar CUDA Toolkit
    echo ""
    echo "    Instalando CUDA Toolkit $cVers..."
    echo ""
    vCarpetaTemp=$(mktemp -d /var/tmp/TeslaK80-CUDA-XXXXXXXX)
    trap 'rm -r -- "$vCarpetaTemp"' EXIT
    if [ ! -x "$vCarpetaCUDA/bin/nvcc" ] || [ ! -f "$vCarpetaCUDA/lib64/libcublas.so.11" ]; then
      # Descargar el instalador y comprobar la suma publicada por NVIDIA
        vInstalador='cuda_11.8.0_520.61.05_linux.run'
        curl -fL --retry 3 "https://developer.download.nvidia.com/compute/cuda/${cVers}.0/local_installers/$vInstalador" -o "$vCarpetaTemp/$vInstalador"
        echo "d6cf26349e5a4104b8683e26b717fa22  $vCarpetaTemp/$vInstalador" | md5sum -c -

      # Instalar sólo el Toolkit. El controlador 520 que viene incluido no sirve para la K80.
        $vSudo sh "$vCarpetaTemp/$vInstalador" --silent --toolkit --override --toolkitpath="$vCarpetaCUDA"
    fi

    # Agregar al path
      {
        echo 'export PATH=/usr/local/cuda-11.8/bin${PATH:+:${PATH}}'
        echo 'export LD_LIBRARY_PATH=/usr/local/cuda-11.8/lib64${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}'
      } | $vSudo tee /etc/profile.d/cuda-11-8.sh > /dev/null
      source /etc/profile.d/cuda-11-8.sh
      "$vCarpetaCUDA/bin/nvcc" --version

    # Modificar math_functions.h (respaldo único en .bak y ajuste de sinpi/sinpif/cospi/cospif)
      MATH_H="$vCarpetaCUDA/targets/x86_64-linux/include/crt/math_functions.h"
      if [ ! -f "${MATH_H}.bak" ]; then
        $vSudo cp -p "$MATH_H" "${MATH_H}.bak"
      fi
      $vSudo sed -i -E \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ double[[:space:]]+sinpi\(double x\));/\1 noexcept(true);/' \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ float[[:space:]]+sinpif\(float x\));/\1 noexcept(true);/' \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ double[[:space:]]+cospi\(double x\));/\1 noexcept(true);/' \
        -e 's/^(extern __DEVICE_FUNCTIONS_DECL__ __device_builtin__ float[[:space:]]+cospif\(float x\));/\1 noexcept(true);/' \
        "$MATH_H"

    # Comprobar que CUDA 11.8 pueda ejecutar código nativo para cada GPU de las Tesla K80
      echo ""
      echo "    Comprobando CUDA $cVers en las Tesla K80..."
      echo ""
      {
        echo "#include <cuda_runtime.h>"
        echo "#include <cstdio>"
        echo ""
        echo "__global__ void Incrementar(int *vNumero) {"
        echo "  *vNumero += 1;"
        echo "}"
        echo ""
        echo "int main() {"
        echo "  int vCantGPUs = 0;"
        echo "  if (cudaGetDeviceCount(&vCantGPUs) != cudaSuccess || !vCantGPUs) return 1;"
        echo "  for (int i = 0; i < vCantGPUs; i++) {"
        echo "    int *vNumeroGPU, vResultado = 0;"
        echo "    if (cudaSetDevice(i) != cudaSuccess) return 1;"
        echo "    if (cudaMalloc(&vNumeroGPU, sizeof(int)) != cudaSuccess) return 1;"
        echo "    if (cudaMemset(vNumeroGPU, 0, sizeof(int)) != cudaSuccess) return 1;"
        echo "    Incrementar<<<1, 1>>>(vNumeroGPU);"
        echo "    if (cudaGetLastError() != cudaSuccess) return 1;"
        echo "    if (cudaMemcpy(&vResultado, vNumeroGPU, sizeof(int), cudaMemcpyDeviceToHost) != cudaSuccess) return 1;"
        echo "    if (cudaFree(vNumeroGPU) != cudaSuccess || vResultado != 1) return 1;"
        printf '%s\n' '    printf("    GPU %d comprobada correctamente.\n", i);'
        echo "  }"
        echo "  return 0;"
        echo "}"
      } > "$vCarpetaTemp/ComprobarCUDA.cu"
      "$vCarpetaCUDA/bin/nvcc" -ccbin /usr/bin/g++-11 -gencode arch=compute_37,code=sm_37 \
        "$vCarpetaTemp/ComprobarCUDA.cu" -o "$vCarpetaTemp/ComprobarCUDA"
      if ! "$vCarpetaTemp/ComprobarCUDA"; then
        echo -e "${cColorRojo}    Ha fallado la prueba de CUDA $cVers. Se cancela la compilación de llama.cpp.${cFinColor}"
        exit 1
      fi
      rm -r -- "$vCarpetaTemp"
      trap - EXIT

  # Compilar la versión de llama.cpp adaptada para las Tesla K80
    echo ""
    echo "    Compilando llama.cpp para las Tesla K80..."
    echo ""

    # Instalar NCCL
      sudo apt-get -y update
      sudo apt-get -y install libnccl2
      sudo apt-get -y install libnccl-dev

    # Crear carpeta de Git
      mkdir -p "$HOME/Git/"
      cd "$HOME/Git/"

    # Clonar Git sin borrar la carpeta de la versión oficial de llama.cpp
      vCommit='b367989573b1a97e37b001cbf6718365844b94ca'
      if [ ! -d "$HOME/Git/llamacpp-kepler/" ]; then
        git init -q llamacpp-kepler
        git -C llamacpp-kepler remote add origin https://github.com/babal35/llamacpp-kepler.git
      fi
      cd "$HOME/Git/llamacpp-kepler/"
      if [ ! -d .git ] || [ "$(git remote get-url origin)" != "https://github.com/babal35/llamacpp-kepler.git" ]; then
        echo -e "${cColorRojo}    Ya existe la carpeta $PWD y no corresponde al repositorio de Kepler.${cFinColor}"
        exit 1
      fi
      if ! git rev-parse --verify HEAD > /dev/null 2>&1; then
        git fetch --depth 1 origin "$vCommit"
        git checkout --detach "$vCommit"
      fi
      if [ "$(git rev-parse HEAD)" != "$vCommit" ] || [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        echo -e "${cColorRojo}    La carpeta $HOME/Git/llamacpp-kepler contiene otra versión o cambios locales. Se conserva sin modificar.${cFinColor}"
        exit 1
      fi

    # Preparar
      mkdir -p "$HOME/Git/llamacpp-kepler/build/"
      cd "$HOME/Git/llamacpp-kepler/build/"
      cmake .. \
        -DCMAKE_BUILD_TYPE=Release                     \
        -DCMAKE_BUILD_RPATH_USE_ORIGIN=ON              \
        -DCMAKE_C_COMPILER=/usr/bin/gcc                \
        -DCMAKE_CXX_COMPILER=/usr/bin/g++              \
        -DCMAKE_CUDA_COMPILER="$vCarpetaCUDA/bin/nvcc" \
        -DCUDAToolkit_ROOT="$vCarpetaCUDA"             \
        -DCMAKE_CUDA_HOST_COMPILER=/usr/bin/g++-11     \
        -DCMAKE_CUDA_ARCHITECTURES=37-real             \
        -DGGML_RPC=ON                                  \
        -DGGML_NATIVE=OFF                              \
        -DGGML_CUDA=ON                                 \
        -DGGML_CUDA_GRAPHS=OFF                         \
        -DGGML_CUDA_NCCL=ON                            \
        -DGGML_CUDA_NO_VMM=ON                          \
        -DLLAMA_BUILD_TESTS=OFF

    # Compilar
      cmake --build . --config Release -j"$(nproc)"

    # Comprobar que llama.cpp detecte las GPUs
      vDispositivos=$(./bin/llama-cli --list-devices)
      echo "$vDispositivos"
      if [ "$(echo "$vDispositivos" | grep -Ec 'CUDA[0-9]+: .*K80')" -ne "$vCantGPUs" ]; then
        echo -e "${cColorRojo}    llama.cpp no ha detectado todas las GPUs de las Tesla K80.${cFinColor}"
        exit 1
      fi

    # Crear carpeta y conservar la versión anterior
      mkdir -p "$HOME/IA/Apps/"
      vCarpetaApp="$HOME/IA/Apps/llama.cpp"
      if [ -d "$vCarpetaApp" ] && diff -qr --no-dereference ./bin "$vCarpetaApp" > /dev/null; then
        echo "    Esta versión de llama.cpp ya está instalada."
      else
        vCarpetaNueva=$(mktemp -d "$HOME/IA/Apps/llama.cpp-Nueva-XXXXXXXX")
        cp -a ./bin/. "$vCarpetaNueva/"
        vCarpetaAnterior=''
        if [ -e "$vCarpetaApp" ] || [ -L "$vCarpetaApp" ]; then
          vCarpetaAnterior="$HOME/IA/Apps/llama.cpp-Anterior-$(date +%Y%m%d-%H%M%S)-${vCarpetaNueva##*-}"
          mv -T "$vCarpetaApp" "$vCarpetaAnterior"
          echo "    Versión anterior guardada en $vCarpetaAnterior"
        fi
        if ! mv -T "$vCarpetaNueva" "$vCarpetaApp"; then
          if [ -n "$vCarpetaAnterior" ]; then
            mv -T "$vCarpetaAnterior" "$vCarpetaApp"
          fi
          exit 1
        fi
      fi

    # Descargar modelos
      mkdir -p "$HOME/IA/Modelos/GGUF/Dense/"
      cd "$HOME/IA/Modelos/GGUF/Dense/"
      vModelo='Huihui-Qwen3.5-2B-abliterated.Q8_0.gguf'
      vSHA256='fb724dfeb9c268e4752b944d35213e959b525cab39db021cc2bdf439901d4deb'
      if [ ! -f "$vModelo" ]; then
        curl -fL --retry 3 "https://huggingface.co/mradermacher/Huihui-Qwen3.5-2B-abliterated-GGUF/resolve/7f5aee7d2dc4df18bd67eab85ea81e0bc2e98a2c/$vModelo" -o "$vModelo.part"
        echo "$vSHA256  $vModelo.part" | sha256sum -c -
        mv "$vModelo.part" "$vModelo"
      else
        echo "$vSHA256  $vModelo" | sha256sum -c -
      fi

  # Informar del fin de la instalación
    echo ""
    echo -e "${cColorVerde}    Finalizada la instalación del controlador $vNroUltVersEstable, CUDA Toolkit $cVers y llama.cpp.${cFinColor}"
    echo ""
    echo "    Para probar el modelo, ejecuta estos comandos"
    echo ""
    echo '      source /etc/profile.d/cuda-11-8.sh'
    echo "      \"$HOME/IA/Apps/llama.cpp/llama-cli\" -m \"$PWD/$vModelo\" -ngl 99"
    echo ""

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
