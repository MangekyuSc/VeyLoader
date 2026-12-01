-- Veyronix loader
-- Runs the script that matches the current game (PlaceId or GameId), shows a loading
-- screen while it starts, and a notification in games it doesn't support.
-- It only runs once per session: executing it again does nothing.

--------------------------------------------------------------------------------
-- Config
--------------------------------------------------------------------------------
local CONFIG = {
	Hub = "Veyronix Hub",
}

-- [PlaceId or GameId] = { name, link to the raw script }
local ROUTES = {
	-- Blox Fruits (994732206 is the id the BigFroot loader you pasted uses for it, so it covers all three seas)
	[994732206] = { "Blox Fruits", "https://raw.githubusercontent.com/MangekyuSc/2hub/refs/heads/main/BFnewui%20(1).lua" },
	-- "ThrowF" id from the same pasted loader, so it may be Throw Food For Animals. Check it with the console print.
	[10766972131] = { "Throw Food For Animals", "https://raw.githubusercontent.com/MangekyuSc/2hub/refs/heads/main/TFA_organized.lua" },
}

local THEME = {
	bg = Color3.fromRGB(8, 11, 10),
	card = Color3.fromRGB(18, 24, 21),
	outline = Color3.fromRGB(35, 65, 48),
	track = Color3.fromRGB(32, 42, 37),
	accent = Color3.fromRGB(0, 210, 110),
	text = Color3.fromRGB(238, 245, 240),
	dim = Color3.fromRGB(135, 150, 140),
	warn = Color3.fromRGB(255, 196, 80),
	error = Color3.fromRGB(235, 90, 90),
	info = Color3.fromRGB(110, 235, 160),
}

--------------------------------------------------------------------------------
-- Start-up and run-once guard
--------------------------------------------------------------------------------
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

task.wait(math.random())

local genv = type(getgenv) == "function" and getgenv() or _G
local state = genv.VeyronixLoaderState or { loaded = {} }

genv.VeyronixLoaderState = state

local placeId, gameId = game.PlaceId, game.GameId

print("[Veyronix] PlaceId:", placeId, "GameId:", gameId)

--------------------------------------------------------------------------------
-- UI helpers
--------------------------------------------------------------------------------
local function guiParent()
	local ok, parent = pcall(function()
		return (gethui and gethui()) or CoreGui
	end)

	if ok and parent then
		return parent
	end

	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function create(className, properties, children)
	local instance = Instance.new(className)
	local parent

	for key, value in pairs(properties or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end

	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end

	instance.Parent = parent

	return instance
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color, thickness)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function padding(all)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, all),
		PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, all),
		PaddingRight = UDim.new(0, all),
	})
end

local function tween(instance, seconds, properties)
	TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
end

local gui = create("ScreenGui", {
	Name = "VeyronixLoader",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = guiParent(),
})

--------------------------------------------------------------------------------
-- Notifications (top right)
--------------------------------------------------------------------------------
local toastList = create("Frame", {
	Name = "Notifications",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.fromOffset(330, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Parent = gui,
}, {
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- kind: "info", "warn" or "error". action: optional { Text = "...", Callback = function() end }
local function notify(title, message, kind, duration, action)
	local color = THEME[kind] or THEME.accent

	local card = create("CanvasGroup", {
		BackgroundColor3 = THEME.card,
		GroupTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = toastList,
	}, {
		corner(10),
		stroke(THEME.outline, 1),
	})

	create("Frame", {
		Name = "Accent",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 3, 1, 0),
		Parent = card,
	})

	local body = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = card,
	}, {
		padding(12),
		create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = title,
		TextColor3 = color,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 18),
		LayoutOrder = 1,
		Parent = body,
	})

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = message,
		TextColor3 = THEME.text,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = body,
	})

	local function dismiss()
		if not card.Parent then
			return
		end

		tween(card, 0.25, { GroupTransparency = 1 })
		task.delay(0.3, function()
			card:Destroy()
		end)
	end

	if action then
		local button = create("TextButton", {
			AutoButtonColor = true,
			BackgroundColor3 = THEME.track,
			Font = Enum.Font.GothamMedium,
			Text = action.Text,
			TextColor3 = THEME.text,
			TextSize = 12,
			Size = UDim2.new(1, 0, 0, 28),
			LayoutOrder = 3,
			Parent = body,
		}, { corner(6) })

		button.MouseButton1Click:Connect(function()
			pcall(action.Callback)
			button.Text = "Done"
		end)
	end

	tween(card, 0.25, { GroupTransparency = 0 })
	task.delay(duration or 5, dismiss)
end

