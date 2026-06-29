-- ============================================================
-- FLING CONTROL PANEL v4.0 — Roblox 2026 Edition
-- Anti-Fling Bypass | Network Ownership | Skid Engine
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

-- ─── Theme ──────────────────────────────────────────────────
local T = {
    Bg      = Color3.fromRGB(15, 15, 20),
    Panel   = Color3.fromRGB(25, 25, 35),
    Blue    = Color3.fromRGB(0, 120, 255),
    Purple  = Color3.fromRGB(100, 90, 240),
    Green   = Color3.fromRGB(35, 165, 65),
    Red     = Color3.fromRGB(215, 50, 65),
    Border  = Color3.fromRGB(45, 45, 60),
    Light   = Color3.fromRGB(245, 245, 245),
    Muted   = Color3.fromRGB(155, 155, 170),
}

-- ─── State ──────────────────────────────────────────────────
local selectedPlayers = {}
local isFlinging       = false
local isFlingSelActive = false
local isFlingAllActive = false
local antiFlingActive  = false
local originalCFrame   = nil
local currentTarget    = nil
local searchFilter     = ""

-- ─── Helpers ────────────────────────────────────────────────
local function getChar(player)
    return player and player.Character
end

local function getRoot(character)
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("UpperTorso")
end

local function getHum(character)
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function getSelectedCount()
    local n = 0
    for _, v in pairs(selectedPlayers) do
        if v then n = n + 1 end
    end
    return n
end

-- ─── Simulation Radius Boost (anti-fling network ownership) ─
local function boostSimRadius()
    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(LocalPlayer, "SimulationRadius",        math.huge)
            sethiddenproperty(LocalPlayer, "MaximumSimulationRadius", math.huge)
        end
        if set_simulation_radius then
            set_simulation_radius(math.huge)
        end
    end)
    pcall(function()
        -- Prevent physics sleep (Roblox 2026 — read-only in some contexts)
        settings().Physics.AllowSleep = false
    end)
end

task.spawn(function()
    while task.wait(0.8) do
        boostSimRadius()
    end
end)

-- ─── GUI Setup ──────────────────────────────────────────────
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "FlingV4"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

do
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    ScreenGui.Parent = (ok and cg) or LocalPlayer:WaitForChild("PlayerGui")
end

-- ─── Dragging ───────────────────────────────────────────────
local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, start, startPos = false, nil, nil

    handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            start    = inp.Position
            startPos = frame.Position
            inp.Changed:Connect(function()
                if inp.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(inp)
        if dragging and (
            inp.UserInputType == Enum.UserInputType.MouseMovement or
            inp.UserInputType == Enum.UserInputType.Touch
        ) then
            local d = inp.Position - start
            TweenService:Create(frame,
                TweenInfo.new(0.08, Enum.EasingStyle.Quad),
                {Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                                      startPos.Y.Scale, startPos.Y.Offset + d.Y)}
            ):Play()
        end
    end)
end

-- ─── Widget Factory ─────────────────────────────────────────
local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = radius or UDim.new(0, 7)
    c.Parent = parent
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color     = color or T.Border
    s.Thickness = thickness or 1
    s.Parent    = parent
end

local function newBtn(text, color, parent, h)
    local b = Instance.new("TextButton")
    b.Size            = UDim2.new(1, 0, 0, h or 40)
    b.BackgroundColor3 = color
    b.Text            = text
    b.TextColor3      = T.Light
    b.Font            = Enum.Font.GothamBold
    b.TextSize        = 12
    b.Parent          = parent
    corner(b)

    b.MouseButton1Down:Connect(function()
        local sz = b.Size
        TweenService:Create(b, TweenInfo.new(0.05), {
            Size = UDim2.new(sz.X.Scale, sz.X.Offset - 4, sz.Y.Scale, sz.Y.Offset - 4)
        }):Play()
        task.delay(0.12, function()
            TweenService:Create(b, TweenInfo.new(0.1), {Size = sz}):Play()
        end)
    end)

    return b
