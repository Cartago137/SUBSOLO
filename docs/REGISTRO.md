# Registro de desenvolvimento — SUBSOLO

## 2026-12-20 12:44:44 -0300 (horário de Brasília/Fortaleza)
**Versão:** 0.1.0  
**Etapa:** protótipo inicial / projeto-fonte  
**Branch / PR / commit:** ainda não criado repositório remoto.  
**Resultado:** cena principal, câmera FPS, controles desktop e touch, sandbox de 240×240, quatro instalações, IA básica, status de sobrevivência, HUD e persistência local.  
**Verificado:** Godot 4.8 headless, importação e execução; teste automatizado de mira/coleta, custos, expansão, consumo, transição, colisão, salvamento e recarregamento.  
**Pendências:** inspeção visual real, Android SDK/templates e APK, teste de toque, mundo aberto definitivo, construção modular livre, gráficos finais e áudio.  
**Baseline de entrega:** 0.1.0 (somente código-fonte; ainda não testado pelo usuário).

## 2026-12-20 12:53:27 -0300 — Preparação Android
Repositório: Cartago137/SUBSOLO, branch main (público com autorização do usuário). Preset Android arm64, versão 0.1.0 / code 1, workflow GitHub Actions. Baseline 0.1.0 verificado em Godot headless. Compilação ainda pendente. Chave de assinatura de debug efêmera para este teste; atualizações futuras devem usar chave persistente protegida.

## 2026-12-20 13:00:41 -0300 — Primeira APK gerada
**Versão entregue:** 0.1.0 / versionCode 1. **Branch:** main. **Commit compilado:** 3010d26a6a19390dff20bd49ec30d50a62c947eb. **Run:** 50647316449 (sucesso). **Artifact ID:** 17375155335. **Arquivo:** SUBSOLO-0.1.0.apk, 27538638 bytes, SHA-256 9e644199d1770d1f72a95e6bfc738efaeb032d23cb6fd73a8f692f21ca104344. APK arm64-v8a, min SDK 24, target SDK 36, assinatura v2/v3 verificada, self-test aprovado. **Última versão gerada/entregue:** 0.1.0. **Última versão instalada pelo usuário:** ainda não confirmada. **Pendências:** teste real de instalação, gráficos, FPS e controles no aparelho; definir assinatura persistente protegida antes da próxima atualização (debug efêmera atual pode exigir desinstalação). Falhas anteriores: SDK ausente (50646649889), compressão ETC2/ASTC (50646721882), rate limit API (50646947479), sintaxe workflow (50647115587); corrigidas no run bem-sucedido. Nenhuma alteração funcional desde o protótipo.

## 2026-12-20 13:10:13 -0300 — Relato do primeiro teste Android
Usuário confirmou que abriu 0.1.0 e o app fechou após a logo da Godot. APK instalada/lançada presumidamente da entrega 0.1.0; SHA-256 da cópia entregue conferido; arquivos de cena e scripts constam no APK. Falha de inicialização confirmada pelo usuário; origem ainda desconhecida. Diagnóstico: obter logcat do processo com tags godot, AndroidRuntime, libc, DEBUG e buffer crash; distinguir falha nativa do renderizador/driver, erro de carregamento/exportação e erro durante cena inicial. Não alterar a engine ou gerar novo binário como correção até haver evidência; caso ADB indisponível, preparar diagnóstico isolado e identificável. Última versão entregue 0.1.0 (build 3010d26a6a19390dff20bd49ec30d50a62c947eb, run 50647316449).

## 2026-12-20 — Diagnóstico sem computador
Usuário informou que o projeto também fecha quando executado pelo editor Godot Android; avisos de conversão RGBAFloat para RGBAHalf no editor não são prova de falha fatal. Branch experimental diagnostic/startup, APK 0.1.1-diagnostic, pacote independente com inicialização 2D, testes 3D simples e sombras/névoa e checkpoints persistentes da criação do cenário original. Sem alteração deliberada do renderizador ou mecânica. Baseline da versão principal permanece 0.1.0.

## 2026-12-20 13:14:26 -0300 — APK de diagnóstico entregue
Branch diagnostic/startup, commit 841116f043988bd291dcdccbe5c8e1e227c30775, run 50648809263, artifact 17375077722, APK 0.1.1-diagnostic code 2 (pacote com.cartago137.subsolo.diagnostic), 27551456 bytes, SHA-256 9083fcef2b2c0480622e2f936fec454a074483f9b985a0fdd29fc9d44a730491. Testes headless do protótipo e do diagnóstico passaram; assinatura verificada no CI. Aguardar usuário testar em aparelho físico. Não é correção confirmada e não substitui 0.1.0 principal.

## 2026-12-20 13:17:48 -0300 — Evidência do diagnóstico 0.1.1
Usuário enviou relatório: tela inicial 2D ativa (03); solicitou jogo completo (20), World._ready (21), ambiente (22/23), superfície (24), bunker (25), jogador (26), HUD (27), infectados (28) concluídos; app fecha antes do marcador 29 (cena ativa por 2s). Reabertura do diagnóstico bem-sucedida. Ainda não há marcadores 10/11/12 de testes 3D simples/sombras. Isso localiza o intervalo entre montagem completa e os primeiros quadros, mas não distingue renderização, física/processamento ou driver. Solicitei executar os dois testes isolados antes de definir correção.

