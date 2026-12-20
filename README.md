# SUBSOLO — protótipo 0.1.0

Jogo original de sobrevivência em primeira pessoa, construção de abrigo e exploração pós-apocalíptica.
Engine: Godot 4 (GDScript), renderizador Compatibility.
Alvos: PC e Android; projeto-fonte, não executável/APK.

## Abrir e jogar

1. Extraia o ZIP.
2. Abra a Godot 4. O projeto foi validado com Godot 4.8; versões 4.x anteriores não foram testadas.
3. Importe a pasta SUBSOLO selecionando o arquivo project.godot.
4. Pressione F5 para executar a cena principal.

### PC

- WASD: andar.
- Mouse: olhar.
- Shift: correr.
- Espaço: pular.
- E: interagir com objetos apontados pela mira.
- F ou clique esquerdo: atacar corpo a corpo.
- Esc: menu de pausa, continuar, salvar, carregar, reiniciar e sair.

### Android

Quando exportado para Android, são exibidos joystick virtual (arraste na área inferior esquerda), zona de câmera (arraste no centro/direita), botões de ataque, interação, corrida e pausa.
Para gerar um APK, instale os templates de exportação correspondentes à sua versão da Godot e configure os componentes Android SDK/JDK no editor. Adicione o preset Android na janela Exportar e exporte uma versão de teste. A interface touch foi implementada, mas não testada em aparelho físico.

## Primeira missão

1. Você aparece próximo ao Abrigo 07. Olhe para as caixas rotuladas e aproxime-se para coletar madeira e metal.
2. Olhe para a escotilha amarela e pressione E para entrar.
3. Instale os módulos interativos nas paredes; o HUD indica o próximo objetivo. Se faltar suprimento, explore as construções e volte.
4. Para sobreviver, use as caixas de rações e água ao lado da bancada. A cama permite descansar até o próximo dia.
5. Instale bateria, filtro, horta e expanda o abrigo. A expansão abre um novo cômodo fisicamente navegável.
6. Evite ou enfrente os infectados; eles percebem você de mais longe durante a noite.

| Instalação | Custo de madeira | Custo de metal | Efeito |
|---|---:|---:|---|
| Bateria | 0 | 4 | Carga inicial e recuperação gradual de energia (regra simplificada) |
| Filtro | 2 | 3 | Produz água a cada 40 segundos com energia disponível |
| Horta | 5 | 2 | Produz alimento a cada 60 segundos com energia disponível |
| Expansão | 6 | 6 | Abre o módulo de estoque |

Os recursos próximos são finitos na versão 0.1.0. O fluxo demonstra a ideia principal; não é uma campanha longa completa.

## Estrutura

- scenes/main.tscn: cena principal.
- scripts/player.gd: controle FPS, câmera, corrida e ferramenta visual.
- scripts/world.gd: montagem procedural do mapa, objetos, economia, abrigo, ciclo diário, salvamento.
- scripts/zombie.gd: comportamento do infectado.
- scripts/hud.gd: HUD, pausa e comandos móveis.
- docs/PLANO_MESTRE.md: visão e roadmap.
- docs/REGISTRO.md: histórico, verificação e pendências.

## Teste automatizado

Na pasta do projeto:

```sh
godot --headless --path . -- --self-test
```

O teste usa um arquivo de save separado, cria melhorias, valida os custos e a mira, verifica o piso do abrigo, recarrega a cena, verifica o estado salvo e remove somente o save de teste. O log deve incluir SUBSOLO SELF TEST PASS.

## Estado atual

Esta é uma construção inicial em 3D estilizado low-poly com geometria original e materiais simples. A execução de lógica foi validada sem interface gráfica; não foi possível confirmar a qualidade visual em tela ou os controles em um celular. O mapa é um sandbox de 240 x 240 unidades com bordas, não o mundo aberto definitivo. Entrada/saída usam transição imediata. A construção é por módulos predefinidos; não é escavação livre. Não há APK nem executável distribuído neste ZIP.
