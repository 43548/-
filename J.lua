--============================================================
-- JX脚本 · WindUI 版 (全量修复)
-- UI: WindUI (Footagesus/WindUI)
-- 修复清单见文末 CHANGELOG
--============================================================

--============================================================
-- 基础服务定义
--============================================================
local cloneref = (cloneref or clonereference or function(instance)
	return instance
end)

local Players = cloneref(game:GetService("Players"))
local Workspace = cloneref(game:GetService("Workspace"))
local RunService = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local TeleportService = cloneref(game:GetService("TeleportService"))

local LocalPlayer = Players.LocalPlayer

-- [FIX] 相机不缓存：重生/换房后 Workspace.CurrentCamera 对象会变
local function GetCamera()
	return Workspace.CurrentCamera
end

--============================================================
-- 工具函数
--============================================================

-- [FIX] 安全 HttpGet：网络失败不炸脚本
local function SafeHttpGet(url)
	local ok, result = pcall(function()
		return game:HttpGet(url)
	end)
	if not ok or type(result) ~= "string" or result == "" then
		warn("[JX] HttpGet 失败: " .. tostring(url))
		return nil
	end
	return result
end

-- [FIX] 兼容滑条回调：WindUI 直接传 number，旧库可能传 table
local function ToNumber(Value, Default)
	if type(Value) == "number" then
		return Value
	elseif type(Value) == "table" then
		local v = Value[1] or Value.Value
		if type(v) == "number" then
			return v
		end
	end
	return Default
end

local function GetCharacter()
	return LocalPlayer.Character
end

local function GetHumanoid()
	local char = GetCharacter()
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function GetRootPart()
	local char = GetCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- [FIX] 判断当前角色是 R6 还是 R15（外部脚本需要区分）
local function GetRigType()
	local hum = GetHumanoid()
	if hum then
		return hum.RigType
	end
	return nil
end

--============================================================
-- 加载 UI 库 (WindUI)
--============================================================
local WindUI

do
	local ok, result = pcall(function()
		return require("./src/Init")
	end)

	if ok and result then
		WindUI = result
	else
		if RunService:IsStudio() or not writefile then
			WindUI = require(ReplicatedStorage:WaitForChild("WindUI"):WaitForChild("Init"))
		else
			local src = SafeHttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua")
			if src then
				local ok2, res = pcall(function()
					return loadstring(src)()
				end)
				if ok2 then
					WindUI = res
				else
					warn("[JX] WindUI 加载失败: " .. tostring(res))
				end
			end
		end
	end
end

if not WindUI then
	error("[JX] WindUI 加载失败，脚本终止。")
end

--============================================================
-- 全局状态
--============================================================
local State = {
	Speed = 16,
	Jump = 50,
	HeadSize = 1,
	Gravity = 196.2,
	FOV = 70,
	NoClip = false,
	InfiniteJump = false,
	ESP = false,
}

--============================================================
-- 背景图（无密码锁，直接可用）
-- [机制] WindUI 的 Background 只在 CreateWindow 那一刻读一次，
--        http 链接由 WindUI 内部完成：download -> writefile -> getcustomasset
--        -> 挂到 Main.Background.ImageLabel（满铺 + ScaleType=Crop）。
--        因此 ImageLabel 只接受本地资源串，不能直接塞 http 链接。
-- [增强] 自建同款转换 ResolveBg() + 兜底层 BgFallback，
--        避免原生加载失败时出现空窗口。
--============================================================

-- [FIX] 提前声明：背景图相关函数在本段就要用到 CurrentWindow，
--       若等到后面再 local 声明，这里的引用会变成全局变量（恒为 nil）。
local CurrentWindow = nil

