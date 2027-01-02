#!/bin/bash
# Persona 3 FES (Orpheus) para R36S e H700/muOS - port nativo aarch64, sem
# interface: abre direto no jogo. Sem dados do jogo: a ISO da sua copia vai em
# ports/persona3fes/gamedata/ (veja o LEIA-ME). O idioma e o da ISO: americana
# limpa = ingles; modificada PT-BR = portugues. Sair do jogo: Select + Start.
# Historico de versoes e motivos das escolhas: CHANGELOG.md / docs/.
# Config opcional: persona3fes/config.txt (modelo: config.txt.example).

# Versao unica do port. O pacote traz o mesmo valor em persona3fes/VERSION.txt;
# se o arquivo existir, ele manda (e o que o log imprime).
PORT_VERSION="v0.6.0-teste3"

# --- Funcoes auxiliares (testaveis: P3_LAUNCHER_LIB_ONLY=1 source este arquivo) ---

# So tenta de novo (fallback de EGL/driver) se foi falha real e rapida.
# 130/137/143 = morto por sinal (Ctrl+C, kill/OOM, Select+Start/TERM):
# nao e falha de abertura e reabrir so assusta o jogador.
should_retry() {
  # $1 = codigo de saida, $2 = segundos rodando
  case "$1" in
    0|130|137|143) return 1 ;;
  esac
  [ "$2" -lt 20 ]
}

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

# Le persona3fes/config.txt SEM executar o arquivo (nada de source): so chaves
# conhecidas, valores validados. Precedencia: ambiente > config.txt > padrao
# da plataforma. ENV_SET_<CHAVE>=1 marca o que ja veio do ambiente.
parse_config() {
  # $1 = caminho do config.txt
  local file="$1" line key value preset
  [ -f "$file" ] || return 0
  echo "config: $file"
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    line="$(trim "$line")"
    case "$line" in ''|'#'*) continue ;; esac
    case "$line" in *=*) ;; *) echo "config: linha ignorada (sem '='): $line"; continue ;; esac
    key="$(trim "${line%%=*}")"
    value="$(trim "${line#*=}")"
    value="${value%\"}"; value="${value#\"}"
    case "$key" in
      P4PC_DEBUG|P4PC_GPU_SKIN|P4PC_SKIN_ADAPTIVE)
        case "$value" in 0|1) ;; *) echo "config: $key=$value invalido (0 ou 1), ignorado"; continue ;; esac ;;
      P4PC_RESOLUTION)
        case "$value" in [0-9][0-9][0-9]x[0-9][0-9][0-9]|[0-9][0-9][0-9][0-9]x[0-9][0-9][0-9][0-9]) ;;
          *) echo "config: $key=$value invalido (ex.: 480x336), ignorado"; continue ;; esac ;;
      P4PC_VSYNC)
        case "$value" in on|off) ;; *) echo "config: $key=$value invalido (on ou off), ignorado"; continue ;; esac ;;
      P4PC_STICK_DEADZONE)
        case "$value" in [0-9]|[0-9][0-9]) [ "$value" -le 50 ] || { echo "config: $key=$value alto demais (max 50), ignorado"; continue; } ;;
          *) echo "config: $key=$value invalido (0-50), ignorado"; continue ;; esac ;;
      P4PC_AXIS_SCALE)
        case "$value" in [0-9]|[0-9].[0-9]|[0-9].[0-9][0-9]) ;;
          *) echo "config: $key=$value invalido (ex.: 1.0), ignorado"; continue ;; esac ;;
      *)
        echo "config: chave desconhecida ignorada: $key"; continue ;;
    esac
    eval "preset=\${ENV_SET_$key:-}"
    if [ -n "$preset" ]; then
      echo "config: $key ja veio do ambiente, config nao sobrescreve"
      continue
    fi
    export "$key=$value"
    echo "config: $key=$value"
  done < "$file"
}