end

-- ─── Main Frame ─────────────────────────────────────────────
local MainFrame = Instance.new("Frame")
MainFrame.Name            = "MainFrame"
MainFrame.Size            = UDim2.new(0, 490, 0, 360)
MainFrame.Position        = UDim2.new(0.5, -245, 0.5, -180)
MainFrame.BackgroundColor3 = T.Bg
MainFrame.BorderSizePixel = 0
MainFrame.Parent          = ScreenGui
corner(MainFrame, UDim.new(0, 10))
stroke(MainFrame, T.Border, 1.5)

-- Title bar
local TitleBar = Instance.new("Frame")
TitleBar.Size            = UDim2.new(1, 0, 0, 40)
TitleBar.BackgroundColor3 = T.Panel
TitleBar.BorderSizePixel = 0
TitleBar.Parent          = MainFrame
corner(TitleBar, UDim.new(0, 10))

-- Blend strip under titlebar corners
local Blend = Instance.new("Frame")
Blend.Size            = UDim2.new(1, 0, 0, 10)
Blend.Position        = UDim2.new(0, 0, 1, -10)
Blend.BackgroundColor3 = T.Panel
Blend.BorderSizePixel = 0
Blend.Parent          = TitleBar

local TitleTxt = Instance.new("TextLabel")
TitleTxt.Size               = UDim2.new(1, -50, 1, 0)
TitleTxt.Position           = UDim2.new(0, 14, 0, 0)
TitleTxt.BackgroundTransparency = 1
TitleTxt.Text               = "⚡ FLING v4.0 — Anti-Fling Bypass [2026]"
TitleTxt.TextColor3         = T.Light
TitleTxt.Font               = Enum.Font.GothamBold
TitleTxt.TextSize           = 12
TitleTxt.TextXAlignment     = Enum.TextXAlignment.Left
TitleTxt.Parent             = TitleBar

local CloseBtn = newBtn("✕", T.Red, TitleBar, 26)
CloseBtn.Size     = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -34, 0.5, -13)
CloseBtn.TextSize = 12
CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)

-- ─── Left Panel — Player List ────────────────────────────────
local LeftPanel = Instance.new("Frame")
LeftPanel.Size               = UDim2.new(0, 228, 1, -56)
LeftPanel.Position           = UDim2.new(0, 10, 0, 46)
LeftPanel.BackgroundTransparency = 1
LeftPanel.Parent             = MainFrame

-- Search box
local SearchBox = Instance.new("TextBox")
SearchBox.Size             = UDim2.new(1, 0, 0, 26)
SearchBox.BackgroundColor3 = T.Panel
SearchBox.PlaceholderText  = "🔍 Search player..."
SearchBox.PlaceholderColor3 = T.Muted
SearchBox.Text             = ""
SearchBox.TextColor3       = T.Light
SearchBox.Font             = Enum.Font.GothamSemibold
SearchBox.TextSize         = 11
SearchBox.ClearTextOnFocus = false
SearchBox.Parent           = LeftPanel
corner(SearchBox)
stroke(SearchBox, T.Border)

-- Refresh button
local RefreshBtn = newBtn("↻  REFRESH LIST", T.Panel, LeftPanel, 26)
RefreshBtn.Position = UDim2.new(0, 0, 0, 32)
stroke(RefreshBtn, T.Border)

-- Player scroll frame
local Scroll = Instance.new("ScrollingFrame")
Scroll.Size                    = UDim2.new(1, 0, 1, -65)
Scroll.Position                = UDim2.new(0, 0, 0, 65)
Scroll.BackgroundTransparency  = 1
Scroll.BorderSizePixel         = 0
Scroll.ScrollBarThickness      = 3
Scroll.ScrollBarImageColor3    = T.Muted
Scroll.CanvasSize              = UDim2.new(0, 0, 0, 0)
Scroll.Parent                  = LeftPanel

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding   = UDim.new(0, 4)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent    = Scroll

ListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    Scroll.CanvasSize = UDim2.new(0, 0, 0, ListLayout.AbsoluteContentSize.Y + 8)
end)

-- ─── Right Panel — Controls ──────────────────────────────────
local RightPanel = Instance.new("Frame")
RightPanel.Size               = UDim2.new(0, 228, 1, -56)
RightPanel.Position           = UDim2.new(0, 248, 0, 46)
RightPanel.BackgroundTransparency = 1
RightPanel.Parent             = MainFrame

local RLayout = Instance.new("UIListLayout")
RLayout.Padding   = UDim.new(0, 8)
RLayout.Parent    = RightPanel

local FlingSelBtn = newBtn("⚡ Fling List (0)", T.Blue,   RightPanel)
local FlingAllBtn = newBtn("🔥 Fling All",      T.Purple, RightPanel)

-- Anti-Fling toggle
local AntiFlingBtn = newBtn("🛡️ ANTI-FLING: OFF", T.Panel, RightPanel)
stroke(AntiFlingBtn, T.Border)
local antiFlingStroke = AntiFlingBtn:FindFirstChildOfClass("UIStroke")

local StopBtn = newBtn("🛑 STOP ALL", T.Red, RightPanel)

-- Status label
local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size               = UDim2.new(1, 0, 0, 36)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text               = "● Status: Idle"
StatusLbl.TextColor3         = T.Muted
StatusLbl.Font               = Enum.Font.GothamSemibold
StatusLbl.TextSize           = 11
StatusLbl.TextWrapped        = true
StatusLbl.TextXAlignment     = Enum.TextXAlignment.Left
StatusLbl.Parent             = RightPanel

-- ─── Floating toggle button ──────────────────────────────────
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name            = "FlingToggle"
ToggleBtn.Size            = UDim2.new(0, 48, 0, 48)
ToggleBtn.Position        = UDim2.new(0.04, 0, 0.13, 0)
ToggleBtn.BackgroundColor3 = T.Panel
ToggleBtn.Text            = "⚡"
ToggleBtn.TextSize        = 20
ToggleBtn.Font            = Enum.Font.GothamBold
ToggleBtn.TextColor3      = T.Light
ToggleBtn.Parent          = ScreenGui
corner(ToggleBtn, UDim.new(1, 0))
stroke(ToggleBtn, T.Blue, 1.5)

ToggleBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

makeDraggable(MainFrame, TitleBar)
makeDraggable(ToggleBtn)

-- ─── Player List Logic ───────────────────────────────────────
local function updateSelBtn()
    if not isFlingSelActive then
        FlingSelBtn.Text = "⚡ Fling List (" .. getSelectedCount() .. ")"
    end
end

local function refreshList()
    -- Remove dead UI rows
    for _, ch in ipairs(Scroll:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end

    -- Purge players who have left
    for pl in pairs(selectedPlayers) do
        if not Players:FindFirstChild(pl.Name) then
            selectedPlayers[pl] = nil
        end
    end

    updateSelBtn()

    local q = string.lower(searchFilter)

    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == LocalPlayer then continue end

        local dn = pl.DisplayName
        local un = pl.Name

        -- Filter
        if q ~= "" and
           not string.find(string.lower(dn), q, 1, true) and
           not string.find(string.lower(un), q, 1, true) then
            continue
        end

        local row = Instance.new("TextButton")
        row.Size            = UDim2.new(1, -4, 0, 32)
        row.BackgroundColor3 = selectedPlayers[pl] and T.Blue or T.Panel
        row.Text            = "  " .. dn .. " (@" .. un .. ")"
        row.TextColor3      = T.Light
        row.Font            = Enum.Font.GothamSemibold
        row.TextSize        = 11
        row.TextXAlignment  = Enum.TextXAlignment.Left
        row.Parent          = Scroll
        corner(row, UDim.new(0, 5))

        row.MouseButton1Click:Connect(function()
            selectedPlayers[pl] = not selectedPlayers[pl] or nil
            row.BackgroundColor3 = selectedPlayers[pl] and T.Blue or T.Panel
            updateSelBtn()
        end)
    end
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    searchFilter = SearchBox.Text
    refreshList()
end)
RefreshBtn.MouseButton1Click:Connect(refreshList)
Players.PlayerAdded:Connect(refreshList)
Players.PlayerRemoving:Connect(function(pl)
    selectedPlayers[pl] = nil
    refreshList()
end)

