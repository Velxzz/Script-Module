_G.UIElements = _G.UIElements or {}
_G.LogicState = _G.LogicState or {}
_G.PhysicsState = _G.PhysicsState or {}

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local MARTEN_LIB_URL = "https://raw.githubusercontent.com/Velxzz/UI-Library/refs/heads/main/MartenLib"

local okLoad, MartenLib = pcall(function()
	return loadstring(game:HttpGet(MARTEN_LIB_URL))()
end)

if not okLoad or type(MartenLib) ~= "table" then
	warn("[ModifierUI] Gagal memuat MartenLib:", MartenLib)
	return
end

local win = MartenLib:CreateWindow({
	Name = "ModifierMarten",
	Logo = "rbxassetid://113467230333515"
})

-- Tabs
local HomeTab = win:CreateTab({ Name = "Home" })
local MainTab = win:CreateTab({ Name = "Main" })
local ConfigsTab = win:CreateTab({ Name = "Configs" })
local SettingsTab = win:CreateTab({ Name = "Settings" })
local OptionsTab = win:CreateTab({ Name = "Options" })
win:CreateTab({
	Name = "Exit",
	IsExit = true,
	Callback = function()
		if _G.UIElements.MainFrame then
			_G.UIElements.MainFrame.Visible = false
		end
	end
})

-- Helper kompatibilitas bila komponen MartenLib mengembalikan tabel API atau Instance
local function toElementProxy(comp, fallbackName)
	if typeof(comp) == "Instance" then
		return comp
	end
	if type(comp) == "table" then
		local proxy = {
			Name = fallbackName or "MartenComp",
			Visible = true,
			Text = "",
			BackgroundColor3 = Color3.fromRGB(30, 33, 40),
			_api = comp
		}
		setmetatable(proxy, {
			__index = function(t, k)
				if type(comp[k]) == "function" then
					return function(_, ...)
						return comp[k](comp, ...)
					end
				end
				return rawget(t, k)
			end,
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Text" and type(comp.SetText) == "function" then
					pcall(function() comp:SetText(v) end)
				elseif k == "Visible" and type(comp.SetVisible) == "function" then
					pcall(function() comp:SetVisible(v) end)
				end
			end
		})
		return proxy
	end
	return comp
end

-- HOME
HomeTab:CreateSection("Player Profile")
HomeTab:CreateLabel("Username : " .. LocalPlayer.Name)
HomeTab:CreateLabel("User ID  : " .. tostring(LocalPlayer.UserId))
local joinTimestamp = os.time() - (LocalPlayer.AccountAge * 86400)
HomeTab:CreateLabel("Join Date: " .. os.date("%d %b %Y", joinTimestamp))
HomeTab:CreateLabel("Acc Age  : " .. tostring(LocalPlayer.AccountAge) .. " Days")

-- MAIN
MainTab:CreateSection("Main Features")

local activeFeaturesComp = MainTab:CreateToggle({
	Name = "Active Features",
	Default = true,
	Callback = function(state)
		_G.LogicState.activeFeatures = state
		if type(_G.LogicState.onActiveFeaturesChanged) == "function" then
			_G.LogicState.onActiveFeaturesChanged(state)
		end
	end
})

local startModifierComp = MainTab:CreateToggle({
	Name = "Start Modifier",
	Default = false,
	Callback = function(state)
		if type(_G.LogicState.setStartState) == "function" then
			_G.LogicState.setStartState(state)
		elseif type(_G.LogicState.toggleStart) == "function" then
			_G.LogicState.toggleStart(state)
		end
	end
})

local removeTireComp = MainTab:CreateToggle({
	Name = "Remove Tire",
	Default = false,
	Callback = function(state)
		if state and type(_G.LogicState.removeTire) == "function" then
			_G.LogicState.removeTire()
		end
	end
})

