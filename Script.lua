--[[
================================================================
    NOOB INVASION [BETA] — Farm / Auto Kill
================================================================
    Game        : NOOB INVASION [BETA] (Place ID: 124979753524404)
    Developer   : re_wind (Solo) | Group: re_wind (567857205)
    Genre       : Action / Co-op Wave Survival / Roguelike Brawler
    Build       : v0.4 (cleaned + split)
    Executor    : Xeno / Solara / any modern executor

    IMPORTANT:
    - CONFIG.EnemyFolder & CONFIG.DamageRemote MUST be verified
      in-game (use Dex / SimpleSpy / RemoteSpy).
================================================================
]]

-- ============================================================
-- SERVICES
-- ============================================================
local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local UserInputService   = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- ============================================================
-- CONFIGURATION
-- ============================================================
local CONFIG = {
    EnemyFolder   = "Enemies",        -- verify this
    DamageRemote  = "HurtEnemy",      -- verify this

    KillAuraRange = 60,
    LoopDelay     = 0.25,
    DamageAmount  = 9e9,
}

-- ============================================================
-- STATE
-- ============================================================
local State = {
    KillAura = false,
    AutoFarm = false,
}

local Threads = {
    KillAura = nil,
    AutoFarm = nil,
}
-- ============================================================
-- HELPERS
-- ============================================================
local function getEnemyFolder()
    return workspace:FindFirstChild(CONFIG.EnemyFolder)
end

local function getDamageRemote()
    return ReplicatedStorage:FindFirstChild(CONFIG.DamageRemote)
end

-- ============================================================
-- COMBAT CORE
-- ============================================================
local function killEnemy(enemy)
    if not enemy or not enemy:IsA("Model") then return end

    local humanoid = enemy:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    local remote = getDamageRemote()
    if not remote then return end

    pcall(function()
        remote:FireServer(enemy, CONFIG.DamageAmount)
    end)
end

local function killAll()
    local folder = getEnemyFolder()
    if not folder then
        warn("[NI] Enemy folder not found →", CONFIG.EnemyFolder)
        return 0
    end

    local count = 0
    for _, enemy in ipairs(folder:GetChildren()) do
        if enemy:IsA("Model") then
            local humanoid = enemy:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 then
                killEnemy(enemy)
                count += 1
            end
        end
    end
    return count
end
-- ============================================================
-- FEATURES
-- ============================================================
local function startKillAura()
    if Threads.KillAura then return end

    Threads.KillAura = task.spawn(function()
        while State.KillAura do
            local character = LocalPlayer.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local folder = getEnemyFolder()

            if root and folder then
                local myPos = root.Position

                for _, enemy in ipairs(folder:GetChildren()) do
                    if enemy:IsA("Model") then
                        local eRoot = enemy:FindFirstChild("HumanoidRootPart")
                        local eHum  = enemy:FindFirstChildOfClass("Humanoid")

                        if eRoot and eHum and eHum.Health > 0 then
                            local distance = (eRoot.Position - myPos).Magnitude
                            if distance <= CONFIG.KillAuraRange then
                                killEnemy(enemy)
                            end
                        end
                    end
                end
            end

            task.wait(CONFIG.LoopDelay)
        end
        Threads.KillAura = nil
    end)
end

local function stopKillAura()
    State.KillAura = false
end

local function startAutoFarm()
    if Threads.AutoFarm then return end

    Threads.AutoFarm = task.spawn(function()
        while State.AutoFarm do
            killAll()
            task.wait(CONFIG.LoopDelay)
        end
        Threads.AutoFarm = nil
    end)
end

local function stopAutoFarm()
    State.AutoFarm = false
end
-- ============================================================
-- GUI
-- ============================================================
local function destroyOldGui()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if playerGui then
        local old = playerGui:FindFirstChild("NoobInvasion_Farm")
        if old then old:Destroy() end
    end
end