-- ─── Fling Engine ────────────────────────────────────────────

-- Check if a target has been successfully flung
local function isFlung(pl, root)
    if not pl or not pl.Parent then return true end
    if not root or not root.Parent then return true end
    local hum = getHum(root.Parent)
    if hum and hum.Health <= 0 then return true end
    if root.AssemblyLinearVelocity.Magnitude > 160 then return true end
    if root.Position.Y < -80 or root.Position.Y > 5000 then return true end
    return false
end

-- Set collision for our character during fling
local function applyFlingCollision(myChar, enable)
    for _, p in ipairs(myChar:GetDescendants()) do
        if p:IsA("BasePart") then
            -- Keep HRP collidable so it can push the target's physics assembly.
            -- Disable everything else to avoid getting tripped by geometry.
            p.CanCollide = (p.Name == "HumanoidRootPart") and enable
        end
    end
end

-- Core per-player fling routine
local function flingPlayer(targetPlayer)
    local myChar = LocalPlayer.Character
    if not myChar then return end

    local myRoot = getRoot(myChar)
    local myHum  = getHum(myChar)
    if not myRoot or not myHum then return end

    local targetChar = getChar(targetPlayer)
    if not targetChar then return end
    local targetRoot = getRoot(targetChar)
    if not targetRoot then return end

    currentTarget = targetPlayer
    StatusLbl.Text = "● Attacking: " .. targetPlayer.DisplayName

    -- Boost sim radius right before attack
    boostSimRadius()

    -- ── Enter ragdoll-physics state ──────────────────────────
    -- PlatformStand = true: disables Humanoid movement.
    -- Anchored flip: briefly anchor then unanchor to force
    -- the engine to hand us back physics ownership.
    myHum.PlatformStand = true
    myRoot.Anchored = true
    task.wait()  -- yield one frame
    myRoot.Anchored = false
    myHum:ChangeState(Enum.HumanoidStateType.Physics)

    -- Apply aggressive physical properties (density = max, friction = max)
    -- This makes our assembly extremely hard to deflect and transfers huge impulse.
    pcall(function()
        myRoot.CustomPhysicalProperties =
            PhysicalProperties.new(100, 100, 1, 100, 100)
    end)

    -- ── Velocity constraints (Roblox 2026-compatible) ────────
    -- LinearVelocity / AngularVelocity (new constraint API) +
    -- BodyVelocity / BodyAngularVelocity as legacy fallback.
    local attachment = Instance.new("Attachment")
    attachment.Parent = myRoot

    local linVel = nil
    local angVel = nil
    local bV     = nil
    local bAV    = nil

    -- Try new constraint API first (Roblox 2026+)
    pcall(function()
        linVel = Instance.new("LinearVelocity")
        linVel.Attachment0     = attachment
        linVel.MaxForce        = math.huge
        linVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        linVel.VectorVelocity  = Vector3.new(9e8, 9e8, 9e8)
        linVel.Parent          = myRoot
    end)

    pcall(function()
        angVel = Instance.new("AngularVelocity")
        angVel.Attachment0     = attachment
        angVel.MaxTorque       = math.huge
        angVel.AngularVelocity = Vector3.new(9e8, 9e8, 9e8)
        angVel.ReactionTorqueEnabled = false
        angVel.Parent          = myRoot
    end)

    -- Legacy fallback (still works in most executors in 2026)
    pcall(function()
        bV = Instance.new("BodyVelocity")
        bV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bV.Velocity = Vector3.new(9e8, 9e8, 9e8)
        bV.Parent   = myRoot
    end)

    pcall(function()
        bAV = Instance.new("BodyAngularVelocity")
        bAV.MaxTorque     = Vector3.new(math.huge, math.huge, math.huge)
        bAV.AngularVelocity = Vector3.new(9e8, 9e8, 9e8)
        bAV.Parent        = myRoot
    end)

    -- ── Collision enforcer (Stepped) ─────────────────────────
    local dead = false
    local collConn = RunService.Stepped:Connect(function()
        if dead or not myChar.Parent then return end
        applyFlingCollision(myChar, true)
    end)

    -- ── Main tracking heartbeat ───────────────────────────────
    local startTime = tick()
    local hbConn

    hbConn = RunService.Heartbeat:Connect(function()
        -- Safety guards
        if dead then
            if hbConn then hbConn:Disconnect() end
            return
        end
        if not isFlinging or currentTarget ~= targetPlayer then
            if hbConn then hbConn:Disconnect() end
            return
        end
        if not targetPlayer.Parent or not targetChar.Parent or not targetRoot.Parent then
            if hbConn then hbConn:Disconnect() end
            return
        end

        -- Ping-compensated predicted position
        local tVel = targetRoot.AssemblyLinearVelocity
        local spd  = tVel.Magnitude
        local pred = targetRoot.Position + (tVel * 0.18)

        -- Oscillating velocity injection (Skid/Anti-Fling bypass)
        -- Flips sign every ~2 physics frames to fight any velocity-reset scripts
        local flip = (tick() % 0.04 < 0.02)
        local sign = flip and 1 or -1
        local mega = Vector3.new(sign * 9e8, 9e8, sign * 9e8) + tVel

        pcall(function()
            myRoot.AssemblyLinearVelocity  = mega
            myRoot.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
        end)

        -- Update constraint velocities each frame to fight any constraint-reset
        if linVel then pcall(function()
            linVel.VectorVelocity  = mega
        end) end
        if angVel then pcall(function()
            angVel.AngularVelocity = Vector3.new(9e8, 9e8, 9e8)
        end) end
        if bV  then pcall(function() bV.Velocity         = mega end) end
        if bAV then pcall(function() bAV.AngularVelocity = Vector3.new(9e8, 9e8, 9e8) end) end

        -- Orbit around predicted position
        local t      = tick()
        local angle  = t * 220
        local rotX   = math.sin(t * 42) * 360
        local rotY   = t * 4500
        local rotZ   = math.cos(t * 42) * 360
        local bRot   = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))
        local radius = spd > 3 and 0.01 or 0.25
        local hOff   = spd > 3 and 0    or -0.15
        local off    = Vector3.new(math.sin(angle) * radius, hOff, math.cos(angle) * radius)

        myRoot.CFrame = CFrame.new(pred + off) * bRot
    end)

    -- ── Wait until flung or timeout ───────────────────────────
    local waitStart = tick()
    while isFlinging and currentTarget == targetPlayer do
        task.wait(0.01)
        if isFlung(targetPlayer, targetRoot) then break end
        if tick() - waitStart > 5 then break end
    end

    -- ── Cleanup ───────────────────────────────────────────────
    dead = true
    if hbConn    then hbConn:Disconnect()    end
    if collConn  then collConn:Disconnect()  end
    if linVel    then linVel:Destroy()    end
    if angVel    then angVel:Destroy()    end
    if bV        then bV:Destroy()        end
    if bAV       then bAV:Destroy()       end
    if attachment then attachment:Destroy() end

    -- Restore physical properties between targets
    pcall(function()
        myRoot.CustomPhysicalProperties = PhysicalProperties.new(
            0.7, 0.3, 0.5, 0.1, 0.1
        )
    end)
