--[[ 2K AUTO HUB | [UPD3] Anime Pixel Legends
	Auto Story Ch1-9 / Best Team / Claim All + Offline / Auto Summon / Auto Pets / Gear / Level Up ]]
if getgenv().TwoK then pcall(getgenv().TwoK.Stop) end
local Hub = { Running = true, Flags = {}, Conns = {} }
getgenv().TwoK = Hub

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VIM = game:GetService("VirtualInputManager")
local VU = game:GetService("VirtualUser")
local Plr = Players.LocalPlayer
local Remotes = RS:WaitForChild("Remotes", 20)

local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI

function Hub.Stop()
	Hub.Running = false
	for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
	pcall(function() UI:Destroy() end)
end

--================ HELPERS ================--
local function remote(n) return Remotes and Remotes:FindFirstChild(n) end

local function inv(name, ...)
	local args = table.pack(...)
	local r = remote(name)
	if not r then return { ok = false, msg = "no remote " .. tostring(name) } end
	local ok, res = pcall(function()
		return r:InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok then return { ok = false, msg = tostring(res) } end
	if type(res) == "table" then return res end
	return { ok = true, raw = res }
end

local function fire(name, ...)
	local args = table.pack(...)
	local r = remote(name)
	if not r then return false end
	pcall(function() r:FireServer(table.unpack(args, 1, args.n)) end)
	return true
end

local function log(msg)
	print("[2K] " .. tostring(msg))
	if Hub.UI and Hub.UI.Notify then
		pcall(function() Hub.UI:Notify({ Title = "2K", Text = tostring(msg), Duration = 2.5 }) end)
	end
end

local function clickGui(btn)
	if not btn or not btn:IsA("GuiObject") then return false end
	pcall(function()
		local p = btn.AbsolutePosition + (btn.AbsoluteSize / 2)
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
		task.wait(0.03)
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
	end)
	return true
end

--================ MODULES + DATA ================--
local okDefs, Defs = pcall(require, RS.Shared.Defs)
if not okDefs then Defs = nil end
local okStory, Story = pcall(require, RS.Shared.Story)
if not okStory then Story = nil end
local okSU, StoryUI = pcall(require, RS.Client.StoryUI)
if not okSU then StoryUI = nil end
local okBS, BlacksmithUI = pcall(require, RS.Client.BlacksmithUI)
if not okBS then BlacksmithUI = nil end
local okPets, Pets = pcall(require, RS.Shared.Pets)
if not okPets then Pets = nil end

local PER = (Story and Story.PerChapter) or 5
local CHCOUNT = math.max(9, (Story and Story.Chapters and #Story.Chapters) or 9)

local Data = {}
local dR = remote("Data")
if dR and dR.OnClientEvent then
	table.insert(Hub.Conns, dR.OnClientEvent:Connect(function(t)
		if type(t) == "table" then Data = t end
	end))
end

--================ CLAIM ================--
local function claimAll()
	inv("Claim", "all")
	task.wait(0.2)
	inv("Claim", "offline")
	task.wait(0.2)
	inv("Claim", "daily")
	task.wait(0.2)
	inv("Claim", "bonus")
end

--================ STORY ================--
local storySig = nil
local function inStory()
	if StoryUI and StoryUI.InStory then
		local ok, r = pcall(StoryUI.InStory)
		if ok then return r == true end
	end
	return false
end

local function storyNext()
	local r = inv("Story", "next")
	if r and r.ok and r.stage then return r.stage, r.diff or 1 end
	return nil, nil
end

local function storyStart(stage, diff)
	if storySig then
		local ok, r = pcall(storySig)
		if ok and r and r.ok then return r end
		storySig = nil
	end
	local tries = {
		function() return inv("Story", stage, diff, 1) end,
		function() return inv("Story", "start", stage, diff) end,
		function() return inv("Story", "play", stage, diff) end,
		function() return inv("Story", "enter", stage, diff) end,
	}
	for _, f in ipairs(tries) do
		local ok, r = pcall(f)
		if ok and r and r.ok then
			storySig = f
			return r
		end
	end
	return nil
end

local function storyLeave()
	pcall(function() inv("Story", "leave") end)
	if StoryUI and StoryUI.Exit then pcall(StoryUI.Exit) end
end

--================ SUMMON ================--
local function summonOnce(banner, ten)
	local tries = {
		function() return inv("Roll", banner, ten and 10 or 1) end,
		function() return inv("Roll", "roll", banner, ten and 10 or 1) end,
		function() return inv("Roll", banner) end,
	}
	for _, f in ipairs(tries) do
		local ok, r = pcall(f)
		if ok and r and r.ok then return r end
	end
	return nil
end

--================ TEAM / PETS / GEAR ================--
local function ownedIds()
	local ids, seen = {}, {}
	local function add(id)
		if id == nil then return end
		local key = tostring(id)
		if seen[key] then return end
		seen[key] = true
		table.insert(ids, id)
	end
	for _, field in ipairs({ "lv", "cxp", "dupes", "evo", "owned" }) do
		local t = Data[field]
		if type(t) == "table" then
			for k, v in pairs(t) do
				if type(k) == "number" then add(v) else add(k) end
			end
		end
	end
	return ids
end

local function scoreOf(id)
	local lv = 1
	if Defs and Defs.LevelOf then
		local ok, r = pcall(Defs.LevelOf, Data, id)
		if ok and type(r) == "number" then lv = r end
	end
	local rIdx = 1
	if Defs and Defs.Chars then
		local c = Defs.Chars[id]
		if type(c) == "table" then
			for _, k in ipairs({ "rarity", "rar", "tier", "rank" }) do
				if type(c[k]) == "number" then
					rIdx = c[k]
					break
				end
			end
		end
	end
	return lv * 100 + rIdx * 5000
end

local function petScore(id)
	if type(Pets) == "table" then
		for _, fn in ipairs({ "Power", "Score", "Stat", "Stats" }) do
			if type(Pets[fn]) == "function" then
				local ok, r = pcall(Pets[fn], id)
				if ok and type(r) == "number" then return r end
			end
		end
	end
	return scoreOf(id)
end

local function bestTeam()
	local ids = ownedIds()
	if #ids == 0 then return nil end
	table.sort(ids, function(a, b) return scoreOf(a) < scoreOf(b) end)
	local team = {}
	for i = math.max(1, #ids - 3), #ids do
		if ids[i] then table.insert(team, ids[i]) end
	end
	return team
end

local function setTeam(ids)
	if not ids or #ids == 0 then return false end
	fire("SetTeam", ids)
	fire("TeamSave", ids)
	local ts = remote("TeamSlot")
	if ts then
		for i = 1, #ids do
			pcall(function() ts:FireServer(i, ids[i]) end)
			task.wait(0.05)
		end
	end
	return true
end

local function equipBestPet()
	local pool = {}
	local src = Data.pets or Data.petInv or Data.petIds or Data.petId
	if type(src) == "table" then
		for k, v in pairs(src) do
			if type(k) == "number" then table.insert(pool, v) else table.insert(pool, k) end
		end
	elseif src ~= nil then
		table.insert(pool, src)
	end
	if #pool == 0 then return false end
	table.sort(pool, function(a, b) return petScore(a) < petScore(b) end)
	local best = pool[#pool]
	local r = inv("Pet", "equip", best)
	if not (r and r.ok) then r = inv("Pet", "equip", best, 1) end
	if not (r and r.ok) then r = inv("Pet", "set", best) end
	return r and r.ok or false
end

local function equipBestGear()
	for _, a in ipairs({ "equipbest", "equip", "best", "autoequip" }) do
		local r = inv("Gear", a)
		if r and r.ok then return true end
	end
	return false
end

local function upgradeGear()
	if BlacksmithUI and BlacksmithUI.AutoReforge then
		local ok = pcall(BlacksmithUI.AutoReforge, true)
		if ok then return true end
	end
	local r = inv("Gear", "autoreforge", true)
	return r and r.ok or false
end

local function upgradeTeamUnits()
	local team = Data.team
	if type(team) ~= "table" then return false end
	for i = 1, 4 do
		if not Hub.Running then break end
		local id = team[i]
		if id then
			inv("Level", "scroll", id, 1)
			task.wait(0.15)
		end
	end
	return true
end

--================ LOOPS ================--
task.spawn(function()
	while Hub.Running do
		pcall(function()
			if Hub.Flags.AutoClaim then claimAll() end
		end)
		task.wait(60)
	end
end)

task.spawn(function()
	while Hub.Running do
		pcall(function()
			if Hub.Flags.AutoStory and not inStory() then
				local stage, diff = nil, nil
				if Hub.Flags.Chapter and Hub.Flags.Chapter > 0 then
					stage = (Hub.Flags.Chapter - 1) * PER + 1
					diff = Hub.Flags.Diff or 1
				else
					stage, diff = storyNext()
				end
				if stage then storyStart(stage, diff or (Hub.Flags.Diff or 1)) end
			end
		end)
		task.wait(Hub.Flags.StoryDelay or 2)
	end
end)

task.spawn(function()
	while Hub.Running do
		pcall(function()
			if Hub.Flags.AutoSummon then
				summonOnce(Hub.Flags.Banner or "cloverrivals", Hub.Flags.TenPull == true)
			end
		end)
		task.wait(Hub.Flags.SummonDelay or 2.5)
	end
end)

task.spawn(function()
	while Hub.Running do
		pcall(function()
			if Hub.Flags.AutoPet then equipBestPet() end
			if Hub.Flags.AutoGear then equipBestGear() end
			if Hub.Flags.AutoReforge then upgradeGear() end
			if Hub.Flags.AutoUpgrade then upgradeTeamUnits() end
			if Hub.Flags.AutoTeam then
				local t = bestTeam()
				if t then setTeam(t) end
			end
		end)
		task.wait(3)
	end
end)

table.insert(Hub.Conns, Plr.Idled:Connect(function()
	pcall(function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end)
end))

--================ UI ================--
UI:SetTitle("2K | Anime Pixel Legends")

local TMain = UI:Tab("MAIN")
local SRew = TMain:Section("REWARDS")
SRew:Button({ Name = "Claim All Rewards", Desc = "daily / quest / star / bonus", Callback = function()
	claimAll()
	log("Claimed all rewards")
end })
SRew:Button({ Name = "Claim Offline Rewards", Callback = function()
	local r = inv("Claim", "offline")
	log(r and r.msg or "ok")
end })
SRew:Toggle({ Name = "Auto Claim (60s)", Default = false, Callback = function(v) Hub.Flags.AutoClaim = v end })

local SStory = TMain:Section("AUTO STORY")
local chapterNames, chapterMap = {}, {}
for i = 1, CHCOUNT do
	local nm = "CHAPTER " .. i
	if Story and Story.Chapters and Story.Chapters[i] and Story.Chapters[i].name then
		nm = "CH" .. i .. " - " .. tostring(Story.Chapters[i].name)
	end
	chapterNames[i] = nm
	chapterMap[nm] = i
end
SStory:Dropdown({ Name = "Farm Chapter", Options = chapterNames, Default = chapterNames[1], Callback = function(v)
	Hub.Flags.Chapter = chapterMap[v] or 1
end })
SStory:Slider({ Name = "Difficulty", Min = 1, Max = 5, Step = 1, Default = 1, Callback = function(v) Hub.Flags.Diff = v end })
SStory:Slider({ Name = "Loop Delay (s)", Min = 1, Max = 10, Step = 1, Default = 2, Callback = function(v) Hub.Flags.StoryDelay = v end })
SStory:Toggle({ Name = "Auto Play Story", Desc = "uses Story remote, falls back to in-game auto", Default = false, Callback = function(v)
	Hub.Flags.AutoStory = v
	if not v then storyLeave() end
end })
SStory:Toggle({ Name = "Auto Story (follow next stage)", Desc = "off = farm the chapter above", Default = true, Callback = function(v)
	if v then Hub.Flags.Chapter = nil else Hub.Flags.Chapter = Hub.Flags.Chapter or 1 end
end })
SStory:Button({ Name = "Start Now (current chapter)", Callback = function()
	local ch = Hub.Flags.Chapter or 1
	local stage = (ch - 1) * PER + 1
	local r = storyStart(stage, Hub.Flags.Diff or 1)
	if r and r.ok then log("Story started: stage " .. tostring(stage)) else log("Start failed - see unverified note") end
end })
SStory:Button({ Name = "Leave Story", Callback = function() storyLeave() log("left") end })

local STeam = TMain:Section("BEST TEAM / ONE-SHOT")
STeam:Button({ Name = "Equip Best Team", Desc = "highest level + rarity from your data", Callback = function()
	local t = bestTeam()
	if t then
		setTeam(t)
		log("Best team set (" .. #t .. " units)")
	else
		log("No team data yet - open a menu once")
	end
end })
STeam:Toggle({ Name = "Auto Best Team", Default = false, Callback = function(v) Hub.Flags.AutoTeam = v end })
STeam:Button({ Name = "Equip Best Gear", Callback = function()
	if equipBestGear() then log("gear equipped") else log("gear remote: unknown action") end
end })
STeam:Button({ Name = "Upgrade Best Gear (Auto Reforge)", Callback = function()
	if upgradeGear() then log("auto reforge ON") else log("reforge failed") end
end })
STeam:Button({ Name = "Upgrade Team Units", Callback = function()
	if upgradeTeamUnits() then log("team units upgraded") else log("no team data") end
end })
STeam:Toggle({ Name = "Auto Gear / Pet / Level", Default = false, Callback = function(v) Hub.Flags.AutoGear = v; Hub.Flags.AutoPet = v; Hub.Flags.AutoUpgrade = v end })
STeam:Label("Damage is server-side: max DPS comes from best team + gear.")

local TSum = UI:Tab("SUMMON")
local SS = TSum:Section("AUTO SUMMON")
SS:Dropdown({ Name = "Banner", Options = { "goldenage", "cloverrivals", "tempest", "magus", "greattomb", "adolla" }, Default = "cloverrivals", Callback = function(v) Hub.Flags.Banner = v end })
SS:Toggle({ Name = "10x Pull", Default = false, Callback = function(v) Hub.Flags.TenPull = v end })
SS:Slider({ Name = "Delay (s)", Min = 0.5, Max = 10, Step = 0.5, Default = 2.5, Callback = function(v) Hub.Flags.SummonDelay = v end })
SS:Toggle({ Name = "Auto Summon", Default = false, Callback = function(v) Hub.Flags.AutoSummon = v end })
SS:Button({ Name = "Summon Once", Callback = function()
	local r = summonOnce(Hub.Flags.Banner or "cloverrivals", Hub.Flags.TenPull == true)
	log(r and "summon ok" or "summon failed")
end })

local TPet = UI:Tab("PETS")
local SP = TPet:Section("AUTO PETS")
SP:Button({ Name = "Equip Best Pet", Callback = function()
	if equipBestPet() then log("best pet equipped") else log("pet data/action unknown") end
end })
SP:Toggle({ Name = "Auto Equip Best Pet", Default = false, Callback = function(v) Hub.Flags.AutoPet = v end })

UI:AddSettingsTab()
UI:Toggle(true)
