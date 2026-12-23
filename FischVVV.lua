-- Fisch Black Hub Ultra (Single-File for GitHub / Delta X Android)
-- Tabs: Main | Teleports | Misc | Webhooks | Config | Scanner
-- Hardened: typed config, remote cache, re-exec cleanup, throttled reel, safe services

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local VirtualUser = nil
pcall(function()
    VirtualUser = game:GetService("VirtualUser")
end)

local VirtualInputManager = nil
pcall(function()
    VirtualInputManager = game:GetService("VirtualInputManager")
end)

local player = Players.LocalPlayer
if not player then
    return
end
local playerGui = player:WaitForChild("PlayerGui")

local genv = _G
pcall(function()
    if typeof(getgenv) == "function" then
        local g = getgenv()
        if typeof(g) == "table" then
            genv = g
        end
    end
end)

if typeof(genv.__FischBH_Cleanup) == "function" then
    pcall(genv.__FischBH_Cleanup)
end

local CONFIG_FILE = "FischBlackHubUltra_Config.json"
local running = true
local screenGui = nil
local conns = {}

local function track(conn)
    if conn then
        table.insert(conns, conn)
    end
    return conn
end

local function cleanup()
    running = false
    for i = #conns, 1, -1 do
        local c = conns[i]
        conns[i] = nil
        if c then
            pcall(function()
                c:Disconnect()
            end)
        end
    end
    pcall(function()
        GuiService.SelectedObject = nil
    end)
    pcall(function()
        if screenGui then
            screenGui:Destroy()
            screenGui = nil
        end
    end)
    pcall(function()
        local old = playerGui:FindFirstChild("FischBlackHubUltra")
        if old then
            old:Destroy()
        end
    end)
end

genv.__FischBH_Cleanup = cleanup

local DataBase = {
    Islands = {
        {Name = "Moosewood", Pos = Vector3.new(383, 135, 244), Region = "Starter"},
        {Name = "Roslit Bay", Pos = Vector3.new(-1476, 132, 720), Region = "Mid"},
        {Name = "Snowcap Island", Pos = Vector3.new(2600, 135, 2400), Region = "Cold"},
        {Name = "Mushgrove Swamp", Pos = Vector3.new(2420, 131, -720), Region = "Swamp"},
        {Name = "Terrapin Island", Pos = Vector3.new(-200, 130, 1960), Region = "Starter"},
        {Name = "Sunstone Island", Pos = Vector3.new(-935, 131, -1105), Region = "Mid"},
        {Name = "Statue of Sovereignty", Pos = Vector3.new(20, 159, -1039), Region = "Special"},
        {Name = "Forsaken Shores", Pos = Vector3.new(-2490, 133, 1550), Region = "Late"},
        {Name = "Ancient Isle", Pos = Vector3.new(6000, 195, 290), Region = "Late"},
        {Name = "The Depths", Pos = Vector3.new(950, -720, 1315), Region = "Deep"},
        {Name = "Vertigo", Pos = Vector3.new(-105, -515, 1020), Region = "Deep"},
        {Name = "Grand Reef", Pos = Vector3.new(-3570, 132, 540), Region = "Event"},
        {Name = "Atlantis", Pos = Vector3.new(-4265, -600, 1815), Region = "Late"},
        {Name = "Mariana Veil", Pos = Vector3.new(-2150, -11100, 7100), Region = "Deep"},
    },
    HuntZones = {"Scylla", "Kraken", "Megalodon", "Whale", "Hunt", "Event"},
}

local Config = {
    AutoCast = false,
    AutoShake = false,
    AutoReel = false,
    InstantReel = false,
    AutoSell = false,
    AutoAppraise = false,
    CastDelay = 0.8,
    SellDelay = 60,
    InfiniteOxygen = false,
    AntiAFK = true,
    WalkBoost = false,
    WalkSpeed = 28,
    AutoHunt = false,
    ZoneCasting = false,
    SelectedZone = "",
    SelectedRod = "Steady Rod",
    WebhookEnabled = false,
    WebhookURL = "",
    WebhookFilter = "",
    WebhookCooldown = 5,
    CustomSellRemote = "",
    CustomBuyRemote = "",
    CustomAppraiseRemote = "",
    SavedCFrame = nil,
    AccentColor = {139, 92, 246},
    StatsCaught = 0,
}

local BOOL_KEYS = {
    "AutoCast", "AutoShake", "AutoReel", "InstantReel", "AutoSell", "AutoAppraise",
    "InfiniteOxygen", "AntiAFK", "WalkBoost", "AutoHunt", "ZoneCasting", "WebhookEnabled",
}

local STRING_KEYS = {
    "SelectedZone", "WebhookURL", "WebhookFilter",
    "CustomSellRemote", "CustomBuyRemote", "CustomAppraiseRemote",
}

