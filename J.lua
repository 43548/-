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

-- 隐藏主窗口，等验证通过再显示
if Window.Hide then Window:Hide() end 
-- 或者如果 WindUI 是用 Toggle 控制显隐的：
-- Window:Toggle(false)

-- ====== 专属卡密验证界面 ======
local CoreGui = game:GetService("CoreGui")

-- 防止重复弹窗
if CoreGui:FindFirstChild("JX_AuthGui") then
    CoreGui.JX_AuthGui:Destroy()
end

local AuthGui = Instance.new("ScreenGui")
AuthGui.Name = "JX_AuthGui"
AuthGui.IgnoreGuiInset = true
AuthGui.DisplayOrder = 999 -- 确保它在最上层
AuthGui.Parent = CoreGui

-- 1. 全屏纯黑底图
local BlackBg = Instance.new("Frame")
BlackBg.Size = UDim2.new(1, 0, 1, 0)
BlackBg.BackgroundColor3 = Color3.fromRGB(0, 0, 0) -- 纯黑
BlackBg.BorderSizePixel = 0
BlackBg.Parent = AuthGui

-- 2. 居中的卡密验证面板
local AuthFrame = Instance.new("Frame")
AuthFrame.Size = UDim2.new(0, 350, 0, 240)
AuthFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
AuthFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 10) -- 略深于纯黑，有层次
AuthFrame.BorderSizePixel = 0
AuthFrame.Parent = BlackBg

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = AuthFrame

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(50, 50, 50)
UIStroke.Thickness = 1
UIStroke.Parent = AuthFrame

-- 3. 顶部标题 "JX脚本"
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 60)
Title.BackgroundTransparency = 1
Title.Text = "JX脚本"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 26
Title.Parent = AuthFrame

-- 4. 卡密输入框
local TextBox = Instance.new("TextBox")
TextBox.Size = UDim2.new(0, 280, 0, 45)
TextBox.Position = UDim2.new(0.5, 0, 0.35, 0)
TextBox.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
TextBox.PlaceholderText = "请输入卡密..."
TextBox.Text = ""
TextBox.TextColor3 = Color3.fromRGB(255, 255, 255)
TextBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 120)
TextBox.Font = Enum.Font.Gotham
TextBox.TextSize = 16
TextBox.BorderSizePixel = 0
TextBox.Parent = AuthFrame

local BoxCorner = Instance.new("UICorner")
BoxCorner.CornerRadius = UDim.new(0, 6)
BoxCorner.Parent = TextBox

local BoxStroke = Instance.new("UIStroke")
BoxStroke.Color = Color3.fromRGB(70, 70, 70)
BoxStroke.Parent = TextBox

-- 5. 验证按钮
local VerifyBtn = Instance.new("TextButton")
VerifyBtn.Size = UDim2.new(0, 280, 0, 45)
VerifyBtn.Position = UDim2.new(0.5, 0, 0.7, 0)
VerifyBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
VerifyBtn.Text = "验证并执行"
VerifyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
VerifyBtn.Font = Enum.Font.GothamBold
VerifyBtn.TextSize = 16
VerifyBtn.BorderSizePixel = 0
VerifyBtn.Parent = AuthFrame

local BtnCorner = Instance.new("UICorner")
BtnCorner.CornerRadius = UDim.new(0, 6)
BtnCorner.Parent = VerifyBtn

-- ====== 验证逻辑 ======
-- 爸爸的专属卡密
local CorrectKey = "无解JX57"

VerifyBtn.MouseButton1Click:Connect(function()
    if TextBox.Text == CorrectKey then
        -- 验证成功
        VerifyBtn.Text = "验证成功，进入脚本..."
        VerifyBtn.TextColor3 = Color3.fromRGB(0, 255, 0)
        VerifyBtn.BackgroundColor3 = Color3.fromRGB(20, 80, 20)
        task.wait(0.8)
        
        -- 销毁验证界面，显示脚本窗口
        AuthGui:Destroy()
        
        -- 如果之前把主窗口隐藏了，这里记得让它显示出来（视你的UI库而定）
        -- 比如：Window:Show() 或者 Window:Toggle(true)
    else
        -- 验证失败
        TextBox.Text = ""
        TextBox.PlaceholderText = "卡密错误！请重试"
        BoxStroke.Color = Color3.fromRGB(255, 0, 0)
        task.wait(1.5)
        BoxStroke.Color = Color3.fromRGB(70, 70, 70)
        TextBox.PlaceholderText = "请输入卡密..."
    end
end)
-------------------------------------------------------------------------
-- Tab: 公告 (Announcements)
-------------------------------------------------------------------------
local Tab_Notice = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "公告",
})

Tab_Notice:Section({
    TextSize = 17,
    ["Title"] = "作者QQ1814947817 QQ群772490407",
    ["Icon"] = "rbxassetid://8126977772",
    TextXAlignment = "Left",
})

-------------------------------------------------------------------------
-- Tab: 通用 (General)
-------------------------------------------------------------------------
local Tab_General = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "通用",
    ["Icon"] = "rbxassetid://8126977772",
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
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/TtmScripter/OtherScript/main/Noclip"))()
    end
})

Tab_General:Toggle({
    ["Title"] = "飞檐走壁",
    ["Desc"] = "飞起来",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastebin.com/raw/zXk4Rq2r"))()
    end
})

Tab_General:Toggle({
    ["Title"] = "无限跳",
    ["Desc"] = "无限跳",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastebin.com/raw/V5PQy3y0", true))()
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
    ["Icon"] = "rbxassetid://8126977772",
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