# Checagem da ISO sem executar nada dela: le o descritor ISO9660 (setor 16) e
# a raiz do disco, procurando o executavel SLUS_216.21. ISO traduzida/
# modificada a partir da americana mantem esse arquivo e passa. Imprime:
#   ok | wrong:<serial encontrado> | inconclusive
# "inconclusive" (sem ISO9660 legivel, sem od/dd, raiz estranha) NAO bloqueia:
# quem decide de verdade e o Orpheus ao abrir; aqui so barramos o caso claro
# de disco errado (outro serial na raiz, ex.: europeu/japones/P3 original).
iso_serial_status() {
  # $1 = caminho da ISO
  local iso="$1" root names name
  command -v dd >/dev/null 2>&1 && command -v od >/dev/null 2>&1 || { echo inconclusive; return; }
  root="$(dd if="$iso" bs=2048 skip=16 count=1 2>/dev/null | od -An -tu1 -v 2>/dev/null | awk '
    { for (i = 1; i <= NF; i++) b[++n] = $i }
    END {
      # PVD: tipo 1 + "CD001"; registro da raiz no offset 156 (0-based)
      if (n < 190 || b[1] != 1 || b[2] != 67 || b[3] != 68 || b[4] != 48 || b[5] != 48 || b[6] != 49) exit
      extent = b[159] + b[160]*256 + b[161]*65536 + b[162]*16777216
      size   = b[167] + b[168]*256 + b[169]*65536 + b[170]*16777216
      if (extent > 0 && size > 0 && size <= 1048576) print extent, size
    }')"
  [ -n "$root" ] || { echo inconclusive; return; }
  set -- $root
  names="$(dd if="$iso" bs=2048 skip="$1" count=$(( ($2 + 2047) / 2048 )) 2>/dev/null \
    | od -An -tu1 -v 2>/dev/null | awk -v size="$2" '
    { for (i = 1; i <= NF; i++) b[++n] = $i }
    END {
      pos = 1
      while (pos <= size && pos <= n) {
        len = b[pos]
        if (len == 0) { pos = (int((pos - 1) / 2048) + 1) * 2048 + 1; continue }
        nlen = b[pos + 32]
        # entradas "." e ".." da raiz tem nome de 1 byte 0/1: pular
        if (!(nlen == 1 && b[pos + 33] <= 1)) {
          name = ""
          for (j = 0; j < nlen; j++) name = name sprintf("%c", b[pos + 33 + j])
          if (name != "") print name
        }
        pos += len
      }
    }')"
  [ -n "$names" ] || { echo inconclusive; return; }
  local wrong=""
  while IFS= read -r name; do
    case "$name" in
      SLUS_216.21|SLUS_216.21\;1) echo ok; return ;;
      S[A-Z][A-Z][A-Z]_[0-9][0-9][0-9].[0-9][0-9]|S[A-Z][A-Z][A-Z]_[0-9][0-9][0-9].[0-9][0-9]\;1)
        wrong="${name%;1}" ;;
    esac
  done <<EOF
$names
EOF
  if [ -n "$wrong" ]; then echo "wrong:$wrong"; else echo inconclusive; fi
}

# Avisa se a glibc do firmware e anterior ao piso do binario (2.30).
# $1 = versao "X.Y" ou vazio (inconclusivo).
glibc_status() {
  case "$1" in
    ''|*[!0-9.]*) echo inconclusive; return ;;
  esac
  awk -v v="$1" 'BEGIN { split(v, a, "."); print (a[1] > 2 || (a[1] == 2 && a[2] >= 30)) ? "ok" : "old" }'
}

restore_governor() {
  local pair
  [ -n "${GOV_SAVED:-}" ] || return 0
  for pair in $GOV_SAVED; do
    echo "${pair#*=}" | $ESUDO tee "${pair%%=*}" >/dev/null 2>&1 || true
  done
  GOV_SAVED=""
}

if [ "${P3_LAUNCHER_LIB_ONLY:-}" = 1 ]; then
  return 0 2>/dev/null || exit 0
fi

# --- Inicio ---
# Marca o que ja veio do ambiente, para o config.txt nao sobrescrever.
for k in P4PC_DEBUG P4PC_RESOLUTION P4PC_VSYNC P4PC_GPU_SKIN \
         P4PC_SKIN_ADAPTIVE P4PC_STICK_DEADZONE P4PC_AXIS_SCALE; do
  eval "[ -n \"\${$k+x}\" ] && ENV_SET_$k=1"
done

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

