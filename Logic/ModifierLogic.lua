_G.UIElements = _G.UIElements or {}
_G.LogicState = _G.LogicState or {}
_G.PhysicsState = _G.PhysicsState or {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

if writefile and isfolder and not isfolder("ModifierConfigs") then
	makefolder("ModifierConfigs")
end

local state = _G.LogicState
state.activeFeatures = (state.activeFeatures ~= nil) and state.activeFeatures or true
state.isRunning = (state.isRunning ~= nil) and state.isRunning or false
state.floatFunctionActive = (state.floatFunctionActive ~= nil) and state.floatFunctionActive or true
state.isLocked = (state.isLocked ~= nil) and state.isLocked or false
state.showFloatButtons = (state.showFloatButtons ~= nil) and state.showFloatButtons or true
state.customStatusText = state.customStatusText or nil
state.autoExecuteActive = (state.autoExecuteActive ~= nil) and state.autoExecuteActive or false
state.autoExecConfigCode = state.autoExecConfigCode or ""
state.currentSpeedIndex = state.currentSpeedIndex or 11
state.speedValues = state.speedValues or {0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10}
state.spawnedBlocks = state.spawnedBlocks or {}
state.currentIndex = state.currentIndex or 1
state.lastPos = state.lastPos or nil
state.startingCFrame = state.startingCFrame or nil
state.currentTransitionTime = state.currentTransitionTime or 0

local settingsFilePath = "ModifierConfigs/UserSettings.json"

local presetData = {
	["Sirkuit"] = {
		{"Southern100", "https://pastebin.com/raw/bVP3PhyW"},
		{"Mandalika", "https://pastebin.com/raw/ePCXtCmD"},
		{"Sentul", "https://pastebin.com/raw/uVHft5gJ"}
	},
	["Street Race"] = {
		{"Around The Map", "https://pastebin.com/raw/65Z54PjK"},
		{"Speed Fest", "https://pastebin.com/raw/t3RR02d9"},
		{"Drag", "https://pastebin.com/raw/z7zm3Yp9"},
		{"Souq Scramble", "https://pastebin.com/raw/mZ7TzxEZ"}
	}
}

local miscData = {
	{"Fly Script", "https://raw.githubusercontent.com/Velxzz/Velxx/refs/heads/main/Fly"},
	{"BTool", "https://gist.githubusercontent.com/fyfreefiregg-max/cc9b6220ca645fc168cecbaa7b74f1a0/raw/fedd5e4645b77b48d2fa2560d3efc7d82f948740/BTools.Lua"}
}

-- Helper sintaks UI agar kompatibel dengan Instance Roblox maupun komponen MartenLib
local function setLabelText(el, txt)
	if not el then return end
	pcall(function()
		if type(el.SetText) == "function" then
			el:SetText(tostring(txt))
		elseif type(el.Set) == "function" then
			el:Set(txt)
		else
			el.Text = tostring(txt)
		end
	end)
end

local function setToggleVisual(el, isOn)
	if not el then return end
	pcall(function()
		if type(el.Set) == "function" then
			el:Set(isOn)
		elseif type(el.SetState) == "function" then
			el:SetState(isOn)
		end
		if el.Text ~= nil then
			el.Text = isOn and "ON" or "OFF"
		end
		if el.BackgroundColor3 ~= nil then
			el.BackgroundColor3 = isOn and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(220, 50, 50)
		end
	end)
end

local function setVisibleState(el, vis)
	if not el then return end
	pcall(function()
		if type(el.SetVisible) == "function" then
			el:SetVisible(vis)
		elseif el.Visible ~= nil then
			el.Visible = vis
		end
	end)
end

local function bindClick(el, fn)
	if not el or type(fn) ~= "function" then return end
	pcall(function()
		if typeof(el) == "Instance" and el:IsA("GuiButton") then
			el.MouseButton1Click:Connect(fn)
		elseif el.MouseButton1Click and type(el.MouseButton1Click.Connect) == "function" then
			el.MouseButton1Click:Connect(fn)
		elseif type(el.OnClick) == "function" then
			el:OnClick(fn)
		elseif type(el.Connect) == "function" then
			el:Connect(fn)
		end
	end)
end

local function setTemporaryStatus(msg, duration)
	state.customStatusText = msg
	task.delay(duration or 2, function()
		if state.customStatusText == msg then
			state.customStatusText = nil
		end
	end)
end
state.setTemporaryStatus = setTemporaryStatus

local function getSpeedValue()
	return state.speedValues[state.currentSpeedIndex] or 1
end
state.getSpeedValue = getSpeedValue

local function syncSpeedUI()
	local ui = _G.UIElements
	local val = getSpeedValue()
	setLabelText(ui.SpeedDisplayLabel, tostring(val))
	setLabelText(ui.FastSteerFloatBtn, tostring(val))
end

local function syncStartUI()
	local ui = _G.UIElements
	if ui.StartToggleBtn then
		setToggleVisual(ui.StartToggleBtn, state.isRunning)
	end
	if ui.FloatStart then
		setLabelText(ui.FloatStart, state.isRunning and "⏸️" or "▶️")
	end
end

local function createVisualBlock(cf)
	if type(_G.PhysicsState.createVisualBlock) == "function" then
		return _G.PhysicsState.createVisualBlock(cf)
	end
	local block = Instance.new("Part")
	block.Size = Vector3.new(1, 10, 1)
	block.CFrame = cf
	block.Anchored = true
	block.CanCollide = false
	block.Transparency = 0.5
	block.Material = Enum.Material.SmoothPlastic
	block.Color = Color3.fromRGB(255, 255, 255)
	local texture = Instance.new("Texture")
	texture.Face = Enum.NormalId.Top
	texture.Texture = "rbxassetid://620583021"
	texture.Parent = block
	block.Parent = workspace
	table.insert(state.spawnedBlocks, block)
	return block
end

local function clearAllBlocks()
	state.isRunning = false
	syncStartUI()
	state.currentIndex = 1
	state.lastPos = nil
	state.startingCFrame = nil
	state.currentTransitionTime = 0
	for _, block in ipairs(state.spawnedBlocks) do
		if block then block:Destroy() end
	end
	state.spawnedBlocks = {}
end
state.clearAllBlocks = clearAllBlocks

local function populateBlocksFromDecoded(decodedData, successMsg)
	clearAllBlocks()
	for _, comps in ipairs(decodedData) do
		local cf = CFrame.new(table.unpack(comps))
		createVisualBlock(cf)
	end
	if #state.spawnedBlocks > 0 then
		state.lastPos = state.spawnedBlocks[#state.spawnedBlocks].Position
	end
	if successMsg then
		setTemporaryStatus(successMsg, 2.5)
	end
end

local function loadPresetFromUrl(url, trackName)
	if not url then
		setTemporaryStatus("Config " .. trackName .. " belum dibuat!", 2)
		return
	end
	setTemporaryStatus("Loading " .. trackName .. "...", 5)
	task.spawn(function()
		local success, result = pcall(function()
			return game:HttpGet(url)
		end)
		if success and result then
			local successDecode, decodedData = pcall(function()
				return HttpService:JSONDecode(result)
			end)
			if successDecode and type(decodedData) == "table" then
				populateBlocksFromDecoded(decodedData, "Loaded " .. trackName .. " (" .. #state.spawnedBlocks .. " Blocks)")
			else
				setTemporaryStatus("Failed to parse JSON data!", 2)
			end
		else
			setTemporaryStatus("Failed to download config!", 2)
		end
	end)
end
state.loadPresetFromUrl = loadPresetFromUrl

local function executeMiscUrl(name, url)
	setTemporaryStatus("Executing " .. name .. "...", 2)
	task.spawn(function()
		local succ, res = pcall(function() return game:HttpGet(url) end)
		if succ and res then
			loadstring(res)()
		else
			setTemporaryStatus("Failed to execute " .. name, 2)
		end
	end)
end
state.executeMiscUrl = executeMiscUrl

local function executeTpToolUrl(rawUrl)
	local url = tostring(rawUrl or ""):gsub("%s+", "")
	if url ~= "" then
		setTemporaryStatus("Executing TP Tool...", 2)
		task.spawn(function()
			local succ, res = pcall(function() return game:HttpGet(url) end)
			if succ and res then
				loadstring(res)()
			else
				setTemporaryStatus("Failed to load TP Tool!", 2)
			end
		end)
	else
		setTemporaryStatus("Enter TP Tool URL!", 2)
	end
end
state.executeTpToolUrl = executeTpToolUrl

local function sensorCarName(name)
	local len = #name
	if len <= 2 then
		return string.sub(name, 1, 1) .. "*"
	elseif len <= 4 then
		return string.sub(name, 1, 1) .. "**" .. string.sub(name, len, len)
	else
		return string.sub(name, 1, 1) .. "***" .. string.sub(name, len - 2, len)
	end
end
state.sensorCarName = sensorCarName

local function increaseSpeed()
	if state.currentSpeedIndex < #state.speedValues then
		state.currentSpeedIndex = state.currentSpeedIndex + 1
		syncSpeedUI()
	end
end

local function decreaseSpeed()
	if state.currentSpeedIndex > 1 then
		state.currentSpeedIndex = state.currentSpeedIndex - 1
		syncSpeedUI()
	end
end

local function cycleSpeedFloat()
	state.currentSpeedIndex = state.currentSpeedIndex - 1
	if state.currentSpeedIndex < 1 then
		state.currentSpeedIndex = #state.speedValues
	end
	syncSpeedUI()
end
state.cycleSpeedFloat = cycleSpeedFloat

local function spawnBlockAtPlayer()
	if not state.activeFeatures then return end
	local char = LocalPlayer.Character
	if not char then return end
	local rootPart = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local targetPart = (humanoid and humanoid.SeatPart) or rootPart
	if targetPart then
		local currentPos = targetPart.Position
		local finalCFrame
		if state.lastPos then
			local moveDir = currentPos - state.lastPos
			if moveDir.Magnitude > 0.01 then
				local forwardVector = moveDir.Unit
				local upVector = targetPart.CFrame.UpVector
				local rightVector = forwardVector:Cross(upVector).Unit
				upVector = rightVector:Cross(forwardVector).Unit
				finalCFrame = CFrame.fromMatrix(currentPos, rightVector, upVector, -forwardVector)
			else
				finalCFrame = targetPart.CFrame
			end
		else
			finalCFrame = targetPart.CFrame
		end
		state.lastPos = currentPos
		createVisualBlock(finalCFrame)
		setTemporaryStatus("Block Spawned!", 1.5)
	end
end
state.spawnBlockAtPlayer = spawnBlockAtPlayer

local function undoLastBlock()
	if not state.activeFeatures then return end
	if #state.spawnedBlocks > 0 then
		local lastBlock = table.remove(state.spawnedBlocks, #state.spawnedBlocks)
		if lastBlock then lastBlock:Destroy() end
		if state.currentIndex > #state.spawnedBlocks then
			state.currentIndex = math.max(1, #state.spawnedBlocks)
		end
		if #state.spawnedBlocks > 0 then
			state.lastPos = state.spawnedBlocks[#state.spawnedBlocks].Position
		else
			state.lastPos = nil
		end
		setTemporaryStatus("Last Block Removed!", 1.5)
	else
		setTemporaryStatus("No blocks to undo!", 1.5)
	end
end
state.undoLastBlock = undoLastBlock

local function toggleStart()
	if not state.activeFeatures or #state.spawnedBlocks == 0 then return end
	state.isRunning = not state.isRunning
	syncStartUI()
	if state.isRunning then
		state.startingCFrame = nil
		state.currentTransitionTime = 0
	end
end
state.toggleStart = toggleStart

local function resetAll()
	if not state.activeFeatures then return end
	clearAllBlocks()
	setTemporaryStatus("Reseted!", 1.5)
end
state.resetAll = resetAll

local function removeTire()
	if not state.activeFeatures then return end
	if type(_G.PhysicsState.removeTire) == "function" then
		return _G.PhysicsState.removeTire()
	end
	local char = LocalPlayer.Character
	if not char then return end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or not humanoid.SeatPart then
		setTemporaryStatus("Sit on a bike first!", 2)
		return
	end
	local carModel = humanoid.SeatPart:FindFirstAncestorOfClass("Model")
	if not carModel then
		setTemporaryStatus("Bike model not found!", 2)
		return
	end
	local bodyFolder = carModel:FindFirstChild("Body")
	if not bodyFolder then
		setTemporaryStatus("Body folder not found!", 2)
		return
	end
	local targets = {"RearSuspensionBase", "RearSuspensionBaseHinge", "SwingArmHinge"}
	for _, name in ipairs(targets) do
		local obj = bodyFolder:FindFirstChild(name)
		if obj then obj:Destroy() end
	end
	local steeringHinge = bodyFolder:FindFirstChild("SteeringHinge")
	if steeringHinge then
		local att = steeringHinge:FindFirstChild("Attachment")
		if att then att:Destroy() end
	end
	setTemporaryStatus("Tire Removed from " .. sensorCarName(carModel.Name) .. "!", 2.5)
end
state.removeTire = removeTire

local function saveUserSettings()
	if not writefile then
		setTemporaryStatus("Executor unsupported!", 2)
		return
	end
	local data = {
		AutoExecute = state.autoExecuteActive,
		AutoExecConfig = state.autoExecConfigCode,
		ShowFloatButtons = state.showFloatButtons,
		LockButton = state.isLocked,
		SpeedIndex = state.currentSpeedIndex
	}
	local succ, _ = pcall(function()
		writefile(settingsFilePath, HttpService:JSONEncode(data))
	end)
	if succ then
		setTemporaryStatus("Settings Saved!", 2)
	else
		setTemporaryStatus("Failed to save settings!", 2)
	end
end

local function loadUserSettings()
	local ui = _G.UIElements
	if isfile and readfile and isfile(settingsFilePath) then
		local succ, res = pcall(readfile, settingsFilePath)
		if succ and res then
			local succDec, data = pcall(function() return HttpService:JSONDecode(res) end)
			if succDec and type(data) == "table" then
				if data.AutoExecute ~= nil then
					state.autoExecuteActive = data.AutoExecute
					setToggleVisual(ui.AutoExecToggle, state.autoExecuteActive)
				end
				if data.AutoExecConfig ~= nil then
					state.autoExecConfigCode = data.AutoExecConfig
					if ui.AutoExecConfigBox then
						setLabelText(ui.AutoExecConfigBox, state.autoExecConfigCode)
					end
				end
				if data.ShowFloatButtons ~= nil then
					state.showFloatButtons = data.ShowFloatButtons
					setToggleVisual(ui.ShowFloatButtonsToggle, state.showFloatButtons)
					if ui.featureFloatButtons then
						for _, btn in ipairs(ui.featureFloatButtons) do
							setVisibleState(btn, state.showFloatButtons)
						end
					end
				end
				if data.LockButton ~= nil then
					state.isLocked = data.LockButton
					setToggleVisual(ui.LockButtonToggle, state.isLocked)
				end
				if data.SpeedIndex ~= nil then
					state.currentSpeedIndex = math.clamp(data.SpeedIndex, 1, #state.speedValues)
					syncSpeedUI()
				end
			end
		end
	end
end

local didAutoExec = false
local function runAutoExecuteIfNeeded()
	if didAutoExec then return end
	if state.autoExecuteActive and state.autoExecConfigCode ~= "" then
		didAutoExec = true
		task.defer(function()
			if state.autoExecConfigCode:find("http://") or state.autoExecConfigCode:find("https://") then
				loadPresetFromUrl(state.autoExecConfigCode, "AutoExec Config")
			else
				local fileName = "ModifierConfigs/" .. state.autoExecConfigCode .. ".json"
				if readfile and isfile and isfile(fileName) then
					local succRead, rawData = pcall(readfile, fileName)
					if succRead and rawData then
						local succDecode, decodedData = pcall(function() return HttpService:JSONDecode(rawData) end)
						if succDecode and type(decodedData) == "table" then
							populateBlocksFromDecoded(decodedData, "Auto Executed: " .. state.autoExecConfigCode)
						end
					end
				end
			end
		end)
	end
end

local uiBound = false
local function bindUI()
	local ui = _G.UIElements
	if not ui or uiBound then return end
	uiBound = true

	if type(ui.createDropdownCategory) == "function" then
		ui.createDropdownCategory("Built-in: Sirkuit", presetData["Sirkuit"])
		ui.createDropdownCategory("Built-in: Street Race", presetData["Street Race"])
	end
	if type(ui.createMiscCategory) == "function" then
		ui.createMiscCategory(miscData)
	end

	if ui.AutoExecConfigBox and typeof(ui.AutoExecConfigBox) == "Instance" then
		ui.AutoExecConfigBox:GetPropertyChangedSignal("Text"):Connect(function()
			state.autoExecConfigCode = ui.AutoExecConfigBox.Text
		end)
	end

	bindClick(ui.SaveSettingsBtn, saveUserSettings)

	bindClick(ui.AutoExecToggle, function()
		state.autoExecuteActive = not state.autoExecuteActive
		setToggleVisual(ui.AutoExecToggle, state.autoExecuteActive)
	end)

	bindClick(ui.PlusSpeedBtn, increaseSpeed)
	bindClick(ui.MinusSpeedBtn, decreaseSpeed)
	bindClick(ui.StartToggleBtn, toggleStart)
	bindClick(ui.SpawnBtn, spawnBlockAtPlayer)
	bindClick(ui.UndoBtn, undoLastBlock)
	bindClick(ui.ResetBtn, resetAll)
	bindClick(ui.RemoveTireBtn, removeTire)

	bindClick(ui.ActiveFeaturesBtn, function()
		state.activeFeatures = not state.activeFeatures
		setToggleVisual(ui.ActiveFeaturesBtn, state.activeFeatures)
		if not state.activeFeatures and state.isRunning then
			toggleStart()
		end
	end)

	bindClick(ui.LockButtonToggle, function()
		state.isLocked = not state.isLocked
		setToggleVisual(ui.LockButtonToggle, state.isLocked)
	end)

	bindClick(ui.ShowFloatButtonsToggle, function()
		state.showFloatButtons = not state.showFloatButtons
		setToggleVisual(ui.ShowFloatButtonsToggle, state.showFloatButtons)
		if ui.featureFloatButtons then
			for _, btn in ipairs(ui.featureFloatButtons) do
				setVisibleState(btn, state.showFloatButtons)
			end
		end
	end)

	bindClick(ui.SaveConfigBtn, function()
		if #state.spawnedBlocks == 0 then
			setTemporaryStatus("Spawn blocks first!", 2)
			return
		end
		local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
		local randomCode = "C_"
		local rng = Random.new()
		for _ = 1, 13 do
			local randIndex = rng:NextInteger(1, #chars)
			randomCode = randomCode .. chars:sub(randIndex, randIndex)
		end
		local dataToSave = {}
		for _, block in ipairs(state.spawnedBlocks) do
			local cf = block.CFrame
			table.insert(dataToSave, {cf:GetComponents()})
		end
		if writefile then
			local encodedData = HttpService:JSONEncode(dataToSave)
			writefile("ModifierConfigs/" .. randomCode .. ".json", encodedData)
		end
		if setclipboard then
			setclipboard(randomCode)
			setTemporaryStatus("Saved & Copied!", 2)
		else
			setTemporaryStatus("Saved: " .. randomCode, 2)
		end
	end)

	bindClick(ui.UpdateConfigBtn, function()
		if #state.spawnedBlocks == 0 then
			setTemporaryStatus("Spawn blocks first!", 2)
			return
		end
		local rawBoxText = (ui.LoadBox and ui.LoadBox.Text) or ""
		local codeToUpdate = tostring(rawBoxText):gsub("%s+", "")
		if codeToUpdate == "" then
			setTemporaryStatus("Enter code to update!", 2)
			return
		end
		local fileName = "ModifierConfigs/" .. codeToUpdate .. ".json"
		if isfile and not isfile(fileName) then
			setTemporaryStatus("Code file not found!", 2)
			return
		end
		local dataToSave = {}
		for _, block in ipairs(state.spawnedBlocks) do
			local cf = block.CFrame
			table.insert(dataToSave, {cf:GetComponents()})
		end
		if writefile then
			local encodedData = HttpService:JSONEncode(dataToSave)
			writefile(fileName, encodedData)
			setTemporaryStatus("Updated: " .. codeToUpdate, 2)
		end
	end)

	bindClick(ui.LoadConfigBtn, function()
		local rawBoxText = (ui.LoadBox and ui.LoadBox.Text) or ""
		local codeToLoad = tostring(rawBoxText):gsub("%s+", "")
		if codeToLoad == "" then
			setTemporaryStatus("Enter code first!", 2)
			return
		end
		local fileName = "ModifierConfigs/" .. codeToLoad .. ".json"
		if readfile and isfile and isfile(fileName) then
			local successRead, rawData = pcall(readfile, fileName)
			if not successRead or not rawData then
				setTemporaryStatus("Failed to read file!", 2)
				return
			end
			local successDecode, decodedData = pcall(function()
				return HttpService:JSONDecode(rawData)
			end)
			if successDecode and type(decodedData) == "table" then
				populateBlocksFromDecoded(decodedData, "Loaded Successfully!")
			else
				setTemporaryStatus("Invalid Config Format!", 2)
			end
		else
			setTemporaryStatus("Code not found!", 2)
		end
	end)

	syncSpeedUI()
	syncStartUI()
	loadUserSettings()
	runAutoExecuteIfNeeded()
end
state.bindUI = bindUI

RunService.Heartbeat:Connect(function()
	local statusLabel = _G.UIElements and _G.UIElements.StatusLabel
	if not statusLabel then return end
	if state.customStatusText then
		setLabelText(statusLabel, state.customStatusText)
		return
	end
	local char = LocalPlayer.Character
	if char then
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart then
			local vehicleModel = humanoid.SeatPart:FindFirstAncestorOfClass("Model")
			if vehicleModel then
				setLabelText(statusLabel, "Car: " .. sensorCarName(vehicleModel.Name))
				return
			end
		end
	end
	setLabelText(statusLabel, "Car: None")
end)

if _G.UIElements and (_G.UIElements.SaveSettingsBtn or _G.UIElements.StartToggleBtn) then
	bindUI()
end
