# Changelog

Histórico do port, versão por versão. Até a v0.6.0-teste2 estes motivos
viviam em comentários longos dentro do launcher; foram movidos para cá para
o launcher ficar enxuto e legível. O relato detalhado dos testes em aparelho
está em [docs/HISTORICO-TECNICO.md](docs/HISTORICO-TECNICO.md).
A versão atual do pacote/repo é a de [`VERSION.txt`](VERSION.txt), a mesma
que o launcher imprime no topo do `log.txt`.

## v0.6.0-teste3 — não publicado (revisão de launcher e documentação)

- **Versão única:** `VERSION.txt` no repo e no pacote
  (`persona3fes/VERSION.txt`) e uma única variável no launcher, que lê o
  arquivo do pacote; o log imprime essa versão.
- **Sem reabrir ao sair:** os fallbacks de EGL/driver só rodam em falha real
  e rápida (< 20 s). Saída por sinal (130/137/143 — Ctrl+C, kill/OOM,
  Select+Start) nunca reabre o jogo.
- **Governor sempre restaurado:** `trap` em EXIT/INT/TERM restaura os
  governors de CPU/GPU em qualquer saída, não só na normal.
- **Log com memória:** a sessão anterior fica em `log.prev.txt` e as cópias
  velhas de `orpheus.log`/`launch-plan-explain.txt` são apagadas antes de
  rodar, para não confundir com a sessão nova.
- **Conferência da ISO:** antes de abrir, o launcher lê a raiz ISO9660 do
  disco (sem executar nada dele) procurando `SLUS_216.21`. ISO traduzida/
  modificada a partir da americana mantém esse arquivo e passa. Se houver
  outro serial na raiz (disco japonês/europeu/P3 original), barra com
  mensagem na tela e no log; se a leitura for inconclusiva, avisa no log e
  segue — quem decide de verdade é o Orpheus ao abrir.
- **Config opcional:** `persona3fes/config.txt` (modelo em
  `config.txt.example`), lido sem executar o arquivo, só chaves conhecidas
  e validadas. Precedência: ambiente > config > padrão da plataforma;
  `P4PC_RESOLUTION` e as demais não são mais sobrescritas pelo launcher.
  Perfis documentados: RK3326, H700/muOS e RK3128/512 MB experimental.
- **Log enxuto por padrão:** diagnóstico detalhado (dispositivos de entrada,
  bibliotecas de GPU, frequências, estatísticas da render thread, pace log)
  só com `P4PC_DEBUG=1` (config ou ambiente) — hipótese: escrita pesada no
  cartão SD durante o jogo ajuda a engasgar. No padrão ficam o cabeçalho, a
  conferência da ISO e as linhas essenciais de perf do próprio jogo.
- **Identidade do aparelho no log:** modelo (`/proc/device-tree/model`),
  memória (`free -m`) e versão da glibc (`ldd --version`), com aviso claro
  se a glibc for anterior ao piso 2.30 do binário (firmware antigo demais).
- **Documentação:** backup de `conf/` e o aviso do macOS (substituir a pasta
  apaga ISO e saves) no README e no `LEIA-ME.txt` do pacote; aparelhos e
  firmwares realmente testados separados dos não testados; clones
  RK3128/512 MB marcados como não testados.
- **Licenças no pacote:** textos do SDL3 (zlib) e do FFmpeg (LGPL-2.1) em
  `licenses/`, extraídos dos tarballs oficiais usados no build.
- **NOTICE corrigido:** não existe seletor de idioma EN/PT — o idioma é o da
  ISO, e nenhuma tradução é distribuída.

## v0.6.0-teste / teste2 — não publicado (skinning adaptativo)

- Skinning adaptativo atrás de `P4PC_SKIN_ADAPTIVE=1`: CPU é o padrão e o
  único modo em batalha (a música de batalha não pode falhar); GPU só em
  exploração pesada sustentada, com trava que volta para a CPU se o áudio
  começar a picotar. No teste2, a GPU só entra nas áreas onde ela ganhou
  claro no A/B e com FPS realmente baixo, trava de som mais sensível e
  cooldown maior. Aguardando teste em aparelho.

