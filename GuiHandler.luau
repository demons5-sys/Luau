--!strict
local GuiHandler = {}
GuiHandler.__index = GuiHandler

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer :: Player
local PlayerGui   = localPlayer:WaitForChild("PlayerGui")

local PublicConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PublicConfig"))

type ScreenEntry = {
	Frame       : Frame,
	CloseButton : GuiButton?,
	Open        : (ScreenEntry) -> (),
	Close       : (ScreenEntry) -> (),
}
type ScreenCategory = { [string]: ScreenEntry }

local function openScreen(screen: ScreenEntry)
	screen.Frame.Visible = true
end

local function closeScreen(screen: ScreenEntry)
	screen.Frame.Visible = false
end

function GuiHandler:_iterateScreens(): { [string]: ScreenEntry }
	if not self._flatScreens then
		self._flatScreens = {}
		for _, category in self.Screens do
			for name, screen in category do
				self._flatScreens[name] = screen
			end
		end
	end
	return self._flatScreens
end

function GuiHandler:GetOpenedScreens(): { ScreenEntry }
	local opened: { ScreenEntry } = {}
	for _, screenData in self:_iterateScreens() do
		if screenData.Frame.Visible then
			table.insert(opened, screenData)
		end
	end
	return opened
end

function GuiHandler:Open(ScreenName: string)
	local screen = self:_iterateScreens()[ScreenName]
	if not screen then warn("GuiHandler: Screen not found ->", ScreenName) return end
	table.insert(self.Stack, { name = ScreenName, screen = screen })
	screen.Frame.Visible = true
end

function GuiHandler:Close(ScreenName: string)
	for i = #self.Stack, 1, -1 do
		local entry = self.Stack[i]
		if entry.name == ScreenName then
			closeScreen(entry.screen)
			table.remove(self.Stack, i)
			return
		end
	end
	warn("GuiHandler: Screen not found in stack ->", ScreenName)
end

function GuiHandler:CloseAll()
	for _, screenData in self:_iterateScreens() do
		closeScreen(screenData)
	end
end

function GuiHandler:init()
	local InputHandler = require(script.InputHandler)
	self.Keybinder = InputHandler.new()
	self.Keybinder:start()

	self.Stack = {} :: { { name: string, screen: ScreenEntry } }

	local MainHUD  = PlayerGui:WaitForChild("MainHUD")
	local Menus    = MainHUD:WaitForChild("Menus")
	local BgScreen = MainHUD:WaitForChild("MainHUD"):WaitForChild("BackgroundScreen")

	local function M(...: string): Instance
		local node: Instance = Menus
		for _, child in { ... } do
			node = node:WaitForChild(child)
		end
		return node
	end

	self.Screens = {
		Menus = {
			FreeBrainrotFrame = {
				Screen      = M("FreeBrainrotFrame"),
				Frame       = M("FreeBrainrotFrame", "MainFrame") :: Frame,
				CloseButton = M("FreeBrainrotFrame", "TopFrame", "Maintop", "Close") :: GuiButton,
				Open        = openScreen,
				Close       = closeScreen,
			},
			FreeRewardsFrame = {
				Screen      = M("FreeRewardsFrame"),
				Frame       = M("FreeRewardsFrame", "MainFrame") :: Frame,
				CloseButton = M("FreeRewardsFrame", "TopFrame", "Maintop", "Close") :: GuiButton,
				Open        = openScreen,
				Close       = closeScreen,
			},
			IndexFrame = {
				Screen      = M("IndexFrame"),
				Frame       = M("IndexFrame") :: Frame,
				CloseButton = M("IndexFrame", "TopFrame", "Maintop", "Close") :: GuiButton,
				Open        = openScreen,
				Close       = closeScreen,
			},
			RebirthFrame = {
				Screen      = M("RebirthFrame"),
				Frame       = M("RebirthFrame") :: Frame,
				CloseButton = M("RebirthFrame", "TopFrame", "Maintop", "Close") :: GuiButton,
				Open        = openScreen,
				Close       = closeScreen,
			},
		},
	} :: { [string]: ScreenCategory }

	self.HUD = {
		MainHUD          = MainHUD,
		BackgroundScreen = BgScreen,
		HotBar           = BgScreen:WaitForChild("HotBar"),
		BottomInfoFrame  = BgScreen:WaitForChild("BottomInfoFrame"),
		CurrencyFrame    = BgScreen:WaitForChild("BottomInfoFrame"):WaitForChild("CurrencyFrame"),
		LeftButtons1     = BgScreen:WaitForChild("LeftButtons1"),
		LeftButtons2     = BgScreen:WaitForChild("LeftButtons2"),
		RightButtons     = BgScreen:WaitForChild("RightButtons"),
	}

	self._flatScreens = nil
end

function GuiHandler:start()
	for ScreenName, ScreenData in self:_iterateScreens() do
		if ScreenData.CloseButton then
			ScreenData.CloseButton.MouseButton1Click:Connect(function()
				self:Close(ScreenName)
			end)
		end
	end

	local ButtonToScreen: { [string]: string } = {
		IndexButton      = "IndexFrame",
		RebirthButton    = "RebirthFrame",
		FreeOPButton     = "FreeBrainrotFrame",
		FreeRewardButton = "FreeRewardsFrame",
	}

	local function wireContainer(container: Frame)
		self.Keybinder:SetupHoverContainer(container)
		for _, button in container:GetChildren() do
			if not button:IsA("GuiButton") then continue end
			local screenName = ButtonToScreen[button.Name]
			if screenName then
				button.MouseButton1Click:Connect(function()
					self:Open(screenName)
				end)
			end
		end
	end

	wireContainer(self.HUD.LeftButtons1)
	wireContainer(self.HUD.LeftButtons2)
	wireContainer(self.HUD.RightButtons)

	local indexFrame = self:_iterateScreens()["IndexFrame"]
	if indexFrame then
		local sideButtonsScroll = indexFrame.Frame
			:WaitForChild("SideButtons")
			:WaitForChild("ScrollingFrame") :: ScrollingFrame
		self.Keybinder:SetupHoverContainer(sideButtonsScroll)
	end
end


return GuiHandler