# --- Plataforma: R36S (KMSDRM) x H700/muOS (Mali fbdev, sem DRM/KMS) ---
# Driver "mali" do nosso SDL3 no H700. Nome de proposito: "offscreen"/"dummy"
# fazem o Orpheus cair em modo de teste. Detalhes: CHANGELOG.md (v0.5.0).
VIDEO_DRIVER=kmsdrm
JOY_ENV=""
H700=0
if [ "$CFW_NAME" = "muOS" ] || { [ -e /dev/disp ] && [ ! -e /dev/dri/card0 ]; }; then
  VIDEO_DRIVER=mali
  H700=1
  # muOS expoe o controle em /dev/input/js0 (SDL_JOYSTICK_LINUX_CLASSIC so aqui;
  # no R36S o evdev esta provado). Deadzone maior e escala linear contra a
  # camera girando sozinha do teste RG40XX-H.
  JOY_ENV="SDL_JOYSTICK_LINUX_CLASSIC=1"
  export P4PC_STICK_DEADZONE=${P4PC_STICK_DEADZONE:-20}
  export P4PC_AXIS_SCALE=${P4PC_AXIS_SCALE:-1.0}
fi
# muOS-Keys so se o get_controls vier vazio; nunca exportar mapping vazio.
if [ -z "$sdl_controllerconfig" ] && [ -f /usr/lib/gamecontrollerdb.txt ]; then
  sdl_controllerconfig="$(grep -m1 ",muOS-Keys," /usr/lib/gamecontrollerdb.txt)"
fi

GAMEDIR=/$directory/ports/persona3fes
CONFDIR="$GAMEDIR/conf"
mkdir -p "$CONFDIR" "$GAMEDIR/gamedata" "$CONFDIR/Orpheus/Persona3FES/cache" "$CONFDIR/mesa-cache"
cd "$GAMEDIR"

# VERSION.txt do pacote manda; sem ele, vale a variavel do topo.
if [ -f "$GAMEDIR/VERSION.txt" ]; then
  v="$(trim "$(head -n 1 "$GAMEDIR/VERSION.txt" 2>/dev/null)")"
  case "$v" in v[0-9]*) PORT_VERSION="$v" ;; esac
fi

# Log: guarda o anterior em log.prev.txt e apaga as copias velhas do log do
# Orpheus, para nao confundir sessao nova com resto da anterior.
LOG_SUFFIX="${P3_TEST_LOG_SUFFIX:-}"
case "$LOG_SUFFIX" in *[!A-Za-z0-9_-]*) LOG_SUFFIX="" ;; esac
LOG_NAME="log${LOG_SUFFIX}.txt"
[ -f "$GAMEDIR/$LOG_NAME" ] && mv -f "$GAMEDIR/$LOG_NAME" "$GAMEDIR/log${LOG_SUFFIX}.prev.txt"
rm -f "$GAMEDIR/orpheus${LOG_SUFFIX}.log" "$GAMEDIR/launch-plan-explain.txt"
> "$GAMEDIR/$LOG_NAME" && exec > >(tee "$GAMEDIR/$LOG_NAME") 2>&1

# Governor restaurado em qualquer saida (normal, erro, Ctrl+C, kill/TERM).
GOV_SAVED=""
trap restore_governor EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

parse_config "$GAMEDIR/config.txt"
DEBUG=${P4PC_DEBUG:-0}

echo "== Persona 3 FES (Orpheus) R36S/H700 $PORT_VERSION =="
echo "data: $(date)"
echo "sistema: $(uname -a)"
echo "modelo: $(tr -d '\0' < /proc/device-tree/model 2>/dev/null || echo desconhecido)"
echo "CFW: $CFW_NAME  arch: $DEVICE_ARCH  tela: ${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}  debug: $DEBUG"
free -m 2>/dev/null || free 2>/dev/null || echo "memoria: (free indisponivel)"
GLIBC_LINE="$(ldd --version 2>/dev/null | head -n 1)"
GLIBC_VER="$(printf '%s' "$GLIBC_LINE" | grep -oE '[0-9]+\.[0-9]+' | tail -n 1)"
echo "glibc: ${GLIBC_LINE:-desconhecida (ldd indisponivel)}"
case "$(glibc_status "$GLIBC_VER")" in
  old) echo "AVISO: glibc $GLIBC_VER e anterior ao piso 2.30 do binario: firmware antigo demais, o jogo provavelmente nao abre. Atualize o firmware." ;;
  inconclusive) echo "aviso: nao deu para confirmar a versao da glibc (piso do binario: 2.30)" ;;
esac
echo "video: SDL_VIDEODRIVER=$VIDEO_DRIVER joystick: ${JOY_ENV:-evdev} deadzone: ${P4PC_STICK_DEADZONE:-padrao}"
# Diagnostico detalhado so com P4PC_DEBUG=1: o padrao e log enxuto, com pouca
# escrita no cartao SD durante o jogo (hipotese: log pesado ajuda a engasgar).
if [ "$DEBUG" = 1 ]; then
  echo "controllerconfig: $sdl_controllerconfig"
  echo "--- dispositivos de entrada (debug) ---"
  ls -l /dev/input/ /dev/input/by-path/ /dev/fb0 /dev/disp 2>/dev/null
  grep -E "^(N|H|B: ABS|B: KEY)=" /proc/bus/input/devices 2>/dev/null