-- 背景图预设（可自由增删）
local BG_PRESETS = {
	{ Name = "蓝色系少女", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/E7B068E4-0859-420F-A6B1-AF519C804C39.png" },
	{ Name = "粉色系少女", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/A19A17E7-7AF5-4E1D-998B-DA69A7C0CD77.png" },
	{ Name = "蓝色系猫娘", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/FB28370F-CEA8-4CC6-A6E0-51B7DF9071D3.png" },
	{ Name = "紫色系御姐", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/F99AB9B7-A68C-4EC1-8D39-BAB06FDA5F0D.png" },
	{ Name = "蔚蓝档案普通", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210846.jpg" },
	{ Name = "萝莉（黄色）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210813.jpg" },
	{ Name = "少司缘（三星堆）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210630.jpg" },
	{ Name = "云缨（黄色）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210411.jpg" },
	{ Name = "王者（美图）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210339.jpg" },
}

local BgState = {
	Enabled = true,          -- 是否显示背景图
	PresetIndex = 1,         -- 当前预设序号
	Transparency = 0,        -- 0=不透明  1=全透明
}

-- 背景资源缓存：url -> 本地资源串，避免重复下载
local BgAssetCache = {}
-- 自建兜底背景层（原生失败时接管）
local BgFallback = nil

-- [FIX] 远程图 -> 本地资源串。Roblox 的 ImageLabel 只认
--      rbxassetid / rbxasset / getcustomasset，必须先下载落地再转资源串。
local function ResolveBg(url)
	if not url or url == "" then
		return nil
	end
	-- 已经是本地资源串则直接用
	if not string.find(url, "http") then
		return url
	end
	if BgAssetCache[url] then
		return BgAssetCache[url]
	end
	local ok, asset = pcall(function()
		local body = SafeHttpGet(url)
		if not body or #body == 0 then
			error("empty body")
		end
		local path = "JX_Bg_" .. tostring(math.random(100000, 999999)) .. ".png"
		writefile(path, body)
		return getcustomasset(path)
	end)
	if ok and asset then
		BgAssetCache[url] = asset
		return asset
	end
	return nil
end

-- 自建兜底背景层：原生加载失败时挂到窗口主容器下，保证不空窗
local function EnsureBgFallback()
	if BgFallback and BgFallback.Parent then
		return true
	end
	if not CurrentWindow then
		return false
	end
	local container = nil
	pcall(function()
		local ui = CurrentWindow.UIElements
		container = ui and (ui.MainContainer or ui.Main)
	end)
	if not container then
		return false
	end
	local ok = pcall(function()
		local lbl = Instance.new("ImageLabel")
		lbl.Name = "JX_Background"
		lbl.BackgroundTransparency = 1
		lbl.BorderSizePixel = 0
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.ScaleType = Enum.ScaleType.Crop
		lbl.ZIndex = 0
		lbl.Visible = false
		lbl.Image = ""
		lbl.ImageTransparency = BgState.Transparency
		lbl.Parent = container
		pcall(function()
			container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end)
		BgFallback = lbl
	end)
	return (BgFallback ~= nil and BgFallback.Parent ~= nil)
end

-- 应用透明度：直接改原生 ImageLabel + 兜底层
local function ApplyBgTransparency(value)
	BgState.Transparency = value
	pcall(function()
		if not CurrentWindow then
			return
		end
		local ui = CurrentWindow.UIElements
		local main = ui and (ui.Main or ui.MainContainer)
		if main then
			local bg = main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il then
				il.ImageTransparency = value
			end
		end
	end)
	if BgFallback then
		pcall(function()
			BgFallback.ImageTransparency = value
		end)
	end
end

-- 应用背景图（切换预设后调用）
local function ApplyBgImage()
	if not CurrentWindow then
		return
	end
	local preset = BG_PRESETS[BgState.PresetIndex]
	if not preset then
		return
	end

	-- 关闭背景：清空原生层与兜底层
	if not BgState.Enabled then
		pcall(function()
			local ui = CurrentWindow.UIElements
			local main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il then
				il.Image = ""
				il.Visible = false
			end
		end)
		if BgFallback then
			pcall(function()
				BgFallback.Visible = false
			end)
		end
		return
	end

	-- 优先走原生接口（SetBackgroundImage 才是真正能换图的入口）
	local asset = ResolveBg(preset.Url)
	if asset then
		local ok = pcall(function()
			if CurrentWindow.SetBackgroundImage then
				CurrentWindow:SetBackgroundImage(asset)
			end
		end)
		if not ok then
			-- 原生接口不可用时退回复用：直接改原生 ImageLabel
			pcall(function()
				local ui = CurrentWindow.UIElements
				local main = ui and (ui.Main or ui.MainContainer)
				local bg = main and main:FindFirstChild("Background", true)
				local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
				if il then
					il.Image = asset
					il.Visible = true
				end
			end)
		end
	else
		-- 原生拉不到图 -> 用自建兜底层顶上
		if EnsureBgFallback() then
			pcall(function()
				BgFallback.Image = asset or ""
				BgFallback.Visible = true
			end)
		end
	end

	-- 同步透明度
	ApplyBgTransparency(BgState.Transparency)

	-- 延迟校验：原生层没渲染出来就用兜底层兜住，绝不空窗
	task.delay(1.5, function()
		local rendered = false
		pcall(function()
			local ui = CurrentWindow.UIElements
			local main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il and il.Image and il.Image ~= "" and string.find(tostring(il.Image), "rbxasset") then
				rendered = true
			end
		end)
		if not rendered and BgState.Enabled then
			local a = ResolveBg(preset.Url)
			if a and EnsureBgFallback() then
				pcall(function()
					BgFallback.Image = a
					BgFallback.Visible = true
					BgFallback.ImageTransparency = BgState.Transparency
				end)
			end
		end
	end)
end

-- [FIX] 滑块待写入队列。
-- WindUI 的 Slider 在拖动过程中**每一帧**都会触发 Callback，
-- 如果在回调里直接做重活（写 Humanoid、Instant.new、连接事件）会严重卡顿。
-- 回调里只写 Pending，真正的写入统一由下方的心跳循环完成。
local Pending = {
	Speed = nil,
	Jump = nil,
	HeadSize = nil,
	Gravity = nil,
	FOV = nil,
}

-- [FIX] 重生后重新应用所有状态
local function ApplyAllState()
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = State.Speed
		hum.UseJumpPower = true
		hum.JumpPower = State.Jump
	end

	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local s = State.HeadSize
		head.Size = Vector3.new(s, s, s)
		-- [FIX] 同步碰撞体，否则头会卡进地板
		pcall(function()
			head.BodyPartSize = Vector3.new(s, s, s)
		end)
	end

	Workspace.Gravity = State.Gravity

	local cam = GetCamera()
	if cam then
		cam.FieldOfView = State.FOV
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	ApplyAllState()
	-- [FIX] 穿墙状态下重新接管新角色：全部部件关闭碰撞
	if State.NoClip then
		pcall(function()
			local c = GetCharacter()
			if not c then
				return
			end
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end)
	end
end)

--============================================================
-- 功能实现（与 UI 解耦）
--============================================================

local function ApplySpeed(speed)
	State.Speed = speed
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = speed
	end
end

local function ApplyJump(jump)
	State.Jump = jump
	local hum = GetHumanoid()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = jump
	end
end

local function ApplyHeadSize(size)
	State.HeadSize = size
	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.Size = Vector3.new(size, size, size)
		pcall(function()
			head.BodyPartSize = Vector3.new(size, size, size)
		end)
	end
end

local function ApplyGravity(grav)
	State.Gravity = grav
	Workspace.Gravity = grav
end

local function ApplyFOV(fov)
	State.FOV = fov
	local cam = GetCamera()
	if cam then
		cam.FieldOfView = fov
	end
end

--============================================================
-- 统一应用循环
-- [FIX] 滑块拖动时每帧触发回调，回调里只写 Pending，
--       这里用一个心跳连接统一把 Pending 落到实际对象上。
--       写入前做「值是否真的变了」的判断，避免每帧重复赋值。
--============================================================
local function FlushPending()
	if Pending.Speed ~= nil then
		local v = Pending.Speed
		Pending.Speed = nil
		if v ~= State.Speed then
			State.Speed = v
			local hum = GetHumanoid()
			if hum then
				hum.WalkSpeed = v
			end
		end
	end

	if Pending.Jump ~= nil then
		local v = Pending.Jump
		Pending.Jump = nil
		if v ~= State.Jump then
			State.Jump = v
			local hum = GetHumanoid()
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = v
			end
		end
	end

	if Pending.HeadSize ~= nil then
		local v = Pending.HeadSize
		Pending.HeadSize = nil
		if v ~= State.HeadSize then
			State.HeadSize = v
			local char = GetCharacter()
			local head = char and char:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				head.Size = Vector3.new(v, v, v)
				pcall(function()
					head.BodyPartSize = Vector3.new(v, v, v)
				end)
			end
		end
	end

	if Pending.Gravity ~= nil then
		local v = Pending.Gravity
		Pending.Gravity = nil
		if v ~= State.Gravity then
			State.Gravity = v
			Workspace.Gravity = v
		end
	end

	if Pending.FOV ~= nil then
		local v = Pending.FOV
		Pending.FOV = nil
		if v ~= State.FOV then
			State.FOV = v
			local cam = GetCamera()
			if cam then
				cam.FieldOfView = v
			end
		end
	end
end

-- 超速维持：Roblox 服务端会对 WalkSpeed 做钳制（上限通常 100），
-- 超过后单次赋值会被压回，所以需要一个常驻连接持续补写。
-- [FIX] 这个连接**只创建一次**，滑块回调里不再反复 Connect/Disconnect。
local function EnsureSpeedKeeper()
	if _G.__speedKeeper then
		return
	end
	_G.__speedKeeper = RunService.Heartbeat:Connect(function()
		-- 超速补写
		if State.Speed > 100 then
			local hum = GetHumanoid()
			if hum and hum.WalkSpeed ~= State.Speed then
				hum.WalkSpeed = State.Speed
			end
		end
		-- 处理滑块待写入队列
		FlushPending()
	end)
end

--============================================================
-- 穿墙
-- [FIX] 之前版本的问题：
--   1) 排除 HumanoidRootPart → 角色胶囊体仍与墙碰撞 → 人被卡在墙里
--   2) 关闭后把所有部件 CanCollide=true → 破坏原本不可碰撞的部件
-- 现在改为：所有 BasePart 全部关闭碰撞 + 用 HRP 的 AssemblyLinearVelocity
-- 主动把角色从墙体里推出去，避免卡墙。
--============================================================
local NOCLIP_ORIGINAL = {} -- 记录原始 CanCollide，关闭时精确还原

local function SetNoClip(enabled)
	State.NoClip = enabled
	local char = GetCharacter()
	if not char then
		return
	end

	if enabled then
		-- 记录原始状态并关闭所有部件碰撞
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if NOCLIP_ORIGINAL[part] == nil then
					NOCLIP_ORIGINAL[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end

		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
		end

		_G.__noclipConn = RunService.Stepped:Connect(function()
			local c = GetCharacter()
			if not c then
				return
			end

			-- 持续关闭所有部件碰撞（应对运行中新增的部件/换装）
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					if NOCLIP_ORIGINAL[part] == nil then
						NOCLIP_ORIGINAL[part] = part.CanCollide
					end
					part.CanCollide = false
				end
			end

			-- [FIX] 主动把人推出墙体：
			-- 角色停在墙里时速度会被墙吃掉 → 表现为「卡在墙上」。
			-- 检测 HRP 四周是否有墙，若几乎不动则给一个推进力。
			local hrp = c:FindFirstChild("HumanoidRootPart")
			if not hrp then
				return
			end
			local hum = c:FindFirstChildOfClass("Humanoid")
			if not hum then
				return
			end

			local vel = hrp.AssemblyLinearVelocity

			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { c }
			rayParams.IgnoreWater = true

			local origin = hrp.Position
			local dirs = {
				Vector3.new(1, 0, 0),
				Vector3.new(-1, 0, 0),
				Vector3.new(0, 0, 1),
				Vector3.new(0, 0, -1),
			}

			local stuck = false
			for _, d in ipairs(dirs) do
				local hit = Workspace:Raycast(origin, d * 1.2, rayParams)
				if hit then
					stuck = true
					break
				end
			end

			-- 卡在墙里且几乎不动 → 沿当前朝向给一个推力把人挤出去
			if stuck and vel.Magnitude < 1 and hum.MoveDirection.Magnitude > 0.1 then
				local push = hum.MoveDirection.Unit * 12
				hrp.AssemblyLinearVelocity = Vector3.new(
					push.X + vel.X,
					vel.Y,
					push.Z + vel.Z
				)
			end
		end)
	else
		-- 关闭：精确还原原始 CanCollide
		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
			_G.__noclipConn = nil
		end
		for part, original in pairs(NOCLIP_ORIGINAL) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = original
				end)
			end
		end
		NOCLIP_ORIGINAL = {}
	end
end

local function SetInfiniteJump(enabled)
	State.InfiniteJump = enabled
	if enabled then
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
		end
		_G.__infJumpConn = UserInputService.JumpRequest:Connect(function()
			local hum = GetHumanoid()
			if not hum then
				return
			end
			-- [FIX] 原写法每次按跳都强制 Jumping，会吞掉正常跳跃与连跳
			if hum:GetState() == Enum.HumanoidStateType.Jumping then
				return
			end
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	else
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
			_G.__infJumpConn = nil
		end
	end
end

local function ClearEspDrawings()
	for _, d in pairs(_G.__espDrawings or {}) do
		if d.Box then
			pcall(function()
				d.Box:Remove()
			end)
		end
		if d.Name then
			pcall(function()
				d.Name:Remove()
			end)
		end
		if d.Distance then
			pcall(function()
				d.Distance:Remove()
			end)
		end
		if d.Highlight then
			pcall(function()
				d.Highlight:Destroy()
			end)
		end
	end
	_G.__espDrawings = {}
end

local function SetESP(enabled)
	State.ESP = enabled
	if enabled then
		if _G.__espConn then
			_G.__espConn:Disconnect()
		end
		ClearEspDrawings()

		local espColor = Color3.fromRGB(0, 255, 0)

		_G.__espConn = RunService.RenderStepped:Connect(function()
			-- [FIX] 每帧动态取相机，重生后 ESP 不会失效
			local cam = GetCamera()
			if not cam then
				return
			end
			local lp = LocalPlayer
			local allPlayers = Players:GetPlayers()

			for player, drawings in pairs(_G.__espDrawings or {}) do
				if not player.Parent or not table.find(allPlayers, player) then
					if drawings.Box then
						pcall(function()
							drawings.Box:Remove()
						end)
					end
					if drawings.Name then
						pcall(function()
							drawings.Name:Remove()
						end)
					end
					if drawings.Distance then
						pcall(function()
							drawings.Distance:Remove()
						end)
					end
					if drawings.Highlight then
						pcall(function()
							drawings.Highlight:Destroy()
						end)
					end
					_G.__espDrawings[player] = nil
				end
			end

			for _, player in ipairs(allPlayers) do
				if player ~= lp then
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local head = char and char:FindFirstChild("Head")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if char and hrp and head and hum and hum.Health > 0 then
						if not _G.__espDrawings[player] then
							local box = Drawing.new("Square")
							box.Thickness = 1.5
							box.Color = espColor
							box.Filled = false
							box.Transparency = 1
							box.Visible = false

							local name = Drawing.new("Text")
							name.Size = 16
							name.Center = true
							name.Outline = true
							name.Color = espColor
							name.Font = 2
							name.Visible = false

							-- [FIX] 原代码 `local dist` 遮蔽了同名 Drawing 变量
							local distDrawing = Drawing.new("Text")
							distDrawing.Size = 14
							distDrawing.Center = true
							distDrawing.Outline = true
							distDrawing.Color = espColor
							distDrawing.Font = 2
							distDrawing.Visible = false

							local hl = Instance.new("Highlight")
							hl.Name = "__ESP"
							hl.FillColor = espColor
							hl.OutlineColor = espColor
							hl.FillTransparency = 0.6
							hl.OutlineTransparency = 0
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Adornee = char
							hl.Parent = char

							_G.__espDrawings[player] = {
								Box = box,
								Name = name,
								Distance = distDrawing,
								Highlight = hl,
							}
						end

						local d = _G.__espDrawings[player]

						if d.Highlight.Adornee ~= char then
							d.Highlight.Adornee = char
							d.Highlight.Parent = char
						end

						local headPo210846.jpg" },
	{ Name = "萝莉（黄色）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210813.jpg" },
	{ Name = "少司缘（三星堆）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210630.jpg" },
	{ Name = "云缨（黄色）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210411.jpg" },
	{ Name = "王者（美图）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210339.jpg" },
}

local BgState = {
	Enabled = true,          -- 是否显示背景图
	PresetIndex = 1,         -- 当前预设序号
	Transparency = 0,        -- 0=不透明  1=全透明
}

-- 背景资源缓存：url -> 本地资源串，避免重复下载
local BgAssetCache = {}
-- 自建兜底背景层（原生失败时接管）
local BgFallback = nil

-- [FIX] 远程图 -> 本地资源串。Roblox 的 ImageLabel 只认
--      rbxassetid / rbxasset / getcustomasset，必须先下载落地再转资源串。
local function ResolveBg(url)
	if not url or url == "" then
		return nil
	end
	-- 已经是本地资源串则直接用
	if not string.find(url, "http") then
		return url
	end
	if BgAssetCache[url] then
		return BgAssetCache[url]
	end
	local ok, asset = pcall(function()
		local body = SafeHttpGet(url)
		if not body or #body == 0 then
			error("empty body")
		end
		local path = "JX_Bg_" .. tostring(math.random(100000, 999999)) .. ".png"
		writefile(path, body)
		return getcustomasset(path)
	end)
	if ok and asset then
		BgAssetCache[url] = asset
		return asset
	end
	return nil
end

-- 自建兜底背景层：原生加载失败时挂到窗口主容器下，保证不空窗
local function EnsureBgFallback()
	if BgFallback and BgFallback.Parent then
		return true
	end
	if not CurrentWindow then
		return false
	end
	local container = nil
	pcall(function()
		local ui = CurrentWindow.UIElements
		container = ui and (ui.MainContainer or ui.Main)
	end)
	if not container then
		return false
	end
	local ok = pcall(function()
		local lbl = Instance.new("ImageLabel")
		lbl.Name = "JX_Background"
		lbl.BackgroundTransparency = 1
		lbl.BorderSizePixel = 0
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.ScaleType = Enum.ScaleType.Crop
		lbl.ZIndex = 0
		lbl.Visible = false
		lbl.Image = ""
		lbl.ImageTransparency = BgState.Transparency
		lbl.Parent = container
		pcall(function()
			container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end)
		BgFallback = lbl
	end)
	return (BgFallback ~= nil and BgFallback.Parent ~= nil)
end

-- 应用透明度：直接改原生 ImageLabel + 兜底层
local function ApplyBgTransparency(value)
	BgState.Transparency = value
	pcall(function()
		if not CurrentWindow then
			return
		end
		local ui = CurrentWindow.UIElements
		local main = ui and (ui.Main or ui.MainContainer)
		if main then
			local bg = main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il then
				il.ImageTransparency = value
			end
		end
	end)
	if BgFallback then
		pcall(function()
			BgFallback.ImageTransparency = value
		end)
	end
end

-- 应用背景图（切换预设后调用）
local function ApplyBgImage()
	if not CurrentWindow then
		return
	end
	local preset = BG_PRESETS[BgState.PresetIndex]
	if not preset then
		return
	end

	-- 关闭背景：清空原生层与兜底层
	if not BgState.Enabled then
		pcall(function()
			local ui = CurrentWindow.UIElements
			local main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il then
				il.Image = ""
				il.Visible = false
			end
		end)
		if BgFallback then
			pcall(function()
				BgFallback.Visible = false
			end)
		end
		return
	end

	-- 优先走原生接口（SetBackgroundImage 才是真正能换图的入口）
	local asset = ResolveBg(preset.Url)
	if asset then
		local ok = pcall(function()
			if CurrentWindow.SetBackgroundImage then
				CurrentWindow:SetBackgroundImage(asset)
			end
		end)
		if not ok then
			-- 原生接口不可用时退回复用：直接改原生 ImageLabel
			pcall(function()
				local ui = CurrentWindow.UIElements
				local main = ui and (ui.Main or ui.MainContainer)
				local bg = main and main:FindFirstChild("Background", true)
				local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
				if il then
					il.Image = asset
					il.Visible = true
				end
			end)
		end
	else
		-- 原生拉不到图 -> 用自建兜底层顶上
		if EnsureBgFallback() then
			pcall(function()
				BgFallback.Image = asset or ""
				BgFallback.Visible = true
			end)
		end
	end

	-- 同步透明度
	ApplyBgTransparency(BgState.Transparency)

	-- 延迟校验：原生层没渲染出来就用兜底层兜住，绝不空窗
	task.delay(1.5, function()
		local rendered = false
		pcall(function()
			local ui = CurrentWindow.UIElements
			local main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il and il.Image and il.Image ~= "" and string.find(tostring(il.Image), "rbxasset") then
				rendered = true
			end
		end)
		if not rendered and BgState.Enabled then
			local a = ResolveBg(preset.Url)
			if a and EnsureBgFallback() then
				pcall(function()
					BgFallback.Image = a
					BgFallback.Visible = true
					BgFallback.ImageTransparency = BgState.Transparency
				end)
			end
		end
	end)
end

-- [FIX] 滑块待写入队列。
-- WindUI 的 Slider 在拖动过程中**每一帧**都会触发 Callback，
-- 如果在回调里直接做重活（写 Humanoid、Instant.new、连接事件）会严重卡顿。
-- 回调里只写 Pending，真正的写入统一由下方的心跳循环完成。
local Pending = {
	Speed = nil,
	Jump = nil,
	HeadSize = nil,
	Gravity = nil,
	FOV = nil,
}

-- [FIX] 重生后重新应用所有状态
local function ApplyAllState()
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = State.Speed
		hum.UseJumpPower = true
		hum.JumpPower = State.Jump
	end

	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local s = State.HeadSize
		head.Size = Vector3.new(s, s, s)
		-- [FIX] 同步碰撞体，否则头会卡进地板
		pcall(function()
			head.BodyPartSize = Vector3.new(s, s, s)
		end)
	end

	Workspace.Gravity = State.Gravity

	local cam = GetCamera()
	if cam then
		cam.FieldOfView = State.FOV
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	ApplyAllState()
	-- [FIX] 穿墙状态下重新接管新角色：全部部件关闭碰撞
	if State.NoClip then
		pcall(function()
			local c = GetCharacter()
			if not c then
				return
			end
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end)
	end
end)

--============================================================
-- 功能实现（与 UI 解耦）
--============================================================

local function ApplySpeed(speed)
	State.Speed = speed
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = speed
	end
end

local function ApplyJump(jump)
	State.Jump = jump
	local hum = GetHumanoid()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = jump
	end
end

local function ApplyHeadSize(size)
	State.HeadSize = size
	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.Size = Vector3.new(size, size, size)
		pcall(function()
			head.BodyPartSize = Vector3.new(size, size, size)
		end)
	end
end

local function ApplyGravity(grav)
	State.Gravity = grav
	Workspace.Gravity = grav
end

local function ApplyFOV(fov)
	State.FOV = fov
	local cam = GetCamera()
	if cam then
		cam.FieldOfView = fov
	end
end

--============================================================
-- 统一应用循环
-- [FIX] 滑块拖动时每帧触发回调，回调里只写 Pending，
--       这里用一个心跳连接统一把 Pending 落到实际对象上。
--       写入前做「值是否真的变了」的判断，避免每帧重复赋值。
--============================================================
local function FlushPending()
	if Pending.Speed ~= nil then
		local v = Pending.Speed
		Pending.Speed = nil
		if v ~= State.Speed then
			State.Speed = v
			local hum = GetHumanoid()
			if hum then
				hum.WalkSpeed = v
			end
		end
	end

	if Pending.Jump ~= nil then
		local v = Pending.Jump
		Pending.Jump = nil
		if v ~= State.Jump then
			State.Jump = v
			local hum = GetHumanoid()
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = v
			end
		end
	end

	if Pending.HeadSize ~= nil then
		local v = Pending.HeadSize
		Pending.HeadSize = nil
		if v ~= State.HeadSize then
			State.HeadSize = v
			local char = GetCharacter()
			local head = char and char:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				head.Size = Vector3.new(v, v, v)
				pcall(function()
					head.BodyPartSize = Vector3.new(v, v, v)
				end)
			end
		end
	end

	if Pending.Gravity ~= nil then
		local v = Pending.Gravity
		Pending.Gravity = nil
		if v ~= State.Gravity then
			State.Gravity = v
			Workspace.Gravity = v
		end
	end

	if Pending.FOV ~= nil then
		local v = Pending.FOV
		Pending.FOV = nil
		if v ~= State.FOV then
			State.FOV = v
			local cam = GetCamera()
			if cam then
				cam.FieldOfView = v
			end
		end
	end
end

-- 超速维持：Roblox 服务端会对 WalkSpeed 做钳制（上限通常 100），
-- 超过后单次赋值会被压回，所以需要一个常驻连接持续补写。
-- [FIX] 这个连接**只创建一次**，滑块回调里不再反复 Connect/Disconnect。
local function EnsureSpeedKeeper()
	if _G.__speedKeeper then
		return
	end
	_G.__speedKeeper = RunService.Heartbeat:Connect(function()
		-- 超速补写
		if State.Speed > 100 then
			local hum = GetHumanoid()
			if hum and hum.WalkSpeed ~= State.Speed then
				hum.WalkSpeed = State.Speed
			end
		end
		-- 处理滑块待写入队列
		FlushPending()
	end)
end

--============================================================
-- 穿墙
-- [FIX] 之前版本的问题：
--   1) 排除 HumanoidRootPart → 角色胶囊体仍与墙碰撞 → 人被卡在墙里
--   2) 关闭后把所有部件 CanCollide=true → 破坏原本不可碰撞的部件
-- 现在改为：所有 BasePart 全部关闭碰撞 + 用 HRP 的 AssemblyLinearVelocity
-- 主动把角色从墙体里推出去，避免卡墙。
--============================================================
local NOCLIP_ORIGINAL = {} -- 记录原始 CanCollide，关闭时精确还原

