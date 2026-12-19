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
-- 黑暗欺骗：暴力收集水晶（提速版） / 传送祭坛 / 传送传送门
-- ============================================================
do
    local CONFIG = {
        SHARD_KEYWORDS = { "shard", "crystal", "soul", "碎片", "水晶" },
        ALTAR_KEYWORDS = { "altar", "ringaltar", "祭坛" },
        PORTAL_KEYWORDS = { "portal", "传送门" },

        FRAMES_PER_SHARD = 1,      -- 每颗之间等几帧（1 帧 ≈ 0.017s）；被拉回就调到 2~3
        RESCAN_INTERVAL = 0.5,     -- 秒，列表耗尽后重新扫描的间隔
        TELEPORT_COOLDOWN = 0.6,   -- 秒，按钮传送冷却
        TELEPORT_Y_OFFSET = 3,     -- studs
        MAX_SHARD_DISTANCE = 1000, -- studs
    }

    local collecting = false
    local collectThread = nil
    local lastTp = 0

    local function getCharacter()
        local char = LocalPlayer.Character
        return char, char and char:FindFirstChild("HumanoidRootPart")
    end

    local function nameMatch(inst, kws)
        local n = inst.Name:lower()
        for _, kw in ipairs(kws) do
            if n:find(kw, 1, true) then return true end
        end
        return false
    end

    local function findMatching(kws, maxDist)
        local out = {}
        local _, root = getCharacter()
        local origin = root and root.Position
        for _, d in ipairs(Workspace:GetDescendants()) do
            local part
            if d:IsA("BasePart") and nameMatch(d, kws) then
                part = d
            elseif d:IsA("Model") and nameMatch(d, kws) then
                part = d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart")
            end
            if part then
                if not origin or not maxDist or (part.Position - origin).Magnitude <= maxDist then
                    table.insert(out, part)
                end
            end
        end
        return out
    end

    local function triggerTouch(part, root)
        if type(firetouchinterest) == "function" then
            pcall(function() firetouchinterest(root, part, true) end)
            pcall(function() firetouchinterest(root, part, false) end)
            pcall(function() firetouchinterest(root, part, 0) end)
            pcall(function() firetouchinterest(root, part, 1) end)
        end
    end

    local function triggerPrompt(part)
        if type(fireproximityprompt) == "function" then
            local list = part:IsA("ProximityPrompt") and { part } or part:GetDescendants()
            for _, d in ipairs(list) do
                if d:IsA("ProximityPrompt") then
                    pcall(function() fireproximityprompt(d) end)
                end
            end
        end
    end

    local function sortByDistance(list, root)
        table.sort(list, function(a, b)
            local da = (a.Position - root.Position).Magnitude
            local db = (b.Position - root.Position).Magnitude
            return da < db
        end)
    end

    -- ---------- 1. 暴力收集水晶（提速版） ----------
    local function collectLoop()
        while collecting do
            local char, root = getCharacter()
            if not root then
                task.wait(0.1)
            else
                local shards = findMatching(CONFIG.SHARD_KEYWORDS, CONFIG.MAX_SHARD_DISTANCE)

                if #shards == 0 then
                    task.wait(CONFIG.RESCAN_INTERVAL)
                else
                    sortByDistance(shards, root)

                    for _, shard in ipairs(shards) do
                        if not collecting then break end
                        if shard and shard.Parent then
                            pcall(function()
                                if shard.CanTouch == false then
                                    shard.CanTouch = true
                                end
                            end)

                            pcall(function()
                                root.Anchored = false
                                root.AssemblyLinearVelocity = Vector3.zero
                                root.Velocity = Vector3.zero
                                root.RotVelocity = Vector3.zero
                                root.CFrame = CFrame.new(shard.Position)
                            end)

                            triggerTouch(shard, root)
                            triggerPrompt(shard)

                            for _ = 1, CONFIG.FRAMES_PER_SHARD do
                                RunService.Heartbeat:Wait()
                            end

                            triggerTouch(shard, root)
                        end
                    end
                end
            end
        end
    end

    local function startCollect()
        if collecting then return end
        collecting = true
        collectThread = task.spawn(collectLoop)
    end

    local function stopCollect()
        collecting = false
        if collectThread then
            task.cancel(collectThread)
            collectThread = nil
        end
    end

    -- ---------- 2 & 3. 传送 ----------
    local function teleportTo(kws, label)
        local now = tick()
        if now - lastTp < CONFIG.TELEPORT_COOLDOWN then return false end

        local targets = findMatching(kws, nil)
        if #targets == 0 then
            warn("[DD] 未找到 " .. label .. "，检查 CONFIG." .. label .. "_KEYWORDS")
            return false
        end

        local _, root = getCharacter()
        if not root then return false end

        local nearest, best = nil, math.huge
        for _, p in ipairs(targets) do
            local d = (p.Position - root.Position).Magnitude
            if d < best then nearest, best = p, d end
        end

        root.CFrame = CFrame.new(nearest.Position + Vector3.new(0, CONFIG.TELEPORT_Y_OFFSET, 0))
        lastTp = now
        return true
    end

    -- ---------- UI ----------
    Tab_Function:Toggle({
        ["Title"] = "暴力收集水晶",
        ["Desc"] = "瞬移到每个水晶触发收集",
        ["Callback"] = function(Enabled)
            if Enabled then
                startCollect()
            else
                stopCollect()
            end
        end
    })

    Tab_Function:Button({
        ["Title"] = "传送到祭坛",
        ["Desc"] = "瞬移到最近的祭坛",
        ["Callback"] = function()
            teleportTo(CONFIG.ALTAR_KEYWORDS, "祭坛")
        end
    })

    Tab_Function:Button({
        ["Title"] = "传送到传送门",
        ["Desc"] = "瞬移到最近的传送门",
        ["Callback"] = function()
            teleportTo(CONFIG.PORTAL_KEYWORDS, "传送门")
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
