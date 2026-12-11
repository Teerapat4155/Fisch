-- Fisch [NORTHSTAR CRASH] Script (v2 FIXED)
-- Optimized for Delta X (Android) | GitHub Loadstring Ready
-- แก้ไขจุดผิดพลาด: Unload ครบจริง, NoClip คืนสภาพได้, Rod/Oxygen/Cast robust,
-- ลากไอคอนไม่กดเด้งเมนู, หยุดลูปได้, ป้องกัน loop ซ้อนตอนรันซ้ำ

-- Cleanup รอบเก่าก่อนรันใหม่ (กัน loop ซ้อน)
if _G.FischNorthstar_Unload then pcall(_G.FischNorthstar_Unload) end

local Players          = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService       = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService       = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ============================================================
-- State
-- ============================================================
local State = {
    AutoCast       = false,
    AutoShake      = false,
    AutoReel       = false,
    InstantReel    = false,
    BarSize        = 1.0,  -- 0.25 ถึง 1.0
    AntiAFK        = true,
    WalkSpeed      = 16,
    JumpPower      = 50,
    InfiniteOxygen = false,
    NoClip         = false,
}

local Running       = true
local Connections   = {}
local OrigCollide   = {}   -- เก็บ CanCollide เดิมไว้คืนตอนปิด NoClip
local NoclipPrev    = false

local function track(conn) table.insert(Connections, conn); return conn end

-- Locations (Fisch + Northstar Event Zones)
local Locations = {
    ["Moosewood"]             = CFrame.new(385, 135, 245),
    ["Roslit Bay"]            = CFrame.new(-1475, 135, 675),
    ["Snowcap Island"]        = CFrame.new(2650, 145, 2520),
    ["Mushgrove Swamp"]       = CFrame.new(2500, 132, -720),
    ["Sunstone Island"]       = CFrame.new(-935, 135, -1120),
    ["Terrapin Island"]       = CFrame.new(-195, 135, 1925),
    ["Forsaken Shores"]       = CFrame.new(-2490, 135, 1550),
    ["Ancient Isle"]          = CFrame.new(5835, 135, 405),
    ["The Depths"]            = CFrame.new(945, -712, 1255),
    ["Northstar Event / Crash Site"] = CFrame.new(3350, 138, 3150),
    ["Glacial Ridge (Northstar)"]    = CFrame.new(2980, 165, 2890),
    ["Enchant Altar"]         = CFrame.new(1310, -805, -100),
}

-- ============================================================
-- Unload / Cleanup จริง (ปิดลูป + คืนสภาพ + ลบ UI)
-- ============================================================
local ScreenGui  -- ประกาศก่อน เพื่อให้ Unload อ้างถึงได้
local function Unload()
    Running = false

    -- คืนค่า CanCollide ทั้งหมด
    for part, orig in pairs(OrigCollide) do
        if part and part.Parent then pcall(function() part.CanCollide = orig end) end
    end
    table.clear(OrigCollide)

    -- คืน WalkSpeed เดิม
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum.WalkSpeed = 16 end) end

    -- ตัดทุก Event ที่ผูกไว้
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    table.clear(Connections)

    -- ลบ UI
    if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
    _G.FischNorthstar_Unload = nil
    print("[Fisch Northstar] ✅ ปิดทุกอย่างเรียบร้อย")
end
_G.FischNorthstar_Unload = Unload

-- ============================================================
-- Anti-AFK (ติดตาม connection เพื่อ unload)
-- ============================================================
track(LocalPlayer.Idled:Connect(function()
    if not State.AntiAFK then return end
    pcall(function()
        local VirtualUser = game:GetService("VirtualUser")
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

-- ============================================================
-- UI Creation
-- ============================================================
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "FischNorthstarUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = PlayerGui end)

-- Floating Toggle Button
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "ToggleBtn"
ToggleBtn.Size = UDim2.new(0, 48, 0, 48)
ToggleBtn.Position = UDim2.new(0.05, 0, 0.25, 0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
ToggleBtn.Text = "❄️"
ToggleBtn.TextSize = 22
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.AutoButtonColor = false
ToggleBtn.Parent = ScreenGui

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(1, 0)
ToggleCorner.Parent = ToggleBtn

local ToggleStroke = Instance.new("UIStroke")
ToggleStroke.Color = Color3.fromRGB(90, 185, 255)
ToggleStroke.Thickness = 2
ToggleStroke.Parent = ToggleBtn

-- Main Frame
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 340, 0, 260)
MainFrame.Position = UDim2.new(0.5, -170, 0.5, -130)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Visible = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(60, 130, 200)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

-- Top Bar
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 34)
TopBar.BackgroundColor3 = Color3.fromRGB(24, 32, 48)
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 10)
TopCorner.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Fisch ❄️ [NORTHSTAR CRASH] | Delta X"
Title.TextColor3 = Color3.fromRGB(150, 215, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -31, 0, 3)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 70)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = TopBar
local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

