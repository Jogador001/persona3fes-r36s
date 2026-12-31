#!/bin/bash
# Persona 3 FES (Orpheus) para R36S - port nativo aarch64, sem interface:
# abre direto no jogo. Sem dados do jogo: a ISO da sua copia vai em
# ports/persona3fes/gamedata/ (veja o LEIA-ME dentro da pasta).
# O idioma e o da ISO: americana limpa = ingles; modificada PT-BR = portugues.
# Sair do jogo: Select + Start (gptokeyb).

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

GAMEDIR=/$directory/ports/persona3fes
CONFDIR="$GAMEDIR/conf"
mkdir -p "$CONFDIR" "$GAMEDIR/gamedata" "$CONFDIR/Orpheus/Persona3FES/cache" "$CONFDIR/mesa-cache"
cd "$GAMEDIR"

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

echo "== Persona 3 FES (Orpheus) R36S v0.2.0 =="
echo "data: $(date)"
echo "sistema: $(uname -a)"
echo "CFW: $CFW_NAME  arch: $DEVICE_ARCH  tela: ${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}"

# A ISO do jogador: qualquer nome .iso/.ISO em gamedata/ (ou na raiz da pasta do port).
# Aceita a americana limpa e modificadas baseadas nela (traducao PT-BR etc.) com o
# executavel original intacto. O idioma do jogo e o idioma da ISO.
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

export XDG_DATA_HOME="$CONFDIR"
export LD_LIBRARY_PATH="$GAMEDIR/libs.${DEVICE_ARCH}:$LD_LIBRARY_PATH"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

# Audio direto no hardware. Video: SDL3 KMSDRM + OpenGL ES (sem servidor grafico),
# com uma unica nova tentativa automatica se o KMSDRM falhar logo na abertura.
export SDL_AUDIODRIVER=alsa

# Otimizacoes (referencia: ports nativos do R36S, ex. Persona 4 Golden/NextOS):
# resolucao nativa do jogo 640x448 em tela 640x480 4:3, 30 FPS, vsync, cache de
# shaders persistente na pasta conf (aberturas seguintes mais rapidas), sem
# checagem de update e nenhum extra pesado ligado.
export P4PC_ISO="$ISO"
export P4PC_FULLSCREEN=1
export P4PC_WINDOW_W=640
export P4PC_WINDOW_H=480
export P4PC_ASPECT="4:3"
export P4PC_PRESENT_FIT="4:3"
export P4PC_RESOLUTION=native
export P4PC_FRAMERATE=30
export P4PC_VSYNC=on
export P4PC_UPDATE_CHECK=0
export MESA_SHADER_CACHE_DIR="$CONFDIR/mesa-cache"
export MESA_SHADER_CACHE_MAX_SIZE=64M

# Governor de CPU em performance durante o jogo, restaurando o anterior ao sair.
# Se nao houver permissao, segue sem ele (sem quebrar).
GOV_SAVED=""
for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -f "$gov" ] || continue
  GOV_SAVED="$GOV_SAVED $gov=$(cat "$gov" 2>/dev/null)"
  echo performance | $ESUDO tee "$gov" >/dev/null 2>&1 || true
done
restore_governor() {
  for pair in $GOV_SAVED; do
    echo "${pair#*=}" | $ESUDO tee "${pair%%=*}" >/dev/null 2>&1 || true
  done
}

$ESUDO chmod +x "$GAMEDIR/p3pc.${DEVICE_ARCH}"

$GPTOKEYB "p3pc.${DEVICE_ARCH}" &
pm_platform_helper "$GAMEDIR/p3pc.${DEVICE_ARCH}"

START=$(date +%s)
SDL_VIDEODRIVER=kmsdrm ./p3pc.${DEVICE_ARCH}
RC=$?
ELAPSED=$(( $(date +%s) - START ))
echo "p3pc (kmsdrm) saiu com codigo $RC apos ${ELAPSED}s"

# Fallback unico: KMSDRM falhou rapido (variante de tela/driver) -> driver SDL automatico.
if [ "$RC" -ne 0 ] && [ "$ELAPSED" -lt 20 ]; then
  echo "tentando de novo com driver de video SDL automatico..."
  ./p3pc.${DEVICE_ARCH}
  RC=$?
  echo "p3pc (automatico) saiu com codigo $RC"
fi

restore_governor

# Copia o log do Orpheus para a raiz da pasta do port, facil de mandar de volta.
for l in "$CONFDIR"/Orpheus/Persona3FES/orpheus.log "$CONFDIR"/Orpheus/Persona3FES/launch-plan-explain.txt; do
  [ -f "$l" ] && cp -f "$l" "$GAMEDIR/"
done

pm_finish
