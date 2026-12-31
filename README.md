![Persona 3 FES no R36S — port nativo via Orpheus, Linux ARM64, PortMaster, abre direto no jogo](docs/images/banner.png)

# Persona 3 FES no R36S (persona3fes-r36s)

Port nativo de **Shin Megami Tensei: Persona 3 FES** para o console portátil **R36S**
(Rockchip RK3326, Cortex-A35, Mali-G31, 1 GB de RAM, tela 640×480), entregue no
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

## Capturas

Fotos e frames reais do jogo rodando num **R36S de verdade** (firmware
**dArkOSRE**, **v0.2.1**, ISO modificada com tradução **PT-BR**), registrados
pelo autor do port — são fotos da tela do aparelho, recortadas e endireitadas,
sem nenhum asset do jogo distribuído aqui. Estado nesse teste: o jogo **abre
direto e as cutscenes rodam perfeitas**; o gameplay 3D ainda está **lento, com
o áudio picotado** — é o que a otimização da **v0.3.0** está atacando.

<p align="center">
  <img src="docs/images/capturas/r36s-rodando.jpg" width="380"
       alt="R36S real sobre a mesa rodando Persona 3 FES: na tela, o diálogo da Mitsuru Kirijo no dormitório, em português">
</p>

*O aparelho inteiro, para não deixar dúvida: Persona 3 FES aberto no R36S,
diálogo da Mitsuru no dormitório com a ISO PT-BR.*

<p align="center">
  <img src="docs/images/capturas/dormitorio-dialogo.jpg" width="720"
       alt="Recorte da tela do R36S: Mitsuru Kirijo diz em português que o quarto fica no segundo andar, no final do corredor">
</p>

*A mesma cena, só a tela: texto da tradução PT-BR legível, direto da ISO
modificada.*

<p align="center">
  <img src="docs/images/capturas/dormitorio-gameplay.jpg" width="720"
       alt="Frame de vídeo da tela do R36S: gameplay 3D no saguão do dormitório, protagonista de frente para Mitsuru e Yukari, HUD em português">
</p>

*Gameplay 3D no saguão do dormitório (frame de vídeo do aparelho). É aqui que
a v0.2.1 ainda sofre: lento e com áudio picotado.*

<p align="center">
  <img src="docs/images/capturas/dialogo-yukari.jpg" width="720"
       alt="Frame de vídeo da tela do R36S: retrato da Yukari e a caixa de diálogo em português perguntando se tudo bem ele ficar aqui">
</p>

*Diálogo com a Yukari, também de vídeo do aparelho real — cutscene e retratos
rodando lisos.*

![Diagrama: sua ISO americana alimenta o Orpheus, o alvo ARM64 deste repositório compila para o Cortex-A35, SDL3/FFmpeg falam com tela e áudio, e o jogo roda no R36S via PortMaster; o idioma é o da ISO](docs/images/arquitetura.png)

![Verificação do binário compilado: ELF ARM aarch64, Orpheus v0.4.1 executando via qemu, piso de glibc 2.30 e guardas do Orpheus aprovadas](docs/images/verificacao.png)

## Como jogar

