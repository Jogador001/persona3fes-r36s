# Histórico técnico do port

Registro detalhado das otimizações e dos testes em aparelho, versão por versão.
O resumo para quem só quer jogar está no [README](../README.md).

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

## Estado e riscos honestos (testes por versão)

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

## v0.5.0 → v0.5.1 e testes seguintes

- **v0.5.0 no R36S (log de 966 s vs 1344 s da v0.4.0):** melhorou no geral —
  frame médio 52,8 → 50,5 ms, picotadas de áudio 63 → 50/min, maioria das
  áreas subindo (ex.: 20,8 → 28,6 FPS) — mas estagnou/piorou nas cenas
  pesadas citadas no teste (uma área caiu 19,2 → 16,7 FPS). As estatísticas
  da render thread mostraram o swap dominando (19–43 ms/quadro) e a fila
  saturada: a fila mais funda (depth 4, frames-in-flight 3) não absorveu
  hitches, só somou latência. A cadência travada em 57 ms é quantização do
  painel de 106,7 Hz, não um teto novo. Feedback a 1/16 ajudou e ficou.
- **A/B de skinning (pacote único, dois itens em Ports, mesma ISO/save):**
  CPU × GPU deu empate técnico em FPS (GPU melhor em algumas áreas pesadas,
  CPU melhor no quadro médio); o desempate foi o áudio — CPU picotou bem
  menos (44 contra 70/min, um terço menos silêncio). **v0.5.1** (release
  atual) fica com skinning na CPU, fila de volta a depth 3 /
  frames-in-flight 2, feedback a 1/16, 480×336 e suporte universal
  R36S + H700/muOS. Batalha ainda não retestada na linha v0.5.x.
- **H700/muOS testado em aparelho real (Anbernic RG40XX-H, v0.5.0):** o
  driver `mali` com flip da GPU sem cópia pela CPU funcionou — 640×480@60,
  27–30 FPS na maior parte, busy de 15–28% e só **9 picotadas de áudio na
  sessão inteira** (o som do menu parou de picotar, segundo o testador).
  Problemas restantes relatados: câmera girando sem parar, menu tremendo e
  imagem pixelada. Correções **em teste** (só no ramo H700): zona morta do
  analógico de 8% para 20% e escala linear 1,0 (a escala 1,33 amplificava
  o drift de repouso), vsync ligado no painel de 60 Hz (swap interval
  adaptativo com vsync off gerava judder) e resolução interna nativa
  640×448 aproveitando a folga. Se a câmera ainda girar, o log novo grava
  mapping e dispositivos para diagnóstico com `jstest`.
- **Skinning adaptativo em teste (v0.6.0-teste, não publicado,
  `patches/orpheus-skin-adaptivo.patch`):** a troca CPU/GPU acontece em
  runtime, sem reiniciar. Política com o som como prioridade máxima: CPU é
  o padrão e o **único modo em batalha** (a música não pode falhar); GPU só
  entra em exploração pesada sustentada, com histerese e trava que volta
  para a CPU se as picotadas subirem, ficando 60 s sem tentar de novo.
  Prewarm do shader GPU cedo na sessão e log de cada troca com motivo.
- **Na fila:** suporte a imagens **CHD** (economia de ~1,5 GB), sugestão do
  testador do H700. Descomprimir em tempo real custa CPU e banda de
  memória — justamente o que se protege para o áudio — então entra depois
  dos controles, com medição antes de qualquer promessa.