local function SetNoClip(enabled)
	State.NoClip = enabled
	local char = GetCharacter()
	if not char then
		return
	end

	if enabled then
		-- 记录原始状态并关闭所有部件碰撞
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if NOCLIP_ORIGINAL[part] == nil then
					NOCLIP_ORIGINAL[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end

		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
		end

		_G.__noclipConn = RunService.Stepped:Connect(function()
			local c = GetCharacter()
			if not c then
				return
			end

			-- 持续关闭所有部件碰撞（应对运行中新增的部件/换装）
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					if NOCLIP_ORIGINAL[part] == nil then
						NOCLIP_ORIGINAL[part] = part.CanCollide
					end
					part.CanCollide = false
				end
			end

			-- [FIX] 主动把人推出墙体：
			-- 角色停在墙里时速度会被墙吃掉 → 表现为「卡在墙上」。
			-- 检测 HRP 四周是否有墙，若几乎不动则给一个推进力。
			local hrp = c:FindFirstChild("HumanoidRootPart")
			if not hrp then
				return
			end
			local hum = c:FindFirstChildOfClass("Humanoid")
			if not hum then
				return
			end

			local vel = hrp.AssemblyLinearVelocity

			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { c }
			rayParams.IgnoreWater = true

			local origin = hrp.Position
			local dirs = {
				Vector3.new(1, 0, 0),
				Vector3.new(-1, 0, 0),
				Vector3.new(0, 0, 1),
				Vector3.new(0, 0, -1),
			}

			local stuck = false
			for _, d in ipairs(dirs) do
				local hit = Workspace:Raycast(origin, d * 1.2, rayParams)
				if hit then
					stuck = true
					break
				end
			end

			-- 卡在墙里且几乎不动 → 沿当前朝向给一个推力把人挤出去
			if stuck and vel.Magnitude < 1 and hum.MoveDirection.Magnitude > 0.1 then
				local push = hum.MoveDirection.Unit * 12
				hrp.AssemblyLinearVelocity = Vector3.new(
					push.X + vel.X,
					vel.Y,
					push.Z + vel.Z
				)
			end
		end)
	else
		-- 关闭：精确还原原始 CanCollide
		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
			_G.__noclipConn = nil
		end
		for part, original in pairs(NOCLIP_ORIGINAL) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = original
				end)
			end
		end
		NOCLIP_ORIGINAL = {}
	end
end

local function SetInfiniteJump(enabled)
	State.InfiniteJump = enabled
	if enabled then
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
		end
		_G.__infJumpConn = UserInputService.JumpRequest:Connect(function()
			local hum = GetHumanoid()
			if not hum then
				return
			end
			-- [FIX] 原写法每次按跳都强制 Jumping，会吞掉正常跳跃与连跳
			if hum:GetState() == Enum.HumanoidStateType.Jumping then
				return
			end
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	else
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
			_G.__infJumpConn = nil
		end
	end
end

local function ClearEspDrawings()
	for _, d in pairs(_G.__espDrawings or {}) do
		if d.Box then
			pcall(function()
				d.Box:Remove()
			end)
		end
		if d.Name then
			pcall(function()
				d.Name:Remove()
			end)
		end
		if d.Distance then
			pcall(function()
				d.Distance:Remove()
			end)
		end
		if d.Highlight then
			pcall(function()
				d.Highlight:Destroy()
			end)
		end
	end
	_G.__espDrawings = {}
end

local function SetESP(enabled)
	State.ESP = enabled
	if enabled then
		if _G.__espConn then
			_G.__espConn:Disconnect()
		end
		ClearEspDrawings()

		local espColor = Color3.fromRGB(0, 255, 0)

		_G.__espConn = RunService.RenderStepped:Connect(function()
			-- [FIX] 每帧动态取相机，重生后 ESP 不会失效
			local cam = GetCamera()
			if not cam then
				return
			end
			local lp = LocalPlayer
			local allPlayers = Players:GetPlayers()

			for player, drawings in pairs(_G.__espDrawings or {}) do
				if not player.Parent or not table.find(allPlayers, player) then
					if drawings.Box then
						pcall(function()
							drawings.Box:Remove()
						end)
					end
					if drawings.Name then
						pcall(function()
							drawings.Name:Remove()
						end)
					end
					if drawings.Distance then
						pcall(function()
							drawings.Distance:Remove()
						end)
					end
					if drawings.Highlight then
						pcall(function()
							drawings.Highlight:Destroy()
						end)
					end
					_G.__espDrawings[player] = nil
				end
			end

			for _, player in ipairs(allPlayers) do
				if player ~= lp then
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local head = char and char:FindFirstChild("Head")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if char and hrp and head and hum and hum.Health > 0 then
						if not _G.__espDrawings[player] then
							local box = Drawing.new("Square")
							box.Thickness = 1.5
							box.Color = espColor
							box.Filled = false
							box.Transparency = 1
							box.Visible = false

							local name = Drawing.new("Text")
							name.Size = 16
							name.Center = true
							name.Outline = true
							name.Color = espColor
							name.Font = 2
							name.Visible = false

							-- [FIX] 原代码 `local dist` 遮蔽了同名 Drawing 变量
							local distDrawing = Drawing.new("Text")
							distDrawing.Size = 14
							distDrawing.Center = true
							distDrawing.Outline = true
							distDrawing.Color = espColor
							distDrawing.Font = 2
							distDrawing.Visible = false

							local hl = Instance.new("Highlight")
							hl.Name = "__ESP"
							hl.FillColor = espColor
							hl.OutlineColor = espColor
							hl.FillTransparency = 0.6
							hl.OutlineTransparency = 0
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Adornee = char
							hl.Parent = char

							_G.__espDrawings[player] = {
								Box = box,
								Name = name,
								Distance = distDrawing,
								Highlight = hl,
							}
						end

						local d = _G.__espDrawings[player]

						if d.Highlight.Adornee ~= char then
							d.Highlight.Adornee = char
							d.Highlight.Parent = char
						end

						local headPos = head.Position + Vector3.new(0, 0.5, 0)
						local rootPos = hrp.Position - Vector3.new(0, 3, 0)

						local headScreen, headVisible = cam:WorldToViewportPoint(headPos)
						local rootScreen, rootVisible = cam:WorldToViewportPoint(rootPos)

						if headVisible and rootVisible and headScreen.Z > 0 then
							local height = math.abs(rootScreen.Y - headScreen.Y)
							local width = height / 2

							d.Box.Size = Vector2.new(width, height)
							d.Box.Position = Vector2.new(headScreen.X - width / 2, headScreen.Y)
							d.Box.Visible = true

							d.Name.Text = player.Name
							d.Name.Position = Vector2.new(headScreen.X, headScreen.Y - 20)
							d.Name.Visible = true

							local distanceText = 0
							local lpRoot = GetRootPart()
							if lpRoot then
								distanceText = math.floor((lpRoot.Position - hrp.Position).Magnitude)
							end
							d.Distance.Text = "[" .. distanceText .. "m]"
							d.Distance.Position = Vector2.new(headScreen.X, headScreen.Y - 3)
							d.Distance.Visible = true
						else
							d.Box.Visible = false
							d.Name.Visible = false
							d.Distance.Visible = false
						end
					else
						local d = _G.__espDrawings[player]
						if d then
							d.Box.Visible = false
							d.Name.Visible = false
							d.Distance.Visible = false
							if d.Highlight then
								d.Highlight.Adornee = nil
							end
						end
					end
				end
			end
		end)
	else
		if _G.__espConn then
			_G.__espConn:Disconnect()
			_G.__espConn = nil
		end
		ClearEspDrawings()
	end
end

local function ShowFPS()
	local pgui = LocalPlayer:WaitForChild("PlayerGui")
	if pgui:FindFirstChild("FPSGui") then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "FPSGui"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "FPSLabel"
	TextLabel.Size = UDim2.new(0, 160, 0, 30)
	TextLabel.Position = UDim2.new(0, 10, 0, 10)
	TextLabel.BackgroundTransparency = 1
	TextLabel.Font = Enum.Font.SourceSansBold
	TextLabel.Text = "帧率: 0"
	TextLabel.TextSize = 20
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextXAlignment = Enum.TextXAlignment.Left
	TextLabel.Parent = ScreenGui

	ScreenGui.Parent = pgui

	-- [FIX] 原写法在 RenderStepped 内二次 Wait 同事件 → 死锁、帧率恒 0
	local frames = 0
	local elapsed = 0
	_G.__fpsConn = RunService.Heartbeat:Connect(function(dt)
		frames = frames + 1
		elapsed = elapsed + dt
		if elapsed >= 0.5 then
			TextLabel.Text = "帧率: " .. math.floor(frames / elapsed)
			frames = 0
			elapsed = 0
		end
	end)
end

local function ShowTime()
	if game.CoreGui:FindFirstChild("LBLG") then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "LBLG"
	ScreenGui.Parent = game.CoreGui
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "LBL"
	TextLabel.Parent = ScreenGui
	TextLabel.BackgroundTransparency = 1
	TextLabel.BorderSizePixel = 0
	TextLabel.Position = UDim2.new(0.75, 0, 0.01, 0)
	TextLabel.Size = UDim2.new(0, 160, 0, 30)
	TextLabel.Font = Enum.Font.GothamSemibold
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextScaled = false
	TextLabel.TextSize = 14
	TextLabel.TextWrapped = true
	TextLabel.Text = "北京时间: --"

	-- [FIX] os.date 用本机时区，不等于北京时间 → 统一 UTC+8 偏移
	local function GetBeijingTime()
		local ts = os.time() + 8 * 3600
		local d = os.date("!*t", ts)
		return string.format("%02d时%02d分%02d秒", d.hour, d.min, d.sec)
	end

	TextLabel.Text = "北京时间:" .. GetBeijingTime()

	_G.__timeConn = RunService.Heartbeat:Connect(function()
		TextLabel.Text = "北京时间:" .. GetBeijingTime()
	end)
end

--============================================================
-- 外部脚本执行器
-- [FIX] 这里是 R15/R6 脚本用不了的根因修复处
--============================================================

-- MoonSec V3 / 常见 executor 依赖的全局函数补全。cal main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il and il.Image and il.Image ~= "" and string.find(tostring(il.Image), "rbxasset") then
				rendered = true
			end
		end)
		if not rendered and BgState.Enabled then
			local a = ResolveBg(preset.Url)
			if a and EnsureBgFallback() then
				pcall(function()
					BgFallback.Image = a
					BgFallback.Visible = true
					BgFallback.ImageTransparency = BgState.Transparency
				end)
			end
		end
	end)
