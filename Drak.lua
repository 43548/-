-- 基础服务定义
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer

local function GetCamera()
    return Workspace.CurrentCamera
end

-- 安全加载 UI 库
local UI_Library_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
local Library
do
    local ok, src = pcall(function()
        return game:HttpGet(UI_Library_URL)
    end)
    if not ok or type(src) ~= "string" or src == "" then
        warn("[JX] WindUI 下载失败，请检查网络或链接")
        return
    end
    local ok2, res = pcall(function()
        return loadstring(src)()
    end)
    if not ok2 or not res then
        warn("[JX] WindUI 加载失败: " .. tostring(res))
        return
    end
    Library = res
end

-- ============================================================
-- 背景图解析
-- ============================================================
local BG_URL = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/E7B068E4-0859-420F-A6B1-AF519C804C39.png"

local function ResolveBg(url)
    if not url or url == "" then return nil end
    if string.find(url, "rbxassetid://") or string.find(url, "rbxasset://") then
        return url
    end
    if string.find(url, "http") then
        local ok, body = pcall(function()
            return game:HttpGet(url)
        end)
        if ok and type(body) == "string" and #body > 0 then
            local name = "jx_bg.png"
            local wrote = pcall(function()
                writefile(name, body)
            end)
            if wrote then
                local ok2, asset = pcall(function()
                    return getcustomasset(name)
                end)
                if ok2 and asset then
                    return asset
                end
            end
        end
    end
    return nil
end

local BG_ASSET = ResolveBg(BG_URL)
warn("[JX] BG_ASSET =", tostring(BG_ASSET))

-- ============================================================
-- 创建窗口（Background + 原生 User 信息）
-- ============================================================
local Window = Library:CreateWindow({
    ["Folder"] = "MyTestHub",
    ["Title"] = "黑暗欺骗",
    ["Author"] = "作者：无解",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
    ["Background"] = BG_ASSET,
    BackgroundImageTransparency = 0.25,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
            local player = game.Players.LocalPlayer
            print("用户名: " .. player.Name)
            print("显示名: " .. player.DisplayName)
            print("用户ID: " .. player.UserId)
        end
    }
})

local function FindMainContainer()
    local container = nil
    if Window and Window.UIElements then
        container = Window.UIElements.Main or Window.UIElements.MainContainer
    end
    if not container then
        local root = game:GetService("CoreGui")
        local folder = root:FindFirstChild("MyTestHub") or root
        for _, v in ipairs(folder:GetDescendants()) do
            if v:IsA("Frame") and (v.Name == "Main" or v.Name == "MainFrame" or v.Name == "Window") then
                container = v
                break
            end
        end
    end
    return container
end

-- ============================================================
-- 底图手动兜底：轮询容器，插入最底层并圆角裁剪
-- ============================================================
task.spawn(function()
    if not BG_ASSET then
        warn("[JX] BG_ASSET 为 nil，底图未插入")
        return
    end

    local container = nil
    for i = 1, 40 do
        container = FindMainContainer()
        if container then break end
        task.wait(0.1)
    end
    if not container then
        warn("[JX] 找不到窗口容器，底图未插入")
        return
    end

    if container:FindFirstChild("JX_Background") then
        return
    end

    local bg = Instance.new("ImageLabel")
    bg.Name = "JX_Background"
    bg.Image = BG_ASSET
    bg.BackgroundTransparency = 1
    bg.ImageTransparency = 0
    bg.Size = UDim2.fromScale(1, 1)
    bg.Position = UDim2.fromScale(0, 0)
    bg.ZIndex = 0
    bg.ScaleType = Enum.ScaleType.Crop
    bg.ClipsDescendants = true
    bg.Parent = container

    local bgCorner = Instance.new("UICorner")
    local mainCorner = container:FindFirstChildOfClass("UICorner")
    bgCorner.CornerRadius = mainCorner and mainCorner.CornerRadius or UDim.new(0, 10)
    bgCorner.Parent = bg

    for _, desc in ipairs(container:GetDescendants()) do
        if desc ~= bg and desc:IsA("GuiObject") then
            if desc.ZIndex < 1 then
                desc.ZIndex = 1
            end
            if desc:IsA("Frame") or desc:IsA("CanvasGroup") then
                local s = desc.AbsoluteSize
                local m = container.AbsoluteSize
                if m.X > 0 and m.Y > 0 and s.X > m.X * 0.35 and s.Y > m.Y * 0.35 then
                    if desc.BackgroundTransparency < 0.2 then
                        desc.BackgroundTransparency = 0.25
                    end
                end
            end
        end
    end
end)

local function ToNumber(Value, Default)
    local n = tonumber(Value)
    if type(Value) == "number" then
        return Value
    elseif type(Value) == "table" then
        local v = Value.Value or Value[1]
        if type(v) == "number" then
            return v
        elseif type(v) == "string" and tonumber(v) then
            return tonumber(v)
        end
    elseif n then
        return n
    end
    return Default
end

local function GetHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function CopyText(text)
    local fn = setclipboard or toclipboard
    if fn then
        pcall(fn, text)
    end
end

-------------------------------------------------------------------------
-- Tab: 功能
-------------------------------------------------------------------------
local Tab_Function = Window:Tab({
    ["Locked"] = false,
    ["Title"] = " 功能",
})

