#!/bin/bash
# Persona 3 FES (Orpheus) para R36S e H700/muOS - port nativo aarch64, sem interface:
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

# --- Plataforma: R36S (KMSDRM) x H700/muOS (Mali fbdev) ---
# muOS/H700 nao tem DRM/KMS: o kmsdrm nem inicializa ("No available video
# device", log do testador RG40XX-H). La o caminho certo e o driver "mali"
# do nosso SDL3 (EGL window surface no fbdev da ARM, flip da GPU, sem copia
# CPU -- substitui o workaround offscreen+glReadPixels do testador, ~12 FPS).
# Nome "mali" de proposito: "offscreen"/"dummy" fazem o Orpheus cair em
# modo de teste (player run 0, sem telemetria).
VIDEO_DRIVER=kmsdrm
JOY_ENV=""
H700=0
if [ "$CFW_NAME" = "muOS" ] || { [ -e /dev/disp ] && [ ! -e /dev/dri/card0 ]; }; then
  VIDEO_DRIVER=mali
  H700=1
  # muOS expoe o controle em /dev/input/js0; o SDL3 nao varre esse caminho
  # sem a variavel. So no H700: no R36S o evdev esta provado e o classico
  # desloca os eixos analogicos (foi o bug do testador).
  JOY_ENV="SDL_JOYSTICK_LINUX_CLASSIC=1"
  # Teste RG40XX-H v0.5.0: camera girando sozinha mesmo com deadzone 8.
  # 8% radial = 2621/32767 e axis_scale 1.33 amplifica qualquer drift de
  # repouso do js0/muOS-Keys ate virar comando de camera. No H700: deadzone
  # 20% e escala linear 1.0 (R36S intocado). Se ainda girar, o log novo traz
  # o mapping inteiro + dispositivos para medir o eixo exato.
  export P4PC_STICK_DEADZONE=${P4PC_STICK_DEADZONE:-20}
  export P4PC_AXIS_SCALE=${P4PC_AXIS_SCALE:-1.0}
fi
# Licao do launcher do testador, sem o risco dele: ele sobrescrevia o
# mapping sempre; aqui o muOS-Keys so entra se o get_controls vier vazio,
# e nunca exportamos mapping vazio.
if [ -z "$sdl_controllerconfig" ] && [ -f /usr/lib/gamecontrollerdb.txt ]; then
  sdl_controllerconfig="$(grep -m1 ",muOS-Keys," /usr/lib/gamecontrollerdb.txt)"
fi

GAMEDIR=/$directory/ports/persona3fes
CONFDIR="$GAMEDIR/conf"
mkdir -p "$CONFDIR" "$GAMEDIR/gamedata" "$CONFDIR/Orpheus/Persona3FES/cache" "$CONFDIR/mesa-cache"
cd "$GAMEDIR"

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

echo "== Persona 3 FES (Orpheus) R36S/H700 v0.6.0-teste+h700fix =="
echo "data: $(date)"
echo "sistema: $(uname -a)"
echo "CFW: $CFW_NAME  arch: $DEVICE_ARCH  tela: ${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}"
echo "video: SDL_VIDEODRIVER=$VIDEO_DRIVER joystick: ${JOY_ENV:-evdev} deadzone: ${P4PC_STICK_DEADZONE:-padrao}"
echo "controllerconfig: $sdl_controllerconfig"
echo "--- dispositivos de entrada (diagnostico H700) ---"
ls -l /dev/input/ /dev/input/by-path/ 2>/dev/null
cat /proc/bus/input/devices 2>/dev/null | grep -E "^(N|H|B: ABS|B: KEY)="
ls -l /dev/input/ /dev/fb0 /dev/disp 2>/dev/null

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
[ -n "$sdl_controllerconfig" ] && export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

