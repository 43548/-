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
warn("[JX] BG_ASSET =", tostring(BG_ASSET))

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
-- 黑暗欺骗：碎片 / 祭坛 / 传送门 / 怪物透视
-- ============================================================
do
    local DarkState = {
        AutoShard = false,
        Token = 0,
        CachedAltarCF = nil,
        CachedPortalCF = nil,
        TpLockId = 0,
        TpLockCF = nil,
        TpLockTarget = nil,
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
        for _ = 1, 5 do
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

    -- 连续锁定传送：对抗逃亡阶段每帧拉回/推动力
    local function TeleportWithLock(targetCF, targetObj, lockSeconds)
        if not targetCF then return false end

        local initialChar = LocalPlayer.Character
        DarkState.TpInitialChar = initialChar
        DarkState.TpLockId = DarkState.TpLockId + 1
        local lockId = DarkState.TpLockId
        DarkState.TpLockCF = targetCF
        DarkState.TpLockTarget = targetObj
        DarkState.TpLockUntil = os.clock() + (lockSeconds or 1.0)

        task.spawn(function()
            while DarkState.TpLockId == lockId and os.clock() < DarkState.TpLockUntil do
                -- 如果角色重生/切图，停止锁定，避免在新地图乱传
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

            -- 收尾再钉一次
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

    -- 位置是否被实体墙挡住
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

    -- ---------- 祭坛评分与查找 ----------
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

        -- 明确是墙时排除（除非名字带 altar/ring）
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

        local pos = GetTargetPos(obj)
        if pos and string.find(combined, "spawn", 1, true) then
            score = score + 10
        end
        return score
    end

    local function FindBestAltar()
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
        return bestObj
    end

    -- ---------- 传送门评分与查找 ----------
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
        if string.find(combined, "door", 1, true)
            or string.find(combined, "gate", 1, true)
            or string.find(combined, "门", 1, true) then
            score = score + 30
        end
        return score
    end

    local function FindBestPortal()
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
        return bestObj
    end

    -- 计算祭坛正后方一格
    local function BuildAltarCF(altar)
        local cf = GetTargetCFrame(altar)
        if not cf then return nil end

        local pos = cf.Position
        local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
        if look.Magnitude < 0.01 then
            local root = GetRoot()
            if root then
                look = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
            end
        end
        if look.Magnitude < 0.01 then
            look = Vector3.new(0, 0, 1)
        end
        look = look.Unit

        local candidates = {
            pos - look * 4 + Vector3.new(0, 3, 0),
            pos - look * 6 + Vector3.new(0, 3, 0),
            pos + look * 4 + Vector3.new(0, 3, 0),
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

    -- 碎片缓存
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

    -- 后台缓存祭坛/传送门位置，逃亡阶段即使被改名也能兜底
    task.spawn(function()
        while true do
            task.wait(1.0)
            local altar = FindBestAltar()
            if altar then
                local cf = BuildAltarCF(altar)
                if cf then
                    DarkState.CachedAltarCF = cf
                end
            end
            local portal = FindBestPortal()
            if portal then
                local cf = GetTargetCFrame(portal)
                if cf then
                    DarkState.CachedPortalCF = CFrame.new(cf.Position + Vector3.new(0, 3, 0))
                end
            end
        end
    end)

    -- 1. 自动收集碎片
    Tab_Function:Toggle({
        ["Title"] = "自动收集碎片（黑暗欺骗）",
        ["Desc"] = "玩家瞬移到水晶位置并触发触碰",
        ["Callback"] = function(Enabled)
            DarkState.AutoShard = Enabled
            DarkState.Token = DarkState.Token + 1
            local myToken = DarkState.Token
            if not Enabled then return end

            task.spawn(function()
                RefreshShardCache()
                while DarkState.AutoShard and DarkState.Token == myToken do
                    local root = GetRoot()
                    if not root then
                        task.wait(0.15)
                    else
                        local origin = root.Position
                        local bestIndex, bestDist = nil, math.huge
                        for i = #ShardCache, 1, -1 do
                            local item = ShardCache[i]
                            local obj = item.obj
                            if not obj or not obj.Parent then
                                table.remove(ShardCache, i)
                            else
                                local pos = GetTargetPos(obj)
                                if pos then
                                    local d = (pos - origin).Magnitude
                                    if d < bestDist then
                                        bestDist = d
                                        bestIndex = i
                                    end
                                else
                                    table.remove(ShardCache, i)
                                end
                            end
                        end

                        if not bestIndex then
                            RefreshShardCache()
                            task.wait(0.12)
                        else
                            local item = ShardCache[bestIndex]
                            local pos = GetTargetPos(item.obj)
                            if pos then
                                pcall(function()
                                    root.AssemblyLinearVelocity = Vector3.zero
                                    root.Velocity = Vector3.zero
                                    root.CFrame = CFrame.new(pos)
                                end)
                                TriggerInteractions(item.obj, root)
                                table.remove(ShardCache, bestIndex)
                            else
                                table.remove(ShardCache, bestIndex)
                            end
                            RunService.Heartbeat:Wait()
                        end
                    end
                end
            end)
        end
    })

    -- 2. 传送到祭坛正后方一格（逃亡阶段锁定 + 触发交互）
    Tab_Function:Button({
        ["Title"] = "传送到祭坛正后方",
        ["Desc"] = "逃亡阶段也有效：连续锁定位置 + 自动触碰祭坛/返回环",
        ["Callback"] = function()
            local altar = FindBestAltar()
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

    -- 3. 传送到传送门（逃亡阶段锁定 + 触发门/交互）
    Tab_Function:Button({
        ["Title"] = "传送到传送门",
        ["Desc"] = "逃亡阶段也有效：锁定传送门位置并触发触碰/交互",
        ["Callback"] = function()
            local portal = FindBestPortal()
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

    -- 4. 怪物透视：8 类固定勾选
    local MonsterESP = {
        Enabled = false,
        Token = 0,
        Highlights = {},
        ScanInterval = 0.35,
        DebugPrint = false,
    }

    local MONSTERS = {
        { key = "monkey", label = "猴子", words = { "monkey", "murdermonkey", "murder_monkey", "chimp", "ape", "猴" } },
        { key = "girl", label = "小女孩", words = { "agatha", "littlegirl", "little_girl", "girl", "child", "kid", "小女孩", "女孩" } },
        { key = "duck", label = "鸭子", words = { "ducky", "dreadducky", "dread_ducky", "duck", "鸭" } },
        { key = "rabbit", label = "兔子", words = { "rabbit", "bunny", "hare", "兔" } },
        { key = "chicken", label = "鸡", words = { "chicken", "hen", "rooster", "鸡" } },
        { key = "pig", label = "猪", words = { "pig", "piggy", "boar", "猪" } },
        {
            key = "bear",
            label = "熊（熊妈妈/爆炸小熊）",
            words = {
                "bear", "mamabear", "mama_bear", "motherbear", "mother_bear",
                "babybear", "baby_bear", "cub", "bearcub", "explodebear", "bombbear",
                "explodingbear", "bomb", "explode", "explosion",
                "熊", "熊妈妈", "母熊", "大熊", "小熊", "爆炸熊", "爆炸"
            }
        },
        { key = "demon", label = "恶魔", words = { "demon", "devil", "malak", "evil", "nightmare", "boss", "恶魔", "魔王", "梦魇" } },
    }

    local SelectedMonsters = {}
    for _, m in ipairs(MONSTERS) do
        SelectedMonsters[m.key] = false
    end

    local function GetMonsterSearchNames(obj)
        local names = {}
        local cur = obj
        for _ = 1, 4 do
            if not cur then break end
            if cur.Name and cur.Name ~= "" then
                table.insert(names, string.lower(cur.Name))
            end
            cur = cur.Parent
        end
        if obj:IsA("Model") then
            for _, d in ipairs(obj:GetDescendants()) do
                if (d:IsA("BasePart") or d:IsA("StringValue") or d:IsA("ObjectValue")) and d.Name ~= "" then
                    table.insert(names, string.lower(d.Name))
                end
            end
        end
        return names
    end

    local function MatchesMonster(def, obj)
        local names = GetMonsterSearchNames(obj)
        for _, w in ipairs(def.words) do
            for _, n in ipairs(names) do
                if string.find(n, w, 1, true) then return true end
            end
        end
        return false
    end

    local function GetMatchedMonster(obj)
        for _, m in ipairs(MONSTERS) do
            if SelectedMonsters[m.key] and MatchesMonster(m, obj) then
                return m
            end
        end
        return nil
    end

    local function ClearMonsterHighlights()
        for inst, hl in pairs(MonsterESP.Highlights) do
            if hl and hl.Parent then
                pcall(function() hl:Destroy() end)
            end
        end
        MonsterESP.Highlights = {}
    end

    local function AddMonsterHighlight(inst)
        local exist = MonsterESP.Highlights[inst]
        if exist and exist.Parent then return end

        local hl = Instance.new("Highlight")
        hl.Name = "JX_MonsterESP"
        hl.FillColor = Color3.fromRGB(255, 40, 40)
        hl.OutlineColor = Color3.fromRGB(255, 0, 0)
        hl.FillTransparency = 0.55
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = inst
        hl.Parent = inst
        MonsterESP.Highlights[inst] = hl
    end

    local function ScanMonsters()
        for inst, hl in pairs(MonsterESP.Highlights) do
            if not inst or not inst.Parent or not hl or not hl.Parent then
                MonsterESP.Highlights[inst] = nil
            end
        end

        local anySelected = false
        for _, v in pairs(SelectedMonsters) do
            if v then anySelected = true break end
        end
        if not anySelected then
            ClearMonsterHighlights()
            return
        end

        local seen = {}
        local debugLines = {}
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if (obj:IsA("Model") or obj:IsA("BasePart"))
                and not IsInPlayerCharacter(obj)
                and not IsOtherPlayerCharacter(obj) then
                if not seen[obj] then
                    local matched = GetMatchedMonster(obj)
                    if matched then
                        seen[obj] = true
                        AddMonsterHighlight(obj)
                        if MonsterESP.DebugPrint then
                            table.insert(debugLines, matched.label .. " -> " .. obj.Name)
                        end
                    end
                end
            end
        end

        if MonsterESP.DebugPrint and #debugLines > 0 then
            print("[JX MonsterESP] " .. table.concat(debugLines, " | "))
        end
    end

    for _, m in ipairs(MONSTERS) do
        Tab_Function:Toggle({
            ["Title"] = "选择 " .. m.label,
            ["Desc"] = "勾选后随「开启怪物透视」红色高亮",
            ["Callback"] = function(Enabled)
                SelectedMonsters[m.key] = Enabled
                if MonsterESP.Enabled then
                    ScanMonsters()
                end
            end
        })
    end

    Tab_Function:Toggle({
        ["Title"] = "怪物透视调试输出",
        ["Desc"] = "打开后 F9 打印识别到的怪物模型名",
        ["Callback"] = function(Enabled)
            MonsterESP.DebugPrint = Enabled
        end
    })

    Tab_Function:Toggle({
        ["Title"] = "开启怪物透视（红色高亮）",
        ["Desc"] = "红色高亮已勾选的怪物类型",
        ["Callback"] = function(Enabled)
            MonsterESP.Enabled = Enabled
            MonsterESP.Token = MonsterESP.Token + 1
            local myToken = MonsterESP.Token

            if not Enabled then
                ClearMonsterHighlights()
                return
            end

            task.spawn(function()
                while MonsterESP.Enabled and MonsterESP.Token == myToken do
                    ScanMonsters()
                    task.wait(MonsterESP.ScanInterval)
                end
            end)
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