fi

# A ISO do jogador: qualquer nome .iso/.ISO em gamedata/ (ou na raiz da pasta).
ISO=""
for f in "$GAMEDIR"/gamedata/*.iso "$GAMEDIR"/gamedata/*.ISO \
         "$GAMEDIR"/*.iso "$GAMEDIR"/*.ISO; do
  if [ -f "$f" ]; then ISO="$f"; break; fi
done
if [ -z "$ISO" ]; then
  pm_message "Persona 3 FES: coloque a ISO da sua copia do jogo em ports/persona3fes/gamedata/ e abra de novo."
  echo "ERRO: nenhuma ISO encontrada em $GAMEDIR/gamedata"
  sleep 5
  pm_finish
  exit 1
fi
echo "ISO: $ISO ($(stat -c %s "$ISO" 2>/dev/null) bytes)"
ISO_STATUS="$(iso_serial_status "$ISO")"
case "$ISO_STATUS" in
  ok)
    echo "ISO conferida: SLUS_216.21 na raiz (americana ou modificada a partir dela)" ;;
  wrong:*)
    echo "ERRO: esta ISO nao e o Persona 3 FES americano (SLUS-21621): serial na raiz = ${ISO_STATUS#wrong:}. Versoes japonesa/europeia e o Persona 3 original nao funcionam; troque pela ISO americana, limpa ou traduzida a partir dela."
    pm_message "Persona 3 FES: ISO errada (${ISO_STATUS#wrong:}). Precisa ser a americana SLUS-21621, limpa ou traduzida a partir dela. Veja persona3fes/log.txt."
    sleep 5
    pm_finish
    exit 1 ;;
  *)
    echo "aviso: nao deu para conferir o serial da ISO (leitura ISO9660 inconclusiva); seguindo mesmo assim - precisa ser a americana SLUS-21621, limpa ou modificada a partir dela." ;;
esac

export XDG_DATA_HOME="$CONFDIR"
export LD_LIBRARY_PATH="$GAMEDIR/libs.${DEVICE_ARCH}:$LD_LIBRARY_PATH"
[ -n "$sdl_controllerconfig" ] && export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

# --- EGL/GLES do firmware: detectar os sonames reais (libEGL.so sem versao
# nos firmwares Mali) e passar o caminho completo ao SDL3. Nenhuma biblioteca
# de GPU vai no pacote: e sempre a do sistema. (CHANGELOG v0.2.1) ---
GPU_DIRS="/usr/lib/aarch64-linux-gnu /usr/lib /usr/local/lib /lib/aarch64-linux-gnu /lib /usr/lib/mali /usr/local/lib/mali /opt/mali/lib /opt/libmali/lib"
if [ "$DEBUG" = 1 ]; then
  echo "--- bibliotecas de GPU do firmware (debug) ---"
  ls -l /dev/mali0 /dev/dri/* 2>/dev/null
  for d in $GPU_DIRS; do
    ls -l "$d"/libEGL.so* "$d"/libGLESv2.so* "$d"/libgbm.so* "$d"/libdrm.so* "$d"/libmali.so* 2>/dev/null
  done
  command -v ldconfig >/dev/null 2>&1 && ldconfig -p 2>/dev/null | grep -iE 'libEGL|libGLES|libgbm|libdrm|libmali'
fi

find_gpu_lib() {
  for name in "$@"; do
    for d in $GPU_DIRS; do
      if [ -e "$d/$name" ]; then echo "$d/$name"; return 0; fi
    done
  done
  return 1
}

EGL_LIB=$(find_gpu_lib libEGL.so libEGL.so.1 libmali.so.1 libmali.so)
GLES_LIB=$(find_gpu_lib libGLESv2.so libGLESv2.so.2 libmali.so.1 libmali.so)
EGL_ALT=$(find_gpu_lib libEGL.so.1 libmali.so.1 libEGL.so)
GLES_ALT=$(find_gpu_lib libGLESv2.so.2 libmali.so.1 libGLESv2.so)
echo "EGL escolhido:  ${EGL_LIB:-nenhum encontrado}"
echo "GLES escolhido: ${GLES_LIB:-nenhum encontrado}"

set_gpu_libs() {
  if [ -n "$1" ]; then
    export SDL_EGL_LIBRARY="$1"
    export SDL_VIDEO_EGL_DRIVER="$1"
    case ":$LD_LIBRARY_PATH:" in *":$(dirname "$1"):"*) ;; *) export LD_LIBRARY_PATH="$(dirname "$1"):$LD_LIBRARY_PATH" ;; esac
  fi
  if [ -n "$2" ]; then
    export SDL_OPENGL_LIBRARY="$2"
    export SDL_VIDEO_GL_DRIVER="$2"
    case ":$LD_LIBRARY_PATH:" in *":$(dirname "$2"):"*) ;; *) export LD_LIBRARY_PATH="$(dirname "$2"):$LD_LIBRARY_PATH" ;; esac
  fi
  echo "SDL_EGL_LIBRARY=$SDL_EGL_LIBRARY SDL_OPENGL_LIBRARY=$SDL_OPENGL_LIBRARY"
}
set_gpu_libs "$EGL_LIB" "$GLES_LIB"

# --- Desempenho: NAO definir SDL_AUDIODRIVER (o Orpheus trata qualquer valor
# como execucao de teste e desliga pacing/render thread). Motivos de cada
# variavel abaixo: CHANGELOG.md (v0.3.0 em diante). ---
unset SDL_AUDIODRIVER
export P4PC_PACING=${P4PC_PACING:-carry}
export P4PC_RENDER_THREAD=${P4PC_RENDER_THREAD:-1}
export P4PC_RENDER_THREAD_DEPTH=${P4PC_RENDER_THREAD_DEPTH:-3}
export SDL_AUDIO_DEVICE_SAMPLE_FRAMES=${SDL_AUDIO_DEVICE_SAMPLE_FRAMES:-4096}
export P4PC_ISO="$ISO"
export P4PC_FULLSCREEN=1
export P4PC_WINDOW_W=${DISPLAY_WIDTH:-640}
export P4PC_WINDOW_H=${DISPLAY_HEIGHT:-480}
export P4PC_ASPECT="4:3"
export P4PC_PRESENT_FIT="4:3"
export P4PC_RASTER_CACHE=${P4PC_RASTER_CACHE:-1}
# Resolucao interna: ambiente/config mandam; padrao 480x336 no R36S e
# 640x448 (nativa) no H700, que rodou folgado no teste do RG40XX-H.
if [ "$H700" = 1 ]; then
  export P4PC_RESOLUTION=${P4PC_RESOLUTION:-640x448}
else
  export P4PC_RESOLUTION=${P4PC_RESOLUTION:-480x336}
fi
export P4PC_AXRNA_REALTIME=${P4PC_AXRNA_REALTIME:-1}
export P4PC_FEEDBACK_HALF=${P4PC_FEEDBACK_HALF:-2}
export P4PC_INVALIDATE_DS=${P4PC_INVALIDATE_DS:-1}
export P4PC_FRAMES_IN_FLIGHT=${P4PC_FRAMES_IN_FLIGHT:-2}
export P4PC_SPIN_US=${P4PC_SPIN_US:-0}
export P4PC_SPU_INTERP=${P4PC_SPU_INTERP:-linear}
# Skinning adaptativo em teste: CPU e padrao e unico modo em batalha (a
# musica nao pode falhar); GPU so em exploracao pesada, com trava de audio.
export P4PC_GPU_SKIN=${P4PC_GPU_SKIN:-0}
export P4PC_SKIN_ADAPTIVE=${P4PC_SKIN_ADAPTIVE:-1}
export P4PC_RENDER_CPU=${P4PC_RENDER_CPU:-1}
export P4PC_FRAMERATE=${P4PC_FRAMERATE:-30}
# Vsync: off no R36S (painel 106,7 Hz quantizava o quadro), on no H700
# (painel 60 Hz, contra menu tremendo/tearing). Config/ambiente mandam.
if [ "$H700" = 1 ]; then
  export P4PC_VSYNC=${P4PC_VSYNC:-on}
else
  export P4PC_VSYNC=${P4PC_VSYNC:-off}
fi
export P4PC_UPDATE_CHECK=0
# Estatisticas detalhadas so no debug; no padrao ficam as linhas essenciais
# de perf do proprio jogo (p4diag) e este cabecalho enxuto.
if [ "$DEBUG" = 1 ]; then
  export P4PC_PACE_LOG=${P4PC_PACE_LOG:-1}
  export P4PC_RENDER_THREAD_STATS=${P4PC_RENDER_THREAD_STATS:-1}
else
  export P4PC_PACE_LOG=${P4PC_PACE_LOG:-0}
  export P4PC_RENDER_THREAD_STATS=${P4PC_RENDER_THREAD_STATS:-0}
fi
export MESA_SHADER_CACHE_DIR="$CONFDIR/mesa-cache"
export MESA_SHADER_CACHE_MAX_SIZE=64M
echo "resolucao interna: $P4PC_RESOLUTION  vsync: $P4PC_VSYNC  gpu_skin: $P4PC_GPU_SKIN  skin_adaptativo: $P4PC_SKIN_ADAPTIVE"

# Governor de CPU/GPU em performance durante o jogo; o trap restaura o
# anterior em qualquer saida. Sem permissao, segue sem ele.
for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor \
           /sys/class/devfreq/*mali*/governor /sys/class/devfreq/*gpu*/governor; do
  [ -f "$gov" ] || continue
  case " $GOV_SAVED " in *" $gov="*) continue ;; esac
  GOV_SAVED="$GOV_SAVED $gov=$(cat "$gov" 2>/dev/null)"
  echo performance | $ESUDO tee "$gov" >/dev/null 2>&1 || true