local function isFinite(n)
    return typeof(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function clampNum(v, default, minV, maxV)
    local n = tonumber(v)
    if not isFinite(n) then
        return default
    end
    if n < minV then n = minV end
    if n > maxV then n = maxV end
    return n
end

local function sanitizeConfig()
    Config.CastDelay = clampNum(Config.CastDelay, 0.8, 0.2, 10)
    Config.SellDelay = clampNum(Config.SellDelay, 60, 5, 3600)
    Config.WalkSpeed = clampNum(Config.WalkSpeed, 28, 16, 120)
    Config.WebhookCooldown = clampNum(Config.WebhookCooldown, 5, 1, 120)
    Config.StatsCaught = math.floor(clampNum(Config.StatsCaught, 0, 0, 1000000000))
    for _, k in ipairs(BOOL_KEYS) do
        Config[k] = Config[k] == true
    end
    for _, k in ipairs(STRING_KEYS) do
        if typeof(Config[k]) ~= "string" then
            Config[k] = ""
        end
    end
    if typeof(Config.SelectedRod) ~= "string" or Config.SelectedRod == "" then
        Config.SelectedRod = "Steady Rod"
    end
    local ac = Config.AccentColor
    local r = typeof(ac) == "table" and tonumber(ac[1]) or nil
    local g = typeof(ac) == "table" and tonumber(ac[2]) or nil
    local b = typeof(ac) == "table" and tonumber(ac[3]) or nil
    if not isFinite(r) or not isFinite(g) or not isFinite(b) then
        Config.AccentColor = {139, 92, 246}
    else
        Config.AccentColor = {
            math.clamp(math.floor(r), 0, 255),
            math.clamp(math.floor(g), 0, 255),
            math.clamp(math.floor(b), 0, 255),
        }
    end
    if typeof(Config.SavedCFrame) ~= "CFrame" then
        Config.SavedCFrame = nil
    end
end

local function safeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    if ok then return res end
    return nil
end

local function getChar()
    local char = player.Character
    if not char or not char.Parent then
        return nil, nil, nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health <= 0 then
        return char, nil, root
    end
    return char, hum, root
end

local function isRodTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    local name = tool.Name
    if typeof(name) ~= "string" then return false end
    local ok, hasRod = pcall(function()
        return string.find(string.lower(name), "rod", 1, true) ~= nil
    end)
    if ok and hasRod then return true end
    return tool:FindFirstChild("events") ~= nil
end

local function getRod()
    local char = player.Character
    if char then
        for _, v in ipairs(char:GetChildren()) do
            if isRodTool(v) then return v end
        end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        for _, v in ipairs(bp:GetChildren()) do
            if isRodTool(v) then return v end
        end
    end
    return nil
end

local remoteCache = {}

local function cacheKey(customName, keywords)
    return tostring(customName or "") .. "|" .. table.concat(keywords, ",")
end

local function findRemoteByNameOrKeywords(customName, keywords)
    local key = cacheKey(customName, keywords)
    local cached = remoteCache[key]
    if cached and typeof(cached) == "Instance" and cached.Parent then
        return cached
    end
    local found = safeCall(function()
        local rootSearch = ReplicatedStorage:FindFirstChild("events") or ReplicatedStorage
        if typeof(customName) == "string" and customName ~= "" then
            local want = string.lower(customName)
            for _, obj in ipairs(rootSearch:GetDescendants()) do
                if (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")) and string.lower(obj.Name) == want then
                    return obj
                end
            end
        end
        for _, obj in ipairs(rootSearch:GetDescendants()) do
            if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                local n = string.lower(obj.Name)
                for _, kw in ipairs(keywords) do
                    if string.find(n, kw, 1, true) then
                        return obj
                    end
                end
            end
        end
        return nil
    end)
    remoteCache[key] = found or nil
    return found
end

local function invokeOrFire(rem, ...)
    if not rem or typeof(rem) ~= "Instance" or not rem.Parent then
        return false
    end
    local args = { ... }
    return pcall(function()
        if rem:IsA("RemoteFunction") then
            rem:InvokeServer(table.unpack(args))
        elseif rem:IsA("RemoteEvent") then
            rem:FireServer(table.unpack(args))
        end
    end)
end

local function resolveHttpRequest()
    local function grab(fn)
        local ok, v = pcall(fn)
        if ok and typeof(v) == "function" then return v end
        return nil
    end
    return grab(function() return syn.request end)
        or grab(function() return http.request end)
        or grab(function() return fluxus.request end)
        or grab(function() return http_request end)
        or grab(function() return request end)
end

local httpReq = resolveHttpRequest()
local lastWebhookSent = 0

local function sendWebhook(titleText, descText, isTest)
    if not running then return end
    if typeof(Config.WebhookURL) ~= "string" or Config.WebhookURL == "" then return end
    if not isTest and not Config.WebhookEnabled then return end
    if typeof(httpReq) ~= "function" then
        httpReq = resolveHttpRequest()
    end
    if typeof(httpReq) ~= "function" then return end
    local now = os.clock()
    if not isTest and (now - lastWebhookSent) < Config.WebhookCooldown then return end
    lastWebhookSent = now
    local url = Config.WebhookURL
    task.spawn(function()
        pcall(function()
            httpReq({
                Url = url,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = HttpService:JSONEncode({
                    username = "Fisch Black Hub Ultra",
                    embeds = {{
                        title = tostring(titleText),
                        description = tostring(descText),
                        color = 9138934,
                        footer = { text = "Delta X Android • " .. os.date("%H:%M:%S") },
                    }},
                }),
            })
        end)
    end)
end

local function saveConfigToFile()
    return pcall(function()
        if typeof(writefile) ~= "function" then return end
        local _, _, root = getChar()
        local savedPos = nil
        if root then
            local p = root.Position
            savedPos = { p.X, p.Y, p.Z }
        end
        writefile(CONFIG_FILE, HttpService:JSONEncode({
            AutoCast = Config.AutoCast,
            AutoShake = Config.AutoShake,
            AutoReel = Config.AutoReel,
            InstantReel = Config.InstantReel,
            AutoSell = Config.AutoSell,
            AutoAppraise = Config.AutoAppraise,
            CastDelay = Config.CastDelay,
            SellDelay = Config.SellDelay,
            InfiniteOxygen = Config.InfiniteOxygen,
            AntiAFK = Config.AntiAFK,
            WalkBoost = Config.WalkBoost,
            WalkSpeed = Config.WalkSpeed,
            AutoHunt = Config.AutoHunt,
            ZoneCasting = Config.ZoneCasting,
            SelectedZone = Config.SelectedZone,
            SelectedRod = Config.SelectedRod,
            WebhookEnabled = Config.WebhookEnabled,
            WebhookURL = Config.WebhookURL,
            WebhookFilter = Config.WebhookFilter,
            WebhookCooldown = Config.WebhookCooldown,
            CustomSellRemote = Config.CustomSellRemote,
            CustomBuyRemote = Config.CustomBuyRemote,
            CustomAppraiseRemote = Config.CustomAppraiseRemote,
            AccentColor = Config.AccentColor,
            SavedPos = savedPos,
        }))
    end)
end

local function loadConfigFromFile()
    local ok = pcall(function()
        if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return end
        if not isfile(CONFIG_FILE) then return end
        local raw = readfile(CONFIG_FILE)
        if typeof(raw) ~= "string" or raw == "" then return end
        local decoded = HttpService:JSONDecode(raw)
        if typeof(decoded) ~= "table" then return end
        for k, v in pairs(decoded) do
            if k ~= "SavedPos" and Config[k] ~= nil then
                Config[k] = v
            end
        end
        if typeof(decoded.SavedPos) == "table" then
            local x = tonumber(decoded.SavedPos[1])
            local y = tonumber(decoded.SavedPos[2])
            local z = tonumber(decoded.SavedPos[3])
            if isFinite(x) and isFinite(y) and isFinite(z) then
                Config.SavedCFrame = CFrame.new(x, y, z)
            end
        end
    end)
    sanitizeConfig()
    return ok
end

loadConfigFromFile()

pcall(function()
    local old = playerGui:FindFirstChild("FischBlackHubUltra")
    if old then old:Destroy() end
end)

screenGui = Instance.new("ScreenGui")
screenGui.Name = "FischBlackHubUltra"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local accentColor = Color3.fromRGB(Config.AccentColor[1], Config.AccentColor[2], Config.AccentColor[3])

local function applyAccent()
    accentColor = Color3.fromRGB(Config.AccentColor[1], Config.AccentColor[2], Config.AccentColor[3])
end

local notifHolder = Instance.new("Frame")
notifHolder.Name = "NotifHolder"
notifHolder.Size = UDim2.new(0, 235, 0, 130)
notifHolder.Position = UDim2.new(1, -247, 0, 10)
notifHolder.BackgroundTransparency = 1
notifHolder.Parent = screenGui

local notifLayout = Instance.new("UIListLayout")
notifLayout.Padding = UDim.new(0, 5)
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Top
notifLayout.Parent = notifHolder

local function notify(msg)
    if not running or not screenGui or not screenGui.Parent then return end
    task.spawn(function()
        pcall(function()
            if not running or not notifHolder.Parent then return end
            local card = Instance.new("Frame")
            card.Size = UDim2.new(1, 0, 0, 32)
            card.BackgroundColor3 = Color3.fromRGB(18, 21, 30)
            card.BorderSizePixel = 0
            card.Parent = notifHolder
            local cardCorner = Instance.new("UICorner")
            cardCorner.CornerRadius = UDim.new(0, 8)
            cardCorner.Parent = card
            local st = Instance.new("UIStroke")
            st.Color = accentColor
            st.Thickness = 1
            st.Parent = card
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -12, 1, 0)
            lbl.Position = UDim2.new(0, 6, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = tostring(msg)
            lbl.TextColor3 = Color3.fromRGB(241, 245, 249)
            lbl.Font = Enum.Font.GothamMedium
            lbl.TextSize = 11
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.Parent = card
            task.wait(2.4)
            if card and card.Parent then card:Destroy() end
        end)
    end)
end

local toggleIcon = Instance.new("TextButton")
toggleIcon.Name = "ToggleIcon"
toggleIcon.Size = UDim2.new(0, 46, 0, 46)
toggleIcon.Position = UDim2.new(0.02, 0, 0.22, 0)
toggleIcon.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
toggleIcon.Text = "BH+"
toggleIcon.TextColor3 = Color3.fromRGB(221, 214, 254)
toggleIcon.Font = Enum.Font.GothamBlack
toggleIcon.TextSize = 15
toggleIcon.Active = true
pcall(function() toggleIcon.Draggable = true end)
toggleIcon.Parent = screenGui
local iconCorner = Instance.new("UICorner")
iconCorner.CornerRadius = UDim.new(0, 12)
iconCorner.Parent = toggleIcon
local iconStroke = Instance.new("UIStroke")
iconStroke.Color = accentColor
iconStroke.Thickness = 2
iconStroke.Parent = toggleIcon

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 490, 0, 295)
mainFrame.Position = UDim2.new(0.5, -245, 0.5, -147)
mainFrame.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
pcall(function() mainFrame.Draggable = true end)
mainFrame.Parent = screenGui
local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = mainFrame
local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(45, 50, 68)
mainStroke.Thickness = 1.2
mainStroke.Parent = mainFrame

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 34)
topBar.BackgroundColor3 = Color3.fromRGB(20, 23, 31)
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame
local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 10)
topCorner.Parent = topBar

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -150, 1, 0)
titleLbl.Position = UDim2.new(0, 12, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "BLACK HUB ULTRA  •  FISCH"
titleLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 13
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = topBar

local statLbl = Instance.new("TextLabel")
statLbl.Size = UDim2.new(0, 80, 1, 0)
statLbl.Position = UDim2.new(1, -142, 0, 0)
statLbl.BackgroundTransparency = 1
statLbl.Text = "Caught: " .. tostring(Config.StatsCaught)
statLbl.TextColor3 = accentColor
statLbl.Font = Enum.Font.GothamBold
statLbl.TextSize = 11
statLbl.TextXAlignment = Enum.TextXAlignment.Right
statLbl.Parent = topBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 24)
minBtn.Position = UDim2.new(1, -58, 0, 5)
minBtn.BackgroundColor3 = Color3.fromRGB(39, 44, 58)
minBtn.Text = "_"
minBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 13
minBtn.Parent = topBar
local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 24)
closeBtn.Position = UDim2.new(1, -29, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(185, 28, 28)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.Parent = topBar
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

local sideBar = Instance.new("ScrollingFrame")
sideBar.Size = UDim2.new(0, 114, 1, -44)
sideBar.Position = UDim2.new(0, 8, 0, 38)
sideBar.BackgroundColor3 = Color3.fromRGB(18, 21, 28)
sideBar.BorderSizePixel = 0
sideBar.ScrollBarThickness = 2
sideBar.CanvasSize = UDim2.new(0, 0, 0, 0)
sideBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
sideBar.Parent = mainFrame
local sideCorner = Instance.new("UICorner")
sideCorner.CornerRadius = UDim.new(0, 8)
sideCorner.Parent = sideBar
local sideLayout = Instance.new("UIListLayout")
sideLayout.Padding = UDim.new(0, 5)
sideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideLayout.Parent = sideBar
local sidePad = Instance.new("UIPadding")
sidePad.PaddingTop = UDim.new(0, 6)
sidePad.Parent = sideBar

local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -138, 1, -44)
contentHolder.Position = UDim2.new(0, 130, 0, 38)
contentHolder.BackgroundTransparency = 1
contentHolder.Parent = mainFrame