# --- EGL/GLES do firmware (correcao v0.2.1) ---
# O SDL3 procura por padrao "libGLESv2.so.2" e "libEGL.so.1" via dlopen, mas os
# firmwares Mali do R36S (dArkOSRE/ArkOS) costumam expor "libGLESv2.so" e
# "libEGL.so" (sem versao), apontando para o libmali. Resultado no teste real:
# "Can't load EGL/GL library on window creation" e tela preta. As variaveis
# antigas do SDL2 (SDL_VIDEO_EGL_DRIVER/SDL_VIDEO_GL_DRIVER) sao ignoradas pelo
# SDL3; as certas sao SDL_EGL_LIBRARY e SDL_OPENGL_LIBRARY. Aqui detectamos os
# arquivos reais do firmware e exportamos o caminho completo. Nenhuma biblioteca
# de GPU vai dentro do pacote: e sempre a do sistema.
GPU_DIRS="/usr/lib/aarch64-linux-gnu /usr/lib /usr/local/lib /lib/aarch64-linux-gnu /lib /usr/lib/mali /usr/local/lib/mali /opt/mali/lib /opt/libmali/lib"
echo "--- bibliotecas de GPU do firmware ---"
ls -l /dev/mali0 /dev/dri/* 2>/dev/null
for d in $GPU_DIRS; do
  ls -l "$d"/libEGL.so* "$d"/libGLESv2.so* "$d"/libgbm.so* "$d"/libdrm.so* "$d"/libmali.so* 2>/dev/null
done
command -v ldconfig >/dev/null 2>&1 && ldconfig -p 2>/dev/null | grep -iE 'libEGL|libGLES|libgbm|libdrm|libmali'

find_gpu_lib() {
  # $1..: nomes candidatos em ordem de preferencia; imprime o primeiro caminho existente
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
  # $1 = EGL, $2 = GLES (caminhos completos ou vazios)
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

# --- Desempenho (correcao v0.3.0): NAO definir SDL_AUDIODRIVER ---
# No teste real da v0.2.1 o jogo abriu e as cutscenes ficaram perfeitas, mas a
# gameplay ficou lenta e o audio picotado. Causa (codigo do Orpheus,
# src/platform/config/p4cfg.c): p4cfg_player_run() trata QUALQUER SDL_AUDIODRIVER
# definido como "execucao de teste/harness" e devolve 0. Com isso o port caia
# nos padroes de teste: frame pacing "legacy" (um quadro com mais de 16,7 ms de
# CPU despenca de 30 para 15-20 FPS, mesmo com a CPU longe de saturada) e render
# thread desligada (a thread do jogo esperava a GPU/swap a cada quadro). Tambem
# desligava a telemetria de FPS no log. O SDL3 deste pacote so tem ALSA como
# driver de audio real, entao sem a variavel ele usa ALSA do mesmo jeito -- e o
# Orpheus volta a se reconhecer como execucao de jogador: pacing "carry" (quadro
# de ate 2 ticks ainda vira no tempo), render thread ligada e linhas p4diag: perf
# a cada 10 s no log (fps/busy por area, sem nada na tela).
unset SDL_AUDIODRIVER
# Cinto e suspensorio: mesmo se a deteccao de "jogador" mudar um dia, estes sao
# os modos certos para o R36S. Render thread com profundidade 2 absorve um
# engasgo de GPU/swap sem travar a thread do jogo (custo: ate 1 quadro a mais
# de latencia). PACE_LOG deixa uma linha de cadencia a cada 600 quadros no log.
export P4PC_PACING=carry
export P4PC_PACE_LOG=1
export P4PC_RENDER_THREAD=1
export P4PC_RENDER_THREAD_DEPTH=3
# Audio: buffer do dispositivo maior (4096 quadros ~= 85 ms a 48 kHz). No log
# da v0.3.0 os callbacks nunca atrasaram (late=0), mas o stream de musica
# secava (stream-gaps) porque o produtor anda no ritmo dos quadros: a cura
# principal e o FPS subir; o buffer maior amortece os picos. Custo: latencia
# de audio maior. SPU linear = mixer mais barato que o gaussiano do PS2.
# (audio.latency do Orpheus so afeta Android; no Linux quem manda e este hint.)
export SDL_AUDIO_DEVICE_SAMPLE_FRAMES=4096

# Otimizacoes (referencia: ports nativos do R36S, ex. Persona 4 Golden/NextOS):
# resolucao nativa do jogo 640x448 em tela 640x480 4:3, 30 FPS, vsync, cache de
# shaders persistente na pasta conf (aberturas seguintes mais rapidas), sem
# checagem de update e nenhum extra pesado ligado.
export P4PC_ISO="$ISO"
export P4PC_FULLSCREEN=1
# Janela = tela real (R36S/RG40XX-H 640x480; H700 720x480/720x720 idem).
export P4PC_WINDOW_W=${DISPLAY_WIDTH:-640}
export P4PC_WINDOW_H=${DISPLAY_HEIGHT:-480}
export P4PC_ASPECT="4:3"
export P4PC_PRESENT_FIT="4:3"
# --- Desempenho (v0.3.1): logs reais da v0.3.0 no R36S do Carlos ---
# Dialogos a 30 FPS, mas areas pesadas a 15-21 FPS com busy da thread do jogo
# de so 16-33% e tempos de quadro quantizados (47/57/66/76 ms = multiplos do
# refresh de 106,7 Hz do painel): o gargalo e espera de GPU/swap/driver Mali
# (render thread), nao CPU do jogo saturada. O audio picota junto: o stream
# de musica seca quando os quadros atrasam (stream-gaps no log, callbacks
# late=0). Alavancas, todas de launcher:
# - P4PC_RASTER_CACHE=1: cache de uploads de textura/fonte identicos (menu/UI
#   reenviava os mesmos rasters todo quadro); igualdade exata verificada.
# - Resolucao interna 480x336 (75% linear, 56% dos pixels de 640x448): menos
#   fill/blit/feedback fullscreen no Mali tile-based. Custo: imagem um pouco
#   mais suave no upscale p/ 640x480; texto perde um pouco de nitidez.
# - P4PC_VSYNC=off: sem esperar o blank de 106,7 Hz no swap (quantizava o
#   quadro e bloqueava no driver); o pacing carry segura os 30 Hz pelo
#   relogio. Risco: tearing, improvavel no flip do KMSDRM.
# - Render thread depth 3 (acima): absorve engasgo maior; +1 quadro latencia.
export P4PC_RASTER_CACHE=1
export P4PC_RESOLUTION=480x336
# H700 (log RG40XX-H v0.5.0): 27-30 FPS folgado, busy 15-28%, swap 0,11 ms,
# gaps de audio 9 na sessao -- sobra para a resolucao nativa do jogo.
# 480x336 em upscale era o "pixelado" do testador. So H700; R36S mantem 480x336.
[ "$H700" = 1 ] && export P4PC_RESOLUTION=640x448
# --- Desempenho (v0.4.0): patches nossos no Orpheus + fila GPU regulada ---
# Teste da v0.3.1: imagem suave nao incomodou, mas audio picotou igual e o FPS
# seguiu instavel. Causas no codigo: (1) o stream de musica seca porque o
# modelo IOP abre espaco de transferencia no ritmo dos passes do jogo (lento),
# nao no consumo real do mixer -- buffer maior nao cura; (2) todo present faz
# copia fullscreen do frame anterior (feedback) + blit, forcando resolve de
# tiles no Mali; (3) depth/stencil nunca sao invalidados (store de tiles a toa);
# (4) sem fence ring, a fila GPU so e limitada pelo swap (engasgo de repente).
# Patches (repo/patches/orpheus-r36s-perf.patch), todos atras de env:
# - P4PC_AXRNA_REALTIME=1: reporta consumo real do mixer (menos o atraso IOP),
#   cada pass repoe o ring ate a janela; audio para de secar mesmo abaixo de 30 FPS.
# - P4PC_FEEDBACK_HALF=1: frame anterior guardado em meia resolucao (1/4 dos pixels).
# - P4PC_INVALIDATE_DS=1: invalida depth/stencil apos o present.
# - P4PC_FRAMES_IN_FLIGHT=2: fence por frame regula a fila GPU (vsync off).
# - P4PC_SPIN_US=0: sem spin ocioso no fim do tick (CPU p/ render/audio).
# Binario recompilado com P4_OPT=O3 e P4_PORT64_OPT=O3 (era O2; SDL ja era O3).
export P4PC_AXRNA_REALTIME=1
export P4PC_FEEDBACK_HALF=2
export P4PC_INVALIDATE_DS=1
export P4PC_FRAMES_IN_FLIGHT=2
export P4PC_SPIN_US=0
export P4PC_SPU_INTERP=linear
export P4PC_GPU_SKIN=0
export P4PC_SKIN_ADAPTIVE=1 # v0.6.0-teste: CPU padrao/batalha (som primeiro), GPU so exploracao pesada c/ trava de gaps
export P4PC_RENDER_CPU=1
export P4PC_RENDER_THREAD_STATS=1
export P4PC_FRAMERATE=30
export P4PC_VSYNC=off
# H700: painel 60 Hz e swap interval -1 (adaptativo) com vsync off = menu
# tremendo/tearing no relato do testador. Vsync on so no H700: 30 FPS cai em
# todo segundo blank, cadencia limpa. R36S (106,7 Hz) mantem off.
[ "$H700" = 1 ] && export P4PC_VSYNC=on
export P4PC_UPDATE_CHECK=0
# --- Desempenho (v0.5.0): log da v0.4.0 no R36S (sessao de 1344 s) ---
# Melhorou muito (som estavel no geral, dialogos a 30 FPS), mas os criterios
# nao fecharam: areas medias a 15-22 FPS, batalha a 11,6-16,4 FPS, tudo com
# busy da thread do jogo em 13-20% = espera de GPU/present, nao CPU. Logo:
# - Resolucao MANTIDA em 480x336: o Carlos perguntou se a CPU ociosa nao pode
#   ajudar em vez de so baixar resolucao. Pode, em parte: busy% do log e so
#   da thread do jogo; render thread/audio/IO ja usam outros nucleos, mas
#   sem afinidade e com skinning na GPU. Entao: P4PC_GPU_SKIN=0 (blend dos
#   vertices volta para a CPU, que esta ociosa, e alivia o vertex shader da
#   Mali), P4PC_RENDER_CPU=1 (render thread fixa num nucleo proprio, sem
#   migrar para o nucleo do jogo) e RENDER_THREAD_STATS=1 no log para medir
#   onde o driver gasta. Ressalva honesta: CPU e GPU dividem a mesma banda
#   de memoria; ajudar consome banda, por isso o feedback reduzido fica.
# - P4PC_FEEDBACK_HALF=2: frame anterior a 1/4 por lado (1/16 dos pixels;
#   era 1/4). Afterimage/Hora Sombria e suave por natureza.
# - Fila GPU um pouco mais funda (depth 4, frames-in-flight 3) para absorver
#   os hitches de loading de batalha (flips de 0,7-1,3 s no log) sem travar a
#   thread do jogo. Custo: ate ~1 quadro a mais de latencia de input.
# DATE_STENCIL ja vem ligado por padrao e o log confirma ("DATE shadow
# stencil enabled"); NEARPLANE=0 ficou fora: busy baixo diz que clipping de
# CPU nao e o gargalo e desligar arrisca artefato visual.

# --- v0.5.1 corretiva: log da v0.5.0 (966 s) vs v0.4.0 (1344 s) ---
# No geral a v0.5.0 MELHOROU (frame medio 52,8->50,5 ms; gaps de audio
# 63->50/min; maioria das areas +1 a +8 FPS), mas f6:r3 caiu 19,2->16,7 e
# f8:r3 ficou igual (17,7->17,3) com flips de ~970 ms. Render stats: swap
# 19-43 ms/frame domina, fila saturada (jogo espera chunks 22-43 ms), logo
# depth 4/FIF 3 so somou latencia: volta depth 3/FIF 2. Feedback 1/16 fica
# (CopyTex ~2,2 ms). Skinning: A=CPU (GPU_SKIN=0), B=GPU (GPU_SKIN=1) p/ A/B.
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
# Governor da GPU (Mali) em performance tambem, se o firmware expoe devfreq.
# Mesmo cuidado: guarda o anterior e restaura ao sair; sem permissao, segue.
for gov in /sys/class/devfreq/*mali*/governor /sys/class/devfreq/*gpu*/governor; do
  [ -f "$gov" ] || continue
  case " $GOV_SAVED " in *" $gov="*) continue ;; esac
  GOV_SAVED="$GOV_SAVED $gov=$(cat "$gov" 2>/dev/null)"
  echo performance | $ESUDO tee "$gov" >/dev/null 2>&1 || true
