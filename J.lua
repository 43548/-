-- ==========================================
-- 1. 欢迎弹窗函数 (放在最前面定义)
-- ==========================================
local function ShowWelcomePopup()
    local CoreGui = game:GetService("CoreGui")
    local TweenService = game:GetService("TweenService")
    
    if CoreGui:FindFirstChild("JX_WelcomePopup") then
        CoreGui.JX_WelcomePopup:Destroy()
    end

    local PopupGui = Instance.new("ScreenGui")
    PopupGui.Name = "JX_WelcomePopup"
    PopupGui.IgnoreGuiInset = true
    PopupGui.DisplayOrder = 999
    PopupGui.Parent = CoreGui
    
    local BlackBg = Instance.new("Frame")
    BlackBg.Size = UDim2.new(1, 0, 1, 0)
    BlackBg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    BlackBg.BackgroundTransparency = 0.4
    BlackBg.BorderSizePixel = 0
    BlackBg.Parent = PopupGui

    local MainFrame = Instance.new("Frame")
    MainFrame.Size = UDim2.new(0, 350, 0, 280)
    MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    MainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 28) 
    MainFrame.BorderSizePixel = 0
    MainFrame.Parent = BlackBg

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 12)
    MainCorner.Parent = MainFrame

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -40, 0, 30)
    Title.Position = UDim2.new(0, 20, 0, 20)
    Title.BackgroundTransparency = 1
    Title.Text = "提示"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 20
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = MainFrame

    local Text1 = Instance.new("TextLabel")
    Text1.Size = UDim2.new(1, -40, 0, 25)
    Text1.Position = UDim2.new(0, 20, 0, 60)
    Text1.BackgroundTransparency = 1
    Text1.Text = "欢迎使用JX脚本"
    Text1.TextColor3 = Color3.fromRGB(200, 200, 200)
    Text1.Font = Enum.Font.Gotham
    Text1.TextSize = 15
    Text1.TextXAlignment = Enum.TextXAlignment.Left
    Text1.Parent = MainFrame

    local Text2 = Instance.new("TextLabel")
    Text2.Size = UDim2.new(1, -40, 0, 50)
    Text2.Position = UDim2.new(0, 20, 0, 95)
    Text2.BackgroundTransparency = 1
    Text2.Text = "制作作者：无解\n完全免费，禁止倒卖🚫"
    Text2.TextColor3 = Color3.fromRGB(200, 200, 200)
    Text2.Font = Enum.Font.Gotham
    Text2.TextSize = 15
    Text2.TextXAlignment = Enum.TextXAlignment.Left
    Text2.TextYAlignment = Enum.TextYAlignment.Top
    Text2.Parent = MainFrame

    local Text3 = Instance.new("TextLabel")
    Text3.Size = UDim2.new(1, -40, 0, 25)
    Text3.Position = UDim2.new(0, 20, 0, 155)
    Text3.BackgroundTransparency = 1
    Text3.Text = "Q群：772490407"
    Text3.TextColor3 = Color3.fromRGB(200, 200, 200)
    Text3.Font = Enum.Font.Gotham
    Text3.TextSize = 15
    Text3.TextXAlignment = Enum.TextXAlignment.Left
    Text3.Parent = MainFrame

    local function CreateBtn(posX, imgId, btnText, callback)
        local BtnBg = Instance.new("TextButton")
        BtnBg.Size = UDim2.new(0.44, 0, 0, 48)
        BtnBg.Position = UDim2.new(posX, 0, 1, -68)
        BtnBg.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        BtnBg.Text = ""
        BtnBg.BorderSizePixel = 0
        BtnBg.AutoButtonColor = false
        BtnBg.Parent = MainFrame

        local BtnCorner = Instance.new("UICorner")
        BtnCorner.CornerRadius = UDim.new(0, 16)
        BtnCorner.Parent = BtnBg

        local Icon = Instance.new("ImageLabel")
        Icon.Size = UDim2.new(0, 24, 0, 24)
        Icon.Position = UDim2.new(0, 15, 0.5, -12)
        Icon.BackgroundTransparency = 1
        Icon.Image = imgId
        Icon.ImageColor3 = Color3.fromRGB(200, 200, 200)
        Icon.Parent = BtnBg

        local Txt = Instance.new("TextLabel")
        Txt.Size = UDim2.new(1, -50, 1, 0)
        Txt.Position = UDim2.new(0, 45, 0, 0)
        Txt.BackgroundTransparency = 1
        Txt.Text = btnText
        Txt.TextColor3 = Color3.fromRGB(255, 255, 255)
        Txt.Font = Enum.Font.GothamBold
        Txt.TextSize = 16
        Txt.TextXAlignment = Enum.TextXAlignment.Left
        Txt.Parent = BtnBg

        BtnBg.MouseEnter:Connect(function() BtnBg.BackgroundColor3 = Color3.fromRGB(60, 60, 60) end)
        BtnBg.MouseLeave:Connect(function() BtnBg.BackgroundColor3 = Color3.fromRGB(45, 45, 45) end)
        BtnBg.MouseButton1Click:Connect(function()
            BtnBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            task.wait(0.1)
            callback()
        end)
    end

    local isConfirmed = false

    CreateBtn(0.04, "rbxassetid://6035047416", "取消", function()
        PopupGui:Destroy()
        isConfirmed = false
    end)

    CreateBtn(0.52, "rbxassetid://6031090990", "继续", function()
        PopupGui:Destroy()
        isConfirmed = true
    end)

    -- 挂起等待
    while PopupGui.Parent and not isConfirmed do
        task.wait(0.1)
        if not PopupGui.Parent and not isConfirmed then
            return false
        end
    end

    return true
