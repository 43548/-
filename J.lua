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
    ["Title"] = "解脚本",
    ["Author"] = "wind ui",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
})

-------------------------------------------------------------------------
-- Tab: 公告 (Announcements)
-------------------------------------------------------------------------
local Tab_Notice = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "公告",
    ["Icon"] = "rbxassetid://115466270141583",
})

Tab_Notice:Section({
    TextSize = 17,
    ["Title"] = "作者QQ1814947817 QQ群772490407",
    TextXAlignment = "Left",
})

-------------------------------------------------------------------------
-- Tab: 通用 (General)
-------------------------------------------------------------------------
local Tab_General = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "通用",
    ["Icon"] = "rbxassetid://18520370419",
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
    ["Title"] = "穿墙(可关闭)",
    ["Desc"] = "穿墙",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/TtmScripter/OtherScript/main/Noclip"))()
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

Tab_General:Button({
    ["Title"] = "飞檐走壁",
    ["Desc"] = "飞起来",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastebin.com/raw/zXk4Rq2r"))()
    end
})

Tab_General:Button({
    ["Title"] = "无限跳",
    ["Desc"] = "无限跳",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://pastebin.com/raw/V5PQy3y0", true))()
    end
})

-- 网易云音乐逻辑
Tab_General:Button({
    ["Title"] = "网易云",
    ["Desc"] = "听音乐",
    ["Callback"] = function()
        -- 这是一个内嵌的音乐播放器UI
        local MusicScript = loadstring(game:HttpGet("https://github.com/DevSloPo/Auto/raw/main/Ware-obfuscated.lua"))()
        local MusicUI = MusicScript:new("沙脚本 | 音乐")
        
        local SearchTab = MusicUI:Tab("搜索")
        local SearchSection = SearchTab:section("搜索", true)
        
        local ResultTab = MusicUI:Tab("数量")
        local ResultSection = ResultTab:section("结果", true)
        local ResultLabel = ResultSection:Label("搜索结果数量: 0")

        SearchSection:Textbox("请输入歌曲名称", "", "输入歌曲名称后按回车", function(input)
            local songName = input[1] -- 假设输入框返回table
            local encodedName = HttpService:UrlEncode(songName)
            local url = "https://music.163.com/api/search/get?s=" .. encodedName .. "&type=1&limit=100"
            
            local response = game:HttpGet(url)
            local data = HttpService:JSONDecode(response)
            
            ResultSection:Label("当前搜索: " .. songName)
            
            if data and data.result and data.result.songs then
                local songs = data.result.songs
                if #songs > 0 then
                   -- 原代码逻辑似乎在此中断，这里应该有播放逻辑，但原始代码未包含完整播放部分
                   print("找到歌曲: " .. #songs .. "首")
                   ResultLabel:Set("搜索结果数量: " .. #songs)
                else
                   print("未找到相关歌曲")
                   ResultLabel:Set("搜索结果数量: 0")
                end
            else
                print("API请求失败")
            end
        end)
        -- 占位按钮
        SearchSection:Button("开始播放音乐", function() print("没有歌曲可播放") end)
        SearchSection:Button("停止播放音乐", function() print("没有正在播放的歌曲") end)
    end
})

-------------------------------------------------------------------------
-- Tab: 其他（Other）
-------------------------------------------------------------------------
local Tab_Notice = Window:Tab({
    ["Locked"] = false,
    ["Title"] = "其他",
    ["Icon"] = "rbxassetid://6034684930"
    })
        
Tab_General:Other({
    ["Title"] = "皮脚本",
    ["Desc"] = "皮脚本",
    ["Callback"] = function()
        getgenv().XiaoPi="皮脚本QQ群1002100032" loadstring(game:HttpGet("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/QQ1002100032-Roblox-Pi-script.lua"))()
    end
})

Tab_General:Other({
    ["Title"] = "恐脚本",
    ["Desc"] = "恐脚本",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/kongbaNB/9178/refs/heads/main/恐脚本.NB"))()
    end
})

Tab_General:Other({
    ["Title"] = "99夜",
    ["Desc"] = "99夜",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/ke9460394-dot/ugik/refs/heads/main/99%E5%A4%9C%E8%99%9A%E7%A9%BA.txt"))()
    end
})

Tab_General:Other({
    ["Title"] = "叶脚本",
    ["Desc"] = "叶脚本",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/roblox-ye/QQ515966991/refs/heads/main/ROBLOX-CNVIP-XIAOYE.lua"))()))()
    end
})

Tab_General:Other({
    ["Title"] = "偷取动漫包",
    ["Desc"] = "偷取动漫包",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/xivmcm/AnimePacksHub/main/main.lua"))()
    end
})

Tab_General:Other({
    ["Title"] = "偷一个蛋",
    ["Desc"] = "偷一个蛋",
    ["Callback"] = function()
        loadstring(game:HttpGet("https://moondiety.com/loader"))()
    end
})