-- Draggable Logic (Touch + Mouse) + กันลากแล้วเด้งเมนู (threshold)
local DragState = { Moved = false }
local function MakeDraggable(gui, handle)
    local dragging, dragStart, startPos
    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            DragState.Moved = false
            dragStart = input.Position
            startPos = gui.Position
        end
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            if delta.Magnitude > 6 then DragState.Moved = true end
            if DragState.Moved then
                gui.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

MakeDraggable(MainFrame, TopBar)
MakeDraggable(ToggleBtn, ToggleBtn)

-- แตะไอคอนเพื่อซ่อน/แสดงเมนู (ไม่ทำงานถ้าเพิ่งลากอยู่)
track(ToggleBtn.MouseButton1Click:Connect(function()
    if DragState.Moved then return end
    MainFrame.Visible = not MainFrame.Visible
end))

-- ✕ ปิดจริง = Unload ทุกอย่าง (เดิมแค่ซ่อน UI ลูปยังเดิน)
track(CloseBtn.MouseButton1Click:Connect(function() Unload() end))

-- Tab Bar
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 28)
TabBar.Position = UDim2.new(0, 8, 0, 38)
TabBar.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
TabBar.Parent = MainFrame

local TabCorner = Instance.new("UICorner")
TabCorner.CornerRadius = UDim.new(0, 6)
TabCorner.Parent = TabBar

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Padding = UDim.new(0, 4)
TabLayout.Parent = TabBar

-- Pages Container
local Pages = Instance.new("Frame")
Pages.Size = UDim2.new(1, -16, 1, -74)
Pages.Position = UDim2.new(0, 8, 0, 70)
Pages.BackgroundTransparency = 1
Pages.Parent = MainFrame

local function CreatePage(name)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = name
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Color3.fromRGB(90, 185, 255)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Visible = false
    scroll.Parent = Pages

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
    return scroll
end

local FarmPage    = CreatePage("AutoFarm")
local TeleportPage = CreatePage("Teleport")
local PlayerPage  = CreatePage("Player")
FarmPage.Visible = true

local tabs = {}
local function AddTab(text, page)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.32, 0, 0, 22)
    btn.BackgroundColor3 = page.Visible and Color3.fromRGB(45, 110, 180) or Color3.fromRGB(30, 38, 56)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 11
    btn.AutoButtonColor = false
    btn.Parent = TabBar

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn

    table.insert(tabs, {btn = btn, page = page})
    track(btn.MouseButton1Click:Connect(function()
        for _, t in ipairs(tabs) do
            t.page.Visible = false
            t.btn.BackgroundColor3 = Color3.fromRGB(30, 38, 56)
        end
        page.Visible = true
        btn.BackgroundColor3 = Color3.fromRGB(45, 110, 180)
    end))
end

AddTab("Auto Fish", FarmPage)
AddTab("Teleport", TeleportPage)
AddTab("Player", PlayerPage)

-- UI Helpers
local function AddToggle(parent, labelText, defaultVal, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -6, 0, 32)
    row.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
    row.Parent = parent

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 6)
    rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(235, 240, 250)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local state = defaultVal
    local statusBtn = Instance.new("TextButton")
    statusBtn.Size = UDim2.new(0, 46, 0, 22)
    statusBtn.Position = UDim2.new(1, -52, 0.5, -11)
    statusBtn.BackgroundColor3 = state and Color3.fromRGB(46, 175, 110) or Color3.fromRGB(60, 68, 85)
    statusBtn.Text = state and "ON" or "OFF"
    statusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    statusBtn.Font = Enum.Font.GothamBold
    statusBtn.TextSize = 11
    statusBtn.AutoButtonColor = false
    statusBtn.Parent = row

    local sc = Instance.new("UICorner")
    sc.CornerRadius = UDim.new(0, 5)
    sc.Parent = statusBtn

    track(statusBtn.MouseButton1Click:Connect(function()
        state = not state
        statusBtn.Text = state and "ON" or "OFF"
        statusBtn.BackgroundColor3 = state and Color3.fromRGB(46, 175, 110) or Color3.fromRGB(60, 68, 85)
        pcall(callback, state)
    end))
end