end


-- ==========================================
-- 2. 拦截执行 (直接写在函数定义的下面)
-- ==========================================
-- 如果玩家点了取消，直接 return 终止脚本，后面的代码都不跑了！
if not ShowWelcomePopup() then
    return 
end


-- ==========================================
-- 3. 只有点了“继续”，才会执行到这里！
-- ==========================================
-- 👇 下面放你原来的 WindUI 源码（从 loadstring 获取 UI 库那一行开始放）
-- local Library = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
-- local Window = Library:CreateWindow({...})
-- ...（剩下的你的主界面代码全贴在这下面）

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
local UI_Library_URL = "https://raw.githubusercontent.com/114514lzkill/ui/refs/heads/main/ui.lua"
local Library = loadstring(game:HttpGet(UI_Library_URL))()

-- 创建窗口
local Window = Library:CreateWindow({
    ["Folder"] = "MyTestHub",
    ["Title"] = "JX脚本",
    ["Author"] = "作者：无解",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
})

-------------------------------------------------------------------------
-- Tab: 通知 (Notice)
-------------------------------------------------------------------------
local Tab_Notice = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "通知",
    ["Icon"] = "rbxassetid://7734068321",
})

Tab_Notice:Section({
    TextSize = 17,
    ["Title"] = "作者QQ1814947817，QQ群772490407",
    TextXAlignment = "Left",
})

-------------------------------------------------------------------------
-- Tab: 主要 (Mainly)
-------------------------------------------------------------------------
local Tab_Mainly = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "主要",
    ["Icon"] = "rbxassetid://7734068321",
})

Tab_Mainly:Slider({
    ["Title"] = "速度",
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

Tab_Mainly:Slider({
    ["Title"] = "跳跃",
    ["Step"] = 1,
    ["Value"] = { Min = 50, Default = 50, Max = 200 },
    ["Callback"] = function(Value)
        local jump = type(Value) == "table" and Value[1] or Value
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
            LocalPlayer.Character.Humanoid.JumpPower = jump
        end
    end
})

Tab_Mainly:Slider({
    ["Title"] = "头部",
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

Tab_Mainly:Slider({
    ["Title"] = "重力",
    ["Step"] = 1,
    ["Value"] = { Min = 0, Default = 196.2, Max = 196.2 },
    ["Callback"] = function(Value)
        local grav = type(Value) == "table" and Value[1] or Value
        Workspace.Gravity = grav
    end
})

Tab_Mainly:Slider({
    ["Title"] = "广角",
    ["Step"] = 1,
    ["Value"] = { Min = 20, Default = 70, Max = 120 },
    ["Callback"] = function(Value)
        local fov = type(Value) == "table" and Value[1] or Value
        CurrentCamera.FieldOfView = fov
    end
})

-------------------------------------------------------------------------
-- Tab: 次要 (Secondary)
-------------------------------------------------------------------------
local Tab_Secondary = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "主要",
    ["Icon"] = "rbxassetid://7734068321",
})

Tab_Secondary:Toggle({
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

Tab_Secondary:Toggle({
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

Tab_Secondary:Toggle({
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

Tab_Secondary:Button({
    ["Title"] = "无限R币",
    ["Desc"] = "无限R币",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastefy.app/SxhPVOyM/raw"))()
end)

-------------------------------------------------------------------------
-- Tab: 其他 (Other)
-------------------------------------------------------------------------    
Tab_Other:Button({
    ["Title"] = "TX翻译",
    ["Desc"] = "翻译",
    ["Callback"] = function()
         TX = "TX Script"Script = "全自动翻译"loadstring(game:HttpGet("https://raw.githubusercontent.com/JsYb666/Item/refs/heads/main/Auto-language"))()