--------------------------------------------------------------------------------
-- Loading screen
--------------------------------------------------------------------------------
local function showLoading(gameName)
	local overlay = create("Frame", {
		Name = "Loading",
		BackgroundColor3 = THEME.bg,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})

	local card = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = THEME.card,
		GroupTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 190),
		Parent = overlay,
	}, {
		corner(14),
		stroke(THEME.outline, 1),
		padding(20),
	})

	local logo = create("Frame", {
		BackgroundColor3 = THEME.accent,
		Size = UDim2.fromOffset(42, 42),
		Parent = card,
	}, { corner(10) })

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "V",
		TextColor3 = THEME.bg,
		TextSize = 24,
		Size = UDim2.fromScale(1, 1),
		Parent = logo,
	})

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = CONFIG.Hub,
		TextColor3 = THEME.text,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(54, 2),
		Size = UDim2.new(1, -54, 0, 20),
		Parent = card,
	})

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = gameName,
		TextColor3 = THEME.dim,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(54, 24),
		Size = UDim2.new(1, -54, 0, 18),
		Parent = card,
	})

	local status = create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = "Starting",
		TextColor3 = THEME.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 98),
		Size = UDim2.new(1, -50, 0, 18),
		Parent = card,
	})

	local percent = create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "0%",
		TextColor3 = THEME.accent,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 98),
		Size = UDim2.fromOffset(50, 18),
		Parent = card,
	})

	local track = create("Frame", {
		BackgroundColor3 = THEME.track,
		Position = UDim2.fromOffset(0, 124),
		Size = UDim2.new(1, 0, 0, 6),
		Parent = card,
	}, { corner(3) })

	local fill = create("Frame", {
		BackgroundColor3 = THEME.accent,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	}, { corner(3) })

	tween(overlay, 0.3, { BackgroundTransparency = 0.35 })
	tween(card, 0.3, { GroupTransparency = 0 })

	local screen = {}

	function screen.Set(text, value)
		status.Text = text
		percent.Text = tostring(math.floor(value)) .. "%"
		tween(fill, 0.35, { Size = UDim2.fromScale(math.clamp(value / 100, 0, 1), 1) })
	end

	function screen.Fail(text)
		status.Text = text
		status.TextColor3 = THEME.error
		fill.BackgroundColor3 = THEME.error
		percent.TextColor3 = THEME.error
	end

	function screen.Close(delaySeconds)
		task.wait(delaySeconds or 0.4)
		tween(card, 0.3, { GroupTransparency = 1 })
		tween(overlay, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.35)
		overlay:Destroy()
	end

	return screen
end

--------------------------------------------------------------------------------
-- Pick the route
--------------------------------------------------------------------------------
local route = ROUTES[placeId] or ROUTES[gameId]

local supportedNames, seen = {}, {}

for _, entry in pairs(ROUTES) do
	if not seen[entry[1]] then
		seen[entry[1]] = true
		supportedNames[#supportedNames + 1] = entry[1]
	end
end

table.sort(supportedNames)

local function closeGuiLater(seconds)
	task.delay(seconds, function()
		gui:Destroy()
	end)
end

if not route then
	notify(
		"Unsupported game",
		"Veyronix doesn't support this game yet.\nPlaceId: "
			.. tostring(placeId)
			.. "\nGameId: "
			.. tostring(gameId)
			.. "\nSupported: "
			.. table.concat(supportedNames, ", "),
		"warn",
		9,
		{
			Text = "Copy IDs",
			Callback = function()
				if setclipboard then
					setclipboard("PlaceId: " .. tostring(placeId) .. "\nGameId: " .. tostring(gameId))
				end
			end,
		}
	)
	closeGuiLater(12)

	return
end

local name, url = route[1], route[2]

if state.loaded[name] then
	notify("Already loaded", name .. " is already running. Rejoin to load it again.", "info", 5)
	closeGuiLater(7)

	return
end

state.loaded[name] = true

--------------------------------------------------------------------------------
-- Load the script
--------------------------------------------------------------------------------
local loading = showLoading(name)

local function fail(message)
	state.loaded[name] = nil
	loading.Fail(message)
	notify("Failed to load " .. name, message, "error", 8)
	loading.Close(2.5)
	closeGuiLater(12)
end

loading.Set("Game detected", 20)
task.wait(0.25)

if string.find(url, "YOURNAME", 1, true) then
	return fail("Set the script link for " .. name .. " in ROUTES at the top of the loader.")
end

loading.Set("Loading script", 45)

local fetched, source = pcall(game.HttpGet, game, url)

if not fetched or type(source) ~= "string" or #source < 100 then
	return fail("Could not get the script: " .. tostring(source))
end

loading.Set("Compiling", 70)

local compiled, compileError = loadstring(source)

if not compiled then
	return fail("Script failed to compile: " .. tostring(compileError))
end

loading.Set("Starting " .. name, 90)

task.spawn(function()
	local ran, runError = pcall(compiled)

	if not ran then
		state.loaded[name] = nil
		notify(name .. " errored", tostring(runError), "error", 8)
	end
end)

task.wait(0.4)
loading.Set("Ready", 100)
loading.Close(0.6)
notify("Veyronix loaded", name .. " is running.", "info", 4)
closeGuiLater(8)
