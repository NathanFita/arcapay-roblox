-- =============================================================================
-- ArcaPay - Roblox Server Script
-- Coloque como ModuleScript em ServerScriptService
-- Crie um Script que require() este modulo
-- =============================================================================

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local ArcaPay = {}

-- CONFIG
ArcaPay.Config = {
	Token = "SEU_TOKEN_AQUI",
	ApiUrl = "https://arcapay.org/api/v1/fivem",
	PollInterval = 10,
	IdentifierType = "roblox_id", -- roblox_id | roblox_name
	Debug = false,
}

-- =============================================================================
-- PLAYER IDENTIFICATION
-- =============================================================================
local function findPlayer(idType, idValue)
	if not idValue or idValue == "" then return nil end
	idValue = tostring(idValue):gsub("%s+", "")

	for _, player in ipairs(Players:GetPlayers()) do
		if idType == "roblox_id" then
			if tostring(player.UserId) == idValue then return player end
		elseif idType == "roblox_name" then
			if player.Name:lower() == idValue:lower() or player.DisplayName:lower() == idValue:lower() then
				return player
			end
		end
	end
	return nil
end

-- =============================================================================
-- COMMAND HANDLERS
-- =============================================================================
local handlers = {}

-- givecurrency <identifier> <currency_name> <amount>
-- Usa leaderstats ou DataStore
handlers.givecurrency = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	local currency = parts[3] or "Cash"
	local amount = tonumber(parts[4]) or 0
	if not player then return false, "Jogador offline" end

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local stat = leaderstats:FindFirstChild(currency)
		if stat then
			stat.Value = stat.Value + amount
			return true, string.format("+%d %s para %s", amount, currency, player.Name)
		end
	end
	return false, "Leaderstats/currency nao encontrado: " .. currency
end

-- removecurrency <identifier> <currency_name> <amount>
handlers.removecurrency = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	local currency = parts[3] or "Cash"
	local amount = tonumber(parts[4]) or 0
	if not player then return false, "Jogador offline" end

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local stat = leaderstats:FindFirstChild(currency)
		if stat then
			stat.Value = math.max(0, stat.Value - amount)
			return true, string.format("-%d %s de %s", amount, currency, player.Name)
		end
	end
	return false, "Currency nao encontrado"
end

-- giveitem <identifier> <tool_name>
-- Clona tool da ServerStorage pro backpack
handlers.giveitem = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	local itemName = parts[3]
	if not player then return false, "Jogador offline" end

	local serverStorage = game:GetService("ServerStorage")
	local item = serverStorage:FindFirstChild(itemName)
	if item then
		local clone = item:Clone()
		clone.Parent = player.Backpack
		return true, string.format("Item %s entregue para %s", itemName, player.Name)
	end
	return false, "Item nao encontrado na ServerStorage: " .. itemName
end

-- setteam <identifier> <team_name>
handlers.setteam = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	local teamName = parts[3]
	if not player then return false, "Jogador offline" end

	local Teams = game:GetService("Teams")
	for _, team in ipairs(Teams:GetTeams()) do
		if team.Name:lower() == teamName:lower() then
			player.Team = team
			return true, string.format("Team %s para %s", teamName, player.Name)
		end
	end
	return false, "Team nao encontrado: " .. teamName
end

-- setattribute <identifier> <attribute> <value>
-- Seta um Attribute no jogador (util pra VIP flags)
handlers.setattribute = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	local attr = parts[3]
	local value = parts[4]
	if not player then return false, "Jogador offline" end

	-- Tenta converter pra numero ou boolean
	if tonumber(value) then
		value = tonumber(value)
	elseif value == "true" then
		value = true
	elseif value == "false" then
		value = false
	end

	player:SetAttribute(attr, value)
	return true, string.format("Attribute %s = %s para %s", attr, tostring(value), player.Name)
end

-- notify <identifier> <message...>
handlers.notify = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	if not player then return false, "Jogador offline" end
	local msg = table.concat(parts, " ", 3)

	-- Usa RemoteEvent se existir, senao StarterGui
	local remoteEvent = game:GetService("ReplicatedStorage"):FindFirstChild("ArcaPayNotify")
	if remoteEvent then
		remoteEvent:FireClient(player, msg)
	else
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "ArcaPay",
			Text = msg,
			Duration = 10,
		})
	end
	return true, "Notificado: " .. player.Name
end

-- kick <identifier> <reason>
handlers.kick = function(parts)
	local player = findPlayer(ArcaPay.Config.IdentifierType, parts[2])
	if not player then return false, "Jogador offline" end
	local reason = table.concat(parts, " ", 3) or "Kicked by ArcaPay"
	player:Kick(reason)
	return true, "Kicked: " .. player.Name
end

-- =============================================================================
-- EXECUTE
-- =============================================================================
local function executeCommand(cmd)
	local parts = {}
	for word in cmd.command:gmatch("%S+") do table.insert(parts, word) end
	local action = parts[1] and parts[1]:lower() or ""

	if handlers[action] then
		return handlers[action](parts)
	end

	return false, "Comando desconhecido: " .. action
end

-- =============================================================================
-- HTTP + POLLING
-- =============================================================================
local function apiRequest(method, endpoint, body)
	local url = ArcaPay.Config.ApiUrl .. endpoint
	local success, result = pcall(function()
		if method == "GET" then
			return HttpService:RequestAsync({
				Url = url,
				Method = "GET",
				Headers = {
					["Authorization"] = "Bearer " .. ArcaPay.Config.Token,
					["Accept"] = "application/json",
				},
			})
		else
			return HttpService:RequestAsync({
				Url = url,
				Method = method,
				Headers = {
					["Authorization"] = "Bearer " .. ArcaPay.Config.Token,
					["Content-Type"] = "application/json",
					["Accept"] = "application/json",
				},
				Body = body and HttpService:JSONEncode(body) or nil,
			})
		end
	end)

	if success and result.Success then
		return HttpService:JSONDecode(result.Body), nil
	end
	return nil, success and ("HTTP " .. result.StatusCode) or result
end

local function pollCommands()
	local commands, err = apiRequest("GET", "/pending-commands")
	if err or not commands or #commands == 0 then return end

	print("[ArcaPay] " .. #commands .. " comando(s) pendente(s)")

	for _, cmd in ipairs(commands) do
		local ok, msg = executeCommand(cmd)
		print(string.format("[ArcaPay] #%s [%s]: %s -> %s", cmd.id, ok and "OK" or "FAIL", cmd.command, msg or ""))

		apiRequest("POST", "/report-command", {
			id = cmd.id,
			success = ok,
			error = not ok and msg or nil,
			response = { message = msg },
		})
	end
end

-- =============================================================================
-- START
-- =============================================================================
function ArcaPay:Start()
	print("[ArcaPay] Iniciado! Polling a cada " .. self.Config.PollInterval .. "s")

	-- IMPORTANTE: Ative HTTP Requests nas Game Settings!
	spawn(function()
		while true do
			local ok, err = pcall(pollCommands)
			if not ok and self.Config.Debug then
				warn("[ArcaPay] Erro: " .. tostring(err))
			end
			wait(self.Config.PollInterval)
		end
	end)
end

return ArcaPay