local Tabs, TabButtons, accentObjects = {}, {}, {}

local function registerAccent(obj, prop)
    table.insert(accentObjects, { obj = obj, prop = prop })
    pcall(function() obj[prop] = accentColor end)
end

registerAccent(iconStroke, "Color")
registerAccent(statLbl, "TextColor3")

local function refreshAccents()
    applyAccent()
    for _, entry in ipairs(accentObjects) do
        pcall(function()
            if entry.obj and entry.obj.Parent then
                entry.obj[entry.prop] = accentColor
            end
        end)
    end
end

local function createTab(name)
    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = accentColor
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = contentHolder
    registerAccent(page, "ScrollBarImageColor3")
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page
    local pad = Instance.new("UIPadding")
    pad.PaddingBottom = UDim.new(0, 8)
    pad.Parent = page
    local tabBtn = Instance.new("TextButton")
    tabBtn.Size = UDim2.new(1, -12, 0, 32)
    tabBtn.BackgroundColor3 = Color3.fromRGB(26, 30, 41)
    tabBtn.Text = name
    tabBtn.TextColor3 = Color3.fromRGB(148, 163, 184)
    tabBtn.Font = Enum.Font.GothamSemibold
    tabBtn.TextSize = 12
    tabBtn.Parent = sideBar
    local tabCorner = Instance.new("UICorner")
    tabCorner.CornerRadius = UDim.new(0, 6)
    tabCorner.Parent = tabBtn
    tabBtn.MouseButton1Click:Connect(function()
        for tName, tPage in pairs(Tabs) do
            tPage.Visible = (tName == name)
        end
        for tName, btn in pairs(TabButtons) do
            if tName == name then
                btn.BackgroundColor3 = accentColor
                btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            else
                btn.BackgroundColor3 = Color3.fromRGB(26, 30, 41)
                btn.TextColor3 = Color3.fromRGB(148, 163, 184)
            end
        end
    end)
    Tabs[name] = page
    TabButtons[name] = tabBtn
    return page