done
echo "governors: $(for g in /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor /sys/class/devfreq/*mali*/governor /sys/class/devfreq/*gpu*/governor; do [ -f "$g" ] && echo "$g=$(cat "$g" 2>/dev/null)"; done)"
echo "freq CPU: $(for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq; do [ -f "$f" ] && echo "$f=$(cat "$f" 2>/dev/null)"; done)"
echo "devfreq: $(ls /sys/class/devfreq/ 2>/dev/null)"
restore_governor() {
  for pair in $GOV_SAVED; do
    echo "${pair#*=}" | $ESUDO tee "${pair%%=*}" >/dev/null 2>&1 || true
  done
}

$ESUDO chmod +x "$GAMEDIR/p3pc.${DEVICE_ARCH}"

$GPTOKEYB "p3pc.${DEVICE_ARCH}" &
pm_platform_helper "$GAMEDIR/p3pc.${DEVICE_ARCH}"

NICE=""
# Teste honesto: nice avisa e executa mesmo sem permissao, entao testar com
# "true" sempre passava e o jogo rodava em prioridade normal (log v0.3.1).
if nice -n -5 sh -c 'test "$(nice)" -lt 0' 2>/dev/null; then NICE="nice -n -5"; fi
echo "prioridade: ${NICE:-normal} (nice atual: $(nice 2>/dev/null))"
START=$(date +%s)
env $JOY_ENV SDL_VIDEODRIVER=$VIDEO_DRIVER $NICE ./p3pc.${DEVICE_ARCH}
RC=$?
ELAPSED=$(( $(date +%s) - START ))
echo "p3pc ($VIDEO_DRIVER) saiu com codigo $RC apos ${ELAPSED}s"

