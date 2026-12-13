-- ==========================================
-- 终极版 UI：导航 + 滑块 + Toggle + 全套 ESP
-- ==========================================
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- 清理旧界面
if CoreGui:FindFirstChild("JX_UltimateGui") then CoreGui.JX_UltimateGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "JX_UltimateGui"
ScreenGui.IgnoreGuiInset = true
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

-- ==========================================
-- 1. 主窗口
-- ==========================================
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 500, 0, 350)
MainFrame.Position = UDim2.new(0.5, -250, 0.5, -175)
MainFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
MainFrame.BackgroundTransparency = 0.2
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = MainFrame

-- 蓝紫渐变流光边框
local UIStroke = Instance.new("UIStroke")
UIStroke.Thickness = 1.5
UIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
UIStroke.Parent = MainFrame
local StrokeGradient = Instance.new("UIGradient")
StrokeGradient.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 150, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 0, 255))
}
StrokeGradient.Parent = UIStroke

RunService.RenderStepped:Connect(function()
    if StrokeGradient then StrokeGradient.Rotation = (StrokeGradient.Rotation + 1) % 360 end
end)

-- ==========================================
-- 2. 顶部标题栏
-- ==========================================
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 60)
TitleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
TitleBar.BackgroundTransparency = 0.1
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local DragIcon = Instance.new("TextLabel")
DragIcon.Size = UDim2.new(0, 40, 1, 0)
DragIcon.Text = "✥"
DragIcon.TextColor3 = Color3.fromRGB(0, 150, 255)
DragIcon.Font = Enum.Font.GothamBold
DragIcon.TextSize = 24
DragIcon.BackgroundTransparency = 1
DragIcon.Parent = TitleBar

local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(0, 1, 0.6, 0)
Divider.Position = UDim2.new(0, 40, 0.2, 0)
Divider.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
Divider.BorderSizePixel = 0
Divider.Parent = TitleBar

local CrownIcon = Instance.new("TextLabel")
CrownIcon.Size = UDim2.new(0, 30, 1, 0)
CrownIcon.Position = UDim2.new(0, 50, 0, 0)
CrownIcon.Text = "👑"
CrownIcon.TextColor3 = Color3.fromRGB(200, 200, 200)
CrownIcon.TextSize = 22
CrownIcon.BackgroundTransparency = 1
CrownIcon.Parent = TitleBar

local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(0, 150, 0, 20)
TitleText.Position = UDim2.new(0, 85, 0, 12)
TitleText.Text = "JX脚本 ✔️"
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleText.Font = Enum.Font.GothamBold
TitleText.TextSize = 16
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.BackgroundTransparency = 1
TitleText.Parent = TitleBar

local SubTitleText = Instance.new("TextLabel")
SubTitleText.Size = UDim2.new(0, 150, 0, 15)
SubTitleText.Position = UDim2.new(0, 85, 0, 33)
SubTitleText.Text = "Q群 772490407"
SubTitleText.TextColor3 = Color3.fromRGB(180, 180, 180)
SubTitleText.Font = Enum.Font.Gotham
SubTitleText.TextSize = 12
SubTitleText.TextXAlignment = Enum.TextXAlignment.Left
SubTitleText.BackgroundTransparency = 1
SubTitleText.Parent = TitleBar

local DateBadge = Instance.new("Frame")
DateBadge.Size = UDim2.new(0, 130, 0, 28)
DateBadge.Position = UDim2.new(0, 220, 0.5, -14)
DateBadge.BackgroundColor3 = Color3.fromRGB(60, 100, 255)
DateBadge.BorderSizePixel = 0
DateBadge.Parent = TitleBar
local BadgeCorner = Instance.new("UICorner")
BadgeCorner.CornerRadius = UDim.new(0, 14)
BadgeCorner.Parent = DateBadge