MainTab:CreateButtonRow({
	{
		Name = "Spawn",
		Callback = function()
			if type(_G.LogicState.spawnBlockAtPlayer) == "function" then
				_G.LogicState.spawnBlockAtPlayer()
			end
		end
	},
	{
		Name = "Undo",
		Callback = function()
			if type(_G.LogicState.undoLastBlock) == "function" then
				_G.LogicState.undoLastBlock()
			end
		end
	},
	{
		Name = "Reset",
		StrokeColor = Color3.fromRGB(165, 85, 95),
		Callback = function()
			if type(_G.LogicState.resetAll) == "function" then
				_G.LogicState.resetAll()
			end
		end
	}
})

local speedSliderComp = MainTab:CreateSlider({
	Name = "Modifier Speed",
	Min = 1,
	Max = 140,
	Default = 1,
	Integer = true,
	Callback = function(val)
		if type(_G.LogicState.setSpeedValue) == "function" then
			_G.LogicState.setSpeedValue(val)
		end
		if _G.UIElements.SpeedDisplayLabel then
			_G.UIElements.SpeedDisplayLabel.Text = tostring(val)
		end
	end
})

local StatusLabel = MainTab:CreateLabel("Car: None")

-- CONFIGS
ConfigsTab:CreateSection("Config Manager")

local SaveConfigBtn = toElementProxy({ SetText = function() end }, "SaveConfigBtn")
local LoadConfigBtn = toElementProxy({ SetText = function() end }, "LoadConfigBtn")
local UpdateConfigBtn = toElementProxy({ SetText = function() end }, "UpdateConfigBtn")

ConfigsTab:CreateButtonRow({
	{
		Name = "Save New",
		Callback = function()
			if type(_G.LogicState.saveNewConfig) == "function" then
				_G.LogicState.saveNewConfig()
			end
		end
	},
	{
		Name = "Load Local",
		Callback = function()
			if type(_G.LogicState.loadLocalConfig) == "function" then
				_G.LogicState.loadLocalConfig()
			end
		end
	}
})

ConfigsTab:CreateButtonRow({
	{
		Name = "Update Config (Overwrite Code)",
		StrokeColor = Color3.fromRGB(130, 80, 190),
		Callback = function()
			if type(_G.LogicState.updateConfigCode) == "function" then
				_G.LogicState.updateConfigCode()
			end
		end
	}
})

local LoadBox = ConfigsTab:CreateTextBox({
	Placeholder = "Paste Code Config Here...",
	Default = "",
	Callback = function(text)
		if type(_G.LogicState.onConfigCodeChanged) == "function" then
			_G.LogicState.onConfigCodeChanged(text)
		end
	end
})

-- SETTINGS
SettingsTab:CreateSection("Auto Execute & Save")

local AutoExecToggle = SettingsTab:CreateToggle({
	Name = "Auto Execute",
	Default = false,
	Callback = function(state)
		_G.LogicState.autoExecute = state
	end
})

local AutoExecConfigBox = SettingsTab:CreateTextBox({
	Placeholder = "Code / URL Config...",
	Default = "",
	Callback = function(text)
		_G.LogicState.autoExecConfig = text
	end
})

SettingsTab:CreateButtonRow({
	{
		Name = "SAVE SETTINGS",
		StrokeColor = Color3.fromRGB(45, 165, 120),
		Callback = function()
			if type(_G.LogicState.saveUserSettings) == "function" then
				_G.LogicState.saveUserSettings()
			end
		end
	}
})

-- OPTIONS
OptionsTab:CreateSection("Interface Controls")

local LockButtonToggle = OptionsTab:CreateToggle({
	Name = "Lock Button",
	Default = false,
	Callback = function(state)
		_G.LogicState.isLocked = state
		if type(win.SetLocked) == "function" then
			win:SetLocked(state)
		end
	end
})

local ShowFloatButtonsToggle = OptionsTab:CreateToggle({
	Name = "Show Float Btn",
	Default = true,
	Callback = function(state)
		_G.LogicState.showFloatButtons = state
	end
})