-- ============================================================
-- 黑暗欺骗三功能：极速碎片 / 传送到戒指 / 传送到传送门
-- ============================================================
do
    local DarkState = {
        AutoShard = false,
        Token = 0,
    }

    local function GetRoot()
        local char = LocalPlayer.Character
        return char and char:FindFirstChild("HumanoidRootPart")
    end

    local function GetTargetPos(part)
        if part:IsA("BasePart") then
            return part.Position
        elseif part:IsA("Model") then
            if part.PrimaryPart then return part.PrimaryPart.Position end
            local ok, cf = pcall(function() return part:GetPivot() end)
            if ok and cf then return cf.Position end
        end
        return nil
    end

    local function MatchNames(part, includeList, excludeList)
        local names = {
            string.lower(part.Name or ""),
            string.lower(part.Parent and part.Parent.Name or ""),
            string.lower(part.Parent and part.Parent.Parent and part.Parent.Parent.Name or ""),
        }
        for _, n in ipairs(names) do
            for _, ex in ipairs(excludeList) do
                if string.find(n, ex, 1, true) then return false end
            end
        end
        for _, n in ipairs(names) do
            for _, inc in ipairs(includeList) do
                if string.find(n, inc, 1, true) then return true end
            end
        end
        return false
    end

    local function FindAll(includeList, excludeList)
        local root = GetRoot()
        if not root then return {} end
        local origin = root.Position
        local list = {}

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Model") then
                if obj ~= LocalPlayer.Character and not obj:IsDescendantOf(LocalPlayer.Character) then
                    if MatchNames(obj, includeList, excludeList) then
                        local pos = GetTargetPos(obj)
                        if pos then
                            table.insert(list, {
                                obj = obj,
                                pos = pos,
                                dist = (pos - origin).Magnitude
                            })
                        end
                    end
                end
            end
        end
        table.sort(list, function(a, b) return a.dist < b.dist end)
        return list
    end

    local function FindNearest(includeList, excludeList)
        local list = FindAll(includeList, excludeList)
        return list[1] and list[1].obj or nil
    end

    local function TeleportTo(obj, yOffset)
        local root = GetRoot()
        if not root or not obj then return false end
        local pos = GetTargetPos(obj)
        if not pos then return false end
        local target = pos + Vector3.new(0, yOffset or 2.5, 0)
        local ok = pcall(function()
            root.CFrame = CFrame.new(target)
        end)
        return ok
    end

    local SHARD_IN = { "shard", "crystal", "fragment" }
    local SHARD_OUT = {
        "ring", "speed", "stun", "orb", "shop", "store", "vendor",
        "altar", "portal", "exit", "door", "gate",
        "速度", "眩晕", "戒指", "传送门"
    }

    local RING_IN = { "ring", "returnring", "teleportring" }
    local RING_OUT = { "shard", "speed", "stun", "orb", "shop", "portal", "exit", "door" }

    local PORTAL_IN = { "portal", "exit", "finish", "teleport", "door", "gate", "enddoor" }
    local PORTAL_OUT = { "shard", "ring", "orb", "shop", "stun", "speed" }

    -- 1. 自动收集碎片（极速连传：吃一个立刻跳下一个）
    Tab_Function:Toggle({
        ["Title"] = "自动收集碎片",
        ["Desc"] = "吃碎片",
        ["Callback"] = function(Enabled)
            DarkState.AutoShard = Enabled
            DarkState.Token = DarkState.Token + 1
            local myToken = DarkState.Token
            if not Enabled then return end

            task.spawn(function()
                local lastTarget = nil
                local lastPos = nil
                local stuckCount = 0

                while DarkState.AutoShard and DarkState.Token == myToken do
                    local shards = FindAll(SHARD_IN, SHARD_OUT)
                    if #shards == 0 then
                        task.wait(0.1)
                    else
                        local nextShard = shards[1]

                        -- 如果同一个目标连续没消失，加大偏移或跳过，防止原地卡死
                        if lastTarget == nextShard.obj and lastPos then
                            if (nextShard.pos - lastPos).Magnitude < 0.5 then
                                stuckCount = stuckCount + 1
                            else
                                stuckCount = 0
                            end
                        else
                            stuckCount = 0
                        end

                        if stuckCount >= 3 and #shards > 1 then
                            nextShard = shards[2]
                            stuckCount = 0
                        end

                        TeleportTo(nextShard.obj, 2.2)
                        lastTarget = nextShard.obj
                        lastPos = nextShard.pos

                        -- 极短冷却，几乎无缝切下一个
                        task.wait(0.02)
                    end
                end
            end)
        end
    })

    -- 2. 传送到戒指（按钮，点一次传一次）
    Tab_Function:Button({
        ["Title"] = "传送到戒指",
        ["Desc"] = "点击立即传送到最近的戒指",
        ["Callback"] = function()
            local ring = FindNearest(RING_IN, RING_OUT)
            if ring then
                TeleportTo(ring, 3)
            else
                warn("[JX] 未找到戒指")
            end
        end
    })

    -- 3. 传送到传送门（按钮，点一次传一次）
    Tab_Function:Button({
        ["Title"] = "传送到传送门",
        ["Desc"] = "点击立即传送到最近的传送门/出口",
        ["Callback"] = function()
            local portal = FindNearest(PORTAL_IN, PORTAL_OUT)
            if portal then
                TeleportTo(portal, 3)
            else
                warn("[JX] 未找到传送门")
            end
        end
    })
end

-- 蓝色边框
task.spawn(function()
    for i = 1, 30 do
        task.wait(0.1)
        local main = FindMainContainer()
        if main then
            local stroke = Instance.new("UIStroke")
            stroke.Name = "JX_BlueBorder"
            stroke.Color = Color3.fromRGB(0, 170, 255)
            stroke.Thickness = 1.5
            stroke.Parent = main
            break
        end
    end
end)
