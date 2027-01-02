![Persona 3 FES no R36S — port nativo via Orpheus, Linux ARM64, PortMaster, abre direto no jogo](docs/images/banner.png)

# Persona 3 FES no R36S e H700/muOS (persona3fes-r36s)

Port nativo de **Shin Megami Tensei: Persona 3 FES** para o console portátil **R36S**
(Rockchip RK3326, Cortex-A35, Mali-G31, 1 GB de RAM, tela 640×480) e para
aparelhos **Allwinner H700 com muOS** (ex.: Anbernic RG40XX-H), entregue no
formato **PortMaster**. **Sem interface e sem menu: abriu o item na lista de
Ports, o jogo começa.** O idioma é o da sua ISO.

Baixe o pacote pronto na aba **[Releases](https://github.com/Jogador001/persona3fes-r36s/releases)**
e acompanhe as atualizações por lá.

> **English summary:** a native Linux aarch64 build of the Orpheus Persona 3 FES port
> for the R36S handheld (PortMaster, glibc 2.30 floor: ArkOS, dArkOSRE, ROCKNIX...).
> No interface — it boots straight into the game, and the language is whatever your
> disc image is. Bring your own USA disc image (`SLUS-21621`, clean or modified from
> it, e.g. a PT-BR translation); no game data is included. This repository contains
> only the handheld porting work (patch, build scripts, PortMaster launcher) — the
> game port itself is [Orpheus](https://github.com/Raikaru/Orpheus).

Este repositório contém **só o trabalho do port para o portátil**:

- `patches/orpheus-linux-aarch64.patch` — o alvo **Linux aarch64** que faltava no
  Orpheus (ele já tinha Windows x64/i386, Linux x86-64/i386 e Android ARM64),
  reaproveitando o modelo de memória de 64 bits do Android/Linux x64;
- `scripts/` — build reproduzível das dependências (SDL3 com KMSDRM/GLES/ALSA e o
  FFmpeg mínimo, nas versões fixadas pelo Orpheus) e do jogo, com piso de
  **glibc 2.30** via zig, para rodar do ArkOS clássico aos firmwares novos;
- `portmaster/` — um único launcher do PortMaster que abre direto no jogo.

Não contém: código do jogo, ISO, ROM, arquivos da tradução, saves ou binários.
O Orpheus é baixado do repositório oficial no commit base `56393ec` (v0.4.1).

Se o KMSDRM falhar logo na abertura em alguma variante
de tela, o launcher tenta uma vez com o driver de vídeo SDL automático.

## Otimizações

Na linha dos ports nativos do R36S (ex.: o Persona 4 Golden do NextOS, cuja
camada de plataforma o Orpheus herda via Izanagi):

- **Patches nossos no Orpheus** (v0.4.0/v0.5.0, `patches/orpheus-r36s-perf.patch`,
  todos atrás de env): áudio em tempo real (`P4PC_AXRNA_REALTIME=1` — o stream
  de música parava de secar só quando o FPS voltava a 30, porque o modelo IOP
  abria espaço de transferência no ritmo dos passes do jogo, não no consumo
  real do mixer; buffer maior não curava), frame anterior reduzido
  (`P4PC_FEEDBACK_HALF=2` na v0.5.0: 1/4 por lado, a cópia fullscreen de
  feedback cai a 1/16 dos pixels), invalidação de depth/stencil após o present
  (`P4PC_INVALIDATE_DS=1`, o Mali tile-based não armazena tiles mortos) e
  fence por frame regulando a fila GPU (`P4PC_FRAMES_IN_FLIGHT=3` na v0.5.0);
- **Suporte H700/muOS** (v0.5.0, `patches/sdl3-mali-fbdev.patch`): driver
  `mali` no nosso SDL3 (EGL/GLES direto no framebuffer ARM, flip da GPU, sem
  cópia pela CPU) para aparelhos sem DRM/KMS; o launcher detecta muOS/H700 e
  escolhe o caminho sozinho, mesmo pacote e mesmo binário do jogo;
- **Binário em O3** (v0.4.0; `P4_OPT`/`P4_PORT64_OPT`, era O2 — o SDL já era
  O3), com as guardas no-FMA/UB do Orpheus conferindo o resultado;
- **Resolução interna 480×336** (v0.3.1) em tela 640×480 4:3, mantida na
  v0.5.0: em vez de baixar mais a resolução, a CPU ociosa ajuda — skinning
  na CPU (`P4PC_GPU_SKIN=0`), render thread fixa num núcleo próprio
  (`P4PC_RENDER_CPU=1`) e estatísticas da render thread no log. O log da
  v0.4.0 mostrou áreas médias a 15–22 FPS e batalha a 11,6–16,4 FPS com a
  thread do jogo a 13–20% (espera de GPU/present; CPU e GPU dividem a
  banda de memória, então o ganho tem teto);
- **30 FPS sem vsync** (v0.3.1), o ritmo original do jogo segurado pelo pacing
  `carry` no relógio, sem esperar o blank do painel de 106,7 Hz no swap —
  nos logs da v0.3.0 os tempos de quadro vinham quantizados (47/57/66/76 ms)
  com a CPU do jogo folgada: era espera de GPU/swap, não CPU saturada;
- **Cache de rasters** (`P4PC_RASTER_CACHE=1`, v0.3.1): uploads de textura e
  fonte idênticos (menu/UI) são reaproveitados em vez de reenviados todo
  quadro, com igualdade exata verificada;
- **Frame pacing `carry` + render thread** (v0.3.0): no primeiro teste real as
  cutscenes ficaram perfeitas, mas a gameplay ficou lenta e o áudio picotado.
  A causa era o launcher definir `SDL_AUDIODRIVER=alsa`: o Orpheus trata
  qualquer `SDL_AUDIODRIVER` como execução de teste e caía no pacing `legacy`
  (quadro com mais de 16,7 ms de CPU despenca de 30 para 15–20 FPS) com a
  render thread desligada. A v0.3.0 não define a variável (o SDL3 do pacote só
  tem ALSA mesmo), força `P4PC_PACING=carry` e a render thread com
  profundidade 4 (v0.5.0; era 3), e pede um buffer de áudio maior ao ALSA
  (4096 quadros, ~85 ms, v0.3.1) para não picotar quando a CPU está desenhando. O log passa a trazer
  linhas `p4diag: perf` a cada 10 s (FPS e ocupação de CPU por área) para
  medir o próximo teste — nada aparece na tela;
- **Governor de CPU e de GPU em performance** durante o jogo, restaurando o
  anterior ao sair (se o firmware não deixar, segue sem ele);
- **Cache de shaders persistente** em `persona3fes/conf/` — aberturas seguintes
  não recompilam shader;
- SDL3 direto no hardware (**KMSDRM/EGL/GLES + ALSA**), sem X11/Wayland no meio.
  O launcher detecta as bibliotecas EGL/GLES reais do firmware (`libEGL.so`,
  `libGLESv2.so`, `libmali.so.1`...) e as passa ao SDL3 por
  `SDL_EGL_LIBRARY`/`SDL_OPENGL_LIBRARY` — os sonames versionados que o SDL3
  procura por padrão (`libEGL.so.1`/`libGLESv2.so.2`) nem sempre existem nos
  firmwares Mali do R36S, e era isso que causava a tela preta da v0.2.0;
- **Sem checagem de update**, sem extras pesados ligados, ~200 MB de RAM;
- Compilado para o Cortex-A35 (`-march=armv8-a -mtune=cortex-a35`, sem atomics
  outlined, que o A35 não tem).

## Como compilar

Pré-requisitos (Debian/Ubuntu x86-64): `cmake`, `ninja`, `python3`, `git`,
`curl`, `libc6-dev-i386` (o oráculo de layout i386 do Orpheus), `llvm`
(llvm-nm/objdump/objcopy), `aarch64-linux-gnu-strip` e os pacotes arm64
`libdrm-dev:arm64 libgbm-dev:arm64 libegl-dev:arm64 libgles-dev:arm64
libasound2-dev:arm64 libudev-dev:arm64 libxkbcommon-dev:arm64`
(com a arquitetura arm64 habilitada e os ports do Ubuntu/Debian).
O zig (compilador com piso de glibc 2.30) é baixado e conferido pelo script.

```sh
sh scripts/build.sh            # baixa Orpheus + zig, aplica o patch,
                               # compila deps + p3pc aarch64 e monta o pacote
```

O resultado fica em `pacote/` (launcher + `persona3fes/`), pronto para copiar ao
cartão, e em `persona3fes-r36s-v0.5.0.zip`. Compilar não precisa de nenhum
arquivo do jogo; para rodar, só a sua ISO.

## Estado e riscos honestos

- O Orpheus ainda é um projeto inicial e incompleto: nenhuma partida completa do
  início ao fim foi jogada nele. Espere crashes em trechos não testados.
- **Teste em aparelho real (dArkOSRE, ISO PT-BR)**: na v0.2.0 o jogo entrou,
  mas fechou em tela preta porque o SDL3 não achou as bibliotecas EGL/GLES do
  firmware; a v0.2.1 corrigiu a detecção e, no reteste, o jogo **abriu direto
  e as cutscenes rodaram perfeitas**. Na v0.3.0 os diálogos ficaram muito
  melhores, mas áreas pesadas caíam para 15–21 FPS com áudio picotado e menus
  travando; os logs mostraram espera de GPU/swap (CPU do jogo a 16–33%), e a
  **v0.3.1** atacou isso (resolução interna menor, sem vsync, cache de
  rasters, render thread mais profunda, buffer de áudio maior): a imagem mais
  suave não incomodou, mas o áudio seguiu picotando e o FPS instável. A
  **v0.4.0** foi à causa no código (patches de áudio/feedback/invalidação,
  fence por frame e binário O3): no teste real o FPS ficou estável no geral e
  o som muito melhor, mas áreas médias seguiram a 15–22 FPS, a batalha a
  11,6–16,4 FPS e restaram picotadas ocasionais. A **v0.5.0** junta o suporte
  universal H700/muOS com CPU ajudando (skinning na CPU, afinidade da render thread), feedback a 1/16 dos
  pixels e fila GPU mais funda. O reteste no aparelho é quem confirma.
- ISO modificada pode ser recusada se o executável dela tiver sido alterado
  demais pelo patch de tradução; nesse caso, o log diz o motivo.

## Créditos

- **[Orpheus](https://github.com/Raikaru/Orpheus)** (Raikaru) — o port nativo do
  Persona 3 FES a partir da descompilação, base de tudo aqui. MIT.
- **[Izanagi](https://github.com/Raikaru/Izanagi)** — o port de Persona 4 de onde
  o Orpheus herdou a camada de plataforma, as ferramentas de build e a camada
  RenderWare limpa. MIT.
- **Persona4-Decompilation** e **p3fes-decomp** (Megami-Decomps) — as
  descompilações que alimentam o build.
- **Equipes de tradução do Persona 3 FES** — o trabalho que faz a ISO modificada
  falar outra língua (os arquivos são de cada jogador, não daqui).
- **PortMaster** — o formato de entrega e os helpers do launcher.
- SDL3 e FFmpeg (LGPL) são compilados das fontes oficiais, nas versões fixadas
  pelo Orpheus, e distribuídos como bibliotecas compartilhadas ao lado do jogo.

Projeto de fã, sem afiliação com Atlus/SEGA. Persona e Shin Megami Tensei são
marcas dos seus donos. Nenhum dado do jogo é distribuído: traga a sua cópia.

## Licença

O código deste repositório (patch, scripts e launcher) é MIT — veja `LICENSE`.
O patch modifica arquivos do Orpheus/Izanagi, que também são MIT; os avisos de
copyright do upstream estão preservados em `NOTICE`.