end

-- Restore our character after stopping
local function restorePlayer()
    local myChar = LocalPlayer.Character
    if not myChar then return end

    local myRoot = getRoot(myChar)
    local myHum  = getHum(myChar)

    -- Re-enable all collisions
    for _, p in ipairs(myChar:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = true end
    end

    if myRoot then
        myRoot.Anchored = false
        pcall(function()
            myRoot.AssemblyLinearVelocity  = Vector3.zero
            myRoot.AssemblyAngularVelocity = Vector3.zero
        end)
        if originalCFrame then
            myRoot.CFrame  = originalCFrame + Vector3.new(0, 3, 0)
            originalCFrame = nil
        end
    end

    if myHum then
        myHum.PlatformStand = false
        myHum:ChangeState(Enum.HumanoidStateType.GettingUp)
        task.wait(0.12)
        myHum:ChangeState(Enum.HumanoidStateType.Running)
    end

    StatusLbl.Text = "● Status: Idle"
end

-- ─── Button Visuals Reset ────────────────────────────────────
local function resetBtnVisuals()
    FlingSelBtn.Text            = "⚡ Fling List (" .. getSelectedCount() .. ")"
    FlingSelBtn.BackgroundColor3 = T.Blue
    FlingAllBtn.Text            = "🔥 Fling All"
    FlingAllBtn.BackgroundColor3 = T.Purple
end

local function stopFling()
    isFlinging       = false
    isFlingSelActive = false
    isFlingAllActive = false
    currentTarget    = nil
    resetBtnVisuals()
    task.spawn(restorePlayer)   -- spawn to avoid yielding in non-task context
end

-- ─── Fling Loop Helpers ──────────────────────────────────────
local function collectTargets(filter)
    local out = {}
    if filter then
        -- Selected players only
        for pl, sel in pairs(selectedPlayers) do
            if sel and pl.Parent == Players and pl ~= LocalPlayer then
                local root = getRoot(getChar(pl))
                if root and not isFlung(pl, root) then
                    table.insert(out, pl)
                end
            end
        end
    else
        -- All players
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Parent then
                local root = getRoot(getChar(pl))
                if root and not isFlung(pl, root) then
                    table.insert(out, pl)
                end
            end
        end
    end
    return out
end

local function saveOriginCFrame()
    if originalCFrame then return end
    local myChar = LocalPlayer.Character
    local myRoot = getRoot(myChar)
    if myRoot then originalCFrame = myRoot.CFrame end
end

-- ─── Fling Selected ──────────────────────────────────────────
local function startFlingSelected()
    if isFlinging then stopFling() task.wait(0.2) end
    isFlinging       = true
    isFlingSelActive = true

    FlingSelBtn.Text            = "⚡ Stop Fling List"
    FlingSelBtn.BackgroundColor3 = T.Red
    saveOriginCFrame()

    while isFlinging and isFlingSelActive do
        local targets = collectTargets(true)

        if #targets == 0 then
            StatusLbl.Text = "● Waiting for selected targets..."
            task.wait(0.4)
        else
            for _, t in ipairs(targets) do
                if not isFlinging or not isFlingSelActive then break end
                flingPlayer(t)
                if isFlinging and isFlingSelActive then task.wait(0.08) end
            end
        end

        task.wait(0.05)
    end

    if isFlingSelActive then stopFling() end
end

-- ─── Fling All ───────────────────────────────────────────────
local function startFlingAll()
    if isFlinging then stopFling() task.wait(0.2) end
    isFlinging       = true
    isFlingAllActive = true

    FlingAllBtn.Text            = "🔥 Stop Fling All"
    FlingAllBtn.BackgroundColor3 = T.Red
    saveOriginCFrame()

    while isFlinging and isFlingAllActive do
        local targets = collectTargets(false)

        if #targets == 0 then
            StatusLbl.Text = "● Status: No more targets"
            task.wait(0.4)
        else
            for _, t in ipairs(targets) do
                if not isFlinging or not isFlingAllActive then break end
                flingPlayer(t)
                if isFlinging and isFlingAllActive then task.wait(0.08) end
            end
        end

        task.wait(0.05)
    end

    if isFlingAllActive then stopFling() end
end

-- ─── Anti-Fling (Self-Defense) ───────────────────────────────
local afSteppedConn   = nil
local afHeartbeatConn = nil

local function toggleAntiFling(state)
    antiFlingActive = state

    if state then
        -- Disable all other players' parts from colliding with us (client-side)
        afSteppedConn = RunService.Stepped:Connect(function()
            if not antiFlingActive then return end
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= LocalPlayer then
                    local ch = getChar(pl)
                    if ch then
                        for _, p in ipairs(ch:GetDescendants()) do
                            if p:IsA("BasePart") then
                                p.CanCollide = false
                            end
                        end
                    end
                end
            end
        end)

        -- Kill any sudden velocity on our character (fling attempt)
        afHeartbeatConn = RunService.Heartbeat:Connect(function()
            if not antiFlingActive or isFlinging then return end
            local myChar = LocalPlayer.Character
            local myRoot = myChar and getRoot(myChar)
            if not myRoot then return end

            if myRoot.AssemblyLinearVelocity.Magnitude > 70 then
                pcall(function()
                    myRoot.AssemblyLinearVelocity  = Vector3.zero
                    myRoot.AssemblyAngularVelocity = Vector3.zero
                end)
            end

            -- Detect if we've been unexpectedly anchored and undo it
            if myRoot.Anchored then
                myRoot.Anchored = false
            end

            -- Detect if PlatformStand was forced on us
            local myHum = getHum(myChar)
            if myHum and myHum.PlatformStand then
                myHum.PlatformStand = false
            end
        end)
    else
        if afSteppedConn   then afSteppedConn:Disconnect()   afSteppedConn   = nil end
        if afHeartbeatConn then afHeartbeatConn:Disconnect() afHeartbeatConn = nil end
    end
end

-- ─── Button Events ───────────────────────────────────────────
FlingSelBtn.MouseButton1Click:Connect(function()
    if isFlingSelActive then
        stopFling()
    else
        task.spawn(startFlingSelected)
    end
end)

FlingAllBtn.MouseButton1Click:Connect(function()
    if isFlingAllActive then
        stopFling()
    else
        task.spawn(startFlingAll)
    end
end)

AntiFlingBtn.MouseButton1Click:Connect(function()
    antiFlingActive = not antiFlingActive
    toggleAntiFling(antiFlingActive)
    if antiFlingActive then
        AntiFlingBtn.Text             = "🛡️ ANTI-FLING: ON"
        AntiFlingBtn.BackgroundColor3 = T.Green
        if antiFlingStroke then antiFlingStroke.Color = T.Green end
    else
        AntiFlingBtn.Text             = "🛡️ ANTI-FLING: OFF"
        AntiFlingBtn.BackgroundColor3 = T.Panel
        if antiFlingStroke then antiFlingStroke.Color = T.Border end
    end
end)

StopBtn.MouseButton1Click:Connect(stopFling)

-- ─── Respawn Handler ─────────────────────────────────────────
-- If we die during a fling, auto-stop so we don't desync on respawn
LocalPlayer.CharacterAdded:Connect(function()
    if isFlinging then
        -- Don't call stopFling() here — character doesn't exist yet.
        isFlinging       = false
        isFlingSelActive = false
        isFlingAllActive = false
        currentTarget    = nil
        originalCFrame   = nil
        resetBtnVisuals()
        StatusLbl.Text   = "● Status: Idle (respawned)"
    end
end)

-- ─── Init ────────────────────────────────────────────────────
boostSimRadius()
refreshList()