## v0.5.1 — release universal R36S + H700/muOS

- Log da v0.5.0 (966 s) contra a v0.4.0 (1344 s): no geral melhorou (frame
  médio 52,8 → 50,5 ms; picotadas de áudio 63 → 50/min), mas áreas citadas
  ficaram iguais ou piores, com o swap dominando (19–43 ms/frame) e a fila
  GPU saturada. A fila mais funda da v0.5.0 (depth 4 / frames-in-flight 3)
  só somava latência: voltou para depth 3 / frames-in-flight 2. Feedback a
  1/16 dos pixels ficou.
- Teste A/B em pacote único (A = skinning CPU, B = GPU): empate técnico em
  FPS, CPU picotando bem menos o som (44 contra 70/min). Skinning na CPU
  (`P4PC_GPU_SKIN=0`) é o padrão.

## v0.5.0 — release universal R36S + H700/muOS

- **H700/muOS:** aparelhos sem DRM/KMS não inicializam o KMSDRM ("No
  available video device", log do testador do RG40XX-H). O caminho é o
  driver `mali` do nosso SDL3 (EGL window surface no fbdev da ARM, flip da
  GPU, sem cópia por CPU), que substitui o workaround offscreen+glReadPixels
  do testador (~12 FPS). O nome `mali` é de propósito: `offscreen`/`dummy`
  fazem o Orpheus cair em modo de teste. O launcher detecta muOS/H700 e
  escolhe o caminho sozinho; mesmo pacote e mesmo binário.
  - Controle: muOS expõe `/dev/input/js0`, que o SDL3 só varre com
    `SDL_JOYSTICK_LINUX_CLASSIC=1` (só no H700; no R36S o evdev está provado
    e o clássico desloca os analógicos). O mapping `muOS-Keys` só entra se o
    `get_controls` vier vazio — nunca exportamos mapping vazio (lição do
    launcher do testador, sem o risco de sobrescrever sempre).
  - Câmera girando sozinha no RG40XX-H: zona morta de 8% com escala 1,33
    amplificava qualquer drift do js0. No H700: deadzone 20% e escala 1,0.
  - Menu tremendo/tearing: painel de 60 Hz com vsync off caía em swap
    adaptativo; vsync ligado só no H700 (30 FPS em todo segundo blank).
    R36S (106,7 Hz) mantém off.
  - Imagem pixelada: o H700 rodou folgado (27–30 FPS), então resolução
    nativa 640×448 só nele; R36S mantém 480×336.
- **R36S, CPU ajudando a GPU:** o log da v0.4.0 (1344 s) mostrou áreas
  médias a 15–22 FPS e batalha a 11,6–16,4 FPS com a thread do jogo a
  13–20% — espera de GPU/present, não CPU saturada. Em vez de só baixar a
  resolução (mantida em 480×336): skinning na CPU ociosa
  (`P4PC_GPU_SKIN=0`), render thread fixa num núcleo próprio
  (`P4PC_RENDER_CPU=1`) e estatísticas da render thread no log. Ressalva:
  CPU e GPU dividem a banda de memória, o ganho tem teto.
- Feedback do frame anterior a 1/4 por lado (1/16 dos pixels;
  `P4PC_FEEDBACK_HALF=2`): afterimage/Hora Sombria é suave por natureza.

## v0.4.0

- Patches nossos no Orpheus (`patches/orpheus-r36s-perf.patch`), todos atrás
  de variáveis de ambiente ligadas pelo launcher:
  - `P4PC_AXRNA_REALTIME=1`: o stream de música secava porque o modelo IOP
    abria espaço de transferência no ritmo dos passes do jogo, não no
    consumo real do mixer; reportar o consumo real repõe o ring a cada pass
    e o áudio para de secar mesmo abaixo de 30 FPS. Buffer maior não curava.
  - `P4PC_FEEDBACK_HALF`: todo present copiava o frame anterior em tela
    cheia, forçando resolve de tiles no Mali; guardar reduzido corta isso.
  - `P4PC_INVALIDATE_DS=1`: depth/stencil nunca eram invalidados (store de
    tiles à toa no Mali tile-based).
  - `P4PC_FRAMES_IN_FLIGHT`: fence por frame regula a fila GPU com vsync
    off, em vez de a fila só ser limitada pelo swap.
  - `P4PC_SPIN_US=0`: sem spin ocioso no fim do tick (CPU para render/áudio).
- Binário recompilado em O3 (`P4_OPT`/`P4_PORT64_OPT`; era O2, o SDL já era O3).
- `P4PC_SPU_INTERP=linear`: mixer mais barato que o gaussiano do PS2.

## v0.3.1

- Logs reais da v0.3.0: diálogos a 30 FPS, áreas pesadas a 15–21 FPS com a
  thread do jogo a 16–33% e tempos de quadro quantizados (47/57/66/76 ms,
  múltiplos do refresh de 106,7 Hz do painel) — gargalo de espera de
  GPU/swap/driver, não de CPU. O áudio picotava junto (stream-gaps, com
  callbacks sem atraso).
  - `P4PC_RASTER_CACHE=1`: cache de uploads de textura/fonte idênticos
    (menu/UI reenviava os mesmos rasters todo quadro), igualdade exata.
  - Resolução interna 480×336 (75% linear, 56% dos pixels de 640×448):
    menos fill/blit/feedback no Mali tile-based; custo é imagem um pouco
    mais suave no upscale para 640×480.
  - `P4PC_VSYNC=off` no R36S: sem esperar o blank de 106,7 Hz no swap; o
    pacing `carry` segura os 30 Hz pelo relógio.
  - Buffer de áudio do dispositivo maior (4096 quadros, ~85 ms a 48 kHz)
    para amortecer picos; custo é latência de áudio maior.
  - Prioridade `nice -n -5` só quando pega de verdade: `nice` avisa e
    executa mesmo sem permissão, então o teste antigo sempre passava e o
    jogo rodava em prioridade normal.

## v0.3.0

- **Não definir `SDL_AUDIODRIVER`:** o Orpheus trata qualquer valor como
  execução de teste/harness e caía nos padrões de teste — pacing `legacy`
  (quadro acima de 16,7 ms despenca de 30 para 15–20 FPS) e render thread
  desligada, sem telemetria. Sem a variável, o SDL3 do pacote usa ALSA do
  mesmo jeito (é o único driver real dele) e o Orpheus se reconhece como
  execução de jogador: pacing `carry`, render thread ligada e linhas
  `p4diag: perf` no log.
- Cinto e suspensório: `P4PC_PACING=carry` e render thread forçados, para o
  caso de a detecção de "jogador" mudar um dia.

## v0.2.1

- **EGL/GLES do firmware:** o SDL3 procura `libGLESv2.so.2`/`libEGL.so.1` via
  dlopen, mas os firmwares Mali do R36S costumam expor `libGLESv2.so`/
  `libEGL.so` sem versão, apontando para o libmali — resultado: "Can't load
  EGL/GL library" e tela preta. O launcher detecta os arquivos reais e
  exporta o caminho completo em `SDL_EGL_LIBRARY`/`SDL_OPENGL_LIBRARY`
  (as variáveis antigas do SDL2 são ignoradas pelo SDL3). Nenhuma biblioteca
  de GPU vai no pacote: é sempre a do sistema. Se a primeira escolha falhar
  rápido, tenta os sonames alternativos e depois o driver SDL automático.

## v0.2.0

- Primeira release: alvo Linux aarch64 no Orpheus, launcher PortMaster que
  abre direto no jogo (sem interface, sem seletor de idioma — o idioma é o
  da ISO), governor de CPU/GPU em performance restaurando o anterior,
  cache de shaders persistente em `conf/` e piso de glibc 2.30 para rodar
  do ArkOS clássico aos firmwares novos.