end

local function addSection(parent, text, order)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -6, 0, 20)
    lbl.LayoutOrder = order
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(196, 181, 253)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
end

local function addToggle(parent, labelText, order, initialVal, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -6, 0, 34)
    row.LayoutOrder = order
    row.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
    row.Parent = parent
    local rowCorner = Instance.new("UICorner")
    rowCorner.CornerRadius = UDim.new(0, 8)
    rowCorner.Parent = row
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(226, 232, 240)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row
    local switch = Instance.new("TextButton")
    switch.Size = UDim2.new(0, 38, 0, 20)
    switch.Position = UDim2.new(1, -46, 0.5, -10)
    switch.BackgroundColor3 = initialVal and accentColor or Color3.fromRGB(51, 65, 85)
    switch.Text = ""
    switch.Parent = row
    local switchCorner = Instance.new("UICorner")
    switchCorner.CornerRadius = UDim.new(1, 0)
    switchCorner.Parent = switch
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = initialVal and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(248, 250, 252)
    knob.Parent = switch
    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob
    local state = initialVal == true
    switch.MouseButton1Click:Connect(function()
        if not running then return end
        state = not state
        local colorNow = accentColor
        TweenService:Create(switch, TweenInfo.new(0.15), {
            BackgroundColor3 = state and colorNow or Color3.fromRGB(51, 65, 85),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
        }):Play()
        pcall(callback, state)
    end)
