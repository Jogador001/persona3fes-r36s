#!/bin/bash
# Troca o idioma do Persona 3 FES (Orpheus) entre English e Portugues.
# So grava a escolha em persona3fes/conf/idioma.txt e mostra qual ficou;
# quem aplica e o launcher principal ("Persona 3 FES.sh"):
# - english: ISO americana limpa, sem mod.
# - portugues: mesma ISO limpa + arquivos da traducao em persona3fes/mods/pt-br/ (--mods).
# A ISO americana continua obrigatoria sempre. Se a sua ISO ja e a modificada PT-BR,
# o modo english nao desfaz a traducao dela.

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
mkdir -p "$CONFDIR"
IDIOMA_FILE="$CONFDIR/idioma.txt"

ATUAL=""
[ -f "$IDIOMA_FILE" ] && ATUAL=$(tr -d ' \t\r\n' < "$IDIOMA_FILE" | tr 'A-Z' 'a-z')
if [ "$ATUAL" = "portugues" ]; then
  NOVO=english
  ROTULO="English (ISO limpa, sem mod)"
else
  NOVO=portugues
  ROTULO="Portugues (ISO limpa + mod PT-BR em mods/pt-br)"
fi
echo "$NOVO" > "$IDIOMA_FILE"

pm_message "Persona 3 FES: idioma agora e $ROTULO. Abra o jogo pelo item Persona 3 FES."
sleep 4
pm_finish
