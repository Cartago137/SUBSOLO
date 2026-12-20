# Diagnóstico Android sem ADB
Pacote separado com nome SUBSOLO Diagnóstico. Não substitui o jogo original 0.1.0.
1. Abra a APK. Se fechar só na logo antes da tela de diagnóstico, informe isso.
2. Toque em 1. 3D simples. Aguarde dois segundos e confira se aparece o cubo.
3. Toque em 2. Sombras e névoa. Aguarde e confira o cubo.
4. Toque em 3. Abrir jogo.
Se fechar em qualquer etapa, reabra, toque Copiar relatório e cole na conversa. O relatório inclui somente checkpoints da aplicação, sem logs do sistema nem dados pessoais. Se a tela não abrir, isso também é evidência.
Os testes headless validam a lógica dos checkpoints, não a renderização real.

A variante 0.1.2 Vulkan testa o mesmo código usando o renderizador Mobile e o driver Vulkan, sem fallback OpenGL. É um pacote separado.

Na 0.2.0, abra a tela inicial e escolha Diagnóstico técnico para acessar os mesmos testes de GPU e copiar o relatório. Nova partida inicia o jogo diretamente; Continuar restaura o arquivo salvo do próprio pacote.
