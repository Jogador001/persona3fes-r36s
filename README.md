<div align="center">

![Persona 3 FES no R36S — port nativo via Orpheus, Linux ARM64, PortMaster, abre direto no jogo](docs/images/banner.png?v=azul-rosa)

![Versão](https://img.shields.io/badge/vers%C3%A3o-v0.5.1-2B62FF?style=for-the-badge&labelColor=070A1F)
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
- `patches/orpheus-skin-adaptivo.patch` — skinning adaptativo **em teste**
  (ainda não numa release): CPU é o padrão e o único modo em batalha, para
  proteger a música; GPU só em exploração pesada sustentada, com trava que
  volta para a CPU se o áudio começar a picotar;
- `scripts/` — build reproduzível das dependências (SDL3 com KMSDRM/GLES/ALSA e o
  FFmpeg mínimo, nas versões fixadas pelo Orpheus) e do jogo, com piso de
  **glibc 2.30** via zig, para rodar do ArkOS clássico aos firmwares novos;
- `portmaster/` — um único launcher do PortMaster que abre direto no jogo,
  com `LEIA-ME.txt`, `config.txt.example` e a `VERSION.txt` do pacote;
- `CHANGELOG.md` — o histórico versão por versão e os motivos de cada escolha
  do launcher (antes viviam em comentários dentro dele);
- `licenses/` — textos de licença do SDL3 (zlib) e do FFmpeg (LGPL-2.1),
  extraídos dos tarballs oficiais do build e incluídos no pacote.

Não contém: código do jogo, ISO, ROM, arquivos da tradução, saves ou binários.
O Orpheus é baixado do repositório oficial no commit base `56393ec` (v0.4.1).

### Aparelhos

| Aparelho | Chip | Sistema | Situação |
|---|---|---|---|
| R36S | RK3326 | dArkOSRE | **Testado em aparelho real** (ISO PT-BR) |
| Anbernic RG40XX-H | Allwinner H700 | muOS | **Testado em aparelho real** (v0.5.0): 27–30 FPS na maior parte, 9 picotadas de áudio na sessão; correções de controle/menu/resolução em teste |
| Outros RK3326/H700, ArkOS, ROCKNIX e similares | RK3326 / H700 | vários | Não testado; o pacote detecta o caminho de vídeo e o piso é glibc 2.30 |
| Clones fracos tipo RK3128/512 MB | RK3128 | vários | **Não testado e bem mais fraco** (CPU/GPU e metade da RAM): pode não abrir ou ficar injogável. Há um perfil experimental de resolução menor no `config.txt.example`; quem testar, mande o log com `P4PC_DEBUG=1` |

Firmware muito antigo, com **glibc anterior a 2.30**, não abre o jogo (o
binário é compilado com esse piso); o launcher registra modelo, memória e
versão da glibc no `log.txt` e avisa quando ela é antiga demais. Só os dois
aparelhos/firmwares da tabela marcados como testados têm teste real — o
resto é compatibilidade esperada, não promessa.

![Estado atual](docs/images/h-estado.png)

- O Orpheus ainda é um projeto inicial e incompleto: **nenhuma partida completa do
  início ao fim foi jogada nele**. Espere crashes em trechos não testados.
- **Release atual: v0.5.1** (universal R36S + H700/muOS). No R36S, a v0.5.0
  melhorou no geral (frame médio 52,8 → 50,5 ms, picotadas de áudio 63 → 50/min,
  várias áreas subindo), mas áreas pesadas seguiram a 15–19 FPS e a batalha
  ainda não foi retestada na linha v0.5.x. Um teste A/B decidiu o skinning na
  **CPU**: empate técnico em FPS com a GPU e som picotando bem menos
  (44 contra 70/min). A v0.5.1 também reverteu a fila GPU mais funda, que só
  somava latência.
- **H700/muOS testado em aparelho real (RG40XX-H, v0.5.0):** abriu direto,
  27–30 FPS na maior parte do tempo e só 9 picotadas de áudio na sessão
  inteira. Restaram câmera girando sozinha, menu tremendo e imagem pixelada;
  as correções (zona morta maior sem amplificação do analógico, vsync no
  painel de 60 Hz e resolução nativa 640×448 só no H700) estão **em teste**
  com o testador, ainda não numa release.
- **Skinning adaptativo em teste** (v0.6.0-teste, não publicado): CPU como
  padrão e único modo em batalha — em Persona a música da batalha não pode
  falhar — e GPU só em exploração pesada sustentada, com trava de áudio.
- **Na fila:** suporte a imagens **CHD** (economia de ~1,5 GB), pedido pelo
  testador do H700; entra depois dos controles, medindo o custo de
  descompressão para não custar FPS nem som.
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

**Atualizando — backup primeiro:** antes de atualizar, faça backup da pasta
`persona3fes/conf/` (saves e configurações) e do seu `persona3fes/config.txt`,
se tiver um. Depois copie a versão nova por cima da anterior na pasta
`ports/`, mantendo a sua ISO em `persona3fes/gamedata/` e a `conf/`.

> **Atenção macOS:** ao copiar a pasta `persona3fes/` nova por cima da antiga,
> o Finder oferece **"Substituir"** — e substituir a pasta **apaga** o que
> estava dentro dela e não veio no pacote: a sua ISO e os seus saves somem.
> Não substitua a pasta inteira: copie por cima item a item (mesclar), ou
> guarde `gamedata/` e `conf/` fora, substitua e devolva as duas. No
> Windows/Linux, copiar por cima mescla e preserva ISO e saves.

O launcher confere o serial na raiz da ISO antes de abrir (`SLUS_216.21`):
ISO traduzida a partir da americana passa; disco japonês/europeu ou o
Persona 3 original é barrado com mensagem na tela e no `log.txt`. Se a
leitura for inconclusiva, ele avisa no log e segue mesmo assim.

**Configuração opcional:** copie `persona3fes/config.txt.example` para
`persona3fes/config.txt` e descomente o que quiser mudar (resolução interna,
vsync, skinning, zona morta do analógico, `P4PC_DEBUG=1` para log detalhado).
Sem `config.txt` valem os padrões testados de cada aparelho; variável de
ambiente tem prioridade sobre o arquivo. O log da sessão anterior fica em
`persona3fes/log.prev.txt`.

Se o KMSDRM falhar logo na abertura em alguma variante de tela, o launcher tenta
uma vez com o driver de vídeo SDL automático (só em falha real e rápida —
sair do jogo nunca reabre).

![Otimizações](docs/images/h-otimizacoes.png)

Na linha dos ports nativos do R36S (ex.: o Persona 4 Golden do NextOS, cuja camada
de plataforma o Orpheus herda via Izanagi). Em resumo:

- **Patches no Orpheus** para áudio em tempo real, frame anterior reduzido,
  invalidação de depth/stencil e fila GPU regulada por fence, todos atrás de variáveis de ambiente;
- **Suporte H700/muOS** com driver `mali` no SDL3 (EGL/GLES direto no framebuffer,
  sem cópia pela CPU); o launcher detecta o aparelho e escolhe o caminho sozinho;
- **Binário em O3** e compilado para o Cortex-A35;
- **Resolução interna 480×336 no R36S** em tela 640×480 (no H700, que rodou
  folgado no teste, 640×448 nativa — em teste), com skinning na CPU e render
  thread fixa num núcleo próprio;
- **30 FPS sem vsync no R36S** (painel de 106,7 Hz), com o pacing `carry` no
  relógio; no H700 (painel de 60 Hz) o vsync ligado está em teste contra o
  menu tremendo;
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
