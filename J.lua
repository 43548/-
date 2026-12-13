-- ============================================
-- 欢迎弹窗（放在脚本最前面，纯原生，不卡顿不冲突）
-- ============================================
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local success, CoreGui = pcall(function() return game:GetService("CoreGui") end)
if not success then CoreGui = Players.LocalPlayer:WaitForChild("PlayerGui") end

local old = CoreGui:FindFirstChild("JX_WelcomeScreen")
if old then old:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "JX_WelcomeScreen"
ScreenGui.IgnoreGuiInset = true
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999999
ScreenGui.Parent = CoreGui

local Overlay = Instance.new("Frame")
Overlay.Size = UDim2.new(1, 0, 1, 0)
Overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Overlay.BackgroundTransparency = 0.4
Overlay.BorderSizePixel = 0
Overlay.Parent = ScreenGui

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 480, 0, 240)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Parent = Overlay

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(60, 60, 60)
UIStroke.Thickness = 1
UIStroke.Transparency = 0.5
UIStroke.Parent = MainFrame

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 0, 40)
Title.Position = UDim2.new(0, 20, 0, 15)
Title.BackgroundTransparency = 1
Title.Text = "提示"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 18
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local Content = Instance.new("TextLabel")
Content.Size = UDim2.new(1, -40, 0, 120)
Content.Position = UDim2.new(0, 20, 0, 55)
Content.BackgroundTransparency = 1
Content.Text = "欢迎使用JX脚本\n\n制作作者：无解\n完全免费，禁止倒卖🚫\n\nQ群：772490407"
Content.TextColor3 = Color3.fromRGB(200, 200, 200)
Content.Font = Enum.Font.GothamMedium
Content.TextSize = 15
Content.TextXAlignment = Enum.TextXAlignment.Left
Content.TextYAlignment = Enum.TextYAlignment.Top
Content.TextWrapped = true
Content.Parent = MainFrame

local ButtonContainer = Instance.new("Frame")
ButtonContainer.Size = UDim2.new(1, -40, 0, 40)
ButtonContainer.Position = UDim2.new(0, 20, 1, -50)
ButtonContainer.BackgroundTransparency = 1
ButtonContainer.Parent = MainFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.FillDirection = Enum.FillDirection.Horizontal
UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
UIListLayout.Padding = UDim.new(0, 12)
UIListLayout.Parent = ButtonContainer

local CancelBtn = Instance.new("TextButton")
CancelBtn.Size = UDim2.new(0, 160, 0, 38)
CancelBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
CancelBtn.Text = "👁 取消"
CancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CancelBtn.Font = Enum.Font.GothamBold
CancelBtn.TextSize = 15
CancelBtn.AutoButtonColor = true
CancelBtn.Parent = ButtonContainer
Instance.new("UICorner", CancelBtn).CornerRadius = UDim.new(0, 8)

local ContinueBtn = Instance.new("TextButton")
ContinueBtn.Size = UDim2.new(0, 160, 0, 38)
ContinueBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
ContinueBtn.Text = "➡ 继续"
ContinueBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ContinueBtn.Font = Enum.Font.GothamBold
ContinueBtn.TextSize = 15
ContinueBtn.AutoButtonColor = true
ContinueBtn.Parent = ButtonContainer
Instance.new("UICorner", ContinueBtn).CornerRadius = UDim.new(0, 8)

local isContinue = false
local isDone = false

CancelBtn.MouseButton1Click:Connect(function()
    isDone = true
    ScreenGui:Destroy()
end)

ContinueBtn.MouseButton1Click:Connect(function()
    isContinue = true
    isDone = true
    ScreenGui:Destroy()
end)

-- 【拦截门】等待用户点击（不点的话，下面的代码绝对不执行）
repeat task.wait() until isDone
if not isContinue then return end -- 点了取消直接结束

-- 基础服务定义
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local CurrentCamera = Workspace.CurrentCamera

-- 加载 UI 库
local UI_Library_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
local Library = loadstring(game:HttpGet(UI_Library_URL))()