local DateText = Instance.new("TextLabel")
DateText.Size = UDim2.new(1, -10, 1, 0)
DateText.Position = UDim2.new(0, 5, 0, 0)
DateText.Text = "📅 诞生于2026.12.3"
DateText.TextColor3 = Color3.fromRGB(255, 255, 255)
DateText.Font = Enum.Font.GothamBold
DateText.TextSize = 12
DateText.BackgroundTransparency = 1
DateText.Parent = DateBadge

local function CreateTopButton(text, posX, hoverColor)
    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(0, 25, 0, 25)
    Btn.Position = UDim2.new(1, posX, 0, 18)
    Btn.BackgroundTransparency = 1
    Btn.Text = text
    Btn.TextColor3 = Color3.fromRGB(150, 150, 150)
    Btn.Font = Enum.Font.GothamBold
    Btn.TextSize = 14
    Btn.Parent = TitleBar
    Btn.MouseEnter:Connect(function() Btn.TextColor3 = hoverColor end)
    Btn.MouseLeave:Connect(function() Btn.TextColor3 = Color3.fromRGB(150, 150, 150) end)
    return Btn
end

local BtnClose = CreateTopButton("X", -30, Color3.fromRGB(255, 50, 50))
local BtnMax = CreateTopButton("□", -55, Color3.fromRGB(255, 255, 255))
local BtnMin = CreateTopButton("—", -80, Color3.fromRGB(255, 255, 255))

-- ==========================================
-- 3. 左侧侧边栏
-- ==========================================
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 100, 1, -60)
Sidebar.Position = UDim2.new(0, 0, 0, 60)
Sidebar.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
Sidebar.BackgroundTransparency = 0.2
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame

local SidebarLine = Instance.new("Frame")
SidebarLine.Size = UDim2.new(0, 1, 1, 0)
SidebarLine.Position = UDim2.new(1, -1, 0, 0)
SidebarLine.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
SidebarLine.BorderSizePixel = 0
SidebarLine.Parent = Sidebar

local NavButtons = {}
local function CreateNavButton(text, yPos)
    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(1, 0, 0, 40)
    Btn.Position = UDim2.new(0, 0, 0, yPos)
    Btn.BackgroundTransparency = 1
    Btn.Text = "  " .. text
    Btn.TextColor3 = Color3.fromRGB(150, 150, 150)
    Btn.Font = Enum.Font.GothamBold
    Btn.TextSize = 14
    Btn.TextXAlignment = Enum.TextXAlignment.Left
    Btn.Parent = Sidebar
    
    local Indicator = Instance.new("Frame")
    Indicator.Size = UDim2.new(0, 3, 0, 16)
    Indicator.Position = UDim2.new(0, 0, 0.5, -8)
    Indicator.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
    Indicator.BorderSizePixel = 0
    Indicator.Visible = false
    Indicator.Parent = Btn
    
    table.insert(NavButtons, {Btn = Btn, Indicator = Indicator, PageName = text})
    return Btn
end

CreateNavButton("通知", 10)
CreateNavButton("主要", 60)
CreateNavButton("次要", 110)

-- ==========================================
-- 4. 右侧内容区 & 分页
-- ==========================================
local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -100, 1, -60)
ContentArea.Position = UDim2.new(0, 100, 0, 60)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local function CreatePage(name)
    local Page = Instance.new("ScrollingFrame")
    Page.Name = name .. "Page"
    Page.Size = UDim2.new(1, 0, 1, 0)
    Page.BackgroundTransparency = 1
    Page.BorderSizePixel = 0
    Page.ScrollBarThickness = 2
    Page.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 100)
    Page.Visible = false
    Page.Parent = ContentArea
    return Page
end

local PageNotify = CreatePage("通知")
local PageMain = CreatePage("主要")
local PageSec = CreatePage("次要")