end

local function addButton(parent, labelText, order, color, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -6, 0, 32)
    btn.LayoutOrder = order
    btn.BackgroundColor3 = color or Color3.fromRGB(37, 43, 59)
    btn.Text = labelText
    btn.TextColor3 = Color3.fromRGB(241, 245, 249)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.Parent = parent
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 8)
    btnCorner.Parent = btn
    btn.MouseButton1Click:Connect(function()
        if not running then return end
        pcall(callback)
    end)
    return btn
end

local function addInput(parent, placeholder, defaultText, order, callback)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -6, 0, 32)
    box.LayoutOrder = order
    box.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = Color3.fromRGB(100, 116, 139)
    box.Text = typeof(defaultText) == "string" and defaultText or tostring(defaultText or "")
    box.TextColor3 = Color3.fromRGB(241, 245, 249)
    box.Font = Enum.Font.Gotham
    box.TextSize = 11
    box.ClearTextOnFocus = false
    box.Parent = parent
    local boxCorner = Instance.new("UICorner")
    boxCorner.CornerRadius = UDim.new(0, 8)
    boxCorner.Parent = box
    box.FocusLost:Connect(function()
        if not running then return end
        pcall(callback, box.Text)
    end)
    return box
end

local mainTab = createTab("Main")
local tpTab = createTab("Teleports")
local miscTab = createTab("Misc")
local webTab = createTab("Webhooks")
local cfgTab = createTab("Config")
local scanTab = createTab("Scanner")

Tabs["Main"].Visible = true
TabButtons["Main"].BackgroundColor3 = accentColor
TabButtons["Main"].TextColor3 = Color3.fromRGB(255, 255, 255)

addSection(mainTab, "ระบบฟาร์มตกปลาหลัก", 1)
addToggle(mainTab, "Auto Cast (โยนเบ็ด)", 2, Config.AutoCast, function(v) Config.AutoCast = v end)
addToggle(mainTab, "Auto Shake (เขย่าทุ่น)", 3, Config.AutoShake, function(v) Config.AutoShake = v end)
addToggle(mainTab, "Auto Fish / Reel (ดึงปลา)", 4, Config.AutoReel, function(v) Config.AutoReel = v end)
addToggle(mainTab, "Instant Reel (ดึงไวทันที)", 5, Config.InstantReel, function(v) Config.InstantReel = v end)
addSection(mainTab, "ปรับเวลาหน่วง (วินาที)", 6)
addInput(mainTab, "Cast Delay (0.2 - 10)", tostring(Config.CastDelay), 7, function(txt)
    local n = tonumber(txt)
    if n and n >= 0.2 and n <= 10 then
        Config.CastDelay = n
        notify("Cast Delay = " .. n .. "s")
    end
end)
addInput(mainTab, "Sell Delay (5 - 3600)", tostring(Config.SellDelay), 8, function(txt)
    local n = tonumber(txt)
    if n and n >= 5 and n <= 3600 then
        Config.SellDelay = n
        notify("Sell Delay = " .. n .. "s")
    end
end)
addSection(mainTab, "ขายปลา & ส่องค่าปลา", 9)
addToggle(mainTab, "Auto Sell (ขายปลาอัตโนมัติ)", 10, Config.AutoSell, function(v) Config.AutoSell = v end)
addToggle(mainTab, "Auto Appraise (ส่องค่าปลาอัตโนมัติ)", 11, Config.AutoAppraise, function(v) Config.AutoAppraise = v end)
addButton(mainTab, "ขายปลาทั้งหมดทันที (Sell All)", 12, Color3.fromRGB(16, 185, 129), function()
    local rem = findRemoteByNameOrKeywords(Config.CustomSellRemote, { "sellall", "sell" })
    notify(invokeOrFire(rem) and "ส่งคำสั่งขายปลาแล้ว" or "ไม่พบ Remote ขายปลา")
end)

addSection(tpTab, "จุดเซฟส่วนตัว", 1)
addButton(tpTab, "เซฟจุดตกปลาปัจจุบัน", 2, Color3.fromRGB(16, 185, 129), function()
    local _, _, root = getChar()
    if root then
        Config.SavedCFrame = root.CFrame
        notify("เซฟพิกัดแล้ว")
    else
        notify("ไม่พบตัวละคร")
    end
end)
addButton(tpTab, "วาร์ปกลับจุดที่เซฟ", 3, Color3.fromRGB(99, 102, 241), function()
    local _, _, root = getChar()
    if root and typeof(Config.SavedCFrame) == "CFrame" then
        root.CFrame = Config.SavedCFrame
        notify("วาร์ปกลับจุดเซฟแล้ว")
    else
        notify("ยังไม่มีจุดเซฟ")
    end
end)
addSection(tpTab, "ค้นหาเกาะ/พื้นที่", 4)
local islandButtons = {}
addInput(tpTab, "พิมพ์ชื่อเกาะเพื่อกรอง...", "", 5, function(query)
    local q = string.lower(tostring(query or ""))
    for _, item in ipairs(islandButtons) do
        local visible = q == "" or string.find(string.lower(item.name), q, 1, true) ~= nil
        if item.btn and item.btn.Parent then
            item.btn.Visible = visible
        end
    end
end)