-- Builder kategori dropdown & misc untuk ConfigsTab
local function createDropdownCategory(categoryName, items)
	local names = {}
	local urlMap = {}
	for _, item in ipairs(items or {}) do
		local itemName, itemUrl = item[1], item[2]
		table.insert(names, itemName)
		urlMap[itemName] = itemUrl
	end

	if type(ConfigsTab.CreateDropdown) == "function" then
		ConfigsTab:CreateDropdown({
			Name = categoryName,
			Options = names,
			Callback = function(selectedName)
				if type(_G.LogicState.loadPresetFromUrl) == "function" then
					_G.LogicState.loadPresetFromUrl(urlMap[selectedName], selectedName)
				end
			end
		})
	end
end

local function createMiscCategory(miscData)
	local names = {}
	local urlMap = {}
	for _, item in ipairs(miscData or {}) do
		local itemName, itemUrl = item[1], item[2]
		table.insert(names, itemName)
		urlMap[itemName] = itemUrl
	end

	if type(ConfigsTab.CreateDropdown) == "function" then
		ConfigsTab:CreateDropdown({
			Name = "MISC",
			Options = names,
			Callback = function(selectedName)
				if type(_G.LogicState.executeMiscUrl) == "function" then
					_G.LogicState.executeMiscUrl(selectedName, urlMap[selectedName])
				end
			end
		})
	end

	ConfigsTab:CreateTextBox({
		Placeholder = "TP Tool Script URL...",
		Default = "",
		Callback = function(urlText)
			if type(_G.LogicState.executeTpToolUrl) == "function" then
				_G.LogicState.executeTpToolUrl(urlText)
			end
		end
	})
end

-- Daftarkan ke _G.UIElements
_G.UIElements.ScreenGui = _G.UIElements.ScreenGui or {}
_G.UIElements.MainFrame = _G.UIElements.MainFrame or { Visible = true }
_G.UIElements.AutoExecToggle = toElementProxy(AutoExecToggle, "AutoExecToggle")
_G.UIElements.AutoExecConfigBox = AutoExecConfigBox
_G.UIElements.SaveSettingsBtn = SaveConfigBtn
_G.UIElements.ActiveFeaturesBtn = toElementProxy(activeFeaturesComp, "ActiveFeaturesBtn")
_G.UIElements.StartToggleBtn = toElementProxy(startModifierComp, "StartToggleBtn")
_G.UIElements.MinusSpeedBtn = toElementProxy({ SetText = function() end }, "MinusSpeedBtn")
_G.UIElements.SpeedDisplayLabel = toElementProxy({ Text = "1" }, "SpeedDisplayLabel")
_G.UIElements.PlusSpeedBtn = toElementProxy({ SetText = function() end }, "PlusSpeedBtn")
_G.UIElements.SpawnBtn = toElementProxy({ SetText = function() end }, "SpawnBtn")
_G.UIElements.UndoBtn = toElementProxy({ SetText = function() end }, "UndoBtn")
_G.UIElements.ResetBtn = toElementProxy({ SetText = function() end }, "ResetBtn")
_G.UIElements.RemoveTireBtn = toElementProxy(removeTireComp, "RemoveTireBtn")
_G.UIElements.LockButtonToggle = toElementProxy(LockButtonToggle, "LockButtonToggle")
_G.UIElements.ShowFloatButtonsToggle = toElementProxy(ShowFloatButtonsToggle, "ShowFloatButtonsToggle")
_G.UIElements.StatusLabel = StatusLabel
_G.UIElements.SaveConfigBtn = SaveConfigBtn
_G.UIElements.LoadConfigBtn = LoadConfigBtn
_G.UIElements.UpdateConfigBtn = UpdateConfigBtn
_G.UIElements.LoadBox = LoadBox
_G.UIElements.SpeedSlider = speedSliderComp
_G.UIElements.featureFloatButtons = _G.UIElements.featureFloatButtons or {}
_G.UIElements.createDropdownCategory = createDropdownCategory
_G.UIElements.createMiscCategory = createMiscCategory

if type(_G.LogicState.bindUI) == "function" then
	_G.LogicState.bindUI()
end