-- 4.1 通知页
local NotifySection = Instance.new("Frame")
NotifySection.Size = UDim2.new(1, -20, 0, 130)
NotifySection.Position = UDim2.new(0, 10, 0, 10)
NotifySection.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
NotifySection.BackgroundTransparency = 0.2
NotifySection.BorderSizePixel = 0
NotifySection.Parent = PageNotify
local SecCorner = Instance.new("UICorner")
SecCorner.CornerRadius = UDim.new(0, 8)
SecCorner.Parent = NotifySection

local T1 = Instance.new("TextLabel")
T1.Size = UDim2.new(1, -20, 0, 30)
T1.Position = UDim2.new(0, 10, 0, 15)
T1.BackgroundTransparency = 1
T1.Text = "制作人：无解"
T1.TextColor3 = Color3.fromRGB(255, 255, 255)
T1.Font = Enum.Font.GothamBold
T1.TextSize = 16
T1.TextXAlignment = Enum.TextXAlignment.Left
T1.Parent = NotifySection

local T2 = Instance.new("TextLabel")
T2.Size = UDim2.new(1, -20, 0, 30)
T2.Position = UDim2.new(0, 10, 0, 45)
T2.BackgroundTransparency = 1
T2.Text = "作者QQ: 1814947817"
T2.TextColor3 = Color3.fromRGB(180, 180, 180)
T2.Font = Enum.Font.Gotham
T2.TextSize = 14
T2.TextXAlignment = Enum.TextXAlignment.Left
T2.Parent = NotifySection

local T3 = Instance.new("TextLabel")
T3.Size = UDim2.new(1, -20, 0, 30)
T3.Position = UDim2.new(0, 10, 0, 80)
T3.BackgroundTransparency = 1
T3.Text = "免费公益，禁止倒卖！"
T3.TextColor3 = Color3.fromRGB(255, 50, 50)
T3.Font = Enum.Font.GothamBold
T3.TextSize = 14
T3.TextXAlignment = Enum.TextXAlignment.Left
T3.Parent = NotifySection


-- ==========================================
-- 核心UI组件：滑块 & Toggle
-- ==========================================
-- 滑块
local function CreateSlider(parent, title, minVal, maxVal, defaultVal, posY, callback)
    local BgFrame = Instance.new("Frame")
    BgFrame.Size = UDim2.new(1, -20, 0, 45)
    BgFrame.Position = UDim2.new(0, 10, 0, posY)
    BgFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    BgFrame.BackgroundTransparency = 0.3
    BgFrame.BorderSizePixel = 0
    BgFrame.Parent = parent
    
    local BgCorner = Instance.new("UICorner")
    BgCorner.CornerRadius = UDim.new(0, 6)
    BgCorner.Parent = BgFrame

    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Size = UDim2.new(0.7, 0, 0, 20)
    TitleLabel.Position = UDim2.new(0, 10, 0, 5)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.Text = title
    TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    TitleLabel.Font = Enum.Font.GothamBold
    TitleLabel.TextSize = 14
    TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    TitleLabel.Parent = BgFrame

    local ValLabel = Instance.new("TextLabel")
    ValLabel.Size = UDim2.new(0.3, -10, 0, 20)
    ValLabel.Position = UDim2.new(0.7, 0, 0, 5)
    ValLabel.BackgroundTransparency = 1
    ValLabel.Text = tostring(defaultVal)
    ValLabel.TextColor3 = Color3.fromRGB(0, 150, 255)
    ValLabel.Font = Enum.Font.GothamBold
    ValLabel.TextSize = 14
    ValLabel.TextXAlignment = Enum.TextXAlignment.Right
    ValLabel.Parent = BgFrame

    local BarBg = Instance.new("Frame")
    BarBg.Size = UDim2.new(1, -20, 0, 4)
    BarBg.Position = UDim2.new(0, 10, 1, -12)
    BarBg.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    BarBg.BorderSizePixel = 0
    BarBg.Parent = BgFrame
    local BarCorner = Instance.new("UICorner")
    BarCorner.CornerRadius = UDim.new(1, 0)
    BarCorner.Parent = BarBg

    local Fill = Instance.new("Frame")
    Fill.Size = UDim2.new((defaultVal - minVal) / (maxVal - minVal), 0, 1, 0)
    Fill.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
    Fill.BorderSizePixel = 0
    Fill.Parent = BarBg
    local FillCorner = Instance.new("UICorner")
    FillCorner.CornerRadius = UDim.new(1, 0)
    FillCorner.Parent = Fill

    local DragBtn = Instance.new("TextButton")
    DragBtn.Size = UDim2.new(1, 0, 1, 20)
    DragBtn.Position = UDim2.new(0, 0, 0, -8)
    DragBtn.BackgroundTransparency = 1
    DragBtn.Text = ""
    DragBtn.Parent = BarBg

    local isDragging = false
    DragBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            callback(defaultVal)
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then isDragging = false end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local percent = math.clamp((input.Position.X - BarBg.AbsolutePosition.X) / BarBg.AbsoluteSize.X, 0, 1)
            Fill.Size = UDim2.new(percent, 0, 1, 0)
            local currentValue = math.floor(minVal + (maxVal - minVal) * percent + 0.5)
            ValLabel.Text = tostring(currentValue)
            callback(currentValue)
        end
    end)