local function AddStepper(parent, labelText, minVal, maxVal, stepVal, defaultVal, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -6, 0, 32)
    row.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
    row.Parent = parent

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 6)
    rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -110, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(235, 240, 250)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local val = defaultVal

    local minusBtn = Instance.new("TextButton")
    minusBtn.Size = UDim2.new(0, 24, 0, 22)
    minusBtn.Position = UDim2.new(1, -98, 0.5, -11)
    minusBtn.BackgroundColor3 = Color3.fromRGB(50, 60, 80)
    minusBtn.Text = "-"
    minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minusBtn.Font = Enum.Font.GothamBold
    minusBtn.TextSize = 14
    minusBtn.AutoButtonColor = false
    minusBtn.Parent = row
    local mc = Instance.new("UICorner")
    mc.CornerRadius = UDim.new(0, 5)
    mc.Parent = minusBtn

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0, 42, 0, 22)
    valLbl.Position = UDim2.new(1, -72, 0.5, -11)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = math.floor(val * 100 + 0.5) .. "%"
    valLbl.TextColor3 = Color3.fromRGB(120, 210, 255)
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 11
    valLbl.Parent = row

    local plusBtn = Instance.new("TextButton")
    plusBtn.Size = UDim2.new(0, 24, 0, 22)
    plusBtn.Position = UDim2.new(1, -28, 0.5, -11)
    plusBtn.BackgroundColor3 = Color3.fromRGB(45, 110, 180)
    plusBtn.Text = "+"
    plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    plusBtn.Font = Enum.Font.GothamBold
    plusBtn.TextSize = 14
    plusBtn.AutoButtonColor = false
    plusBtn.Parent = row
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0, 5)
    pc.Parent = plusBtn

    local function updateVal(newVal)
        val = math.clamp(math.floor(newVal * 100 + 0.5) / 100, minVal, maxVal)
        valLbl.Text = math.floor(val * 100 + 0.5) .. "%"
        pcall(callback, val)
    end

    track(minusBtn.MouseButton1Click:Connect(function() updateVal(val - stepVal) end))
    track(plusBtn.MouseButton1Click:Connect(function() updateVal(val + stepVal) end))
end

