-- 基础服务定义
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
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
if not BG_ASSET then
    warn("[JX] 背景图解析失败，将使用默认背景")
end

-- ============================================================
-- 创建窗口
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

-- 底图兜底 + 圆角裁剪
task.spawn(function()
    if not BG_ASSET then return end

    local container = nil
    for i = 1, 40 do
        container = FindMainContainer()
        if container then break end
        task.wait(0.1)
    end
    if not container then return end
    if container:FindFirstChild("JX_Background") then return end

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
            if desc.ZIndex < 1 then desc.ZIndex = 1 end
        end
    end
end)

-------------------------------------------------------------------------
-- Tab: 功能
-------------------------------------------------------------------------
local Tab_Function = Window:Tab({
    ["Locked"] = false,
    ["Title"] = " 功能",
})

-- ============================================================
-- 黑暗欺骗：碎片 / 祭坛 / 传送门
-- ============================================================
do
    local DarkState = {
        AutoShard = false,
        Token = 0,
        CachedAltarCF = nil,
        CachedPortalCF = nil,
        TpLockId = 0,
        TpLockUntil = 0,
        TpInitialChar = nil,
    }

    local SHARD_IN = { "shard", "crystal", "fragment" }
    local SHARD_OUT = {
        "ring", "speed", "stun", "orb", "shop", "store", "vendor",
        "altar", "portal", "exit", "door", "gate",
        "速度", "眩晕", "戒指", "传送门"
    }

    local function IsInPlayerCharacter(obj)
        local char = LocalPlayer.Character
        if not char then return false end
        return obj == char or obj:IsDescendantOf(char)
    end

    local function IsOtherPlayerCharacter(obj)
        return Players:GetPlayerFromCharacter(obj) ~= nil
    end

    local function GetRoot()
        local char = LocalPlayer.Character
        return char and char:FindFirstChild("HumanoidRootPart")
    end

    local function GetTargetPos(obj)
        if not obj or not obj.Parent then return nil end
        if obj:IsA("BasePart") then
            return obj.Position
        elseif obj:IsA("Model") then
            if obj.PrimaryPart then return obj.PrimaryPart.Position end
            local ok, cf = pcall(function() return obj:GetPivot() end)
            if ok and cf then return cf.Position end
            local part = obj:FindFirstChildWhichIsA("BasePart", true)
            if part then return part.Position end
        end
        return nil
    end

    local function GetTargetCFrame(obj)
        if not obj or not obj.Parent then return nil end
        if obj:IsA("BasePart") then
            return obj.CFrame
        elseif obj:IsA("Model") then
            if obj.PrimaryPart then return obj.PrimaryPart.CFrame end
            local ok, cf = pcall(function() return obj:GetPivot() end)
            if ok and cf then return cf end
            local part = obj:FindFirstChildWhichIsA("BasePart", true)
            if part then return part.CFrame end
        end
        return nil
    end

    local function GetAllNameText(obj)
        local names = {}
        local cur = obj
        for _ = 1, 8 do
            if not cur then break end
            if cur.Name and cur.Name ~= "" then
                table.insert(names, string.lower(cur.Name))
            end
            cur = cur.Parent
        end
        if obj:IsA("Model") or obj:IsA("Folder") then
            for _, d in ipairs(obj:GetDescendants()) do
                if (d:IsA("BasePart") or d:IsA("StringValue") or d:IsA("TextLabel")) and d.Name ~= "" then
                    table.insert(names, string.lower(d.Name))
                end
            end
        end
        return table.concat(names, " ")
    end

    local function GetPromptText(obj)
        local texts = {}
        local list = obj:IsA("ProximityPrompt") and { obj } or obj:GetDescendants()
        for _, d in ipairs(list) do
            if d:IsA("ProximityPrompt") then
                table.insert(texts, string.lower((d.ActionText or "") .. " " .. (d.ObjectText or "")))
            end
        end
        return table.concat(texts, " ")
    end

    local function MatchNames(obj, includeList, excludeList)
        local text = GetAllNameText(obj)
        for _, ex in ipairs(excludeList) do
            if string.find(text, string.lower(ex), 1, true) then return false end
        end
        for _, inc in ipairs(includeList) do
            if string.find(text, string.lower(inc), 1, true) then return true end
        end
        return false
    end

    -- 交互触发：触碰 + ProximityPrompt
    local function TriggerInteractions(container, root)
        if not container or not root then return end
        local parts = {}
        if container:IsA("BasePart") then
            table.insert(parts, container)
        else
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("BasePart") then table.insert(parts, d) end
            end
        end

        if type(firetouchinterest) == "function" then
            for _, p in ipairs(parts) do
                pcall(function() firetouchinterest(root, p, true) end)
                pcall(function() firetouchinterest(root, p, false) end)
                pcall(function() firetouchinterest(root, p, 0) end)
                pcall(function() firetouchinterest(root, p, 1) end)
            end
        end

        if type(fireproximityprompt) == "function" then
            local list = container:IsA("ProximityPrompt") and { container } or container:GetDescendants()
            for _, d in ipairs(list) do
                if d:IsA("ProximityPrompt") then
                    pcall(function() fireproximityprompt(d) end)
                end
            end
        end
    end

    -- 连续锁定传送
    local function TeleportWithLock(targetCF, targetObj, lockSeconds)
        if not targetCF then return false end

        local initialChar = LocalPlayer.Character
        DarkState.TpInitialChar = initialChar
        DarkState.TpLockId = DarkState.TpLockId + 1
        local lockId = DarkState.TpLockId
        DarkState.TpLockUntil = os.clock() + (lockSeconds or 1.0)

        task.spawn(function()
            while DarkState.TpLockId == lockId and os.clock() < DarkState.TpLockUntil do
                if LocalPlayer.Character ~= initialChar then
                    break
                end

                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    pcall(function()
                        root.Anchored = false
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.Velocity = Vector3.zero
                        root.RotVelocity = Vector3.zero
                        root.CFrame = targetCF
                    end)
                    if targetObj and targetObj.Parent then
                        TriggerInteractions(targetObj, root)
                    end
                end
                RunService.Heartbeat:Wait()
            end

            if LocalPlayer.Character == initialChar then
                local root = GetRoot()
                if root then
                    pcall(function()
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.Velocity = Vector3.zero
                        root.CFrame = targetCF
                    end)
                end
            end
        end)

        return true
    end

    local function IsPosBlocked(pos, ignoreObj)
        local ignoreList = {}
        if LocalPlayer.Character then
            table.insert(ignoreList, LocalPlayer.Character)
        end
        if ignoreObj then
            table.insert(ignoreList, ignoreObj)
        end

        local params = OverlapParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = ignoreList

        local parts = Workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(3, 5, 3), params)
        for _, p in ipairs(parts) do
            if p and p:IsA("BasePart") and p.CanCollide and p.Transparency < 0.95 then
                return true
            end
        end
        return false
    end

    -- 祭坛查找
    local ALTAR_BAD = {
        "shard", "crystal", "fragment", "speed", "stun", "orb", "shop", "store", "vendor",
        "monkey", "girl", "duck", "rabbit", "chicken", "pig", "bear", "demon", "monster", "enemy", "projectile",
        "碎片", "水晶", "速度", "眩晕", "商店", "猴子", "女孩", "鸭子", "兔子", "鸡", "猪", "熊", "恶魔", "怪物"
    }

    local function ScoreAltar(obj)
        if IsInPlayerCharacter(obj) or IsOtherPlayerCharacter(obj) then return -1 end
        if not (obj:IsA("BasePart") or obj:IsA("Model")) then return -1 end

        local text = GetAllNameText(obj)
        local prompt = GetPromptText(obj)
        local combined = text .. " " .. prompt

        for _, bad in ipairs(ALTAR_BAD) do
            if string.find(combined, bad, 1, true) then return -1 end
        end

        local hasAltar = string.find(combined, "altar", 1, true)
            or string.find(combined, "祭坛", 1, true)
            or string.find(combined, "returnring", 1, true)
            or string.find(combined, "return_ring", 1, true)
            or string.find(combined, "teleportring", 1, true)
            or string.find(combined, "ring", 1, true)
            or string.find(combined, "shrine", 1, true)
            or string.find(combined, "pedestal", 1, true)
            or string.find(combined, "环", 1, true)

        local hasSafe = string.find(combined, "safe", 1, true)
            or string.find(combined, "安全", 1, true)
            or string.find(combined, "return", 1, true)
            or string.find(combined, "返回", 1, true)
            or string.find(combined, "checkpoint", 1, true)
            or string.find(combined, "elevator", 1, true)
            or string.find(combined, "电梯", 1, true)
            or string.find(combined, "spawn", 1, true)
            or string.find(combined, "出生", 1, true)
            or string.find(combined, "center", 1, true)
            or string.find(combined, "中心", 1, true)
            or string.find(combined, "home", 1, true)

        if not hasAltar and not hasSafe then return -1 end

        local wallish = string.find(combined, "wall", 1, true)
            or string.find(combined, "墙", 1, true)
            or string.find(combined, "glass", 1, true)
            or string.find(combined, "barrier", 1, true)
        if wallish and not string.find(combined, "altar", 1, true)
            and not string.find(combined, "ring", 1, true) then
            return -1
        end

        local score = 0
        if string.find(combined, "altar", 1, true) or string.find(combined, "祭坛", 1, true) then score = score + 100 end
        if string.find(combined, "returnring", 1, true)
            or string.find(combined, "teleportring", 1, true)
            or string.find(combined, "ring", 1, true)
            or string.find(combined, "环", 1, true) then
            score = score + 80
        end
        if string.find(prompt, "return", 1, true)
            or string.find(prompt, "altar", 1, true)
            or string.find(prompt, "祭坛", 1, true)
            or string.find(prompt, "返回", 1, true) then
            score = score + 70
        end
        if string.find(combined, "checkpoint", 1, true)
            or string.find(combined, "safe", 1, true)
            or string.find(combined, "安全", 1, true) then
            score = score + 50
        end
        if string.find(combined, "elevator", 1, true) or string.find(combined, "电梯", 1, true) then
            score = score + 30
        end

        return score
    end

    -- 祭坛扫描节流缓存
    local LastAltarScan = 0
    local CachedAltarObj = nil

    local function FindBestAltar(force)
        local now = os.clock()
        if not force and now - LastAltarScan < 1.0 and CachedAltarObj and CachedAltarObj.Parent then
            return CachedAltarObj
        end
        LastAltarScan = now

        local root = GetRoot()
        local origin = root and root.Position or Vector3.zero
        local bestObj, bestScore, bestDist = nil, 0, math.huge

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Model") then
                local score = ScoreAltar(obj)
                if score > 0 then
                    local pos = GetTargetPos(obj)
                    if pos then
                        local d = (pos - origin).Magnitude
                        if score > bestScore or (score == bestScore and d < bestDist) then
                            bestScore = score
                            bestDist = d
                            bestObj = obj
                        end
                    end
                end
            end
        end
        CachedAltarObj = bestObj
        return bestObj
    end

    -- 传送门查找
    local PORTAL_BAD = {
        "shard", "crystal", "fragment", "orb", "shop", "stun", "speed",
        "monkey", "girl", "duck", "rabbit", "chicken", "pig", "bear", "demon", "monster", "enemy",
        "碎片", "水晶", "速度", "眩晕", "商店", "猴子", "女孩", "鸭子", "兔子", "鸡", "猪", "熊", "恶魔", "怪物"
    }

    local function ScorePortal(obj)
        if IsInPlayerCharacter(obj) or IsOtherPlayerCharacter(obj) then return -1 end
        if not (obj:IsA("BasePart") or obj:IsA("Model")) then return -1 end

        local text = GetAllNameText(obj)
        local prompt = GetPromptText(obj)
        local combined = text .. " " .. prompt

        for _, bad in ipairs(PORTAL_BAD) do
            if string.find(combined, bad, 1, true) then return -1 end
        end

        local hasPortal = string.find(combined, "portal", 1, true)
            or string.find(combined, "exit", 1, true)
            or string.find(combined, "escape", 1, true)
            or string.find(combined, "finish", 1, true)
            or string.find(combined, "goal", 1, true)
            or string.find(combined, "enddoor", 1, true)
            or string.find(combined, "end_door", 1, true)
            or string.find(combined, "exitdoor", 1, true)
            or string.find(combined, "teleport", 1, true)
            or string.find(combined, "next", 1, true)
            or string.find(combined, "传送门", 1, true)
            or string.find(combined, "出口", 1, true)
            or string.find(combined, "终点", 1, true)
            or string.find(combined, "逃生", 1, true)
            or string.find(combined, "撤离", 1, true)

        local hasDoor = string.find(combined, "door", 1, true)
            or string.find(combined, "gate", 1, true)
            or string.find(combined, "门", 1, true)

        local hasPrompt = string.find(prompt, "enter", 1, true)
            or string.find(prompt, "exit", 1, true)
            or string.find(prompt, "escape", 1, true)
            or string.find(prompt, "leave", 1, true)
            or string.find(prompt, "finish", 1, true)
            or string.find(prompt, "teleport", 1, true)
            or string.find(prompt, "next", 1, true)
            or string.find(prompt, "进入", 1, true)
            or string.find(prompt, "离开", 1, true)
            or string.find(prompt, "出口", 1, true)

        if not hasPortal and not hasDoor and not hasPrompt then return -1 end

        local score = 0
        if string.find(combined, "portal", 1, true) or string.find(combined, "传送门", 1, true) then score = score + 120 end
        if string.find(combined, "exit", 1, true)
            or string.find(combined, "escape", 1, true)
            or string.find(combined, "finish", 1, true)
            or string.find(combined, "goal", 1, true)
            or string.find(combined, "出口", 1, true)
            or string.find(combined, "终点", 1, true)
            or string.find(combined, "逃生", 1, true) then
            score = score + 100
        end
        if string.find(combined, "enddoor", 1, true)
            or string.find(combined, "exitdoor", 1, true)
            or string.find(combined, "end_door", 1, true) then
            score = score + 110
        end
        if hasPrompt then score = score + 90 end
        if string        if string.find(combined, "door", 1, true)
            or string.find(combined, "gate", 1, true)
            or string.find(combined, "门", 1, true) then
            score = score + 30
        end
        return score
    end

    -- 传送门扫描节流缓存
    local LastPortalScan = 0
    local CachedPortalObj = nil

    local function FindBestPortal(force)
        local now = os.clock()
        if not force and now - LastPortalScan < 1.0 and CachedPortalObj and CachedPortalObj.Parent then
            return CachedPortalObj
        end
        LastPortalScan = now

        local root = GetRoot()
        local origin = root and root.Position or Vector3.zero
        local bestObj, bestScore, bestDist = nil, 0, math.huge

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Model") then
                local score = ScorePortal(obj)
                if score > 0 then
                    local pos = GetTargetPos(obj)
                    if pos then
                        local d = (pos - origin).Magnitude
                        if score > bestScore or (score == bestScore and d < bestDist) then
                            bestScore = score
                            bestDist = d
                            bestObj = obj
                        end
                    end
                end
            end
        end
        CachedPortalObj = bestObj
        return bestObj
    end

    -- 祭坛落点：优先站在玩家当前这一侧、面朝祭坛
    local function BuildAltarCF(altar)
        local cf = GetTargetCFrame(altar)
        if not cf then return nil end

        local pos = cf.Position
        local dir = nil
        local root = GetRoot()
        if root then
            dir = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
            if dir.Magnitude > 0.01 then
                dir = dir.Unit
            else
                dir = nil
            end
        end
        if not dir then
            local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
            if look.Magnitude > 0.01 then
                dir = look.Unit
            else
                dir = Vector3.new(0, 0, 1)
            end
        end

        local candidates = {
            pos + dir * 4 + Vector3.new(0, 3, 0),
            pos + dir * 6 + Vector3.new(0, 3, 0),
            pos - dir * 4 + Vector3.new(0, 3, 0),
            pos + Vector3.new(0, 4, 0),
        }

        local chosen = candidates[1]
        for _, c in ipairs(candidates) do
            if not IsPosBlocked(c, altar) then
                chosen = c
                break
            end
        end

        local faceTarget = Vector3.new(pos.X, chosen.Y, pos.Z)
        return CFrame.lookAt(chosen, faceTarget)
    end

    local ShardCache = {}
    local LastCacheTime = 0

    local function RefreshShardCache()
        local now = os.clock()
        if now - LastCacheTime < 1.5 and #ShardCache > 0 then return end
        LastCacheTime = now
        ShardCache = {}

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Model") then
                if not IsInPlayerCharacter(obj) then
                    if MatchNames(obj, SHARD_IN, SHARD_OUT) then
                        local pos = GetTargetPos(obj)
                        if pos then
                            table.insert(ShardCache, { obj = obj, pos = pos })
                        end
                    end
                end
            end
        end
    end

    -- 后台缓存祭坛/传送门位置（3 秒一次，降低开销）
    task.spawn(function()
        while true do
            task.wait(3.0)
            local altar = FindBestAltar(true)
            if altar then
                local cf = BuildAltarCF(altar)
                if cf then
                    DarkState.CachedAltarCF = cf
                end
            end

            local portal = FindBestPortal(true)
            if portal then
                local cf = GetTargetCFrame(portal)
                if cf then
                    DarkState.CachedPortalCF = CFrame.new(cf.Position + Vector3.new(0, 3, 0))
                end
            end
        end
    end)

    -- 1. 自动收集碎片（极速版）
    Tab_Function:Toggle({
        ["Title"] = "自动收集碎片",
        ["Desc"] = "极速瞬移收水晶",
        ["Callback"] = function(Enabled)
            DarkState.AutoShard = Enabled
            DarkState.Token = DarkState.Token + 1
            local myToken = DarkState.Token
            if not Enabled then return end

            task.spawn(function()
                while DarkState.AutoShard and DarkState.Token == myToken do
                    local root = GetRoot()
                    if not root then
                        task.wait(0.05)
                    else
                        -- 每轮强制刷新缓存，确保新碎片能立刻收到
                        LastCacheTime = 0
                        RefreshShardCache()

                        if #ShardCache == 0 then
                            task.wait(0.05)
                        else
                            -- 一轮内把所有碎片全部传送触碰完，不做等待
                            for i = #ShardCache, 1, -1 do
                                local item = ShardCache[i]
                                local obj = item.obj
                                if obj and obj.Parent then
                                    local pos = GetTargetPos(obj)
                                    if pos then
                                        pcall(function()
                                            root.AssemblyLinearVelocity = Vector3.zero
                                            root.Velocity = Vector3.zero
                                            root.CFrame = CFrame.new(pos)
                                        end)
                                        TriggerInteractions(obj, root)
                                    end
                                end
                                table.remove(ShardCache, i)
                            end
                            -- 下一轮几乎立即开始，只让出一帧避免卡死
                            RunService.Heartbeat:Wait()
                        end
                    end
                end
            end)
        end
    })

    -- 2. 传送到祭坛正后方
    Tab_Function:Button({
        ["Title"] = "传送到祭坛正后方",
        ["Desc"] = "连续锁定位置",
        ["Callback"] = function()
            local altar = FindBestAltar(true)
            local targetCF = nil

            if altar then
                targetCF = BuildAltarCF(altar)
            end

            if not targetCF and DarkState.CachedAltarCF then
                targetCF = DarkState.CachedAltarCF
                altar = nil
            end

            if targetCF then
                TeleportWithLock(targetCF, altar, 1.0)
            else
                warn("[JX] 未找到祭坛，且无缓存坐标")
            end
        end
    })

    -- 3. 传送到传送门
    Tab_Function:Button({
        ["Title"] = "传送到传送门",
        ["Desc"] = "锁定传送门位置",
        ["Callback"] = function()
            local portal = FindBestPortal(true)
            local targetCF = nil

            if portal then
                local cf = GetTargetCFrame(portal)
                if cf then
                    targetCF = CFrame.new(cf.Position + Vector3.new(0, 3, 0))
                end
            end

            if not targetCF and DarkState.CachedPortalCF then
                targetCF = DarkState.CachedPortalCF
                portal = nil
            end

            if targetCF then
                TeleportWithLock(targetCF, portal, 1.0)
            else
                warn("[JX] 未找到传送门，且无缓存坐标")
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