local function teleportToIsland(name, fallbackPos)
    local _, _, root = getChar()
    if not root then
        notify("ไม่พบตัวละคร")
        return
    end
    local world = workspace:FindFirstChild("world")
    local spawns = world and world:FindFirstChild("spawns")
    local tpFolder = spawns and (spawns:FindFirstChild("TpSpots") or spawns)
    if tpFolder then
        local want = string.lower(name)
        for _, spot in ipairs(tpFolder:GetChildren()) do
            if spot:IsA("BasePart") and string.find(string.lower(spot.Name), want, 1, true) then
                root.CFrame = spot.CFrame + Vector3.new(0, 5, 0)
                notify("วาร์ปไป " .. name)
                return
            end
        end
    end
    if typeof(fallbackPos) == "Vector3" then
        root.CFrame = CFrame.new(fallbackPos)
        notify("วาร์ปไป " .. name)
    end
end

for i, info in ipairs(DataBase.Islands) do
    local b = addButton(tpTab, "วาร์ป: " .. info.Name .. " [" .. info.Region .. "]", 5 + i, Color3.fromRGB(37, 43, 59), function()
        teleportToIsland(info.Name, info.Pos)
    end)
    table.insert(islandButtons, { name = info.Name .. " " .. info.Region, btn = b })
end

addSection(miscTab, "ระบบเสริมและอีเวนต์บอส", 1)
addToggle(miscTab, "Infinite Oxygen (ออกซิเจนไม่ลด)", 2, Config.InfiniteOxygen, function(v) Config.InfiniteOxygen = v end)
addToggle(miscTab, "Anti-AFK (กันหลุดห้อง)", 3, Config.AntiAFK, function(v) Config.AntiAFK = v end)
addToggle(miscTab, "WalkSpeed Boost", 4, Config.WalkBoost, function(v)
    Config.WalkBoost = v
    local _, hum = getChar()
    if hum then hum.WalkSpeed = v and Config.WalkSpeed or 16 end
end)
addInput(miscTab, "ค่า WalkSpeed (16 - 120)", tostring(Config.WalkSpeed), 5, function(txt)
    local n = tonumber(txt)
    if n and n >= 16 and n <= 120 then
        Config.WalkSpeed = n
        local _, hum = getChar()
        if hum and Config.WalkBoost then hum.WalkSpeed = n end
    end
end)
addToggle(miscTab, "Auto Scylla / Kraken / Mega / Hunts", 6, Config.AutoHunt, function(v) Config.AutoHunt = v end)
addToggle(miscTab, "Zone Casting (ตกเฉพาะโซนที่เลือก)", 7, Config.ZoneCasting, function(v) Config.ZoneCasting = v end)
addInput(miscTab, "ชื่อโซนอีเวนต์ (เช่น Scylla, Kraken)", Config.SelectedZone, 8, function(txt)
    Config.SelectedZone = tostring(txt or "")
end)
addSection(miscTab, "ซื้อเบ็ดตกปลา (Purchase Rod)", 9)
addInput(miscTab, "ชื่อเบ็ด (เช่น Steady Rod, Trident Rod)", Config.SelectedRod, 10, function(txt)
    if typeof(txt) == "string" then Config.SelectedRod = txt end
end)
addButton(miscTab, "ซื้อเบ็ดที่ระบุ", 11, Color3.fromRGB(124, 58, 237), function()
    if typeof(Config.SelectedRod) ~= "string" or Config.SelectedRod == "" then
        notify("กรุณากรอกชื่อเบ็ด")
        return
    end
    local rem = findRemoteByNameOrKeywords(Config.CustomBuyRemote, { "purchase", "buyrod", "buy" })
    notify(invokeOrFire(rem, Config.SelectedRod, "Rod") and ("ส่งคำสั่งซื้อ: " .. Config.SelectedRod) or "ไม่พบ Remote ซื้อเบ็ด")
end)

addSection(webTab, "แจ้งเตือน Discord Webhook", 1)
addToggle(webTab, "Send message on fish catch", 2, Config.WebhookEnabled, function(v) Config.WebhookEnabled = v end)
addInput(webTab, "วางลิงก์ Discord Webhook URL...", Config.WebhookURL, 3, function(txt)
    Config.WebhookURL = tostring(txt or "")
end)
addInput(webTab, "กรองชื่อปลา (เว้นว่าง = ส่งทุกตัว)", Config.WebhookFilter, 4, function(txt)
    Config.WebhookFilter = tostring(txt or "")
end)
addInput(webTab, "คูลดาวน์ (วินาที)", tostring(Config.WebhookCooldown), 5, function(txt)
    local n = tonumber(txt)
    if n and n >= 1 and n <= 120 then Config.WebhookCooldown = n end
end)
addButton(webTab, "ทดสอบส่ง Webhook", 6, Color3.fromRGB(88, 101, 242), function()
    if Config.WebhookURL == "" then
        notify("ยังไม่ได้ใส่ Webhook URL")
        return
    end
    if typeof(httpReq) ~= "function" and typeof(resolveHttpRequest()) ~= "function" then
        notify("Executor นี้ไม่มีฟังก์ชัน HTTP")
        return
    end
    sendWebhook("Black Hub Ultra Connected", "ผู้เล่น: " .. player.Name .. " พร้อมแจ้งเตือนบน Delta X Android", true)
    notify("ส่งข้อความทดสอบแล้ว")
end)

