# ArcaPay - Roblox

Entrega automatica de produtos para jogos no Roblox.

## Instalacao
1. Ative **HTTP Requests** em Game Settings > Security
2. Crie um **ModuleScript** em `ServerScriptService` chamado `ArcaPay`
3. Cole o conteudo de `ArcaPay.lua`
4. Crie um **Script** em `ServerScriptService`:
```lua
local ArcaPay = require(script.Parent.ArcaPay)
ArcaPay.Config.Token = "SEU_TOKEN_AQUI"
ArcaPay:Start()
```

## Comandos
| Comando | Exemplo | Descricao |
|---------|---------|-----------|
| `givecurrency` | `givecurrency 123456 Cash 5000` | Adiciona moeda (leaderstats) |
| `removecurrency` | `removecurrency 123456 Cash 2000` | Remove moeda |
| `giveitem` | `giveitem 123456 Sword` | Da item da ServerStorage |
| `setteam` | `setteam 123456 VIP` | Muda o time |
| `setattribute` | `setattribute 123456 IsVIP true` | Seta atributo (flags VIP) |
| `notify` | `notify 123456 Seu VIP foi ativado!` | Notifica o jogador |
| `kick` | `kick 123456 Motivo` | Kicka o jogador |

## Identificadores
- `roblox_id` — UserId do Roblox (ex: 123456789)
- `roblox_name` — Username do Roblox

## Dica
Pra sistemas VIP, use `setattribute` pra setar flags:
```
setattribute $roblox_id IsVIP true
setattribute $roblox_id VIPLevel 3
givecurrency $roblox_id Gems 1000
```
E no seu jogo, cheque `player:GetAttribute("IsVIP")`.
