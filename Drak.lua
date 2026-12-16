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
    ["Title"] = "JX脚本",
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
-- 黑暗欺骗三功能：自动碎片 / 传送到戒指 / 传送到传送门
-- 自动碎片已加速 + 直接传送到碎片坐标 + 戒指/传送门改为按钮
-- ============================================================
do
    local DarkState = {
        AutoShard = false,
        Token = 0,
        Cache = {},
        LastScan = -math.huge,
        LastEmptyScan = -math.huge,
    }

    -- ↓↓↓ 速度参数，按需微调
    local LOOP_WAIT  = 0.02   -- 每轮循环间隔，0 = 每帧（最快）
    local SCAN_EVERY = 0.35   -- 全量重扫 Workspace 的间隔
    local EMPTY_SCAN = 0.10   -- 缓存里没目标时的 rebuild 冷却
    local TP_OFFSET  = 0      -- 直接传送到碎片坐标，不再抬高
    -- ↑↑↑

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

    local function TeleportTo(obj, yOffset)
        local root = GetRoot()
        if not root or not obj then return false end
        local pos = GetTargetPos(obj)
        if not pos then return false end
        local ok = pcall(function()
            root.CFrame = CFrame.new(pos + Vector3.new(0, yOffset or 3, 0))
        end)
        return ok
    end

    -- 低频：全量扫描，把通过名称筛选的碎片缓存下来
    local function RebuildCache(includeList, excludeList)
        local list = {}
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if (obj:IsA("BasePart") or obj:IsA("Model"))
                and obj ~= LocalPlayer.Character
                and not obj:IsDescendantOf(LocalPlayer.Character)
                and MatchNames(obj, includeList, excludeList)
                and GetTargetPos(obj) then
                list[#list + 1] = obj
            end
        end
        DarkState.Cache = list
        local now = os.clock()
        DarkState.LastScan = now
        DarkState.LastEmptyScan = now
    end

    -- 高频：只在缓存里找最近，用平方距离省掉开方
    local function FindNearestShard()
        local root = GetRoot()
        if not root then return nil end
        local o = root.Position
        local ox, oy, oz = o.X, o.Y, o.Z
        local best, bestSq = nil, math.huge
        for i = 1, #DarkState.Cache do
            local obj = DarkState.Cache[i]
            if obj:IsDescendantOf(Workspace) then
                local p = GetTargetPos(obj)
                if p then
                    local dx, dy, dz = p.X - ox, p.Y - oy, p.Z - oz
                    local sq = dx*dx + dy*dy + dz*dz
                    if sq < bestSq then bestSq, best = sq, obj end
                end
            end
        end
        return best
    end

    -- 一次性功能（戒指 / 传送门）沿用原来的全量查找
    local function FindNearest(includeList, excludeList)
        local root = GetRoot()
        if not root then return nil end
        local origin = root.Position
        local best, bestDist = nil, math.huge
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if (obj:IsA("BasePart") or obj:IsA("Model"))
                and obj ~= LocalPlayer.Character
                and not obj:IsDescendantOf(LocalPlayer.Character)
                and MatchNames(obj, includeList, excludeList) then
                local pos = GetTargetPos(obj)
                if pos then
                    local d = (pos - origin).Magnitude
                    if d < bestDist then bestDist, best = d, obj end
                end
            end
        end
        return best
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

    -- 1. 自动收集最近的碎片（可开关循环，已加速）
    Tab_General:Toggle({
        ["Title"] = "自动收集碎片（黑暗欺骗）",
        ["Desc"] = "传送到最近碎片，排除速度球/眩晕球/戒指/传送门",
        ["Callback"] = function(Enabled)
            DarkState.AutoShard = Enabled
            DarkState.Token = DarkState.Token + 1
            local myToken = DarkState.Token
            if not Enabled then return end

            RebuildCache(SHARD_IN, SHARD_OUT)
            task.spawn(function()
                while DarkState.AutoShard and DarkState.Token == myToken do
                    if os.clock() - DarkState.LastScan >= SCAN_EVERY then
                        RebuildCache(SHARD_IN, SHARD_OUT)
                    end
                    local shard = FindNearestShard()
                    if shard then
                        TeleportTo(shard, TP_OFFSET)
                    elseif os.clock() - DarkState.LastEmptyScan >= EMPTY_SCAN then
                        RebuildCache(SHARD_IN, SHARD_OUT)
                    end
                    if LOOP_WAIT > 0 then
                        task.wait(LOOP_WAIT)
                    else
                        task.wait()
                    end
                end
            end)
        end
    })

    -- 2. 传送到戒指（按钮，点一下传一次）
    Tab_General:Button({
        ["Title"] = "传送到戒指",
        ["Desc"] = "点击传送到最近的戒指位置",
        ["Callback"] = function()
            local ring = FindNearest(RING_IN, RING_OUT)
            if ring then
                TeleportTo(ring, 3)
            else
                warn("[JX] 未找到戒指")
            end
        end
    })

    -- 3. 传送到传送门（按钮，点一下传一次）
    Tab_General:Button({
        ["Title"] = "传送到传送门",
        ["Desc"] = "点击传送到最近的传送门/出口位置",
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
