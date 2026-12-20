# Planejamento mestre — SUBSOLO

## Premissa
Após o colapso da sociedade por uma infecção fictícia, o jogador precisa erguer um refúgio sustentável em um mundo aberto. O foco é a tensão entre explorar o exterior e manter sistemas internos funcionando. A ameaça nunca substitui a construção como atividade central.

Referência conceitual: vídeo "How to Build a 100% Zombie-Proof BUNKER!" do canal Dino Desmonta, fornecido pelo usuário (https://youtu.be/NjsAQMr9MmI). A descrição e os capítulos foram consultados; a reprodução visual não carregou. A estética exata depende de capturas de referência. Não reutilizar personagens, modelos, cenas ou artes de terceiros.

## Escolhas confirmadas
- PC + Android; Godot 4.
- Primeira pessoa; sobrevivência híbrida; mundo aberto.
- Objetivo principal: construção, autossuficiência e exploração.
- Sugestões iniciais, ainda ajustáveis: nome SUBSOLO, single-player offline, 3D estilizado low-poly.

## Pilares
1. **Seu refúgio**: cada instalação tem custo, benefício, manutenção e espaço físico.
2. **O exterior compensa o risco**: recursos e pistas em locais de interesse; retorno com carga limitada.
3. **Sistemas conectados**: energia, ventilação, alimento, água, integridade, saúde.
4. **Construção legível**: peças e formas reconhecíveis à distância; indicadores diegéticos próximos do jogador.
5. **PC e mobile desde o início**: controles próprios para toque e teclado/mouse; escala de gráficos escalonável.

## Direção de arte
Paleta de verdes desbotados, cinzas, ferrugem e bege. Formas 3D simples e texturas estilizadas, objetos reconhecíveis, iluminação quente dentro do abrigo e fria no exterior. Objetos e personagens originais. As proporções, nível de detalhe, contornos, sombras e aparência do vídeo precisam ser confirmados com frames ou capturas antes da versão artística definitiva.

## Ciclo de jogo
Preparar equipamento → explorar → coletar → retornar → construir/reparar → produzir/armazenar → sobreviver ao dia/noite → planejar nova expedição.

## Sistemas e evolução técnica
| Marco | Escopo | Critério de conclusão |
|---|---|---|
| 0.1.0 | Protótipo de vertical slice | Coletar, entrar no bunker, instalar quatro módulos, sobreviver, retomar save |
| 0.2 | Jogabilidade e acabamento | Validar em PC e Android, ajustar câmera/joystick, menus, HUD e qualidade gráfica |
| 0.3 | Construção modular | Grade tridimensional, prévia de peças, validação de colisão e conectividade, custos, desmontagem |
| 0.4 | Mundo aberto | Divisão por chunks, carregamento assíncrono por proximidade, POIs, LOD e persistência de regiões |
| 0.5 | Simulação do bunker | Redes de energia, ventilação, água, armazenamento, produção e manutenção, eventos |
| 0.6 | Ameaças e exploração | IA com obstáculos, audição simplificada, rotas, variações de infectados, loot e missões |
| 0.7 | Progressão e sobreviventes | Receitas, ferramentas, especializações, NPCs e decisões opcionais |
| 0.8 | Otimização | Perfil em hardware real, qualidade baixa/média/alta, otimizar meshes e colisões |
| 0.9 | Beta | Saves versionados, correções críticas, testes de campanha e UX |
| 1.0 | Release | Mundo e campanha consistentes, PC e Android estáveis, conteúdo e áudio originais |

Os marcos representam um plano de produto, não compromissos de implementação ou datas.

## Arquitetura futura
Separar WorldManager, ChunkManager, Inventory, ItemDefinition (Resource), BuildingSystem, BunkerNetwork, TimeSystem, SaveSystem e ThreatManager. Usar cenas reutilizáveis e dados de configuração; manter a interface de entrada independente do gameplay. Ao iniciar o mundo aberto, conservar a seed e usar IDs estáveis de objetos, mudanças em disco e geração determinística. Não manter toda a malha e todos os inimigos ativos ao mesmo tempo.

## Critérios de desempenho (metas, ainda não medidos)
- PC: 60 FPS em alvo definido após benchmark.
- Android: 30 FPS estáveis inicialmente; opção 60 FPS se houver margem.
- Renderizador Compatibility no protótipo para portabilidade; rever perfil gráfico após testes.
- Chunks, LOD, oclusão, instâncias agrupadas, limitação de luzes e IA distante.
- HUD adaptado a telas 16:9 e mais largas, com controles configuráveis.

## Próximo sprint
1. Testar 0.1.0 em PC com editor, corrigir problemas de visual/movimento.
2. Configurar exportação Android e testar toque em um aparelho real.
3. Obter capturas de tela do vídeo para fixar direção visual.
4. Extrair inventário, construção e salvamento do World para módulos próprios.
5. Substituir os painéis de construção predefinidos por sistema modular expansível.

## Fora do escopo da primeira versão
Multiplayer, mundo infinito, escavação livre de terreno, física estrutural real, crafting completo, assets finais, APK assinado e publicação em lojas.