-- 创建窗口
local Window = Library:CreateWindow({
    ["Folder"] = "MyTestHub",
    ["Title"] = "JX脚本",
    ["Author"] = "永久公益",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
})

-------------------------------------------------------------------------
-- Tab: 公告 (Announcements)
-------------------------------------------------------------------------
local Tab_Notice = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "公告",
    ["Icon"] = "rbxassetid://7734068321",
})

Tab_Notice:Paragraph({
    TextSize = 17,
    ["Title"] = "作者QQ1814947817 QQ群772490407",
    ["Icon"] = "rbxassetid://8126977772",
    TextXAlignment = "Left",
})

WindUI:Notify({
    Title = "无解制作",
    Content = "Q群772490407",
    Icon = "image",
    Duration = 4,
    Background = "rbxassetid://8126977772"
})

-------------------------------------------------------------------------
-- Tab: 通用 (General)
-------------------------------------------------------------------------
local Tab_General = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "通用",
    ["Icon"] = "rbxassetid://7734068321",
})

Tab_General:Slider({
    ["Title"] = "速度设置",
    ["Step"] = 1,
    ["Value"] = { Min = 16, Default = 16, Max = 1000 },
    ["Callback"] = function(Value)
        -- 注意：部分UI库传入的是table，如果是table取第一个值
        local speed = type(Value) == "table" and Value[1] or Value
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
            LocalPlayer.Character.Humanoid.WalkSpeed = speed
        end
    end
})

Tab_General:Slider({
    ["Title"] = "跳跃设置",
    ["Step"] = 1,
    ["Value"] = { Min = 50, Default = 50, Max = 200 },
    ["Callback"] = function(Value)
        local jump = type(Value) == "table" and Value[1] or Value
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
            LocalPlayer.Character.Humanoid.JumpPower = jump
        end
    end
})

Tab_General:Slider({
    ["Title"] = "头部大小",
    ["Step"] = 0.1,
    ["Value"] = { Min = 0.5, Default = 1, Max = 100 },
    ["Callback"] = function(Value)
        -- 原逻辑似乎不完整，这里根据标题还原逻辑
        local size = type(Value) == "table" and Value[1] or Value
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head") then
            LocalPlayer.Character.Head.Size = Vector3.new(size, size, size)
        end
    end
})

Tab_General:Slider({
    ["Title"] = "重力设置",
    ["Step"] = 1,
    ["Value"] = { Min = 0, Default = 196.2, Max = 196.2 },
    ["Callback"] = function(Value)
        local grav = type(Value) == "table" and Value[1] or Value
        Workspace.Gravity = grav
    end
})

-- ==========================================
-- 极简飞行 (WASD控制，悬停不掉落)
-- ==========================================
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local FlySpeed = 50
local isFlying = false

-- 1. 调节速度的滑块
Tab_General:Slider({
    ["Title"] = "飞行速度",
    ["Min"] = 16,
    ["Max"] = 300,
    ["Default"] = 50,
    ["Callback"] = function(Value)
        FlySpeed = Value
    end
})

-- 2. 飞行开关
Tab_General:Toggle({
    ["Title"] = "开启飞行",
    ["Desc"] = "开启后自动悬空，用WASD随视角飞行",
    ["Default"] = false,
    ["Callback"] = function(Value)
        isFlying = Value
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChild("Humanoid")
        if not hrp or not hum then return end

        if isFlying then
            hum.PlatformStand = true -- 关闭物理重力
            
            local bv = Instance.new("BodyVelocity")
            bv.Name = "JX_FlyVelocity"
            bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
            bv.Velocity = Vector3.new(0, 0, 0)
            bv.Parent = hrp
            
            getgenv().JX_FlyConn = RunService.RenderStepped:Connect(function()
                if not isFlying or not char.Parent then return end
                
                local cam = workspace.CurrentCamera
                local moveDir = Vector3.zero
                
                -- 只抓取前后左右
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += cam.CFrame.RightVector end
                
                -- 如果你想要按住空格也能往上飞一点，可以保留这行；不想要就删掉
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.new(0, 1, 0) end
                
                if moveDir.Magnitude > 0 then
                    -- 顺着镜头方向飞
                    bv.Velocity = moveDir.Unit * FlySpeed
                else
                    -- 松手就悬停
                    bv.Velocity = Vector3.new(0, 0, 0)
                end
            end)
        else
            hum.PlatformStand = false
            local bv = hrp:FindFirstChild("JX_FlyVelocity")
            if bv then bv:Destroy() end
            
            if getgenv().JX_FlyConn then
                getgenv().JX_FlyConn:Disconnect()
                getgenv().JX_FlyConn = nil
            end
        end
    end
})