## 2026-12-20 — Comparação de renderizadores
Usuário informou que tocar em qualquer um dos três botões 3D (3D simples, sombras/névoa e jogo completo) fecha a aplicação, embora a interface 2D funcione. Hipótese prioritária: inicialização/renderização 3D Compatibility/OpenGL ES no aparelho. Não é confirmação de causa nativa sem logcat. Experimento A/B: branch diagnostic/vulkan, versão 0.1.2-vulkan, pacote independente, engine 4.8 mantida, mesmos testes e cenário, renderizador Mobile/Vulkan explícito, fallback OpenGL desativado, relatório identifica renderer/driver/GPU. Headless self-test e smoke-test passaram, não validam GPU. Aguardar teste físico.

## 2026-12-20 — Correção do empacotamento Vulkan
Run 50649351429: exportação e assinatura ocorreram, mas validação AAPT falhou antes da publicação do artifact. O código oficial do exportador Godot 4.8 confirma que os atributos required e version das features Vulkan são escritos como strings (AXML), em vez de booleano/integer. A variante mantém as exigências originais, normaliza somente os dois atributos nas duas features Vulkan, mapeia o recurso Android version, realinha e assina novamente; validação APK obrigatória. Isso corrige o empacotamento experimental, não confirma a causa do fechamento durante renderização.

## 2026-12-20 13:23:49 -0300 — Variante Vulkan gerada para teste
Versão 0.1.2-vulkan (code 3), branch diagnostic/vulkan, commit 75bc11d87c5cefda51f251a0f1be8d7c4a9c9fbd, run 50649808461, artifact 17375701314. APK SUBSOLO-0.1.2-vulkan.apk (27547360 bytes, SHA-256 bc1e8dbcaf898d7cd6708e4627ecc1b642b54c50c5b4d66b7bc0c4ed087a5d55). Empacotamento corrigido e verificado: self-test, smoke headless, AAPT, zipalign 16 KiB, assinatura v2/v3 e integridade. Pacote com.cartago137.subsolo.diagnostic.vulkan, arm64. Última APK de diagnóstico 0.1.2-vulkan; principal 0.1.0 preservada, última versão testada fisicamente 0.1.1. Teste 3D real no celular pendente; correção de renderização não comprovada.

## 2026-12-20 13:29 -0300 — Confirmação no aparelho físico
Usuário informou que 0.1.2-vulkan abriu e permitiu jogar na superfície e no abrigo. Relatório confirma renderizador mobile, driver vulkan, GPU PowerVR BXM-8-256; marcadores 12 para 3D simples e sombras/névoa e 29 para jogo completo. Fotos corroboram gameplay. O problema de fechamento inicial no aparelho deixou de ocorrer no teste relatado; a causa nativa exata do OpenGL não foi demonstrada. Última versão instalada/testada: 0.1.2-vulkan (code 3), commit 75bc11d87c5cefda51f251a0f1be8d7c4a9c9fbd, run 50649808461. Novos problemas: letterbox lateral devido à proporção 16:9 fixa; área de giro por toque pequena, botão de pausa cortado.

## 2026-12-20 13:34 -0300 — Layout adaptativo e controles 0.1.3
Versão 0.1.3 (code 4), branch diagnostic/vulkan, pacote de teste independente com.cartago137.subsolo.playtest, mantendo engine Godot 4.8 Mobile/Vulkan sem fallback e a tela inicial de diagnóstico já validada. Stretch canvas_items/expand e câmera KEEP_HEIGHT ampliam enquadramento sem distorção; HUD ancorado com margens e área segura de tela; botão pausa abaixo do objetivo; joystick flutuante na região inferior esquerda, captura de giro em todo o restante do viewport excluindo botões; toque por dedo com movimento, mira e ações simultâneas, reset em pausa/redimensionamento/foco. Teste real do HUD em SubViewport headless 16:9, 18:9, 20:9, 21.5:9 e 4:3 com insets sintéticos, mira central, botões contidos, giro no extremo direito, joystick, sprint/ataque e pausa testados. Renderização GPU, comportamento do safe area real e toque físico ainda precisam do teste do usuário. Pacote independente não migra automaticamente saves antigos. Assinatura efêmera de debug, ainda sem chave persistente.

## 2026-12-20 13:35:24 -0300 — APK 0.1.3 gerada para teste
Commit 876bdbfb78937cd432fcfce21d90c9ee51944be6, run 50651059171, artifact 17376461076. APK SUBSOLO-0.1.3.apk, 27551456 bytes, SHA-256 3605ab575b64171855a29df5f504571a4c8babf9f0f930e2d84e59403bc128ed. Biblioteca libfile_ba091d91cf1c8191a5ef6ba33a83ce2b. Validados: gameplay self-test, diagnostic smoke, mobile layout 5 proporções, AAPT, alinhamento 16 KiB, assinatura v2/v3 e integridade. Última APK entregue 0.1.3; última versão testada fisicamente 0.1.2-vulkan. Aguardar teste de tela cheia, área de mira e multitoque no aparelho físico.