end

-- 开关 (Toggle)
local function CreateToggle(parent, title, posY, callback)
    local BgFrame = Instance.new("Frame")
    BgFrame.Size = UDim2.new(1, -20, 0, 40)
    BgFrame.Position = UDim2.new(0, 10, 0, posY)
    BgFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    BgFrame.BackgroundTransparency = 0.3
    BgFrame.BorderSizePixel = 0
    BgFrame.Parent = parent
    local BgCorner = Instance.new("UICorner")
    BgCorner.CornerRadius = UDim.new(0, 6)
    BgCorner.Parent = BgFrame

    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Size = UDim2.new(1, -60, 1, 0)
    TitleLabel.Position = UDim2.new(0, 10, 0, 0)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.Text = title
    TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    TitleLabel.Font = Enum.Font.GothamBold
    TitleLabel.TextSize = 14
    TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    TitleLabel.Parent = BgFrame

    local ToggleBtn = Instance.new("TextButton")
    ToggleBtn.Size = UDim2.new(0, 40, 0, 20)
    ToggleBtn.Position = UDim2.new(1, -50, 0.5, -10)
    ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    ToggleBtn.Text = ""
    ToggleBtn.BorderSizePixel = 0
    ToggleBtn.Parent = BgFrame
    local BtnCorner = Instance.new("UICorner")
    BtnCorner.CornerRadius = UDim.new(1, 0)
    BtnCorner.Parent = ToggleBtn

    local Circle = Instance.new("Frame")
    Circle.Size = UDim2.new(0, 16, 0, 16)
    Circle.Position = UDim2.new(0, 2, 0.5, -8)
    Circle.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
    Circle.BorderSizePixel = 0
    Circle.Parent = ToggleBtn
    local CirCorner = Instance.new("UICorner")
    CirCorner.CornerRadius = UDim.new(1, 0)
    CirCorner.Parent = Circle

    local isToggled = false
    ToggleBtn.MouseButton1Click:Connect(function()
        isToggled = not isToggled
        if isToggled then
            TweenService:Create(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(0, 150, 255)}):Play()
            TweenService:Create(Circle, TweenInfo.new(0.2), {Position = UDim2.new(1, -18, 0.5, -8)}):Play()
        else
            TweenService:Create(ToggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(50, 50, 50)}):Play()
            TweenService:Create(Circle, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, -8)}):Play()
        end
        callback(isToggled)
    end)
end

-- ==========================================
-- 4.2 主要页：滑块 + 无限跳 + 穿墙
-- ==========================================
CreateSlider(PageMain, "移动速度", 16, 300, 16, 10, function(val)
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
    if hum then hum.WalkSpeed = val end
end)