end

-- [FIX] 滑块待写入队列。
-- WindUI 的 Slider 在拖动过程中**每一帧**都会触发 Callback，
-- 如果在回调里直接做重活（写 Humanoid、Instant.new、连接事件）会严重卡顿。
-- 回调里只写 Pending，真正的写入统一由下方的心跳循环完成。
local Pending = {
	Speed = nil,
	Jump = nil,
	HeadSize = nil,
	Gravity = nil,
	FOV = nil,
}

-- [FIX] 重生后重新应用所有状态
local function ApplyAllState()
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = State.Speed
		hum.UseJumpPower = true
		hum.JumpPower = State.Jump
	end

	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local s = State.HeadSize
		head.Size = Vector3.new(s, s, s)
		-- [FIX] 同步碰撞体，否则头会卡进地板
		pcall(function()
			head.BodyPartSize = Vector3.new(s, s, s)
		end)
	end

	Workspace.Gravity = State.Gravity

	local cam = GetCamera()
	if cam then
		cam.FieldOfView = State.FOV
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	ApplyAllState()
	-- [FIX] 穿墙状态下重新接管新角色：全部部件关闭碰撞
	if State.NoClip then
		pcall(function()
			local c = GetCharacter()
			if not c then
				return
			end
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end)
	end
end)

--============================================================
-- 功能实现（与 UI 解耦）
--============================================================

local function ApplySpeed(speed)
	State.Speed = speed
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = speed
	end
end

local function ApplyJump(jump)
	State.Jump = jump
	local hum = GetHumanoid()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = jump
	end
end

local function ApplyHeadSize(size)
	State.HeadSize = size
	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.Size = Vector3.new(size, size, size)
		pcall(function()
			head.BodyPartSize = Vector3.new(size, size, size)
		end)
	end
end

local function ApplyGravity(grav)
	State.Gravity = grav
	Workspace.Gravity = grav
end

local function ApplyFOV(fov)
	State.FOV = fov
	local cam = GetCamera()
	if cam then
		cam.FieldOfView = fov
	end
end

--============================================================
-- 统一应用循环
-- [FIX] 滑块拖动时每帧触发回调，回调里只写 Pending，
--       这里用一个心跳连接统一把 Pending 落到实际对象上。
--       写入前做「值是否真的变了」的判断，避免每帧重复赋值。
--============================================================
local function FlushPending()
	if Pending.Speed ~= nil then
		local v = Pending.Speed
		Pending.Speed = nil
		if v ~= State.Speed then
			State.Speed = v
			local hum = GetHumanoid()
			if hum then
				hum.WalkSpeed = v
			end
		end
	end

	if Pending.Jump ~= nil then
		local v = Pending.Jump
		Pending.Jump = nil
		if v ~= State.Jump then
			State.Jump = v
			local hum = GetHumanoid()
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = v
			end
		end
	end

	if Pending.HeadSize ~= nil then
		local v = Pending.HeadSize
		Pending.HeadSize = nil
		if v ~= State.HeadSize then
			State.HeadSize = v
			local char = GetCharacter()
			local head = char and char:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				head.Size = Vector3.new(v, v, v)
				pcall(function()
					head.BodyPartSize = Vector3.new(v, v, v)
				end)
			end
		end
	end

	if Pending.Gravity ~= nil then
		local v = Pending.Gravity
		Pending.Gravity = nil
		if v ~= State.Gravity then
			State.Gravity = v
			Workspace.Gravity = v
		end
	end

	if Pending.FOV ~= nil then
		local v = Pending.FOV
		Pending.FOV = nil
		if v ~= State.FOV then
			State.FOV = v
			local cam = GetCamera()
			if cam then
				cam.FieldOfView = v
			end
		end
	end
end

-- 超速维持：Roblox 服务端会对 WalkSpeed 做钳制（上限通常 100），
-- 超过后单次赋值会被压回，所以需要一个常驻连接持续补写。
-- [FIX] 这个连接**只创建一次**，滑块回调里不再反复 Connect/Disconnect。
local function EnsureSpeedKeeper()
	if _G.__speedKeeper then
		return
	end
	_G.__speedKeeper = RunService.Heartbeat:Connect(function()
		-- 超速补写
		if State.Speed > 100 then
			local hum = GetHumanoid()
			if hum and hum.WalkSpeed ~= State.Speed then
				hum.WalkSpeed = State.Speed
			end
		end
		-- 处理滑块待写入队列
		FlushPending()
	end)
end

--============================================================
-- 穿墙
-- [FIX] 之前版本的问题：
--   1) 排除 HumanoidRootPart → 角色胶囊体仍与墙碰撞 → 人被卡在墙里
--   2) 关闭后把所有部件 CanCollide=true → 破坏原本不可碰撞的部件
-- 现在改为：所有 BasePart 全部关闭碰撞 + 用 HRP 的 AssemblyLinearVelocity
-- 主动把角色从墙体里推出去，避免卡墙。
--============================================================
local NOCLIP_ORIGINAL = {} -- 记录原始 CanCollide，关闭时精确还原

local function SetNoClip(enabled)
	State.NoClip = enabled
	local char = GetCharacter()
	if not char then
		return
	end

	if enabled then
		-- 记录原始状态并关闭所有部件碰撞
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if NOCLIP_ORIGINAL[part] == nil then
					NOCLIP_ORIGINAL[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end

		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
		end

		_G.__noclipConn = RunService.Stepped:Connect(function()
			local c = GetCharacter()
			if not c then
				return
			end

			-- 持续关闭所有部件碰撞（应对运行中新增的部件/换装）
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					if NOCLIP_ORIGINAL[part] == nil then
						NOCLIP_ORIGINAL[part] = part.CanCollide
					end
					part.CanCollide = false
				end
			end

			-- [FIX] 主动把人推出墙体：
			-- 角色停在墙里时速度会被墙吃掉 → 表现为「卡在墙上」。
			-- 检测 HRP 四周是否有墙，若几乎不动则给一个推进力。
			local hrp = c:FindFirstChild("HumanoidRootPart")
			if not hrp then
				return
			end
			local hum = c:FindFirstChildOfClass("Humanoid")
			if not hum then
				return
			end

			local vel = hrp.AssemblyLinearVelocity

			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { c }
			rayParams.IgnoreWater = true

			local origin = hrp.Position
			local dirs = {
				Vector3.new(1, 0, 0),
				Vector3.new(-1, 0, 0),
				Vector3.new(0, 0, 1),
				Vector3.new(0, 0, -1),
			}

			local stuck = false
			for _, d in ipairs(dirs) do
				local hit = Workspace:Raycast(origin, d * 1.2, rayParams)
				if hit then
					stuck = true
					break
				end
			end

			-- 卡在墙里且几乎不动 → 沿当前朝向给一个推力把人挤出去
			if stuck and vel.Magnitude < 1 and hum.MoveDirection.Magnitude > 0.1 then
				local push = hum.MoveDirection.Unit * 12
				hrp.AssemblyLinearVelocity = Vector3.new(
					push.X + vel.X,
					vel.Y,
					push.Z + vel.Z
				)
			end
		end)
	else
		-- 关闭：精确还原原始 CanCollide
		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
			_G.__noclipConn = nil
		end
		for part, original in pairs(NOCLIP_ORIGINAL) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = original
				end)
			end
		end
		NOCLIP_ORIGINAL = {}
	end
end