Tab_General:Slider({
    ["Title"] = "超广角设置",
    ["Step"] = 1,
    ["Value"] = { Min = 20, Default = 70, Max = 120 },
    ["Callback"] = function(Value)
        local fov = type(Value) == "table" and Value[1] or Value
        CurrentCamera.FieldOfView = fov
    end
})

Tab_General:Toggle({
    ["Title"] = "穿墙",
    ["Desc"] = "穿墙",
    ["Callback"] = function(Value)
        if Value then
            if _G.__noclipConn then _G.__noclipConn:Disconnect() end
            _G.__noclipConn = game:GetService("RunService").Stepped:Connect(function()
                local char = game.Players.LocalPlayer.Character
                if not char then return end
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end)
        else
            if _G.__noclipConn then
                _G.__noclipConn:Disconnect()
                _G.__noclipConn = nil
            end
            local char = game.Players.LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = true end
                end
            end
        end
    end
})

Tab_General:Toggle({
    ["Title"] = "无限跳",
    ["Desc"] = "无限跳",
    ["Callback"] = function(Value)
        if Value then
            if _G.__infJumpConn then _G.__infJumpConn:Disconnect() end
            _G.__infJumpConn = game:GetService("UserInputService").JumpRequest:Connect(function()
                local char = game.Players.LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end)
        else
            if _G.__infJumpConn then
                _G.__infJumpConn:Disconnect()
                _G.__infJumpConn = nil
            end
        end
    end
})