CreateSlider(PageMain, "跳跃高度", 50, 500, 50, 65, function(val)
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
    if hum then hum.UseJumpPower = true; hum.JumpPower = val end
end)

CreateSlider(PageMain, "视野广角", 70, 120, 70, 120, function(val)
    workspace.CurrentCamera.FieldOfView = val
end)

CreateSlider(PageMain, "全局重力", 0, 196, 196, 175, function(val)
    workspace.Gravity = val
end)

-- 无限跳
local infJumpEnabled = false
CreateToggle(PageMain, "无限跳跃", 230, function(state)
    infJumpEnabled = state
end)
UserInputService.JumpRequest:Connect(function()
    if infJumpEnabled then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

-- 穿墙
local noclipEnabled = false
CreateToggle(PageMain, "穿墙模式", 280, function(state)
    noclipEnabled = state
end)
RunService.Stepped:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
        for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then
                v.CanCollide = false
            end
        end
    end
end)


-- ==========================================
-- 4.3 次要页：透视（ESP）系统
-- ==========================================
-- 主开关
local espMaster = false
CreateToggle(PageSec, "开启透视 (ESP)", 10, function(state)
    espMaster = state
    if not state then
        -- 清理所有玩家的透视
        for _, plr in pairs(Players:GetPlayers()) do
            if plr.Character then
                local hl = plr.Character:FindFirstChild("JX_Highlight")
                if hl then hl:Destroy() end
            end
            local espGui = CoreGui:FindFirstChild("JX_ESP_" .. plr.Name)
            if espGui then espGui:Destroy() end
        end
    end
end)

-- 子开关状态
local espHighlight = true
local espBox = true
local espName = true
local espDist = true

CreateToggle(PageSec, "高亮 (绿色)", 60, function(state) espHighlight = state end)
CreateToggle(PageSec, "方框 (绿色)", 110, function(state) espBox = state end)
CreateToggle(PageSec, "名称", 160, function(state) espName = state end)
CreateToggle(PageSec, "距离", 210, function(state) espDist = state end)

