# OldGames

Coleção de minijogos para PC (Windows) e navegador, inspirados em clássicos do Atari com temas novos.
Feito em **Godot 4.7** (GDScript), 2D desenhado por código, sem arquivos de arte.

| Jogo | Inspirado em | Ideia |
| --- | --- | --- |
| **Arraiá do Pinball** | pinball | Uma mesa de festa junina em 3D: balões, barraquinhas, pau de sebo e a fogueira do prêmio grande. |
| **Grande Prêmio Rolimã** | corridas vistas do alto | Oito corridas em 3D com carrinhos de rolimã, turbo de garrafa e uma oficina para melhorar o seu. |
| **Pegue seu Bebê** | Keystone Kapers | Uma mãe persegue o bebê fujão pelos andares de um shopping, com escadas rolantes, carrinhos e bolas. |
| **Sorvete Derretido** | Frostbite | Um sorveteiro pula em blocos de gelo para montar o sorvete antes que o sol derreta tudo. |
| **Caça ao Tesouro da Vovó** | jogos de aventura | Uma menina atravessa a floresta, junta as peças do mapa e acha o baú antes do pôr do sol. |
| **Entrega Expressa** | jogos de corrida | Um motoboy ultrapassa o trânsito para entregar a pizza antes que esfrie. |
| **Ratinho na Despensa** | jogos de labirinto | Um ratinho junta migalhas entre as prateleiras e usa o queijo fedido para assustar os gatos. |
| **Rio Acima** | River Raid | O tucano Pipo sobe o rio atirando sementes pelo bico, bebendo água nas vitórias-régias, até acordar a chuva. |
| **Robô Faxineiro** | jogos de desvio | O robô Bolota aspira o tapete antes das visitas chegarem, desviando do cachorro Biscoito. |
| **Invasão dos Brinquedos** | Megamania | Brinquedos vivos invadem o quarto em dezesseis fases, com dois chefes; defenda-se com o lança-bolinhas e cuide das pilhas. |

## Controles

- Teclado: setas ou WASD para mover/pular entre andares, `Espaço` para ação (pular/atirar), `Esc` volta ao menu, `M` liga e desliga a música.

No **Grande Prêmio Rolimã** (corridas em 3D): `Espaço` ou `↑` acelera, `← →` vira, `↓` freia e `C`/`Shift`/botão direito usa o turbo.
- Mouse: botão esquerdo atira nos jogos de tiro; no Rio Acima, o direito (ou `C`) chama a chuva.
- Celular: botões na tela aparecem ao primeiro toque.

## Desenvolvimento

Abra a pasta no Godot (`C:\Tools\godot\Godot_v4.7.2-stable_win64.exe`) ou rode direto:

```powershell
C:\Tools\godot\Godot_v4.7.2-stable_win64.exe --path .
```

## Exportar para Windows (.exe)

Gera um único `OldGames.exe` (o pacote do jogo vai embutido), sem precisar instalar nada para jogar.

```powershell
C:\Tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/windows/OldGames.exe
```

Os recordes ficam em `%APPDATA%\Godot\app_userdata\OldGames`.

## Exportar para a web

Os templates de exportação 4.7.2 (`web_nothreads`) já precisam estar instalados.

```powershell
C:\Tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release Web build/web/index.html
cd build\web
python -m http.server 8060
```

Abra `http://127.0.0.1:8060/index.html`. Para publicar (itch.io, GitHub Pages), envie o conteúdo de `build/web`.

## Estrutura

```
scripts/game.gd         # autoload: navegação, recordes (user://), sons sintéticos
scripts/minigame.gd     # classe base: HUD, fim de jogo, partículas, popups
scripts/touch_controls.gd
scripts/fx/             # Gfx (desenho) e Chars (personagens/brinquedos)
scenes/menu.tscn        # menu
games/<jogo>/           # um script + cena por minijogo
```
