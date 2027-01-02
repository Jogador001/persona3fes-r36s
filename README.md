<div align="center">

![Persona 3 FES no R36S — port nativo via Orpheus, Linux ARM64, PortMaster, abre direto no jogo](docs/images/banner.png?v=azul-rosa)

![Versão](https://img.shields.io/badge/vers%C3%A3o-v0.5.0-2B62FF?style=for-the-badge&labelColor=070A1F)
![Plataforma](https://img.shields.io/badge/R36S_%C2%B7_H700%2FmuOS-PortMaster-2B62FF?style=for-the-badge&labelColor=070A1F)
![Arquitetura](https://img.shields.io/badge/Linux-ARM64-2B62FF?style=for-the-badge&labelColor=070A1F)
![Licença](https://img.shields.io/badge/licen%C3%A7a-MIT-FF3D8B?style=for-the-badge&labelColor=070A1F)

# Persona 3 FES no R36S e H700/muOS

**[Baixar o pacote pronto na aba Releases](https://github.com/Jogador001/persona3fes-r36s/releases)**

</div>

![Sobre](docs/images/h-sobre.png)

Port nativo de **Shin Megami Tensei: Persona 3 FES** para o console portátil **R36S**
(Rockchip RK3326, Cortex-A35, Mali-G31, 1 GB de RAM, tela 640×480) e para
aparelhos **Allwinner H700 com muOS** (ex.: Anbernic RG40XX-H), entregue no
formato **PortMaster**. **Sem interface e sem menu: abriu o item na lista de
Ports, o jogo começa.** O idioma é o da sua ISO.

> **English summary:** a native Linux aarch64 build of the Orpheus Persona 3 FES port
> for the R36S handheld and Allwinner H700 devices running muOS (e.g. Anbernic
> RG40XX-H) — one universal PortMaster package that detects the device and picks
> the right video path (KMSDRM on the R36S, Mali fbdev on H700/muOS), glibc 2.30
> floor (ArkOS, dArkOSRE, ROCKNIX...).
> No interface — it boots straight into the game, and the language is whatever your
> disc image is.
> Bring your own USA disc image (`SLUS-21621`, clean or modified from it, e.g. a PT-BR
> translation); no game data is included.
> This repository contains only the handheld porting work (patch, build scripts,
> PortMaster launcher) — the game port itself is [Orpheus](https://github.com/Raikaru/Orpheus).

Este repositório contém **só o trabalho do port para o portátil**:

- `patches/orpheus-linux-aarch64.patch` — o alvo **Linux aarch64** que faltava no
  Orpheus (ele já tinha Windows x64/i386, Linux x86-64/i386 e Android ARM64),
  reaproveitando o modelo de memória de 64 bits do Android/Linux x64;
- `patches/orpheus-r36s-perf.patch` — as correções de desempenho no Orpheus
  (áudio em tempo real, frame anterior reduzido, invalidação de depth/stencil,
  fila GPU por fence e afinidade da render thread), todas atrás de variáveis
  de ambiente ligadas pelo launcher;
- `patches/sdl3-mali-fbdev.patch` — o driver de vídeo `mali` no SDL3
  (EGL/GLES direto no framebuffer ARM) que dá suporte aos aparelhos
  H700/muOS, que não têm DRM/KMS;
- `scripts/` — build reproduzível das dependências (SDL3 com KMSDRM/GLES/ALSA e o
  FFmpeg mínimo, nas versões fixadas pelo Orpheus) e do jogo, com piso de
  **glibc 2.30** via zig, para rodar do ArkOS clássico aos firmwares novos;
- `portmaster/` — um único launcher do PortMaster que abre direto no jogo.

Não contém: código do jogo, ISO, ROM, arquivos da tradução, saves ou binários.
O Orpheus é baixado do repositório oficial no commit base `56393ec` (v0.4.1).

### Aparelhos

| Aparelho | Chip | Sistema | Situação |
|---|---|---|---|
| R36S | RK3326 | dArkOSRE | Testado em aparelho real (ISO PT-BR) |
| R36S | RK3326 | ArkOS, ROCKNIX e similares | Piso de glibc 2.30; sem teste relatado |
| Anbernic RG40XX-H e outros H700 | Allwinner H700 | muOS | Suporte incluído na v0.5.0; falta reteste em aparelho |

![Estado atual](docs/images/h-estado.png)

- O Orpheus ainda é um projeto inicial e incompleto: **nenhuma partida completa do
  início ao fim foi jogada nele**. Espere crashes em trechos não testados.
- **Última medição em aparelho real (v0.4.0):** FPS estável no geral e som muito
  melhor; áreas médias a 15–22 FPS, batalha a 11,6–16,4 FPS e picotadas de áudio
  ocasionais.
- **v0.5.0:** junta o suporte H700/muOS com CPU ajudando, feedback a 1/16 dos
  pixels e fila GPU mais funda. **O reteste no aparelho é quem confirma** o ganho.
- ISO modificada pode ser recusada se o executável dela tiver sido alterado demais
  pelo patch de tradução; nesse caso, o log diz o motivo.

O relato completo dos testes, versão por versão, está em
[docs/HISTORICO-TECNICO.md](docs/HISTORICO-TECNICO.md).

![Como instalar](docs/images/h-instalar.png)

1. Baixe o pacote mais recente na aba **[Releases](https://github.com/Jogador001/persona3fes-r36s/releases)**.
2. Copie o conteúdo do pacote (o arquivo `Persona 3 FES.sh` e a pasta
   `persona3fes/`) para a pasta **`ports/`** do cartão SD do aparelho.
3. Coloque a sua ISO USA do jogo (`SLUS-21621`, limpa ou modificada a partir dela,
   como uma tradução PT-BR) em **`ports/persona3fes/gamedata/`** — qualquer nome
   de arquivo `.iso` ou `.ISO` serve, o port acha sozinho.
4. No menu do aparelho, abra o item **Persona 3 FES** na lista de **Ports**. O jogo
   começa direto, sem menu. Para sair: **Select + Start**.

**Atualizando:** copie a versão nova por cima da anterior na pasta `ports/`,
mantendo a sua ISO em `persona3fes/gamedata/` e a pasta `persona3fes/conf/`
(saves e configurações) — a atualização não mexe nelas.

Se o KMSDRM falhar logo na abertura em alguma variante de tela, o launcher tenta
uma vez com o driver de vídeo SDL automático.

![Otimizações](docs/images/h-otimizacoes.png)

Na linha dos ports nativos do R36S (ex.: o Persona 4 Golden do NextOS, cuja camada
de plataforma o Orpheus herda via Izanagi). Em resumo:

- **Patches no Orpheus** para áudio em tempo real, frame anterior reduzido,
  invalidação de depth/stencil e fila GPU regulada por fence, todos atrás de variáveis de ambiente;
- **Suporte H700/muOS** com driver `mali` no SDL3 (EGL/GLES direto no framebuffer,
  sem cópia pela CPU); o launcher detecta o aparelho e escolhe o caminho sozinho;
- **Binário em O3** e compilado para o Cortex-A35;
- **Resolução interna 480×336** em tela 640×480, com skinning na CPU e render thread
  fixa num núcleo próprio;
- **30 FPS sem vsync**, com o pacing `carry` no relógio;
- **Cache de rasters** e **cache de shaders persistente** em `persona3fes/conf/`;
- **Governor de CPU e de GPU em performance** durante o jogo, restaurando o anterior ao sair;
- SDL3 direto no hardware (**KMSDRM/EGL/GLES + ALSA**), sem X11/Wayland, ~200 MB de RAM
  e sem checagem de update.

Todos os detalhes e os motivos de cada escolha estão em
[docs/HISTORICO-TECNICO.md](docs/HISTORICO-TECNICO.md).

![Como compilar](docs/images/h-compilar.png)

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

![Créditos](docs/images/h-creditos.png)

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

![Memento mori](docs/images/footer.png)