Tab_General:Toggle({
    ["Title"] = "透视",
    ["Desc"] = "方框+名称+距离+高亮",
    ["Callback"] = function(Value)
        local Players = game:GetService("Players")
        local RunService = game:GetService("RunService")
        local Camera = workspace.CurrentCamera
        local lp = Players.LocalPlayer

        if Value then
            -- 清理可能残留的旧数据
            if _G.__espConn then _G.__espConn:Disconnect() end
            for _, d in pairs(_G.__espDrawings or {}) do
                if d.Box then d.Box:Remove() end
                if d.Name then d.Name:Remove() end
                if d.Distance then d.Distance:Remove() end
                if d.Highlight then d.Highlight:Destroy() end
            end
            _G.__espDrawings = {}

            -- 绿光颜色设定
            local espColor = Color3.fromRGB(0, 255, 0)

            _G.__espConn = RunService.RenderStepped:Connect(function()
                local allPlayers = Players:GetPlayers()
                
                -- 清理离开游戏的玩家
                for player, drawings in pairs(_G.__espDrawings) do
                    if not player.Parent or not table.find(allPlayers, player) then
                        drawings.Box:Remove()
                        drawings.Name:Remove()
                        drawings.Distance:Remove()
                        drawings.Highlight:Destroy()
                        _G.__espDrawings[player] = nil
                    end
                end

                -- 循环遍历所有玩家绘制
                for _, player in ipairs(allPlayers) do
                    if player ~= lp then
                        local char = player.Character
                        local hrp = char and char:FindFirstChild("HumanoidRootPart")
                        local head = char and char:FindFirstChild("Head")
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        
                        if char and hrp and head and hum and hum.Health > 0 then
                            -- 初始化画板
                            if not _G.__espDrawings[player] then
                                local box = Drawing.new("Square")
                                box.Thickness = 1.5
                                box.Color = espColor
                                box.Filled = false
                                box.Transparency = 1
                                
                                local name = Drawing.new("Text")
                                name.Size = 16
                                name.Center = true
                                name.Outline = true
                                name.Color = espColor
                                name.Font = 2
                                
                                local dist = Drawing.new("Text")
                                dist.Size = 14
                                dist.Center = true
                                dist.Outline = true
                                dist.Color = espColor
                                dist.Font = 2
                                
                                local hl = Instance.new("Highlight")
                                hl.Name = "__ESP"
                                hl.FillColor = espColor
                                hl.OutlineColor = espColor
                                hl.FillTransparency = 0.6 -- 半透明光晕
                                hl.OutlineTransparency = 0
                                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                hl.Adornee = char
                                hl.Parent = char

                                _G.__espDrawings[player] = {Box = box, Name = name, Distance = dist, Highlight = hl}
                            end
                            
                            local d = _G.__espDrawings[player]
                            
                            -- 更新高亮绑定（防重生失效）
                            if d.Highlight.Adornee ~= char then
                                d.Highlight.Adornee = char
                                d.Highlight.Parent = char
                            end

                            -- 坐标转换
                            local headPos = head.Position + Vector3.new(0, 0.5, 0)
                            local rootPos = hrp.Position - Vector3.new(0, 3, 0)

                            local headScreen, headVisible = Camera:WorldToViewportPoint(headPos)
                            local rootScreen, rootVisible = Camera:WorldToViewportPoint(rootPos)

                            -- 如果人物在屏幕内
                            if headVisible and rootVisible and headScreen.Z > 0 then
                                local height = math.abs(rootScreen.Y - headScreen.Y)
                                local width = height / 2
                                
                                -- 画方框
                                d.Box.Size = Vector2.new(width, height)
                                d.Box.Position = Vector2.new(headScreen.X - width / 2, headScreen.Y)
                                d.Box.Visible = true

                                -- 画名字
                                d.Name.Text = player.Name
                                d.Name.Position = Vector2.new(headScreen.X, headScreen.Y - 20)
                                d.Name.Visible = true

                                -- 画距离
                                local dist = 0
                                if lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
                                    dist = math.floor((lp.Character.HumanoidRootPart.Position - hrp.Position).Magnitude)
                                end
                                d.Distance.Text = "[" .. dist .. "m]"
                                d.Distance.Position = Vector2.new(headScreen.X, headScreen.Y - 3)
                                d.Distance.Visible = true
                            else
                                -- 不在屏幕内隐藏
                                d.Box.Visible = false
                                d.Name.Visible = false
                                d.Distance.Visible = false
                            end
                        else
                            -- 人物死亡或没加载出来时隐藏
                            if _G.__espDrawings[player] then
                                local d = _G.__espDrawings[player]
                                d.Box.Visible = false
                                d.Name.Visible = false
                                d.Distance.Visible = false
                                if d.Highlight then d.Highlight.Adornee = nil end
                            end
                        end
                    end
                end
            end)
        else
            -- 彻底关闭并清理画面
            if _G.__espConn then
                _G.__espConn:Disconnect()
                _G.__espConn = nil
            end
            for _, d in pairs(_G.__espDrawings or {}) do
                if d.Box then d.Box:Remove() end
                if d.Name then d.Name:Remove() end
                if d.Distance then d.Distance:Remove() end
                if d.Highlight then d.Highlight:Destroy() end
            end
            _G.__espDrawings = {}
        end
    end
})


-- FPS 显示逻辑
Tab_General:Button({
    ["Title"] = "帧率显示",
    ["Desc"] = "显示",
    ["Callback"] = function()
        if LocalPlayer.PlayerGui:FindFirstChild("FPSGui") then return end
        
        local ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "FPSGui"
        ScreenGui.ResetOnSpawn = false
        ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        
        local TextLabel = Instance.new("TextLabel")
        TextLabel.Name = "FPSLabel"
        TextLabel.Size = UDim2.new(0, 100, 0, 50)
        TextLabel.Position = UDim2.new(0, 10, 0, 10)
        TextLabel.BackgroundTransparency = 1
        TextLabel.Font = Enum.Font.SourceSansBold
        TextLabel.Text = "帧率: 0"
        TextLabel.TextSize = 20
        TextLabel.TextColor3 = Color3.new(1, 1, 1)
        TextLabel.Parent = ScreenGui
        
        ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        
        RunService.RenderStepped:Connect(function()
            local fps = math.floor(1 / RunService.RenderStepped:Wait())
            TextLabel.Text = "帧率: " .. fps
        end)
    end
})