addSection(cfgTab, "บันทึก/โหลด & ธีม", 1)
addButton(cfgTab, "บันทึก Config ลงเครื่อง", 2, Color3.fromRGB(16, 185, 129), function()
    local saved = saveConfigToFile()
    notify(saved and "บันทึก Config แล้ว" or "บันทึกไม่สำเร็จ (executor ไม่รองรับ writefile)")
end)
addButton(cfgTab, "โหลด Config จากเครื่อง", 3, Color3.fromRGB(59, 130, 246), function()
    loadConfigFromFile()
    refreshAccents()
    notify("โหลด Config แล้ว (สวิตช์บนจอไม่ขยับตามไฟล์ จนกว่าจะเปิดสคริปต์ใหม่)")
end)

local function setTheme(r, g, b)
    Config.AccentColor = { r, g, b }
    refreshAccents()
    if TabButtons["Main"] and Tabs["Main"].Visible then
        TabButtons["Main"].BackgroundColor3 = accentColor
    end
end

addButton(cfgTab, "ธีมม่วง Black Hub", 4, Color3.fromRGB(139, 92, 246), function()
    setTheme(139, 92, 246)
end)
addButton(cfgTab, "ธีมฟ้า Cyan", 5, Color3.fromRGB(14, 165, 233), function()
    setTheme(14, 165, 233)
end)

addSection(scanTab, "ผูกชื่อ Remote เอง (Override)", 1)
addInput(scanTab, "Custom Sell Remote Name", Config.CustomSellRemote, 2, function(txt)
    Config.CustomSellRemote = tostring(txt or "")
    remoteCache = {}
end)
addInput(scanTab, "Custom Buy Remote Name", Config.CustomBuyRemote, 3, function(txt)
    Config.CustomBuyRemote = tostring(txt or "")
    remoteCache = {}
end)
addInput(scanTab, "Custom Appraise Remote Name", Config.CustomAppraiseRemote, 4, function(txt)
    Config.CustomAppraiseRemote = tostring(txt or "")
    remoteCache = {}
end)

local scanResultLbl = Instance.new("TextLabel")
scanResultLbl.Size = UDim2.new(1, -6, 0, 110)
scanResultLbl.LayoutOrder = 6
scanResultLbl.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
scanResultLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
scanResultLbl.Font = Enum.Font.Code
scanResultLbl.TextSize = 10
scanResultLbl.TextWrapped = true
scanResultLbl.TextXAlignment = Enum.TextXAlignment.Left
scanResultLbl.TextYAlignment = Enum.TextYAlignment.Top
scanResultLbl.Text = "กดปุ่มด้านล่างเพื่อสแกน RemoteEvent / RemoteFunction"
scanResultLbl.Parent = scanTab
local scanCorner = Instance.new("UICorner")
scanCorner.CornerRadius = UDim.new(0, 8)
scanCorner.Parent = scanResultLbl

addButton(scanTab, "สแกน Remote ใน ReplicatedStorage", 5, Color3.fromRGB(245, 158, 11), function()
    local list = {}
    local scanOk = pcall(function()
        local rootSearch = ReplicatedStorage:FindFirstChild("events") or ReplicatedStorage
        for _, obj in ipairs(rootSearch:GetDescendants()) do
            if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                table.insert(list, obj.Name)
                if #list >= 18 then break end
            end
        end
    end)
    if not scanOk then
        scanResultLbl.Text = "สแกนไม่สำเร็จ"
        return
    end
    scanResultLbl.Text = (#list > 0) and table.concat(list, ", ") or "ไม่พบ Remote"
    if typeof(setclipboard) == "function" and #list > 0 then
        local copied = pcall(setclipboard, table.concat(list, "\n"))
        notify(copied and "สแกนและคัดลอกรายชื่อแล้ว" or "สแกนแล้ว แต่คัดลอกไม่สำเร็จ")
    else
        notify("สแกนเสร็จ")
    end
end)

toggleIcon.MouseButton1Click:Connect(function()
    mainFrame.Visible = not mainFrame.Visible
end)
minBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
end)

if player.Idled then
    track(player.Idled:Connect(function()
        if not running or not Config.AntiAFK or not VirtualUser then return end
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end))
end

local function nameMatches(name, keyword)
    if typeof(name) ~= "string" or typeof(keyword) ~= "string" or keyword == "" then
        return false
    end
    return string.find(string.lower(name), string.lower(keyword), 1, true) ~= nil
end

task.spawn(function()
    while running do
        task.wait(clampNum(Config.CastDelay, 0.8, 0.2, 10))
        if not running then break end
        if Config.AutoCast or Config.AutoHunt then
            pcall(function()
                local char, hum, root = getChar()
                if not char or not hum or not root then return end
                if Config.AutoHunt or Config.ZoneCasting then
                    local zones = workspace:FindFirstChild("zones")
                    local fishingZones = zones and zones:FindFirstChild("fishing")
                    if fishingZones then
                        for _, z in ipairs(fishingZones:GetChildren()) do
                            if z:IsA("BasePart") then
                                local matchHunt = false
                                if Config.AutoHunt then
                                    for _, kw in ipairs(DataBase.HuntZones) do
                                        if nameMatches(z.Name, kw) then
                                            matchHunt = true
                                            break
                                        end
                                    end
                                end
                                local matchCustom = Config.ZoneCasting and nameMatches(z.Name, Config.SelectedZone)
                                if matchHunt or matchCustom then
                                    if (root.Position - z.Position).Magnitude > 65 then
                                        root.CFrame = z.CFrame + Vector3.new(0, 14, 0)
                                    end
                                    break
                                end
                            end
                        end
                    end
                end
                local rod = getRod()
                if not rod or not rod.Parent then return end
                if rod.Parent ~= char then
                    hum:EquipTool(rod)
                    task.wait(0.25)
                    if not running then return end
                end
                local pg = player:FindFirstChild("PlayerGui")
                if not pg then return end
                if pg:FindFirstChild("shakeui") or pg:FindFirstChild("reel") then return end
                local events = rod:FindFirstChild("events")
                local castEvent = events and events:FindFirstChild("cast")
                if castEvent and castEvent:IsA("RemoteEvent") then
                    castEvent:FireServer(100, 1)
                elseif VirtualInputManager then
                    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
                    task.wait(0.4)
                    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
                end
            end)
        end
    end
end)