-- ESP 渲染引擎
RunService.RenderStepped:Connect(function()
    local players = Players:GetPlayers()
    for _, plr in pairs(players) do
        if plr ~= LocalPlayer and plr.Character then
            local char = plr.Character
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local head = char:FindFirstChild("Head")
            local hum = char:FindFirstChild("Humanoid")

            -- 清理逻辑
            if not espMaster or not hrp or not head or not hum or hum.Health <= 0 then
                local hl = char:FindFirstChild("JX_Highlight")
                if hl then hl:Destroy() end
                local espGui = CoreGui:FindFirstChild("JX_ESP_" .. plr.Name)
                if espGui then espGui:Destroy() end
                continue
            end

            -- 1. 高亮逻辑
            if espHighlight then
                if not char:FindFirstChild("JX_Highlight") then
                    local highlight = Instance.new("Highlight")
                    highlight.Name = "JX_Highlight"
                    highlight.FillColor = Color3.fromRGB(0, 255, 0)
                    highlight.OutlineColor = Color3.fromRGB(0, 255, 0)
                    highlight.FillTransparency = 0.5
                    highlight.OutlineTransparency = 0
                    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    highlight.Parent = char
                end
            else
                local hl = char:FindFirstChild("JX_Highlight")
                if hl then hl:Destroy() end
            end

            -- 2. 方框 / 文字逻辑
            if espBox or espName or espDist then
                -- 初始化专属的 ScreenGui
                local espGui = CoreGui:FindFirstChild("JX_ESP_" .. plr.Name)
                if not espGui then
                    espGui = Instance.new("ScreenGui")
                    espGui.Name = "JX_ESP_" .. plr.Name
                    espGui.ResetOnSpawn = false
                    espGui.Parent = CoreGui
                end

                -- 计算屏幕坐标
                local hrpPos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(hrp.Position)
                local headPos = workspace.CurrentCamera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))

                if onScreen then
                    local height = math.abs(headPos.Y - hrpPos.Y) * 1.5
                    local width = height * 0.6

                    -- 方框
                    if espBox then
                        local box = espGui:FindFirstChild("Box")
                        if not box then
                            box = Instan                        if not box then
                            box = Instance.new("Frame")
                            box.Name = "Box"
                            box.BackgroundTransparency = 1
                            box.BorderSizePixel = 0
                            box.Parent = espGui
                            
                            local stroke = Instance.new("UIStroke")
                            stroke.Color = Color3.fromRGB(0, 255, 0)
                            stroke.Thickness = 1.5
                            stroke.Parent = box
                        end
                        box.Size = UDim2.new(0, width, 0, height)
                        box.Position = UDim2.new(0, headPos.X - width/2, 0, headPos.Y)
                        box.Visible = true
                    elseif espGui:FindFirstChild("Box") then
                        espGui.Box.Visible = false
                    end

                    -- 名称与距离
                    if espName or espDist then
                        local text = espGui:FindFirstChild("NameText")
                        if not text then
                            text = Instance.new("TextLabel")
                            text.Name = "NameText"
                            text.BackgroundTransparency = 1
                            text.TextColor3 = Color3.fromRGB(0, 255, 0)
                            text.Font = Enum.Font.GothamBold
                            text.TextSize = 12
                            text.Parent = espGui
                        end
                        local dist = math.floor((LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and (LocalPlayer.Character.HumanoidRootPart.Position - hrp.Position).Magnitude) or 0)
                        
                        local displayStr = ""
                        if espName then displayStr = plr.Name end
                        if espDist then displayStr = displayStr .. " [" .. dist .. "m]" end
                        text.Text = displayStr
                        
                        text.Size = UDim2.new(0, 200, 0, 15)
                        text.Position = UDim2.new(0, headPos.X - 100, 0, headPos.Y - 18)
                        text.Visible = true
                    elseif espGui:FindFirstChild("NameText") then
                        espGui.NameText.Visible = false
                    end
                else
                    -- 不在屏幕上，隐藏组件
                    for _, v in pairs(espGui:GetChildren()) do
                        if v:IsA("Frame") or v:IsA("TextLabel") then v.Visible = false end
                    end
                end
            end
        end
    end
end)

-- ==========================================
-- 5. 切换页面逻辑
-- ==========================================
local function SwitchPage(pageName)
    PageNotify.Visible = false
    PageMain.Visible = false
    PageSec.Visible = false
    
    for _, obj in pairs(NavButtons) do
        obj.Btn.TextColor3 = Color3.fromRGB(150, 150, 150)
        obj.Indicator.Visible = false
    end
    
    if pageName == "通知" then PageNotify.Visible = true
    elseif pageName == "主要" then PageMain.Visible = true
    elseif pageName == "次要" then PageSec.Visible = true end
    
    for _, obj in pairs(NavButtons) do
        if obj.PageName == pageName then
            obj.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            obj.Indicator.Visible = true
        end
    end
end

for _, obj in pairs(NavButtons) do
    obj.Btn.MouseButton1Click:Connect(function()
        SwitchPage(obj.PageName)
    end)
end

SwitchPage("主要")

-- ==========================================
-- 6. 胶囊形态
-- ==========================================
local CapsuleMode = Instance.new("Frame")
CapsuleMode.Name = "CapsuleMode"
CapsuleMode.Size = UDim2.new(1, 0, 1, 0)
CapsuleMode.BackgroundTransparency = 1
CapsuleMode.Visible = false
CapsuleMode.Parent = MainFrame