# Fallbacks (so se falhou rapido na abertura, sem loop): primeiro os sonames
# alternativos de EGL/GLES ainda em KMSDRM, depois o driver SDL automatico.
if [ "$RC" -ne 0 ] && [ "$ELAPSED" -lt 20 ] && { [ "$EGL_ALT" != "$EGL_LIB" ] || [ "$GLES_ALT" != "$GLES_LIB" ]; }; then
  echo "tentando de novo ($VIDEO_DRIVER) com EGL/GLES alternativos..."
  set_gpu_libs "$EGL_ALT" "$GLES_ALT"
  START=$(date +%s)
  env $JOY_ENV SDL_VIDEODRIVER=$VIDEO_DRIVER $NICE ./p3pc.${DEVICE_ARCH}
  RC=$?
  ELAPSED=$(( $(date +%s) - START ))
  echo "p3pc ($VIDEO_DRIVER alternativo) saiu com codigo $RC apos ${ELAPSED}s"
fi
if [ "$RC" -ne 0 ] && [ "$ELAPSED" -lt 20 ]; then
  echo "tentando de novo com driver de video SDL automatico..."
  # Nunca herdar offscreen/dummy: viraria modo de teste no Orpheus.
  env $JOY_ENV SDL_VIDEODRIVER= $NICE ./p3pc.${DEVICE_ARCH}
  RC=$?
  echo "p3pc (automatico) saiu com codigo $RC"
fi

restore_governor

# Copia o log do Orpheus para a raiz da pasta do port, facil de mandar de volta.
for l in "$CONFDIR"/Orpheus/Persona3FES/orpheus.log "$CONFDIR"/Orpheus/Persona3FES/launch-plan-explain.txt; do
  [ -f "$l" ] && cp -f "$l" "$GAMEDIR/"
done

pm_finish