done
if [ "$DEBUG" = 1 ]; then
  echo "governors: $(for g in /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor /sys/class/devfreq/*mali*/governor /sys/class/devfreq/*gpu*/governor; do [ -f "$g" ] && echo "$g=$(cat "$g" 2>/dev/null)"; done)"
  echo "freq CPU: $(for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq; do [ -f "$f" ] && echo "$f=$(cat "$f" 2>/dev/null)"; done)"
  echo "devfreq: $(ls /sys/class/devfreq/ 2>/dev/null)"
fi

$ESUDO chmod +x "$GAMEDIR/p3pc.${DEVICE_ARCH}"

$GPTOKEYB "p3pc.${DEVICE_ARCH}" &
pm_platform_helper "$GAMEDIR/p3pc.${DEVICE_ARCH}"

NICE=""
# nice avisa e executa mesmo sem permissao: testar de verdade se pegou.
if nice -n -5 sh -c 'test "$(nice)" -lt 0' 2>/dev/null; then NICE="nice -n -5"; fi
echo "prioridade: ${NICE:-normal} (nice atual: $(nice 2>/dev/null))"

run_game() {
  # $1 = SDL_VIDEODRIVER (vazio = automatico). Define RC e ELAPSED.
  local start
  start=$(date +%s)
  env $JOY_ENV SDL_VIDEODRIVER=$1 $NICE ./p3pc.${DEVICE_ARCH}
  RC=$?
  ELAPSED=$(( $(date +%s) - start ))
  echo "p3pc (${1:-automatico}) saiu com codigo $RC apos ${ELAPSED}s"
}

