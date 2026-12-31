#!/bin/bash
# Persona 3 FES (Orpheus) para R36S / dArkOSRE - port nativo aarch64, sem dados do jogo:
# a ISO da sua copia vai em ports/persona3fes/gamedata/ (veja o LEIA-ME dentro da pasta).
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
mkdir -p "$CONFDIR" "$GAMEDIR/gamedata"
cd "$GAMEDIR"

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

echo "== Persona 3 FES (Orpheus) R36S =="
echo "data: $(date)"
echo "sistema: $(uname -a)"
echo "CFW: $CFW_NAME  arch: $DEVICE_ARCH  tela: ${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}"
echo "gamedata:"
ls -la "$GAMEDIR/gamedata"

# A ISO do jogador: o primeiro .iso dentro de gamedata/
ISO=""
for f in "$GAMEDIR"/gamedata/*.iso "$GAMEDIR"/gamedata/*.ISO; do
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

# Video/audio direto no hardware, sem servidor grafico: SDL3 KMSDRM + OpenGL ES, ALSA.
export SDL_VIDEODRIVER=kmsdrm
export SDL_AUDIODRIVER=alsa

# Orpheus: tela 640x480 do R36S, imagem 4:3 na resolucao nativa do jogo (640x448), 30 FPS.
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

# Idioma: conf/idioma.txt guarda "english" ou "portugues" (troque pelo item
# "Persona 3 FES - Trocar idioma" na lista de Ports, ou editando o arquivo).
# - english: ISO americana limpa, sem mod.
# - portugues: a MESMA ISO limpa + arquivos da traducao PT-BR em mods/pt-br/
#   (arquivos inteiros nos caminhos do disco), ativados com --mods.
# A ISO americana e obrigatoria sempre: codigo e assets vem dela. O seletor troca
# so os arquivos de texto/mod. Se a sua ISO ja e a modificada PT-BR, o modo english
# NAO desfaz a traducao dela; para trocar de verdade use a ISO limpa + pasta do mod.
IDIOMA_FILE="$CONFDIR/idioma.txt"
IDIOMA=""
[ -f "$IDIOMA_FILE" ] && IDIOMA=$(tr -d ' \t\r\n' < "$IDIOMA_FILE" | tr 'A-Z' 'a-z')
case "$IDIOMA" in
  english|portugues) ;;
  *)
    if [ -n "$(ls -A "$GAMEDIR/mods/pt-br" 2>/dev/null | grep -v '^LEIA-ME.txt$')" ]; then
      IDIOMA=portugues
    else
      IDIOMA=english
    fi
    echo "$IDIOMA" > "$IDIOMA_FILE"
    ;;
esac
echo "idioma: $IDIOMA"

MOD_ARGS=""
if [ "$IDIOMA" = "portugues" ]; then
  if [ -n "$(ls -A "$GAMEDIR/mods/pt-br" 2>/dev/null | grep -v '^LEIA-ME.txt$')" ]; then
    MOD_ARGS="--mods $GAMEDIR/mods/pt-br"
    echo "mod PT-BR ativado: $GAMEDIR/mods/pt-br"
  else
    echo "AVISO: idioma portugues, mas mods/pt-br esta vazia; rodando a ISO como esta (se ela ja for a traduzida, continua em PT-BR)."
  fi
fi

$ESUDO chmod +x "$GAMEDIR/p3pc.${DEVICE_ARCH}"

$GPTOKEYB "p3pc.${DEVICE_ARCH}" &
pm_platform_helper "$GAMEDIR/p3pc.${DEVICE_ARCH}"

./p3pc.${DEVICE_ARCH} $MOD_ARGS
echo "p3pc saiu com codigo $?"

# Copia o log do Orpheus para a raiz da pasta do port, facil de mandar de volta.
for l in "$CONFDIR"/Orpheus/Persona3FES/orpheus.log "$CONFDIR"/Orpheus/Persona3FES/launch-plan-explain.txt; do
  [ -f "$l" ] && cp -f "$l" "$GAMEDIR/"
done

pm_finish