1. Baixe o `persona3fes-r36s-vX.Y.Z.zip` na aba
   **[Releases](https://github.com/Jogador001/persona3fes-r36s/releases)**.
2. Faça **backup do cartão** do R36S antes de qualquer teste.
3. Descompacte e copie para a pasta `ports/` do cartão:
   - `Persona 3 FES.sh` (um item só na lista de Ports)
   - a pasta `persona3fes/`
4. Coloque a **ISO da sua cópia** do Persona 3 FES (~4,6 GB, qualquer nome
   `.iso`/`.ISO`) em `ports/persona3fes/gamedata/`. Mantenha a ISO lá: o jogo
   lê dela toda vez.
5. Abra **Persona 3 FES** na lista de Ports — ele entra direto no jogo.
   Sair: **Select + Start**.
6. Se der problema, os logs ficam em `ports/persona3fes/log.txt` e
   `ports/persona3fes/orpheus.log`.

Para atualizar, baixe a release nova e copie por cima, mantendo a sua ISO em
`gamedata/` e a pasta `conf/` (saves e configurações).

Controles: mapeamento posicional (botão de baixo = Cross/confirmar, direito =
Circle, esquerdo = Square, cima = Triangle; ombros = L1/R1, gatilhos = L2/R2,
Start/Select normais). Dá para remapear em `conf/Orpheus/Persona3FES/orpheus.ini`
(chaves `input.pad.*`).

## Idioma: o idioma da ISO

Não há menu de idioma. **O jogo fala a língua da ISO que você colocou:**

- ISO americana limpa (`SLUS-21621`) → **inglês**
- ISO modificada com tradução PT-BR (base americana) → **português**
- ISO modificada em qualquer outra língua a partir da americana → aquela língua

Trocou a ISO, trocou o idioma. Os arquivos de tradução não vão neste
repositório nem no pacote — são dados do jogo e trabalho das equipes de
tradução; cada jogador usa a ISO da própria cópia.

## Compatibilidade

### ISOs

| ISO | Funciona? | Por quê |
|---|---|---|
| Persona 3 FES **americano** (`SLUS-21621`), limpo | ✅ | é o executável da descompilação do Orpheus |
| FES americano **modificado/traduzido** (PT-BR etc.), executável intacto | ✅ | mesma base; o idioma vem da ISO |
| FES **japonês** ou **europeu** | ❌ | executável diferente; exigiria outra descompilação |
| **Persona 3** original (sem FES) | ❌ | outro jogo/executável |
| `.bin/.cue`, `.chd`, `.cso` | ⚠️ | converta para `.iso` simples (setores de 2048 bytes) antes |

"Universal" tem esse limite honesto: o port roda o código do jogo americano
recompilado, então nenhuma configuração faz outra região funcionar. Dentro da
base americana, qualquer nome de arquivo serve e modificações são bem-vindas.

### Firmwares (R36S e clones RK3326)

O binário e as bibliotecas miram **glibc 2.30**, o piso do ArkOS clássico,
então o mesmo pacote serve para **ArkOS, dArkOSRE, ROCKNIX** e derivados com
PortMaster em aarch64. Se o KMSDRM falhar logo na abertura em alguma variante
de tela, o launcher tenta uma vez com o driver de vídeo SDL automático.

## Otimizações

Na linha dos ports nativos do R36S (ex.: o Persona 4 Golden do NextOS, cuja
camada de plataforma o Orpheus herda via Izanagi):

- **Resolução nativa do jogo** (`scale:1`, 640×448) em tela 640×480 4:3, sem
  upscale interno — a Mali-G31 desenha só os pixels que o jogo pede;
- **30 FPS com vsync**, o ritmo original do jogo, sem modo 60 Hz experimental;
- **Frame pacing `carry` + render thread** (v0.3.0): no primeiro teste real as
  cutscenes ficaram perfeitas, mas a gameplay ficou lenta e o áudio picotado.
  A causa era o launcher definir `SDL_AUDIODRIVER=alsa`: o Orpheus trata
  qualquer `SDL_AUDIODRIVER` como execução de teste e caía no pacing `legacy`
  (quadro com mais de 16,7 ms de CPU despenca de 30 para 15–20 FPS) com a
  render thread desligada. A v0.3.0 não define a variável (o SDL3 do pacote só
  tem ALSA mesmo), força `P4PC_PACING=carry` e a render thread com
  profundidade 2, e pede um buffer de áudio maior ao ALSA (2048 quadros,
  ~43 ms) para não picotar quando a CPU está desenhando. O log passa a trazer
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
cartão, e em `persona3fes-r36s-v0.3.0.zip`. Compilar não precisa de nenhum
arquivo do jogo; para rodar, só a sua ISO.

## Estado e riscos honestos

- O Orpheus ainda é um projeto inicial e incompleto: nenhuma partida completa do
  início ao fim foi jogada nele. Espere crashes em trechos não testados.
- **Teste em aparelho real (dArkOSRE, ISO PT-BR)**: na v0.2.0 o jogo entrou,
  mas fechou em tela preta porque o SDL3 não achou as bibliotecas EGL/GLES do
  firmware; a v0.2.1 corrigiu a detecção e, no reteste, o jogo **abriu direto
  e as cutscenes rodaram perfeitas** (veja as [Capturas](#capturas)). O que
  ainda falta: o gameplay 3D está **lento, com o áudio picotado**, no
  Cortex-A35 — a otimização disso é o foco da v0.3.0.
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
