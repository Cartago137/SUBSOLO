# SUBSOLO — Alfa 0.2.1 | Vale da Cinza

Jogo original de sobrevivência FPS, exploração pós-apocalíptica e construção modular de abrigo. Godot 4.8, GDScript, PC e Android arm64. Android usa Mobile/Vulkan (configuração que funcionou no PowerVR BXM-8-256 do aparelho de teste); o fallback OpenGL permanece desativado.

## Jogar
- Tela inicial: Nova partida, Continuar (save local) e Diagnóstico técnico.
- Android: joystick flutuante no canto inferior esquerdo, botão circular de corrida alternável próximo dele, atacar à direita, usar separado e mais abaixo. Arraste o restante da tela para olhar. Mochila, diário e pausa no topo.
- PC: WASD, mouse, Shift, Espaço, E, F/clique, I mochila, J diário, Esc pausa.
- Fôlego aparece ao correr, esvazia gradualmente e só volta a recuperar depois de 3 segundos sem correr; desaparece cheio.
- Pause para salvar/carregar, alternar qualidade 3D (leve/equilibrada/alta) e som.
- Registros da história são opcionais e não bloqueiam exploração.

## Loop principal
Encontre madeira e sucata, entre na escotilha do Abrigo 07 e instale bateria, filtro, horta e expansão. Use rações e água e descanse na cama. O jogador pode explorar como desejar; dicas não bloqueiam ações. Infectados possuem animações de marcha, ataque, reação e queda.

| Instalação | Madeira | Metal | Efeito |
|---|---:|---:|---|
| Bateria | 0 | 4 | Energia |
| Filtro | 2 | 3 | Água a cada 40s |
| Horta | 5 | 2 | Alimento a cada 60s |
| Expansão | 6 | 6 | Novo módulo |

## Estrutura
- scripts/humanoid.gd: modelo articulado original, animações procedurais de corpo inteiro, geometria agrupada por junta.
- scripts/player.gd / zombie.gd: FPS verdadeiro, movimento, fôlego, IA e combate.
- scripts/hud.gd / action_icon.gd: controles independentes, HUD responsivo, inventário e diário.
- scripts/world.gd / world_art.gd: sandbox, decoração, texturas originais e vegetação batelada.
- scripts/story.gd: narrativa opcional com quatro registros e persistência.
- scripts/soundscape.gd: ambientação e efeitos PCM procedurais.
- scripts/diagnostic.gd / title_art.gd: menu e diagnóstico.
- docs/REGISTRO.md: fonte de verdade da última build e testes.

## Teste
Na Godot 4.8, importe o projeto e rode F5. CLI:
```sh
godot --headless --editor --import --quit
godot --headless --path . --script res://ci/bake_assets.gd
godot --headless --editor --import --quit
godot --headless --path . -- --self-test --staged-test
godot --headless --path . -- --probe-smoke
godot --headless --path . res://tests/mobile_layout.tscn
```
Os recursos originais são pré-calculados no build para reduzir a carga inicial; no APK o indicador apresenta o progresso por etapa. Os testes validam a postura frontal, golpe sincronizado e contato do punho, mecânicas, save, controles simulados, cinco proporções, tempo de recuperação e estados de animação. Não validam desempenho real da GPU nem experiência física de toque.

## Limites do alfa
O mapa ainda é 240 × 240 unidades com bordas e construção de módulos predefinidos. O novo corpo/articulação é low-poly procedural, não um rig com mocap. Sem multiplayer e sem campanha obrigatória. A nova APK tem pacote independente de debug: saves das versões anteriores não são importados automaticamente; chave persistente ainda pendente.