local function AddButton(parent, labelText, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -6, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(32, 48, 74)
    btn.Text = labelText
    btn.TextColor3 = Color3.fromRGB(220, 240, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = parent

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 6)
    bc.Parent = btn

    track(btn.MouseButton1Click:Connect(function() pcall(callback) end))
end

-- ============================================================
-- Helper: หาเบ็ดตกปลา (case-insensitive + เช็คทั้งมือและ Backpack)
-- ============================================================
local function FindEventFolder(tool)
    for _, d in ipairs(tool:GetChildren()) do
        if d:IsA("Folder") and d.Name:lower() == "events" then return d end
    end
    return nil
end

local function GetEquippedRod()
    local char = LocalPlayer.Character
    if not char then return nil end
    local pool = {}
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then table.insert(pool, tool) end
    end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") then table.insert(pool, tool) end
        end
    end
    for _, tool in ipairs(pool) do
        local nm = tool.Name:lower()
        if nm:find("rod") or nm:find("fishing") or FindEventFolder(tool) then
            return tool
        end
    end
    return nil
end

-- Populate Auto Fish Tab
AddToggle(FarmPage, "Auto Cast (โยนเบ็ดอัตโนมัติ)", false, function(v) State.AutoCast = v end)
AddToggle(FarmPage, "Auto Shake (กดเขย่าอัตโนมัติ)", false, function(v) State.AutoShake = v end)
AddToggle(FarmPage, "Auto Reel (ดึงเบ็ดอัตโนมัติ)", false, function(v) State.AutoReel = v end)
AddStepper(FarmPage, "Bar Size (ขนาดแถบเบ็ด)", 0.25, 1.0, 0.15, 1.0, function(v) State.BarSize = v end)
AddToggle(FarmPage, "Instant Reel (ดึงปลาทันที)", false, function(v) State.InstantReel = v end)

AddButton(FarmPage, "Equip Rod from Backpack (ถือเบ็ด)", function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not bp then return end
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") and (tool.Name:lower():find("rod") or tool.Name:lower():find("fishing")) then
            hum:EquipTool(tool)
            break
        end
    end
end)

-- Teleport Tab
for name, cf in pairs(Locations) do
    AddButton(TeleportPage, "TP: " .. name, function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.CFrame = cf end
    end)
end

-- Player Tab
AddToggle(PlayerPage, "Anti-AFK (กันหลุด AFK)", true, function(v) State.AntiAFK = v end)
AddToggle(PlayerPage, "Fast WalkSpeed (วิ่งไว 45)", false, function(v) State.WalkSpeed = v and 45 or 16 end)
AddToggle(PlayerPage, "NoClip (เดินทะลุกำแพง)", false, function(v) State.NoClip = v end)
AddToggle(PlayerPage, "Infinite Oxygen (กันจมน้ำ)", false, function(v) State.InfiniteOxygen = v end)

-- ============================================================
-- Core Loops (มี Running flag หยุดได้)
-- ============================================================
task.spawn(function()
    while Running do
        task.wait(0.25)
        if not Running then break end
        pcall(function()
            if State.AutoCast then
                local rod = GetEquippedRod()
                local shakeGui = PlayerGui:FindFirstChild("shakeui") or PlayerGui:FindFirstChild("ShakeUI")
                local reelGui  = PlayerGui:FindFirstChild("reel") or PlayerGui:FindFirstChild("Reel")
                if rod and not shakeGui and not reelGui then
                    local events = FindEventFolder(rod)
                    local castEvent = nil
                    if events then
                        for _, e in ipairs(events:GetChildren()) do
                            if e:IsA("RemoteEvent") and e.Name:lower():find("cast") then castEvent = e; break end
                        end
                    end
                    if castEvent then
                        pcall(function() castEvent:FireServer(100, 1) end)
                    else
                        rod:Activate()
                    end
                    task.wait(1.2)
                end
            end
        end)
    end
end)

task.spawn(function()
    while Running do
        task.wait(0.05)
        if not Running then break end
        pcall(function()
            if State.AutoShake then
                local shakeGui = PlayerGui:FindFirstChild("shakeui") or PlayerGui:FindFirstChild("ShakeUI")
                if shakeGui then
                    local safezone = shakeGui:FindFirstChild("safezone") or shakeGui:FindFirstChild("SafeZone")
                    local button = safezone and (safezone:FindFirstChild("button") or safezone:FindFirstChild("Button"))
                    if button and button.Visible then
                        pcall(function()
                            GuiService.SelectedObject = button
                            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
                        end)
                        if firesignal then pcall(function() firesignal(button.MouseButton1Click) end) end
                    end
                end
            end
        end)
    end
end)

task.spawn(function()
    while Running do
        task.wait(0.05)
        if not Running then break end
        pcall(function()
            local reelGui = PlayerGui:FindFirstChild("reel") or PlayerGui:FindFirstChild("Reel")
            if reelGui then
                local bar = reelGui:FindFirstChild("bar") or reelGui:FindFirstChild("Bar")
                if bar then
                    local playerBar = bar:FindFirstChild("playerbar") or bar:FindFirstChild("PlayerBar")
                    local fish      = bar:FindFirstChild("fish") or bar:FindFirstChild("Fish")
                    if playerBar then
                        playerBar.Size = UDim2.new(State.BarSize, 0, 1, 0)
                        if (State.AutoReel or State.InstantReel) and fish then
                            playerBar.Position = fish.Position
                        end
                    end
                end
                if State.InstantReel then
                    local events = ReplicatedStorage:FindFirstChild("events") or ReplicatedStorage:FindFirstChild("Events")
                    local reelFinished = events and (events:FindFirstChild("reelfinished") or events:FindFirstChild("ReelFinished"))
                    if reelFinished then
                        task.wait(0.35)
                        pcall(function() reelFinished:FireServer(100, true) end)
                    end
                end
            end
        end)
    end
end)

-- Movement / NoClip / Oxygen
track(RunService.Stepped:Connect(function()
    pcall(function()
        local char = LocalPlayer.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")

        if hum and hum.WalkSpeed ~= State.WalkSpeed then
            hum.WalkSpeed = State.WalkSpeed
        end

        -- ✅ NoClip: เปิดเก็บค่าเดิม / ปิดคืนทันที (เดิมปิดแล้วของยังไม่ชน)
        if State.NoClip then
            NoclipPrev = true
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    if OrigCollide[part] == nil then OrigCollide[part] = part.CanCollide end
                    part.CanCollide = false
                end
            end
        elseif NoclipPrev then
            NoclipPrev = false
            for part, orig in pairs(OrigCollide) do
                if part and part.Parent then part.CanCollide = orig end
            end
            table.clear(OrigCollide)
        end

        -- ✅ Oxygen: ค้นหา NumberValue ชื่อ oxygen ในตัวละคร (ไม่ผูก path ตายตัว)
        if State.InfiniteOxygen then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("NumberValue") and d.Name:lower():find("oxygen") then
                    d.Value = math.max(d.Value, 90)
                end
            end
        end
    end)
end))

print("[Fisch Northstar FIXED] ✅ โหลดเรียบร้อย — แตะไอคอน ❄️ เพื่อเปิด/ปิดเมนู, กด ✕ เพื่อปิดสคริปต์ทั้งหมด")
