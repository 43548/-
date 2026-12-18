-- 基础服务定义
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

-- 底图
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
-- Tab: 功能（仅保留功能页）
-------------------------------------------------------------------------
local Tab_Function = Window:Tab({
    ["Locked"] = false,
    ["Title"] = " 功能",
})

do
    local DarkState = {
        AutoShard = false,
        Token = 0,
    }

    local SHARD_IN = { "shard", "crystal", "fragment" }
    local SHARD_OUT = {
        "ring", "speed", "stun", "orb", "shop", "store", "vendor",
        "altar", "portal", "exit", "door", "gate",
        "速度", "眩晕", "戒指", "传送门"
    }

    local PORTAL_IN = { "portal", "exit", "finish", "teleport", "enddoor" }
    local PORTAL_OUT = { "shard", "ring", "orb", "shop", "stun", "speed" }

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
            if obj.PrimaryPart then
                return obj.PrimaryPart.CFrame
            end
            local ok, cf = pcall(function() return obj:GetPivot() end)
            if ok and cf then return cf end
            local part = obj:FindFirstChildWhichIsA("BasePart", true)
            if part then return part.CFrame end
        end
        return nil
    end

    local function MatchNames(obj, includeList, excludeList)
        local names = {
            string.lower(obj.Name or ""),
            string.lower(obj.Parent and obj.Parent.Name or ""),
            string.lower(obj.Parent and obj.Parent.Parent and obj.Parent.Parent.Name or ""),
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

    local function IsInPlayerCharacter(obj)
        local char = LocalPlayer.Character
        if not char then return false end
        return obj == char or obj:IsDescendantOf(char)
    end

    local function FindNearest(includeList, excludeList, minDist)
        local root = GetRoot()
        if not root then return nil end
        local origin = root.Position
        local best, bestDist = nil, math.huge
        local minD = minDist or 0

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Model") then
                if not IsInPlayerCharacter(obj) then
                    if MatchNames(obj, includeList, excludeList) then
                        local pos = GetTargetPos(obj)
                        if pos then
                            local d = (pos - origin).Magnitude
                            if d >= minD and d < bestDist then
                                bestDist = d
                                best = obj
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    -- 专门寻找祭坛 / 戒指（优先 altar，排除电梯墙等干扰）
    local function FindAltar()
        local root = GetRoot()
        if not root then return nil end
        local origin = root.Position
        local candidates = {}

        local ALTAR_EXCLUDE = {
            "shard", "crystal", "fragment",
            "speed", "stun", "orb", "shop", "store", "vendor",
            "portal", "exit", "door", "gate",
            "wall", "elevator", "elev", "trigger", "prompt", "button",
            "速度", "眩晕", "碎片", "水晶", "传送门"
        }

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if (obj:IsA("BasePart") or obj:IsA("Model")) and not IsInPlayerCharacter(obj) then
                local n = string.lower(obj.Name or "")
                local pn = string.lower(obj.Parent and obj.Parent.Name or "")
                local excluded = false
                for _, ex in ipairs(ALTAR_EXCLUDE) do
                    if string.find(n, ex, 1, true) or string.find(pn, ex, 1, true) then
                        excluded = true
                        break
                    end
                end

                if not excluded then
                    local pos = GetTargetPos(obj)
                    if pos then
                        local d = (pos - origin).Magnitude
                        if string.find(n, "altar", 1, true) or string.find(pn, "altar", 1, true) then
                            table.insert(candidates, { obj = obj, dist = d, priority = 1 })
                        elseif string.find(n, "returnring", 1, true) or string.find(n, "teleportring", 1, true) then
                            table.insert(candidates, { obj = obj, dist = d, priority = 2 })
                        elseif string.find(n, "ring", 1, true) then
                            table.insert(candidates, { obj = obj, dist = d, priority = 3 })
                        end
                    end
                end
            end
        end

        table.sort(candidates, function(a, b)
            if a.priority == b.priority then
                return a.dist < b.dist
            end
            return a.priority < b.priority
        end)

        return candidates[1] and candidates[1].obj or nil
    end

    local function TeleportRobust(targetPos, yOffset)
        local root = GetRoot()
        if not root or not targetPos then return false end
        local target = targetPos + Vector3.new(0, yOffset or 0, 0)

        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.Velocity = Vector3.zero
            root.CFrame = CFrame.new(target)
        end)
        task.wait(0.05)

        if (root.Position - target).Magnitude > 6 then
            for _ = 1, 3 do
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.Velocity = Vector3.zero
                    root.CFrame = CFrame.new(target)
                end)
                task.wait(0.03)
            end
        end

        if (root.Position - target).Magnitude > 6 then
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function() hum:MoveTo(target) end)
                task.wait(0.1)
                pcall(function() root.CFrame = CFrame.new(target) end)
            end
        end
        return true
    end

    -- 祭坛正后方一格传送
    local function TeleportBehindAltar(altar)
        local root = GetRoot()
        if not root or not altar then return false end

        local cf = GetTargetCFrame(altar)
        if not cf then return false end

        local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
        if look.Magnitude < 0.01 then
            look = Vector3.new(0, 0, 1)
        end
        look = look.Unit

        -- 正后方 = -LookVector，1格约4 studs
        local BACK_DIST = 4
        local function MakePos(dist)
            return cf.Position - look * dist + Vector3.new(0, 2.5, 0)
        end

        local function IsBlocked(pos)
            local params = OverlapParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { LocalPlayer.Character }
            local parts = Workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(3, 5, 3), params)
            for _, p in ipairs(parts) do
                if p and p:IsA("BasePart") and p.CanCollide then
                    return true
                end
            end
            return false
        end

        local targetPos = MakePos(BACK_DIST)
        if IsBlocked(targetPos) then
            targetPos = MakePos(BACK_DIST + 2.5)
        end
        if IsBlocked(targetPos) then
            -- 如果正后方确实被墙堵死，则退回对侧，避免卡墙
            local altPos = cf.Position + look * BACK_DIST + Vector3.new(0, 2.5, 0)
            if not IsBlocked(altPos) then
                targetPos = altPos
            end
        end

        local faceCF = CFrame.lookAt(targetPos, Vector3.new(cf.Position.X, targetPos.Y, cf.Position.Z))

        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.Velocity = Vector3.zero
            root.CFrame = faceCF
        end)
        task.wait(0.05)

        if (root.Position - targetPos).Magnitude > 4 then
            for _ = 1, 3 do
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.Velocity = Vector3.zero
                    root.CFrame = faceCF
                end)
                task.wait(0.04)
            end
        end

        return true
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

    local function TryTouchTrigger(part, root)
        if type(firetouchinterest) ~= "function" then return end
        pcall(function()
            firetouchinterest(root, part, 0)
            task.wait()
            firetouchinterest(root, part, 1)
        end)
    end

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
                                    root.CFrame = CFrame.new(pos)
                                end)
                                if item.obj:IsA("BasePart") then
                                    TryTouchTrigger(item.obj, root)
                                else
                                    local p = item.obj:FindFirstChildWhichIsA("BasePart", true)
                                    if p then TryTouchTrigger(p, root) end
                                end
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

    -- 2. 传送到祭坛正后方一格
    Tab_Function:Button({
        ["Title"] = "传送到祭坛正后方",
        ["Desc"] = "按祭坛朝向直接传到正后方一格，避免卡电梯墙",
        ["Callback"] = function()
            local altar = FindAltar()
            if altar then
                TeleportBehindAltar(altar)
            else
                warn("[JX] 未找到祭坛/戒指")
            end
        end
    })

    -- 3. 传送到传送门
    Tab_Function:Button({
        ["Title"] = "传送到传送门",
        ["Desc"] = "点击传送到最近的传送门/出口",
        ["Callback"] = function()
            local portal = FindNearest(PORTAL_IN, PORTAL_OUT, 0)
            if portal then
                local pos = GetTargetPos(portal)
                if pos then
                    TeleportRobust(pos, 3)
                end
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