local function makeDraggable(frame)
    local dragging = false
    local dragStart, startPos
    local moveConnection

    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPos = frame.Position

            moveConnection = UserInputService.InputChanged:Connect(function(moveInput)
                if dragging and (moveInput.UserInputType == Enum.UserInputType.MouseMovement
                    or moveInput.UserInputType == Enum.UserInputType.Touch) then

                    local delta = moveInput.Position - dragStart
                    frame.Position = UDim2.new(
                        startPos.X.Scale, startPos.X.Offset + delta.X,
                        startPos.Y.Scale, startPos.Y.Offset + delta.Y
                    )
                end
            end)
        end
    end)

    frame.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            if moveConnection then
                moveConnection:Disconnect()
                moveConnection = nil
            end
        end
    end)
end

local function createButton(parent, text, positionY, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 34)
    btn.Position = UDim2.new(0.05, 0, 0, positionY)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 13
    btn.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    btn.MouseButton1Click:Connect(callback)
    return btn
end

local function buildGui()
    destroyOldGui()

    local gui = Instance.new("ScreenGui")
    gui.Name = "NoobInvasion_Farm"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.Name = "Main"
    frame.Size = UDim2.new(0, 240, 0, 220)
    frame.Position = UDim2.new(0, 20, 0, 120)
    frame.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = gui

    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 10)
    frameCorner.Parent = frame

    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0, 36)
    titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = frame

    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 10)
    titleCorner.Parent = titleBar

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 1, 0)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "NOOB INVASION  •  FARM"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = titleBar

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 28, 0, 28)
    closeBtn.Position = UDim2.new(1, -32, 0, 4)
    closeBtn.BackgroundColor3 = Color3.fromRGB(190, 45, 45)
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "×"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 18
    closeBtn.Parent = titleBar

    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeBtn

    closeBtn.MouseButton1Click:Connect(function()
        State.KillAura = false
        State.AutoFarm = false
        gui:Destroy()
    end)

    makeDraggable(frame)

    createButton(frame, "Kill All (One Time)", 48, function()
        local killed = killAll()
        print(("[NI] Kill All → %d enemies"):format(killed))
    end)

    local auraBtn
    auraBtn = createButton(frame, "Kill Aura: OFF", 92, function()
        State.KillAura = not State.KillAura
        auraBtn.Text = "Kill Aura: " .. (State.KillAura and "ON" or "OFF")
        auraBtn.BackgroundColor3 = State.KillAura and Color3.fromRGB(0, 145, 60) or Color3.fromRGB(50, 50, 50)

        if State.KillAura then
            startKillAura()
        else
            stopKillAura()
        end
    end)

    local farmBtn
    farmBtn = createButton(frame, "Auto Farm: OFF", 136, function()
        State.AutoFarm = not State.AutoFarm
        farmBtn.Text = "Auto Farm: " .. (State.AutoFarm and "ON" or "OFF")
        farmBtn.BackgroundColor3 = State.AutoFarm and Color3.fromRGB(0, 145, 60) or Color3.fromRGB(50, 50, 50)

        if State.AutoFarm then
            startAutoFarm()
        else
            stopAutoFarm()
        end
    end)

    local tip = Instance.new("TextLabel")
    tip.Size = UDim2.new(1, -20, 0, 24)
    tip.Position = UDim2.new(0, 10, 1, -30)
    tip.BackgroundTransparency = 1
    tip.Text = "Verify EnemyFolder & DamageRemote first"
    tip.TextColor3 = Color3.fromRGB(140, 140, 140)
    tip.Font = Enum.Font.Gotham
    tip.TextSize = 11
    tip.Parent = frame
end

-- ============================================================
-- INITIALIZATION
-- ============================================================
buildGui()
print("[NI] Noob Invasion Farm v0.4 loaded")
print("[NI] Place ID: 124979753524404 | Developer: re_wind")
print("[NI] → Set correct EnemyFolder + DamageRemote in CONFIG")
