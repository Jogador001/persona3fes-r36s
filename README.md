![Persona 3 FES no R36S — port nativo via Orpheus, Linux ARM64, PortMaster, seletor English/Português](docs/images/banner.png)

# Persona 3 FES no R36S (persona3fes-r36s)

Port nativo de **Shin Megami Tensei: Persona 3 FES** para o console portátil **R36S**
(Rockchip RK3326, Cortex-A35, Mali-G31, 1 GB de RAM, tela 640×480), rodando
**dArkOSRE** e entregue no formato **PortMaster**.

> **English summary:** a native Linux aarch64 build of the Orpheus Persona 3 FES port
> for the R36S handheld (dArkOSRE + PortMaster), with an English/Português language
> selector. Bring your own USA disc image (`SLUS-21621`); no game data is included.
> This repository contains only the handheld porting work (patch, build scripts,
> PortMaster launcher) — the game port itself is [Orpheus](https://github.com/Raikaru/Orpheus).

Este repositório contém **só o trabalho do port para o portátil**:

- `patches/orpheus-linux-aarch64.patch` — o alvo **Linux aarch64** que faltava no
  Orpheus (ele já tinha Windows x64/i386, Linux x86-64/i386 e Android ARM64),
  reaproveitando o modelo de memória de 64 bits do Android/Linux x64;
- `scripts/` — build reproduzível das dependências (SDL3 com KMSDRM/GLES/ALSA e o
  FFmpeg mínimo, nas versões fixadas pelo Orpheus) e do jogo;
- `portmaster/` — launcher do PortMaster com seletor de idioma English/Português.

Não contém: código do jogo, ISO, ROM, arquivos da tradução, saves ou binários.
O Orpheus é baixado do repositório oficial no commit base `56393ec` (v0.4.1).

## Como funciona

![Diagrama: sua ISO americana alimenta o Orpheus, o alvo ARM64 deste repositório compila para o Cortex-A35, SDL3/FFmpeg falam com tela e áudio, e o jogo roda no R36S via PortMaster; o seletor alterna English (ISO limpa) e Português (ISO + mod)](docs/images/arquitetura.png)

![Verificação do binário compilado: ELF ARM aarch64, Orpheus v0.4.1 executando via qemu, checagem de mods OK e guardas do Orpheus aprovadas](docs/images/verificacao.png)

*As imagens acima são arte e diagramas originais deste projeto. Capturas reais do
jogo rodando no aparelho entram aqui depois do primeiro teste no R36S — nenhum
asset do jogo é distribuído neste repositório.*

## Como jogar

1. Faça **backup do cartão** do R36S antes de qualquer teste.
2. Copie para a pasta `ports/` do cartão:
   - `Persona 3 FES.sh`
   - `Persona 3 FES - Trocar idioma.sh`
   - a pasta `persona3fes/` (com `p3pc.aarch64` e `libs.aarch64/` do pacote montado)
3. Coloque a **ISO da sua cópia americana** do Persona 3 FES (`SLUS-21621`, ~4,6 GB)
   em `ports/persona3fes/gamedata/`. Mantenha a ISO lá: o jogo lê dela toda vez.
4. Abra **Persona 3 FES** na lista de Ports. Sair do jogo: **Select + Start**.
5. Se der problema, os logs ficam em `ports/persona3fes/log.txt` e
   `ports/persona3fes/orpheus.log`.

Controles: mapeamento posicional (botão de baixo = Cross/confirmar, direito =
Circle, esquerdo = Square, cima = Triangle; ombros = L1/R1, gatilhos = L2/R2,
Start/Select normais). Dá para remapear em `conf/Orpheus/Persona3FES/orpheus.ini`
(chaves `input.pad.*`).

## Idioma: English / Português

O item **Persona 3 FES - Trocar idioma** na lista de Ports alterna a escolha
(gravada em `persona3fes/conf/idioma.txt`: `english` ou `portugues`):

- **English** = ISO americana limpa, sem mod.
- **Português** = a **mesma ISO limpa** + os arquivos da tradução PT-BR em
  `persona3fes/mods/pt-br/` (arquivos inteiros nos caminhos do disco), ativados
  com `--mods` do Orpheus.

Regras importantes:

- A **ISO americana é obrigatória sempre**: código e assets vêm dela. O seletor
  troca só os arquivos de texto/mod.
- Os **arquivos da tradução não vão neste repositório nem no pacote** — são dados
  do jogo e trabalho da equipe de tradução; cada jogador coloca os seus, da sua
  cópia, em `mods/pt-br/` (veja o `LEIA-ME.txt` dentro da pasta, que explica como
  montar a partir do patch/ISO que você já tem, sem redistribuir nada).
- Se a sua ISO **já é a modificada PT-BR**, ela pode ser testada do jeito que está
  (se o executável original estiver intacto), mas o modo English **não desfaz** a
  tradução dela. Para trocar de idioma de verdade: ISO limpa + pasta do mod.

## Como compilar

Pré-requisitos (Debian/Ubuntu x86-64): `clang`, `cmake`, `ninja`, `python3`, `git`,
`gcc-aarch64-linux-gnu`, `g++-aarch64-linux-gnu`, `libc6-dev-i386` (o oráculo de
layout i386 do Orpheus), `llvm-18` (llvm-nm/objdump/objcopy) e os pacotes arm64
`libdrm-dev:arm64 libgbm-dev:arm64 libegl-dev:arm64 libgles-dev:arm64
libasound2-dev:arm64 libudev-dev:arm64 libxkbcommon-dev:arm64`
(com a arquitetura arm64 habilitada e os ports do Ubuntu/Debian).

```sh
sh scripts/build.sh            # baixa o Orpheus no commit base, aplica o patch,
                               # compila deps + p3pc aarch64 e monta o pacote
```

O resultado fica em `pacote/` (launcher + `persona3fes/`), pronto para copiar ao
cartão, e em `persona3fes-r36s.zip`. Compilar não precisa de nenhum arquivo do
jogo; para rodar, só a sua ISO.

O build mira o dArkOSRE (base Debian 13, glibc nova). O binário é PIE aarch64,
`-march=armv8-a -mtune=cortex-a35`, sem atomics outlined (o Cortex-A35 não tem
LSE), SDL3 falando direto com a tela via KMSDRM/EGL/GLES e áudio via ALSA — sem
X11/Wayland. O WestonPack do PortMaster fica como plano B se o KMSDRM falhar em
alguma variante de tela.

## Estado e riscos honestos

- O Orpheus ainda é um projeto inicial e incompleto: nenhuma partida completa do
  início ao fim foi jogada nele. Espere crashes em trechos não testados.
- Desempenho no Cortex-A35 é incerto até testar no aparelho: o jogo roda a 30 FPS
  em 640×448 e usa ~200 MB de RAM, mas batalhas e Tartarus podem apertar.
- ISO modificada (PT-BR) pode ser recusada se o executável dela tiver sido
  alterado; o caminho garantido é ISO americana limpa + mod.

## Créditos

- **[Orpheus](https://github.com/Raikaru/Orpheus)** (Raikaru) — o port nativo do
  Persona 3 FES a partir da descompilação, base de tudo aqui. MIT.
- **[Izanagi](https://github.com/Raikaru/Izanagi)** — o port de Persona 4 de onde
  o Orpheus herdou a camada de plataforma, as ferramentas de build e a camada
  RenderWare limpa. MIT.
- **Persona4-Decompilation** e **p3fes-decomp** (Megami-Decomps) — as
  descompilações que alimentam o build.
- **Equipe da tradução PT-BR do Persona 3 FES** — o trabalho de tradução que o
  seletor de idioma carrega como mod (os arquivos são de cada jogador, não daqui).
- **PortMaster** — o formato de entrega e os helpers do launcher.
- SDL3 e FFmpeg (LGPL) são compilados das fontes oficiais, nas versões fixadas
  pelo Orpheus, e distribuídos como bibliotecas compartilhadas ao lado do jogo.

Projeto de fã, sem afiliação com Atlus/SEGA. Persona e Shin Megami Tensei são
marcas dos seus donos. Nenhum dado do jogo é distribuído: traga a sua cópia.

## Licença

O código deste repositório (patch, scripts e launcher) é MIT — veja `LICENSE`.
O patch modifica arquivos do Orpheus/Izanagi, que também são MIT; os avisos de
copyright do upstream estão preservados em `NOTICE`.