run_game "$VIDEO_DRIVER"

# Fallbacks so em falha real e rapida na abertura (should_retry): primeiro os
# sonames alternativos de EGL/GLES, depois o driver SDL automatico. Saida por
# sinal (137/143/130) nunca reabre.
if should_retry "$RC" "$ELAPSED" && { [ "$EGL_ALT" != "$EGL_LIB" ] || [ "$GLES_ALT" != "$GLES_LIB" ]; }; then
  echo "tentando de novo ($VIDEO_DRIVER) com EGL/GLES alternativos..."
  set_gpu_libs "$EGL_ALT" "$GLES_ALT"
  run_game "$VIDEO_DRIVER"
fi
if should_retry "$RC" "$ELAPSED"; then
  echo "tentando de novo com driver de video SDL automatico..."
  # Nunca herdar offscreen/dummy: viraria modo de teste no Orpheus.
  run_game ""
fi

restore_governor

# Copia o log do Orpheus para a raiz da pasta do port, facil de mandar de volta.
[ -f "$CONFDIR/Orpheus/Persona3FES/orpheus.log" ] && cp -f "$CONFDIR/Orpheus/Persona3FES/orpheus.log" "$GAMEDIR/orpheus${LOG_SUFFIX}.log"
[ -f "$CONFDIR/Orpheus/Persona3FES/launch-plan-explain.txt" ] && cp -f "$CONFDIR/Orpheus/Persona3FES/launch-plan-explain.txt" "$GAMEDIR/"

pm_finish