-- 时间显示逻辑
Tab_General:Button({
    ["Title"] = "时间显示",
    ["Desc"] = "显示",
    ["Callback"] = function()
        if game.CoreGui:FindFirstChild("LBLG") then return end

        local ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "LBLG"
        ScreenGui.Parent = game.CoreGui
        ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        
        local TextLabel = Instance.new("TextLabel")
        TextLabel.Name = "LBL"
        TextLabel.Parent = ScreenGui
        TextLabel.BackgroundColor3 = Color3.new(1, 1, 1)
        TextLabel.BackgroundTransparency = 1
        TextLabel.BorderColor3 = Color3.new(0, 0, 0)
        TextLabel.Position = UDim2.new(0.75, 0, 0.01, 0)
        TextLabel.Size = UDim2.new(0, 133, 0, 30)
        TextLabel.Font = Enum.Font.GothamSemibold
        TextLabel.TextColor3 = Color3.new(1, 1, 1)
        TextLabel.TextScaled = true
        TextLabel.TextSize = 14
        TextLabel.TextWrapped = true
        
        RunService.Heartbeat:Connect(function()
            -- 这里使用 os.date 格式化时间，修复原始逻辑的复杂时间戳计算
            local currentTime = os.date("%H时%M分%S秒")
            TextLabel.Text = "北京时间:" .. currentTime
        end)
    end
})

Tab_General:Button({
    ["Title"] = "老外撸管脚本r15",
    ["Desc"] = "撸管",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastefy.app/YZoglOyJ/raw"))()
    end
})

Tab_General:Button({
    ["Title"] = "老外撸管脚本r6",
    ["Desc"] = "撸管",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastefy.app/wa3v2Vgm/raw"))()
    end
})
-------------------------------------------------------------------------
-- Tab: 其他（Other）
-------------------------------------------------------------------------
local Tab_Other = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "其他",
    ["Icon"] = "rbxassetid://7734068321",
    })
        
Tab_Other:Button({
    ["Title"] = "皮脚本",
    ["Desc"] = "皮脚本",
    ["Callback"] = function()
        getgenv().XiaoPi="皮脚本QQ群1002100032" loadstring(game:HttpGet("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/QQ1002100032-Roblox-Pi-script.lua"))()
    end
})

Tab_Other:Button({
    ["Title"] = "恐脚本",
    ["Desc"] = "恐脚本",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/kongbaNB/9178/refs/heads/main/恐脚本.NB"))()
    end
})

Tab_Other:Button({
    ["Title"] = "叶脚本",
    ["Desc"] = "叶脚本",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/roblox-ye/QQ515966991/refs/heads/main/ROBLOX-CNVIP-XIAOYE.lua"))()
    end
})

Tab_Other:Button({
    ["Title"] = "云脚本",
    ["Desc"] = "云脚本",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/XiaoYunCN/LOL/main/%E4%BA%91%E8%84%9A%E6%9C%ACCloud%20script.lua", true))()
    end
})

Tab_Other:Button({
    ["Title"] = "TX翻译",
    ["Desc"] = "TX翻译",
    ["Callback"] = function()
        TX = "TX Script"Script = "全自动翻译"loadstring(game:HttpGet("https://raw.githubusercontent.com/JsYb666/Item/refs/heads/main/Auto-language"))()
    end
})

Tab_Other:Button({
    ["Title"] = "猫脚本",
    ["Desc"] = "猫脚本",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/maotiandi/Cat-script/refs/heads/main/Cat%20script.lua"))()
    end
})