task.spawn(function()
    while running do
        task.wait(0.08)
        if not running then break end
        if Config.AutoShake then
            pcall(function()
                local pg = player:FindFirstChild("PlayerGui")
                local shakeUi = pg and pg:FindFirstChild("shakeui")
                local safezone = shakeUi and shakeUi:FindFirstChild("safezone")
                local btn = safezone and safezone:FindFirstChild("button")
                if btn and btn:IsA("GuiButton") and btn.Visible and VirtualInputManager then
                    GuiService.SelectedObject = btn
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                    task.wait(0.02)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
                end
            end)
        end
    end
end)

local lastInstantReel = 0
track(RunService.RenderStepped:Connect(function()
    if not running then return end
    if not Config.AutoReel and not Config.InstantReel then return end
    pcall(function()
        local pg = player:FindFirstChild("PlayerGui")
        local reelUi = pg and pg:FindFirstChild("reel")
        if not reelUi then return end
        if Config.InstantReel then
            local now = os.clock()
            if now - lastInstantReel >= 0.35 then
                lastInstantReel = now
                local finishEvent = findRemoteByNameOrKeywords(nil, { "reelfinished" })
                if finishEvent and finishEvent:IsA("RemoteEvent") then
                    finishEvent:FireServer(100, true)
                end
            end
            return
        end
        local bar = reelUi:FindFirstChild("bar")
        if not bar then return end
        local pBar = bar:FindFirstChild("playerbar")
        local fish = bar:FindFirstChild("fish")
        if pBar and fish and typeof(fish.Position) == "UDim2" and typeof(pBar.Position) == "UDim2" then
            pBar.Position = UDim2.new(fish.Position.X.Scale, 0, pBar.Position.Y.Scale, 0)
        end
    end)
end))

task.spawn(function()
    while running do
        task.wait(0.5)
        if not running then break end
        if Config.InfiniteOxygen then
            pcall(function()
                local char = player.Character
                if not char then return end
                local o2 = char:FindFirstChild("oxygen") or char:FindFirstChild("Oxygen")
                if o2 and o2:IsA("ValueBase") then o2.Value = 100 end
            end)
        end
    end
end)

task.spawn(function()
    while running do
        task.wait(clampNum(Config.SellDelay, 60, 5, 3600))
        if not running then break end
        if Config.AutoSell then
            invokeOrFire(findRemoteByNameOrKeywords(Config.CustomSellRemote, { "sellall", "sell" }))
        end
    end
end)

task.spawn(function()
    while running do
        task.wait(1.5)
        if not running then break end
        if Config.AutoAppraise then
            invokeOrFire(findRemoteByNameOrKeywords(Config.CustomAppraiseRemote, { "appraise" }))
        end
    end
end)

local bpConn = nil
local function hookBackpack()
    if bpConn then
        pcall(function() bpConn:Disconnect() end)
        bpConn = nil
    end
    local bp = player:FindFirstChild("Backpack")
    if not bp then return end
    bpConn = bp.ChildAdded:Connect(function(item)
        if not running or not item or not item:IsA("Tool") then return end
        local itemName = item.Name
        if typeof(itemName) ~= "string" then return end
        if string.find(string.lower(itemName), "rod", 1, true) then return end
        Config.StatsCaught = Config.StatsCaught + 1
        if statLbl and statLbl.Parent then
            statLbl.Text = "Caught: " .. tostring(Config.StatsCaught)
        end
        if not Config.WebhookEnabled then return end
        if Config.WebhookFilter ~= "" and not nameMatches(itemName, Config.WebhookFilter) then return end
        sendWebhook("Fish Caught!", "ได้ปลา: **" .. itemName .. "**\nผู้เล่น: " .. player.Name, false)
    end)
    track(bpConn)
end

hookBackpack()

track(player.CharacterAdded:Connect(function(newChar)
    task.spawn(function()
        if not running then return end
        local hum = newChar:WaitForChild("Humanoid", 8)
        local root = newChar:WaitForChild("HumanoidRootPart", 8)
        task.wait(0.4)
        if not running then return end
        hookBackpack()
        pcall(function()
            if hum and hum.Parent and Config.WalkBoost then
                hum.WalkSpeed = Config.WalkSpeed
            end
            if root and root.Parent and typeof(Config.SavedCFrame) == "CFrame" then
                root.CFrame = Config.SavedCFrame
            end
        end)
    end)
end))

closeBtn.MouseButton1Click:Connect(function()
    cleanup()
    genv.__FischBH_Cleanup = nil
end)

notify("Fisch Black Hub Ultra พร้อมใช้งาน")