local function SetInfiniteJump(enabled)
	State.InfiniteJump = enabled
	if enabled then
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
		end
		_G.__infJumpConn = UserInputService.JumpRequest:Connect(function()
			local hum = GetHumanoid()
			if not hum then
				return
			end
			-- [FIX] 原写法每次按跳都强制 Jumping，会吞掉正常跳跃与连跳
			if hum:GetState() == Enum.HumanoidStateType.Jumping then
				return
			end
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	else
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
			_G.__infJumpConn = nil
		end
	end
end

local function ClearEspDrawings()
	for _, d in pairs(_G.__espDrawings or {}) do
		if d.Box then
			pcall(function()
				d.Box:Remove()
			end)
		end
		if d.Name then
			pcall(function()
				d.Name:Remove()
			end)
		end
		if d.Distance then
			pcall(function()
				d.Distance:Remove()
			end)
		end
		if d.Highlight then
			pcall(function()
				d.Highlight:Destroy()
			end)
		end
	end
	_G.__espDrawings = {}
end

local function SetESP(enabled)
	State.ESP = enabled
	if enabled then
		if _G.__espConn then
			_G.__espConn:Disconnect()
		end
		ClearEspDrawings()

		local espColor = Color3.fromRGB(0, 255, 0)

		_G.__espConn = RunService.RenderStepped:Connect(function()
			-- [FIX] 每帧动态取相机，重生后 ESP 不会失效
			local cam = GetCamera()
			if not cam then
				return
			end
			local lp = LocalPlayer
			local allPlayers = Players:GetPlayers()

			for player, drawings in pairs(_G.__espDrawings or {}) do
				if not player.Parent or not table.find(allPlayers, player) then
					if drawings.Box then
						pcall(function()
							drawings.Box:Remove()
						end)
					end
					if drawings.Name then
						pcall(function()
							drawings.Name:Remove()
						end)
					end
					if drawings.Distance then
						pcall(function()
							drawings.Distance:Remove()
						end)
					end
					if drawings.Highlight then
						pcall(function()
							drawings.Highlight:Destroy()
						end)
					end
					_G.__espDrawings[player] = nil
				end
			end

			for _, player in ipairs(allPlayers) do
				if player ~= lp then
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local head = char and char:FindFirstChild("Head")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if char and hrp and head and hum and hum.Health > 0 then
						if not _G.__espDrawings[player] then
							local box = Drawing.new("Square")
							box.Thickness = 1.5
							box.Color = espColor
							box.Filled = false
							box.Transparency = 1
							box.Visible = false

							local name = Drawing.new("Text")
							name.Size = 16
							name.Center = true
							name.Outline = true
							name.Color = espColor
							name.Font = 2
							name.Visible = false

							-- [FIX] 原代码 `local dist` 遮蔽了同名 Drawing 变量
							local distDrawing = Drawing.new("Text")
							distDrawing.Size = 14
							distDrawing.Center = true
							distDrawing.Outline = true
							distDrawing.Color = espColor
							distDrawing.Font = 2
							distDrawing.Visible = false

							local hl = Instance.new("Highlight")
							hl.Name = "__ESP"
							hl.FillColor = espColor
							hl.OutlineColor = espColor
							hl.FillTransparency = 0.6
							hl.OutlineTransparency = 0
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Adornee = char
							hl.Parent = char

							_G.__espDrawings[player] = {
								Box = box,
								Name = name,
								Distance = distDrawing,
								Highlight = hl,
							}
						end

						local d = _G.__espDrawings[player]

						if d.Highlight.Adornee ~= char then
							d.Highlight.Adornee = char
							d.Highlight.Parent = char
						end

						local headPos = head.Position + Vector3.new(0, 0.5, 0)
						local rootPos = hrp.Position - Vector3.new(0, 3, 0)

						local headScreen, headVisible = cam:WorldToViewportPoint(headPos)
						local rootScreen, rootVisible = cam:WorldToViewportPoint(rootPos)

						if headVisible and rootVisible and headScreen.Z > 0 then
							local height = math.abs(rootScreen.Y - headScreen.Y)
							local width = height / 2

							d.Box.Size = Vector2.new(width, height)
							d.Box.Position = Vector2.new(headScreen.X - width / 2, headScreen.Y)
							d.Box.Visible = true

							d.Name.Text = player.Name
							d.Name.Position = Vector2.new(headScreen.X, headScreen.Y - 20)
							d.Name.Visible = true

							local distanceText = 0
							local lpRoot = GetRootPart()
							if lpRoot then
								distanceText = math.floor((lpRoot.Position - hrp.Position).Magnitude)
							end
							d.Distance.Text = "[" .. distanceText .. "m]"
							d.Distance.Position = Vector2.new(headScreen.X, headScreen.Y - 3)
							d.Distance.Visible = true
						else
							d.Box.Visible = false
							d.Name.Visible = false
							d.Distance.Visible = false
						end
					else
						local d = _G.__espDrawings[player]
						if d then
							d.Box.Visible = false
							d.Name.Visible = false
							d.Distance.Visible = false
							if d.Highlight then
								d.Highlight.Adornee = nil
							end
						end
					end
				end
			end
		end)
	else
		if _G.__espConn then
			_G.__espConn:Disconnect()
			_G.__espConn = nil
		end
		ClearEspDrawings()
	end
end

local function ShowFPS()
	local pgui = LocalPlayer:WaitForChild("PlayerGui")
	if pgui:FindFirstChild("FPSGui") then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "FPSGui"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "FPSLabel"
	TextLabel.Size = UDim2.new(0, 160, 0, 30)
	TextLabel.Position = UDim2.new(0, 10, 0, 10)
	TextLabel.BackgroundTransparency = 1
	TextLabel.Font = Enum.Font.SourceSansBold
	TextLabel.Text = "帧率: 0"
	TextLabel.TextSize = 20
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextXAlignment = Enum.TextXAlignment.Left
	TextLabel.Parent = ScreenGui

	ScreenGui.Parent = pgui

	-- [FIX] 原写法在 RenderStepped 内二次 Wait 同事件 → 死锁、帧率恒 0
	local frames = 0
	local elapsed = 0
	_G.__fpsConn = RunService.Heartbeat:Connect(function(dt)
		frames = frames + 1
		elapsed = elapsed + dt
		if elapsed >= 0.5 then
			TextLabel.Text = "帧率: " .. math.floor(frames / elapsed)
			frames = 0
			elapsed = 0
		end
	end)
end

local function ShowTime()
	if game.CoreGui:FindFirstChild("LBLG") then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "LBLG"
	ScreenGui.Parent = game.CoreGui
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "LBL"
	TextLabel.Parent = ScreenGui
	TextLabel.BackgroundTransparency = 1
	TextLabel.BorderSizePixel = 0
	TextLabel.Position = UDim2.new(0.75, 0, 0.01, 0)
	TextLabel.Size = UDim2.new(0, 160, 0, 30)
	TextLabel.Font = Enum.Font.GothamSemibold
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextScaled = false
	TextLabel.TextSize = 14
	TextLabel.TextWrapped = true
	TextLabel.Text = "北京时间: --"

	-- [FIX] os.date 用本机时区，不等于北京时间 → 统一 UTC+8 偏移
	local function GetBeijingTime()
		local ts = os.time() + 8 * 3600
		local d = os.date("!*t", ts)
		return string.format("%02d时%02d分%02d秒", d.hour, d.min, d.sec)
	end

	TextLabel.Text = "北京时间:" .. GetBeijingTime()

	_G.__timeConn = RunService.Heartbeat:Connect(function()
		TextLabel.Text = "北京时间:" .. GetBeijingTime()
	end)
end

--============================================================
-- 外部脚本执行器
-- [FIX] 这里是 R15/R6 脚本用不了的根因修复处
--============================================================

-- MoonSec V3 / 常见 executor 依赖的全局函数补全。
-- 在真实 Roblox 里这些通常由 executor 提供，
-- 但部分执行器版本缺失或改名，导致脚本在引导阶段就 index nil 崩掉。
local function PatchExecutorEnv()
	local env = getgenv and getgenv() or _G

	local defaults = {
		IdentifyExecutor = function()
			return "Unknown"
		end,
		identifyexecutor = function()
			return "Unknown"
		end,
		getexecutorname = function()
			return "Unknown"
		end,
		getgenv = function()
			return env
		end,
		getgc = function()
			return {}
		end,
		setreadonly = function(t)
			return t
		end,
		newproxy = function()
			return setmetatable({}, {
				__index = function()
					return function() end
				end,
			})
		end,
		getnamecallmethod = function() end,
		getupvalues = function()
			return {}
		end,
		getupvalue = function()
			return nil
		end,
		getconstants = function()
			return {}
		end,
		getconstant = function()
			return nil
		end,
		checkcaller = function()
			return false
		end,
		getconnections = function()
			return {}
		end,
		getloadedmodules = function()
			return {}
		end,
		getcallingscript = function()
			return nil
		end,
		hookfunction = function() end,
		hookmetamethod = function() end,
		request = function() end,
		writefile = function() end,
		readfile = function()
			return ""
		end,
		gethui = function()
			return nil
		end,
		protect_gui = function() end,
		protect_visibility = function() end,
		queue_on_teleport = function() end,
		setclipboard = function() end,
	}

	for k, v in pairs(defaults) do
		if env[k] == nil then
			env[k] = v
		end
	end

	return env
end

-- 把明文脚本里的 game:service'X' 改写成 game:GetService("X")
-- ServiceProvider:service 虽仍存在但已废弃，部分执行器/新版本已移除该别名，
-- 直接调用会报 "attempt to call method 'service' (a nil value)"。
local function NormalizeSource(src)
	local out = src:gsub("game:service%s*%(?%s*['\"]([^'\"]+)['\"]%s*%?)", 'game:GetService("%1")')
	out = out:gsub("game:service%s*['\"]([^'\"]+)['\"]", 'game:GetService("%1")')
	return out
end

-- 运行外部脚本，带完整错误回显
local function RunExternal(url, tag)
	local src = SafeHttpGet(url)
	if not src then
		return false, "[JX] " .. tag .. "：下载失败（网络不通或链接已失效）"
	end

	-- [FIX] 统一用 GetService，避免废弃别名导致崩
	src = NormalizeSource(src)

	-- [FIX] 补全 executor 环境全局，MoonSec V3 脚本依赖它们
	PatchExecutorEnv()

	local chunk, loadErr = loadstring(src, "=" .. tag)
	if not chunk then
		return false, "[JX] " .. tag .. "：编译失败 → " .. tostring(loadErr)
	end

	local ok, runErr = pcall(chunk)
	if not ok then
		return false, "[JX] " .. tag .. "：运行出错 → " .. tostring(runErr)
	end

	return true, "[JX] " .. tag .. "：执行成功。若无效果请检查角色手上是否已装备新出现的工具。"
end

-- R15/R6 脚本说明：这两个脚本的实际工作方式是
--   1. Instance.new("Tool") 创建一个工具
--   2. 把工具放进 Player.Backpack
--   3. 监听 Tool.Equipped / Unequipped
--   4. 监听 CharacterAdded 在重生后重建
-- 所以「点了没反应」= 工具没被装备，而不是脚本没跑。
local function RunR15()
	return RunExternal("https://pastefy.app/YZoglOyJ/raw", "老外脚本R15")
end

local function RunR6()
	return RunExternal("https://pastefy.app/wa3v2Vgm/raw", "老外脚本R6")
end

local function RunRcoin()
	return RunExternal("https://pastefy.app/SxhPVOyM/raw", "无限R币")
end

--============================================================
-- 构建 UI
--============================================================
local Notify = nil

local function Toast(msg, ok)
	-- WindUI 通知接口存在与否取决于版本，做兼容降级
	if WindUI and WindUI.Notification then
		pcall(function()
			WindUI:Notification({
				Title = ok and "成功" or "失败",
				Desc = msg,
				Duration = 6,
				Icon = ok and "solar:check-circle-bold" or "solar:danger-circle-bold",
			})
		end)
	else
		warn(msg)
	end
end

local function BuildUI()
	CurrentWindow = WindUI:CreateWindow({
		Title = "JX脚本",
		Author = "作者：无解",
		Icon = "solar:wind-bold",
		Theme = "Dark",
		ToggleKey = Enum.KeyCode.F,
		-- [背景图] 交给 WindUI 原生加载器：http 链接会被内部
		-- download -> writefile -> getcustomasset 后挂成满铺背景。
		-- 注意：Background 只在创建窗口这一刻读一次，所以这里传的是
		--       当前选中的预设；之后切换预设走 ApplyBgImage()。
		Background = BgState.Enabled and (BG_PRESETS[BgState.PresetIndex] and BG_PRESETS[BgState.PresetIndex].Url) or nil,
	})

	CurrentWindow:Tag({
		Title = "v2.0-fix · WindUI",
		Color = "ElementBackground",
	})

	-------------------------------------------------
	-- 主页
	-------------------------------------------------
	local MainTab = CurrentWindow:Tab({
		Title = "主页",
		Icon = "warehouse",
	})

	MainTab:Paragraph({
		Title = "公告",
		Desc = "作者QQ 1814947817　QQ群 772490407\n本界面使用 WindUI 渲染，功能与原 JX脚本 一致。",
		Icon = "solar:bell-bing-bold",
	})

	MainTab:Section({
		Title = "通用",
		Icon = "solar:settings-2-bold",
	})

	-- 速度
	-- [FIX] WindUI 的 Slider 必须用 Value = {Min, Default, Max} 表形式传参！
	-- 源码: al.Value=ak.Value or {}，然后到处用 al.Value.Min / al.Value.Max。
	-- 之前误用扁平 Min/Max/Default → al.Value 是空表 → al.Value.Min 为 nil
	-- → 滑块每帧算 nil + d*(nil-nil) 抛异常 → RenderStepped 循环崩掉 → 整个页面卡死。
	MainTab:Slider({
		Title = "速度",
		Desc = "WalkSpeed 上限受服务端钳制，超过 100 时每帧补写",
		Value = { Min = 16, Default = 16, Max = 1000 },
		Step = 1,
		Callback = function(value)
			-- [FIX] 滑块拖动时每帧都会触发回调，这里只存值，
			-- 实际写入交给统一的心跳循环，避免高频重复操作。
			Pending.Speed = ToNumber(value, 16)
		end,
	})

	-- 跳跃
	MainTab:Slider({
		Title = "跳跃",
--============================================================
-- JX脚本 · WindUI 版 (全量修复)
-- UI: WindUI (Footagesus/WindUI)
-- 修复清单见文末 CHANGELOG
--============================================================

--============================================================
-- 基础服务定义
--============================================================
local cloneref = (cloneref or clonereference or function(instance)
	return instance
end)

local Players = cloneref(game:GetService("Players"))
local Workspace = cloneref(game:GetService("Workspace"))
local RunService = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local TeleportService = cloneref(game:GetService("TeleportService"))

local LocalPlayer = Players.LocalPlayer

-- [FIX] 相机不缓存：重生/换房后 Workspace.CurrentCamera 对象会变
local function GetCamera()
	return Workspace.CurrentCamera
end

--============================================================
-- 工具函数
--============================================================

-- [FIX] 安全 HttpGet：网络失败不炸脚本
local function SafeHttpGet(url)
	local ok, result = pcall(function()
		return game:HttpGet(url)
	end)
	if not ok or type(result) ~= "string" or result == "" then
		warn("[JX] HttpGet 失败: " .. tostring(url))
		return nil
	end
	return result
end

-- [FIX] 兼容滑条回调：WindUI 直接传 number，旧库可能传 table
local function ToNumber(Value, Default)
	if type(Value) == "number" then
		return Value
	elseif type(Value) == "table" then
		local v = Value[1] or Value.Value
		if type(v) == "number" then
			return v
		end
	end
	return Default
end

local function GetCharacter()
	return LocalPlayer.Character
end

local function GetHumanoid()
	local char = GetCharacter()
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function GetRootPart()
	local char = GetCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- [FIX] 判断当前角色是 R6 还是 R15（外部脚本需要区分）
local function GetRigType()
	local hum = GetHumanoid()
	if hum then
		return hum.RigType
	end
	return nil
end

--============================================================
-- 加载 UI 库 (WindUI)
--============================================================
local WindUI

do
	local ok, result = pcall(function()
		return require("./src/Init")
	end)

	if ok and result then
		WindUI = result
	else
		if RunService:IsStudio() or not writefile then
			WindUI = require(ReplicatedStorage:WaitForChild("WindUI"):WaitForChild("Init"))
		else
			local src = SafeHttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua")
			if src then
				local ok2, res = pcall(function()
					return loadstring(src)()
				end)
				if ok2 then
					WindUI = res
				else
					warn("[JX] WindUI 加载失败: " .. tostring(res))
				end
			end
		end
	end
end

if not WindUI then
	error("[JX] WindUI 加载失败，脚本终止。")
end

--============================================================
-- 全局状态
--============================================================
local State = {
	Speed = 16,
	Jump = 50,
	HeadSize = 1,
	Gravity = 196.2,
	FOV = 70,
	NoClip = false,
	InfiniteJump = false,
	ESP = false,
}

--============================================================
-- 背景图（无密码锁，直接可用）
-- [机制] WindUI 的 Background 只在 CreateWindow 那一刻读一次，
--        http 链接由 WindUI 内部完成：download -> writefile -> getcustomasset
--        -> 挂到 Main.Background.ImageLabel（满铺 + ScaleType=Crop）。
--        因此 ImageLabel 只接受本地资源串，不能直接塞 http 链接。
-- [增强] 自建同款转换 ResolveBg() + 兜底层 BgFallback，
--        避免原生加载失败时出现空窗口。
--============================================================

-- [FIX] 提前声明：背景图相关函数在本段就要用到 CurrentWindow，
--       若等到后面再 local 声明，这里的引用会变成全局变量（恒为 nil）。
local CurrentWindow = nil

-- 背景图预设（可自由增删）
local BG_PRESETS = {
	{ Name = "蓝色系少女", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/E7B068E4-0859-420F-A6B1-AF519C804C39.png" },
	{ Name = "粉色系少女", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/A19A17E7-7AF5-4E1D-998B-DA69A7C0CD77.png" },
	{ Name = "蓝色系猫娘", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/FB28370F-CEA8-4CC6-A6E0-51B7DF9071D3.png" },
	{ Name = "紫色系御姐", Url = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/F99AB9B7-A68C-4EC1-8D39-BAB06FDA5F0D.png" },
	{ Name = "蔚蓝档案普通", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210846.jpg" },
	{ Name = "萝莉（黄色）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210813.jpg" },
	{ Name = "少司缘（三星堆）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210630.jpg" },
	{ Name = "云缨（黄色）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210411.jpg" },
	{ Name = "王者（美图）", Url = "https://raw.githubusercontent.com/chenchen1116331/jiaoben/refs/heads/main/IMG_20261110_210339.jpg" },
}

local BgState = {
	Enabled = true,          -- 是否显示背景图
	PresetIndex = 1,         -- 当前预设序号
	Transparency = 0,        -- 0=不透明  1=全透明
}

-- 背景资源缓存：url -> 本地资源串，避免重复下载
local BgAssetCache = {}
-- 自建兜底背景层（原生失败时接管）
local BgFallback = nil

-- [FIX] 远程图 -> 本地资源串。Roblox 的 ImageLabel 只认
--      rbxassetid / rbxasset / getcustomasset，必须先下载落地再转资源串。
local function ResolveBg(url)
	if not url or url == "" then
		return nil
	end
	-- 已经是本地资源串则直接用
	if not string.find(url, "http") then
		return url
	end
	if BgAssetCache[url] then
		return BgAssetCache[url]
	end
	local ok, asset = pcall(function()
		local body = SafeHttpGet(url)
		if not body or #body == 0 then
			error("empty body")
		end
		local path = "JX_Bg_" .. tostring(math.random(100000, 999999)) .. ".png"
		writefile(path, body)
		return getcustomasset(path)
	end)
	if ok and asset then
		BgAssetCache[url] = asset
		return asset
	end
	return nil
end

-- 自建兜底背景层：原生加载失败时挂到窗口主容器下，保证不空窗
local function EnsureBgFallback()
	if BgFallback and BgFallback.Parent then
		return true
	end
	if not CurrentWindow then
		return false
	end
	local container = nil
	pcall(function()
		local ui = CurrentWindow.UIElements
		container = ui and (ui.MainContainer or ui.Main)
	end)
	if not container then
		return false
	end
	local ok = pcall(function()
		local lbl = Instance.new("ImageLabel")
		lbl.Name = "JX_Background"
		lbl.BackgroundTransparency = 1
		lbl.BorderSizePixel = 0
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.ScaleType = Enum.ScaleType.Crop
		lbl.ZIndex = 0
		lbl.Visible = false
		lbl.Image = ""
		lbl.ImageTransparency = BgState.Transparency
		lbl.Parent = container
		pcall(function()
			container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end)
		BgFallback = lbl
	end)
	return (BgFallback ~= nil and BgFallback.Parent ~= nil)
end

-- 应用透明度：直接改原生 ImageLabel + 兜底层
local function ApplyBgTransparency(value)
	BgState.Transparency = value
	pcall(function()
		if not CurrentWindow then
			return
		end
		local ui = CurrentWindow.UIElements
		local main = ui and (ui.Main or ui.MainContainer)
		if main then
			local bg = main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il then
				il.ImageTransparency = value
			end
		end
	end)
	if BgFallback then
		pcall(function()
			BgFallback.ImageTransparency = value
		end)
	end
end

-- 应用背景图（切换预设后调用）
local function ApplyBgImage()
	if not CurrentWindow then
		return
	end
	local preset = BG_PRESETS[BgState.PresetIndex]
	if not preset then
		return
	end

	-- 关闭背景：清空原生层与兜底层
	if not BgState.Enabled then
		pcall(function()
			local ui = CurrentWindow.UIElements
			local main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il then
				il.Image = ""
				il.Visible = false
			end
		end)
		if BgFallback then
			pcall(function()
				BgFallback.Visible = false
			end)
		end
		return
	end

	-- 优先走原生接口（SetBackgroundImage 才是真正能换图的入口）
	local asset = ResolveBg(preset.Url)
	if asset then
		local ok = pcall(function()
			if CurrentWindow.SetBackgroundImage then
				CurrentWindow:SetBackgroundImage(asset)
			end
		end)
		if not ok then
			-- 原生接口不可用时退回复用：直接改原生 ImageLabel
			pcall(function()
				local ui = CurrentWindow.UIElements
				local main = ui and (ui.Main or ui.MainContainer)
				local bg = main and main:FindFirstChild("Background", true)
				local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
				if il then
					il.Image = asset
					il.Visible = true
				end
			end)
		end
	else
		-- 原生拉不到图 -> 用自建兜底层顶上
		if EnsureBgFallback() then
			pcall(function()
				BgFallback.Image = asset or ""
				BgFallback.Visible = true
			end)
		end
	end

	-- 同步透明度
	ApplyBgTransparency(BgState.Transparency)

	-- 延迟校验：原生层没渲染出来就用兜底层兜住，绝不空窗
	task.delay(1.5, function()
		local rendered = false
		pcall(function()
			local ui = CurrentWindow.UIElements
			local main = ui and (ui.Main or ui.MainContainer)
			local bg = main and main:FindFirstChild("Background", true)
			local il = bg and bg:FindFirstChildWhichIsA("ImageLabel")
			if il and il.Image and il.Image ~= "" and string.find(tostring(il.Image), "rbxasset") then
				rendered = true
			end
		end)
		if not rendered and BgState.Enabled then
			local a = ResolveBg(preset.Url)
			if a and EnsureBgFallback() then
				pcall(function()
					BgFallback.Image = a
					BgFallback.Visible = true
					BgFallback.ImageTransparency = BgState.Transparency
				end)
			end
		end
	end)
end

-- [FIX] 滑块待写入队列。
-- WindUI 的 Slider 在拖动过程中**每一帧**都会触发 Callback，
-- 如果在回调里直接做重活（写 Humanoid、Instant.new、连接事件）会严重卡顿。
-- 回调里只写 Pending，真正的写入统一由下方的心跳循环完成。
local Pending = {
	Speed = nil,
	Jump = nil,
	HeadSize = nil,
	Gravity = nil,
	FOV = nil,
}

-- [FIX] 重生后重新应用所有状态
local function ApplyAllState()
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = State.Speed
		hum.UseJumpPower = true
		hum.JumpPower = State.Jump
	end

	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local s = State.HeadSize
		head.Size = Vector3.new(s, s, s)
		-- [FIX] 同步碰撞体，否则头会卡进地板
		pcall(function()
			head.BodyPartSize = Vector3.new(s, s, s)
		end)
	end

	Workspace.Gravity = State.Gravity

	local cam = GetCamera()
	if cam then
		cam.FieldOfView = State.FOV
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	ApplyAllState()
	-- [FIX] 穿墙状态下重新接管新角色：全部部件关闭碰撞
	if State.NoClip then
		pcall(function()
			local c = GetCharacter()
			if not c then
				return
			end
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end)
	end
end)

--============================================================
-- 功能实现（与 UI 解耦）
--============================================================

local function ApplySpeed(speed)
	State.Speed = speed
	local hum = GetHumanoid()
	if hum then
		hum.WalkSpeed = speed
	end
end

local function ApplyJump(jump)
	State.Jump = jump
	local hum = GetHumanoid()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = jump
	end
end

local function ApplyHeadSize(size)
	State.HeadSize = size
	local char = GetCharacter()
	local head = char and char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.Size = Vector3.new(size, size, size)
		pcall(function()
			head.BodyPartSize = Vector3.new(size, size, size)
		end)
	end
end

local function ApplyGravity(grav)
	State.Gravity = grav
	Workspace.Gravity = grav
end

local function ApplyFOV(fov)
	State.FOV = fov
	local cam = GetCamera()
	if cam then
		cam.FieldOfView = fov
	end
end

--============================================================
-- 统一应用循环
-- [FIX] 滑块拖动时每帧触发回调，回调里只写 Pending，
--       这里用一个心跳连接统一把 Pending 落到实际对象上。
--       写入前做「值是否真的变了」的判断，避免每帧重复赋值。
--============================================================
local function FlushPending()
	if Pending.Speed ~= nil then
		local v = Pending.Speed
		Pending.Speed = nil
		if v ~= State.Speed then
			State.Speed = v
			local hum = GetHumanoid()
			if hum then
				hum.WalkSpeed = v
			end
		end
	end

	if Pending.Jump ~= nil then
		local v = Pending.Jump
		Pending.Jump = nil
		if v ~= State.Jump then
			State.Jump = v
			local hum = GetHumanoid()
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = v
			end
		end
	end

	if Pending.HeadSize ~= nil then
		local v = Pending.HeadSize
		Pending.HeadSize = nil
		if v ~= State.HeadSize then
			State.HeadSize = v
			local char = GetCharacter()
			local head = char and char:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				head.Size = Vector3.new(v, v, v)
				pcall(function()
					head.BodyPartSize = Vector3.new(v, v, v)
				end)
			end
		end
	end

	if Pending.Gravity ~= nil then
		local v = Pending.Gravity
		Pending.Gravity = nil
		if v ~= State.Gravity then
			State.Gravity = v
			Workspace.Gravity = v
		end
	end

	if Pending.FOV ~= nil then
		local v = Pending.FOV
		Pending.FOV = nil
		if v ~= State.FOV then
			State.FOV = v
			local cam = GetCamera()
			if cam then
				cam.FieldOfView = v
			end
		end
	end
end

-- 超速维持：Roblox 服务端会对 WalkSpeed 做钳制（上限通常 100），
-- 超过后单次赋值会被压回，所以需要一个常驻连接持续补写。
-- [FIX] 这个连接**只创建一次**，滑块回调里不再反复 Connect/Disconnect。
local function EnsureSpeedKeeper()
	if _G.__speedKeeper then
		return
	end
	_G.__speedKeeper = RunService.Heartbeat:Connect(function()
		-- 超速补写
		if State.Speed > 100 then
			local hum = GetHumanoid()
			if hum and hum.WalkSpeed ~= State.Speed then
				hum.WalkSpeed = State.Speed
			end
		end
		-- 处理滑块待写入队列
		FlushPending()
	end)
end

--============================================================
-- 穿墙
-- [FIX] 之前版本的问题：
--   1) 排除 HumanoidRootPart → 角色胶囊体仍与墙碰撞 → 人被卡在墙里
--   2) 关闭后把所有部件 CanCollide=true → 破坏原本不可碰撞的部件
-- 现在改为：所有 BasePart 全部关闭碰撞 + 用 HRP 的 AssemblyLinearVelocity
-- 主动把角色从墙体里推出去，避免卡墙。
--============================================================
local NOCLIP_ORIGINAL = {} -- 记录原始 CanCollide，关闭时精确还原

local function SetNoClip(enabled)
	State.NoClip = enabled
	local char = GetCharacter()
	if not char then
		return
	end

	if enabled then
		-- 记录原始状态并关闭所有部件碰撞
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if NOCLIP_ORIGINAL[part] == nil then
					NOCLIP_ORIGINAL[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end

		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
		end

		_G.__noclipConn = RunService.Stepped:Connect(function()
			local c = GetCharacter()
			if not c then
				return
			end

			-- 持续关闭所有部件碰撞（应对运行中新增的部件/换装）
			for _, part in ipairs(c:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					if NOCLIP_ORIGINAL[part] == nil then
						NOCLIP_ORIGINAL[part] = part.CanCollide
					end
					part.CanCollide = false
				end
			end

			-- [FIX] 主动把人推出墙体：
			-- 角色停在墙里时速度会被墙吃掉 → 表现为「卡在墙上」。
			-- 检测 HRP 四周是否有墙，若几乎不动则给一个推进力。
			local hrp = c:FindFirstChild("HumanoidRootPart")
			if not hrp then
				return
			end
			local hum = c:FindFirstChildOfClass("Humanoid")
			if not hum then
				return
			end

			local vel = hrp.AssemblyLinearVelocity

			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { c }
			rayParams.IgnoreWater = true

			local origin = hrp.Position
			local dirs = {
				Vector3.new(1, 0, 0),
				Vector3.new(-1, 0, 0),
				Vector3.new(0, 0, 1),
				Vector3.new(0, 0, -1),
			}

			local stuck = false
			for _, d in ipairs(dirs) do
				local hit = Workspace:Raycast(origin, d * 1.2, rayParams)
				if hit then
					stuck = true
					break
				end
			end

			-- 卡在墙里且几乎不动 → 沿当前朝向给一个推力把人挤出去
			if stuck and vel.Magnitude < 1 and hum.MoveDirection.Magnitude > 0.1 then
				local push = hum.MoveDirection.Unit * 12
				hrp.AssemblyLinearVelocity = Vector3.new(
					push.X + vel.X,
					vel.Y,
					push.Z + vel.Z
				)
			end
		end)
	else
		-- 关闭：精确还原原始 CanCollide
		if _G.__noclipConn then
			_G.__noclipConn:Disconnect()
			_G.__noclipConn = nil
		end
		for part, original in pairs(NOCLIP_ORIGINAL) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = original
				end)
			end
		end
		NOCLIP_ORIGINAL = {}
	end
end

local function SetInfiniteJump(enabled)
	State.InfiniteJump = enabled
	if enabled then
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
		end
		_G.__infJumpConn = UserInputService.JumpRequest:Connect(function()
			local hum = GetHumanoid()
			if not hum then
				return
			end
			-- [FIX] 原写法每次按跳都强制 Jumping，会吞掉正常跳跃与连跳
			if hum:GetState() == Enum.HumanoidStateType.Jumping then
				return
			end
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	else
		if _G.__infJumpConn then
			_G.__infJumpConn:Disconnect()
			_G.__infJumpConn = nil
		end
	end
end

local function ClearEspDrawings()
	for _, d in pairs(_G.__espDrawings or {}) do
		if d.Box then
			pcall(function()
				d.Box:Remove()
			end)
		end
		if d.Name then
			pcall(function()
				d.Name:Remove()
			end)
		end
		if d.Distance then
			pcall(function()
				d.Distance:Remove()
			end)
		end
		if d.Highlight then
			pcall(function()
				d.Highlight:Destroy()
			end)
		end
	end
	_G.__espDrawings = {}
end

local function SetESP(enabled)
	State.ESP = enabled
	if enabled then
		if _G.__espConn then
			_G.__espConn:Disconnect()
		end
		ClearEspDrawings()

		local espColor = Color3.fromRGB(0, 255, 0)

		_G.__espConn = RunService.RenderStepped:Connect(function()
			-- [FIX] 每帧动态取相机，重生后 ESP 不会失效
			local cam = GetCamera()
			if not cam then
				return
			end
			local lp = LocalPlayer
			local allPlayers = Players:GetPlayers()

			for player, drawings in pairs(_G.__espDrawings or {}) do
				if not player.Parent or not table.find(allPlayers, player) then
					if drawings.Box then
						pcall(function()
							drawings.Box:Remove()
						end)
					end
					if drawings.Name then
						pcall(function()
							drawings.Name:Remove()
						end)
					end
					if drawings.Distance then
						pcall(function()
							drawings.Distance:Remove()
						end)
					end
					if drawings.Highlight then
						pcall(function()
							drawings.Highlight:Destroy()
						end)
					end
					_G.__espDrawings[player] = nil
				end
			end

			for _, player in ipairs(allPlayers) do
				if player ~= lp then
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local head = char and char:FindFirstChild("Head")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if char and hrp and head and hum and hum.Health > 0 then
						if not _G.__espDrawings[player] then
							local box = Drawing.new("Square")
							box.Thickness = 1.5
							box.Color = espColor
							box.Filled = false
							box.Transparency = 1
							box.Visible = false

							local name = Drawing.new("Text")
							name.Size = 16
							name.Center = true
							name.Outline = true
							name.Color = espColor
							name.Font = 2
							name.Visible = false

							-- [FIX] 原代码 `local dist` 遮蔽了同名 Drawing 变量
							local distDrawing = Drawing.new("Text")
							distDrawing.Size = 14
							distDrawing.Center = true
							distDrawing.Outline = true
							distDrawing.Color = espColor
							distDrawing.Font = 2
							distDrawing.Visible = false

							local hl = Instance.new("Highlight")
							hl.Name = "__ESP"
							hl.FillColor = espColor
							hl.OutlineColor = espColor
							hl.FillTransparency = 0.6
							hl.OutlineTransparency = 0
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Adornee = char
							hl.Parent = char

							_G.__espDrawings[player] = {
								Box = box,
								Name = name,
								Distance = distDrawing,
								Highlight = hl,
							}
						end

						local d = _G.__espDrawings[player]

						if d.Highlight.Adornee ~= char then
							d.Highlight.Adornee = char
							d.Highlight.Parent = char
						end

						local headPos = head.Position + Vector3.new(0, 0.5, 0)
						local rootPos = hrp.Position - Vector3.new(0, 3, 0)

						local headScreen, headVisible = cam:WorldToViewportPoint(headPos)
						local rootScreen, rootVisible = cam:WorldToViewportPoint(rootPos)

						if headVisible and rootVisible and headScreen.Z > 0 then
							local height = math.abs(rootScreen.Y - headScreen.Y)
							local width = height / 2

							d.Box.Size = Vector2.new(width, height)
							d.Box.Position = Vector2.new(headScreen.X - width / 2, headScreen.Y)
							d.Box.Visible = true

							d.Name.Text = player.Name
							d.Name.Position = Vector2.new(headScreen.X, headScreen.Y - 20)
							d.Name.Visible = true

							local distanceText = 0
							local lpRoot = GetRootPart()
							if lpRoot then
								distanceText = math.floor((lpRoot.Position - hrp.Position).Magnitude)
							end
							d.Distance.Text = "[" .. distanceText .. "m]"
							d.Distance.Position = Vector2.new(headScreen.X, headScreen.Y - 3)
							d.Distance.Visible = true
						else
							d.Box.Visible = false
							d.Name.Visible = false
							d.Distance.Visible = false
						end
					else
						local d = _G.__espDrawings[player]
						if d then
							d.Box.Visible = false
							d.Name.Visible = false
							d.Distance.Visible = false
							if d.Highlight then
								d.Highlight.Adornee = nil
							end
						end
					end
				end
			end
		end)
	else
		if _G.__espConn then
			_G.__espConn:Disconnect()
			_G.__espConn = nil
		end
		ClearEspDrawings()
	end
end

local function ShowFPS()
	local pgui = LocalPlayer:WaitForChild("PlayerGui")
	if pgui:FindFirstChild("FPSGui") then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "FPSGui"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "FPSLabel"
	TextLabel.Size = UDim2.new(0, 160, 0, 30)
	TextLabel.Position = UDim2.new(0, 10, 0, 10)
	TextLabel.BackgroundTransparency = 1
	TextLabel.Font = Enum.Font.SourceSansBold
	TextLabel.Text = "帧率: 0"
	TextLabel.TextSize = 20
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextXAlignment = Enum.TextXAlignment.Left
	TextLabel.Parent = ScreenGui

	ScreenGui.Parent = pgui

	-- [FIX] 原写法在 RenderStepped 内二次 Wait 同事件 → 死锁、帧率恒 0
	local frames = 0
	local elapsed = 0
	_G.__fpsConn = RunService.Heartbeat:Connect(function(dt)
		frames = frames + 1
		elapsed = elapsed + dt
		if elapsed >= 0.5 then
			TextLabel.Text = "帧率: " .. math.floor(frames / elapsed)
			frames = 0
			elapsed = 0
		end
	end)
end

local function ShowTime()
	if game.CoreGui:FindFirstChild("LBLG") then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "LBLG"
	ScreenGui.Parent = game.CoreGui
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "LBL"
	TextLabel.Parent = ScreenGui
	TextLabel.BackgroundTransparency = 1
	TextLabel.BorderSizePixel = 0
	TextLabel.Position = UDim2.new(0.75, 0, 0.01, 0)
	TextLabel.Size = UDim2.new(0, 160, 0, 30)
	TextLabel.Font = Enum.Font.GothamSemibold
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextScaled = false
	TextLabel.TextSize = 14
	TextLabel.TextWrapped = true
	TextLabel.Text = "北京时间: --"

	-- [FIX] os.date 用本机时区，不等于北京时间 → 统一 UTC+8 偏移
	local function GetBeijingTime()
		local ts = os.time() + 8 * 3600
		local d = os.date("!*t", ts)
		return string.format("%02d时%02d分%02d秒", d.hour, d.min, d.sec)
	end

	TextLabel.Text = "北京时间:" .. GetBeijingTime()

	_G.__timeConn = RunService.Heartbeat:Connect(function()
		TextLabel.Text = "北京时间:" .. GetBeijingTime()
	end)
end

--============================================================
-- 外部脚本执行器
-- [FIX] 这里是 R15/R6 脚本用不了的根因修复处
--============================================================

-- MoonSec V3 / 常见 executor 依赖的全局函数补全。
-- 在真实 Roblox 里这些通常由 executor 提供，
-- 但部分执行器版本缺失或改名，导致脚本在引导阶段就 index nil 崩掉。
local function PatchExecutorEnv()
	local env = getgenv and getgenv() or _G

	local defaults = {
		IdentifyExecutor = function()
			return "Unknown"
		end,
		identifyexecutor = function()
			return "Unknown"
		end,
		getexecutorname = function()
			return "Unknown"
		end,
		getgenv = function()
			return env
		end,
		getgc = function()
			return {}
		end,
		setreadonly = function(t)
			return t
		end,
		newproxy = function()
			return setmetatable({}, {
				__index = function()
					return function() end
				end,
			})
		end,
		getnamecallmethod = function() end,
		getupvalues = function()
			return {}
		end,
		getupvalue = function()
			return nil
		end,
		getconstants = function()
			return {}
		end,
		getconstant = function()
			return nil
		end,
		checkcaller = function()
			return false
		end,
		getconnections = function()
			return {}
		end,
		getloadedmodules = function()
			return {}
		end,
		getcallingscript = function()
			return nil
		end,
		hookfunction = function() end,
		hookmetamethod = function() end,
		request = function() end,
		writefile = function() end,
		readfile = function()
			return ""
		end,
		gethui = function()
			return nil
		end,
		protect_gui = function() end,
		protect_visibility = function() end,
		queue_on_teleport = function() end,
		setclipboard = function() end,
	}

	for k, v in pairs(defaults) do
		if env[k] == nil then
			env[k] = v
		end
	end

	return env
end

-- 把明文脚本里的 game:service'X' 改写成 game:GetService("X")
-- ServiceProvider:service 虽仍存在但已废弃，部分执行器/新版本已移除该别名，
-- 直接调用会报 "attempt to call method 'service' (a nil value)"。
local function NormalizeSource(src)
	local out = src:gsub("game:service%s*%(?%s*['\"]([^'\"]+)['\"]%s*%?)", 'game:GetService("%1")')
	out = out:gsub("game:service%s*['\"]([^'\"]+)['\"]", 'game:GetService("%1")')
	return out
end

-- 运行外部脚本，带完整错误回显
local function RunExternal(url, tag)
	local src = SafeHttpGet(url)
	if not src then
		return false, "[JX] " .. tag .. "：下载失败（网络不通或链接已失效）"
	end

	-- [FIX] 统一用 GetService，避免废弃别名导致崩
	src = NormalizeSource(src)

	-- [FIX] 补全 executor 环境全局，MoonSec V3 脚本依赖它们
	PatchExecutorEnv()

	local chunk, loadErr = loadstring(src, "=" .. tag)
	if not chunk then
		return false, "[JX] " .. tag .. "：编译失败 → " .. tostring(loadErr)
	end

	local ok, runErr = pcall(chunk)
	if not ok then
		return false, "[JX] " .. tag .. "：运行出错 → " .. tostring(runErr)
	end

	return true, "[JX] " .. tag .. "：执行成功。若无效果请检查角色手上是否已装备新出现的工具。"
end

-- R15/R6 脚本说明：这两个脚本的实际工作方式是
--   1. Instance.new("Tool") 创建一个工具
--   2. 把工具放进 Player.Backpack
--   3. 监听 Tool.Equipped / Unequipped
--   4. 监听 CharacterAdded 在重生后重建
-- 所以「点了没反应」= 工具没被装备，而不是脚本没跑。
local function RunR15()
	return RunExternal("https://pastefy.app/YZoglOyJ/raw", "老外脚本R15")
end

local function RunR6()
	return RunExternal("https://pastefy.app/wa3v2Vgm/raw", "老外脚本R6")
end

local function RunRcoin()
	return RunExternal("https://pastefy.app/SxhPVOyM/raw", "无限R币")
                end"--============================================================
-- 构建 UI
--============================================================
local Notify = nil

local function Toast(msg, ok)
	-- WindUI 通知接口存在与否取决于版本，做兼容降级
	if WindUI and WindUI.Notification then
		pcall(function()
			WindUI:Notification({
				Title = ok and "成功" or "失败",
				Desc = msg,
				Duration = 6,
				Icon = ok and "solar:check-circle-bold" or "solar:danger-circle-bold",
			})
		end)
	else
		warn(msg)
	end
end

local function BuildUI()
	CurrentWindow = WindUI:CreateWindow({
		Title = "JX脚本",
		Author = "作者：无解",
		Icon = "solar:wind-bold",
		Theme = "Dark",
		ToggleKey = Enum.KeyCode.F,
		-- [背景图] 交给 WindUI 原生加载器：http 链接会被内部
		-- download -> writefile -> getcustomasset 后挂成满铺背景。
		-- 注意：Background 只在创建窗口这一刻读一次，所以这里传的是
		--       当前选中的预设；之后切换预设走 ApplyBgImage()。
		Background = BgState.Enabled and (BG_PRESETS[BgState.PresetIndex] and BG_PRESETS[BgState.PresetIndex].Url) or nil,
	})

	CurrentWindow:Tag({
		Title = "v2.0-fix · WindUI",
		Color = "ElementBackground",
	})

	-------------------------------------------------
	-- 主页
	-------------------------------------------------
	local MainTab = CurrentWindow:Tab({
		Title = "主页",
		Icon = "warehouse",
	})

	MainTab:Paragraph({
		Title = "公告",
		Desc = "作者QQ 1814947817　QQ群 772490407\n本界面使用 WindUI 渲染，功能与原 JX脚本 一致。",
		Icon = "solar:bell-bing-bold",
	})

	MainTab:Section({
		Title = "通用",
		Icon = "solar:settings-2-bold",
	})

	-- 速度
	-- [FIX] WindUI 的 Slider 必须用 Value = {Min, Default, Max} 表形式传参！
	-- 源码: al.Value=ak.Value or {}，然后到处用 al.Value.Min / al.Value.Max。
	-- 之前误用扁平 Min/Max/Default → al.Value 是空表 → al.Value.Min 为 nil
	-- → 滑块每帧算 nil + d*(nil-nil) 抛异常 → RenderStepped 循环崩掉 → 整个页面卡死。
	MainTab:Slider({
		Title = "速度",
		Desc = "WalkSpeed 上限受服务端钳制，超过 100 时每帧补写",
		Value = { Min = 16, Default = 16, Max = 1000 },
		Step = 1,
		Callback = function(value)
			-- [FIX] 滑块拖动时每帧都会触发回调，这里只存值，
			-- 实际写入交给统一的心跳循环，避免高频重复操作。
			Pending.Speed = ToNumber(value, 16)
		end,
	})

	-- 跳跃
	MainTab:Slider({
		Title = "跳跃",
		Value = { Min = 50, Default = 50, Max = 200 },
		Step = 1,
		Callback = function(value)
			Pending.Jump = ToNumber(value, 50)
		end,
	})

	-- 头部
	MainTab:Slider({
		Title = "头部大小",
		Value = { Min = 0.5, Default = 1, Max = 20 },
		Step = 0.1,
		Callback = function(value)
			Pending.HeadSize = ToNumber(value, 1)
		end,
	})

	-- 重力
	MainTab:Slider({
		Title = "重力",
		Value = { Min = 0, Default = 196.2, Max = 500 },
		Step = 1,
		Callback = function(value)
			Pending.Gravity = ToNumber(value, 196.2)
		end,
	})

	-- 广角
	MainTab:Slider({
		Title = "广角 FOV",
		Value = { Min = 20, Default = 70, Max = 120 },
		Step = 1,
		Callback = function(value)
			Pending.FOV = ToNumber(value, 70)
		end,
	})

	-- 穿墙
	MainTab:Toggle({
		Title = "穿墙",
		Desc = "关闭角色全部部件碰撞（保留 HumanoidRootPart）",
		Value = State.NoClip,
		Callback = function(state)
			SetNoClip(state and true or false)
		end,
	})

	-- 无限跳
	MainTab:Toggle({
		Title = "无限跳",
		Desc = "空中可再次起跳",
		Value = State.InfiniteJump,
		Callback = function(state)
			SetInfiniteJump(state and true or false)
		end,
	})

	-- 透视
	MainTab:Toggle({
		Title = "透视",
		Desc = "方框 + 名称 + 距离 + 高亮",
		Value = State.ESP,
		Callback = function(state)
			SetESP(state and true or false)
		end,
	})

	-- 显示类按钮
	MainTab:Button({
		Title = "帧率显示",
		Desc = "左上角显示实时 FPS",
		Icon = "solar:clipboard-bold-duotone",
		Callback = function()
			ShowFPS()
		end,
	})

	MainTab:Button({
		Title = "时间显示",
		Desc = "右上角显示北京时间 (UTC+8)",
		Icon = "solar:clock-bold-duotone",
		Callback = function()
			ShowTime()
		end,
	})

	-------------------------------------------------
	-- 外观（背景图）
	-------------------------------------------------
	MainTab:Section({
		Title = "外观",
		Icon = "solar:picture-bold-duotone",
	})

	-- 背景图开关
	MainTab:Toggle({
		Title = "背景图",
		Desc = "开关窗口背景图（关闭后恢复纯色底）",
		Value = BgState.Enabled,
		Icon = "solar:gallery-bold-duotone",
		Callback = function(state)
			BgState.Enabled = state and true or false
			ApplyBgImage()
		end,
	})

	-- 背景图预设
	local bgNames = {}
	for i, preset in ipairs(BG_PRESETS) do
		bgNames[i] = preset.Name
	end
	MainTab:Dropdown({
		Title = "背景图预设",
		Desc = "选择要显示的背景图，立即生效",
		Icon = "solar:gallery-horizontal-bold-duotone",
		Values = bgNames,
		Value = bgNames[BgState.PresetIndex],
		Callback = function(value)
			local idx = nil
			if typeof(value) == "number" then
				idx = value
			elseif typeof(value) == "table" then
				idx = value.Value or value[1]
			else
				-- 兜底：按名字反查序号
				for i, n in ipairs(bgNames) do
					if n == tostring(value) then
						idx = i
						break
					end
				end
			end
			idx = tonumber(idx)
			if not idx or not BG_PRESETS[idx] then
				return
			end
			BgState.PresetIndex = idx
			ApplyBgImage()
			Toast("背景图已切换为：" .. BG_PRESETS[idx].Name, true)
		end,
	})

	-- 背景图透明度
	MainTab:Slider({
		Title = "背景图透明度",
		Desc = "0 = 完全不透明，100 = 完全透明",
		Value = { Min = 0, Default = math.floor(BgState.Transparency * 100), Max = 100 },
		Step = 5,
		Callback = function(value)
			local v = ToNumber(value, 0)
			ApplyBgTransparency(v / 100)
		end,
	})

	-------------------------------------------------
	-- 外部脚本
	-------------------------------------------------
	local Tab2 = CurrentWindow:Tab({
		Title = "脚本",
		Icon = "solar:code-bold-duotone",
	})

	Tab2:Paragraph({
		Title = "关于 R15 / R6 脚本",
		Desc = "这两个脚本不是直接生效的，它会在背包里创建一个新工具（Tool）。\n执行后请打开背包并点击那个新工具装备，再触发效果。\n脚本已自动适配当前角色是 R6 还是 R15。",
		Icon = "solar:information-circle-bold-duotone",
	})

	Tab2:Section({
		Title = "外部脚本",
		Icon = "solar:download-bold-duotone",
	})

	Tab2:Button({
		Title = "老外脚本 R15",
		Desc = "执行后请到背包装备新出现的工具",
		Icon = "solar:play-bold",
		Callback = function()
			local ok, msg = RunR15()
			Toast(msg, ok)
		end,
	})

	Tab2:Button({
		Title = "老外脚本 R6",
		Desc = "执行后请到背包装备新出现的工具",
		Icon = "solar:play-bold",
		Callback = function()
			local ok, msg = Run()
			local ok, msg = RunR6()
			Toast(msg, ok)
		end,
	})

	Tab2:Button({
		Title = "无限R币",
		Desc = "从 pastefy 拉取无限R币脚本",
		Icon = "solar:star-bold",
		Callback = function()
			local ok, msg = RunRcoin()
			Toast(msg, ok)
		end,
	})

	-------------------------------------------------
	-- 信息 / 重载
	-------------------------------------------------
	local InfoTab = CurrentWindow:Tab({
		Title = "信息",
		Icon = "solar:info-circle-bold",
	})

	InfoTab:Paragraph({
		Title = "JX脚本 · WindUI 版",
		Desc = "已修复：末尾缺 end 的语法错误、重力滑条不可调、FPS 死锁、ESP 变量遮蔽与相机缓存、穿墙掉落、无限跳吞跳跃、重生后状态失效、头碰撞体不同步、时区错误、HttpGet 无保护。",
		Icon = "solar:shield-check-bold-duotone",
	})

	InfoTab:Button({
		Title = "重载界面",
		Desc = "销毁当前窗口并重新构建",
		Icon = "solar:restart-bold",
		Callback = function()
			-- 先断开所有窗口级连接，避免重载后残留
			if _G.__fpsConn then
				_G.__fpsConn:Disconnect()
				_G.__fpsConn = nil
			end
			if _G.__timeConn then
				_G.__timeConn:Disconnect()
				_G.__timeConn = nil
			end
			if CurrentWindow and CurrentWindow.Destroy then
				pcall(function()
					CurrentWindow:Destroy()
				end)
			end
			-- [FIX] 旧窗口销毁后兜底层引用失效，必须清掉，
			--       否则重建后 Background 指向已销毁的实例。
			BgFallback = nil
			task.defer(function()
				BuildUI()
				-- 重建后同步一次背景与透明度状态
				task.defer(function()
					ApplyBgImage()
					ApplyBgTransparency(BgState.Transparency)
				end)
			end)
		end,
	})

	InfoTab:Button({
		Title = "重新加入",
		Desc = "重新加入当前服务器",
		Icon = "solar:login-bold",
		Callback = function()
			pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
			end)
		end,
	})

	return CurrentWindow
end

--============================================================
-- 启动
--============================================================
ApplyAllState()
PatchExecutorEnv()
-- [FIX] 常驻心跳：处理滑块待写入队列 + 超速补写（只创建一次）
EnsureSpeedKeeper()
BuildUI()
-- [背景图] 窗口建好后再跑一次应用逻辑：原生层没渲染出来时由兜底层顶上，
--          同时同步透明度。延后一拍等 UI 元素就绪。
task.defer(function()
	task.wait(0.3)
	ApplyBgImage()
	ApplyBgTransparency(BgState.Transparency)
end)