local CapDragIcon = Instance.new("TextLabel")
CapDragIcon.Size = UDim2.new(0, 40, 1, 0)
CapDragIcon.Text = "✥"
CapDragIcon.TextColor3 = Color3.fromRGB(0, 150, 255)
CapDragIcon.Font = Enum.Font.GothamBold
CapDragIcon.TextSize = 24
CapDragIcon.BackgroundTransparency = 1
CapDragIcon.Parent = CapsuleMode

local CapDivider = Instance.new("Frame")
CapDivider.Size = UDim2.new(0, 1, 0.6, 0)
CapDivider.Position = UDim2.new(0, 40, 0.2, 0)
CapDivider.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
CapDivider.BorderSizePixel = 0
CapDivider.Parent = CapsuleMode

local CapCrown = Instance.new("TextLabel")
CapCrown.Size = UDim2.new(0, 30, 1, 0)
CapCrown.Position = UDim2.new(0, 45, 0, 0)
CapCrown.Text = "👑"
CapCrown.TextColor3 = Color3.fromRGB(200, 200, 200)
CapCrown.TextSize = 20
CapCrown.BackgroundTransparency = 1
CapCrown.Parent = CapsuleMode

local CapTitle = Instance.new("TextLabel")
CapTitle.Size = UDim2.new(1, -180, 0, 20)
CapTitle.Position = UDim2.new(0, 75, 0, 8)
CapTitle.Text = "JX脚本 ✔️"
CapTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
CapTitle.Font = Enum.Font.GothamBold
CapTitle.TextSize = 14
CapTitle.TextXAlignment = Enum.TextXAlignment.Left
CapTitle.BackgroundTransparency = 1
CapTitle.Parent = CapsuleMode

local CapSubTitle = Instance.new("TextLabel")
CapSubTitle.Size = UDim2.new(1, -180, 0, 15)
CapSubTitle.Position = UDim2.new(0, 75, 0, 26)
CapSubTitle.Text = "Q群 772490407"
CapSubTitle.TextColor3 = Color3.fromRGB(180, 180, 180)
CapSubTitle.Font = Enum.Font.Gotham
CapSubTitle.TextSize = 11
CapSubTitle.TextXAlignment = Enum.TextXAlignment.Left
CapSubTitle.BackgroundTransparency = 1
CapSubTitle.Parent = CapsuleMode

local CapDateBadge = Instance.new("Frame")
CapDateBadge.Size = UDim2.new(0, 120, 0, 26)
CapDateBadge.Position = UDim2.new(1, -130, 0.5, -13)
CapDateBadge.BackgroundColor3 = Color3.fromRGB(60, 100, 255)
CapDateBadge.BorderSizePixel = 0
CapDateBadge.Parent = CapsuleMode
local CapBadgeCorner = Instance.new("UICorner")
CapBadgeCorner.CornerRadius = UDim.new(0, 13)
CapBadgeCorner.Parent = CapDateBadge

local CapDateText = Instance.new("TextLabel")
CapDateText.Size = UDim2.new(1, -10, 1, 0)
CapDateText.Position = UDim2.new(0, 5, 0, 0)
CapDateText.Text = "📅 诞生于2026.12.3"
CapDateText.TextColor3 = Color3.fromRGB(255, 255, 255)
CapDateText.Font = Enum.Font.GothamBold
CapDateText.TextSize = 11
CapDateText.BackgroundTransparency = 1
CapDateText.Parent = CapDateBadge

-- ==========================================
-- 7. 关闭确认弹窗
-- ==========================================
local ConfirmGui = Instance.new("Frame")
ConfirmGui.Size = UDim2.new(1, 0, 1, 0)
ConfirmGui.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
ConfirmGui.BackgroundTransparency = 0.5
ConfirmGui.Visible = false
ConfirmGui.ZIndex = 10
ConfirmGui.Parent = ScreenGui

local ConfirmBox = Instance.new("Frame")
ConfirmBox.Size = UDim2.new(0, 250, 0, 130)
ConfirmBox.Position = UDim2.new(0.5, -125, 0.5, -65)
ConfirmBox.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
ConfirmBox.BorderSizePixel = 0
ConfirmBox.ZIndex = 11
ConfirmBox.Parent = ConfirmGui
local ConfirmCorner = Instance.new("UICorner")
ConfirmCorner.CornerRadius = UDim.new(0, 8)
ConfirmCorner.Parent = ConfirmBox

local ConfirmText = Instance.new("TextLabel")
ConfirmText.Size = UDim2.new(1, 0, 0, 60)
ConfirmText.Text = "是否确认关闭脚本？"
ConfirmText.TextColor3 = Color3.fromRGB(255, 255, 255)
ConfirmText.Font = Enum.Font.GothamBold
ConfirmText.TextSize = 16
ConfirmText.BackgroundTransparency = 1
ConfirmText.ZIndex = 12
ConfirmText.Parent = ConfirmBox

local YesBtn = Instance.new("TextButton")
YesBtn.Size = UDim2.new(0.4, 0, 0, 35)
YesBtn.Position = UDim2.new(0.05, 0, 0.65, 0)
YesBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
YesBtn.Text = "关闭"
YesBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
YesBtn.Font = Enum.Font.GothamBold
YesBtn.ZIndex = 12
YesBtn.Parent = ConfirmBox
local YesCorner = Instance.new("UICorner")
YesCorner.CornerRadius = UDim.new(0, 6)
YesCorner.Parent = YesBtn

local NoBtn = Instance.new("TextButton")
NoBtn.Size = UDim2.new(0.4, 0, 0, 35)
NoBtn.Position = UDim2.new(0.55, 0, 0.65, 0)
NoBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
NoBtn.Text = "不关闭"
NoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
NoBtn.Font = Enum.Font.GothamBold
NoBtn.ZIndex = 12
NoBtn.Parent = ConfirmBox
local NoCorner = Instance.new("UICorner")
NoCorner.CornerRadius = UDim.new(0, 6)
NoCorner.Parent = NoBtn

-- ==========================================
-- 8. 逻辑控制 (关闭、放大、缩小、拖拽)
-- ==========================================
BtnClose.MouseButton1Click:Connect(function() ConfirmGui.Visible = true end)
YesBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)
NoBtn.MouseButton1Click:Connect(function() ConfirmGui.Visible = false end)

local isMaximized = false
local originalSize = MainFrame.Size
local originalPos = MainFrame.Position
BtnMax.MouseButton1Click:Connect(function()
    isMaximized = not isMaximized
    if isMaximized then MainFrame:TweenSizeAndPosition(UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.3, true)
    else MainFrame:TweenSizeAndPosition(originalSize, originalPos, Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.3, true) end
end)

local isCapsule = false
BtnMin.MouseButton1Click:Connect(function()
    isCapsule = true
    TitleBar.Visible = false
    Sidebar.Visible = false
    ContentArea.Visible = false
    CapsuleMode.Visible = true
    UIStroke.Thickness = 2.5
    TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 320, 0, 50), BackgroundTransparency = 0.3}):Play()
    UICorner.CornerRadius = UDim.new(0, 25)
end)

local function RestoreFromCapsule()
    if not isCapsule then return end
    isCapsule = false
    UIStroke.Thickness = 1.5
    UICorner.CornerRadius = UDim.new(0, 8)
    TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, 500, 0, 350), BackgroundTransparency = 0.2}):Play()
    task.wait(0.3)
    if not isCapsule then
        TitleBar.Visible = true
        Sidebar.Visible = true
        ContentArea.Visible = true
        CapsuleMode.Visible = false
    end
end

CapDateBadge.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then RestoreFromCapsule() end
end)

local dragging, dragInput, dragStart, startPos
local function SetupDrag(dragArea)
    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = MainFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    dragArea.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
end
SetupDrag(TitleBar)
SetupDrag(CapsuleMode)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
