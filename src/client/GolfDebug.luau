local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)
local PlaneUtils = require(ReplicatedStorage.Shared.PlaneUtils)
local ScreenUtils = require(script.Parent.ScreenUtils)

export type DebugContext = {
	event: string?,
	ballState: string?,
	aiming: boolean?,
	ballWorld: Vector3?,
	ballScreenOverlay: Vector2?,
	ballScreenRaw: Vector2?,
	dragOverlay: Vector2?,
	mouseGui: Vector2?,
	inset: Vector2?,
	screenStretch: Vector2?,
	direction: Vector3?,
	power: number?,
	pullWorld: Vector3?,
	pullLen: number?,
	panning: boolean?,
	gameProcessed: boolean?,
	trajPointCount: number?,
	cameraPos: Vector3?,
	cameraFocus: Vector3?,
	shotRejected: string?,
	mouseOverlay: Vector2?,
	dragVsMouseDelta: Vector2?,
	visualDrag: Vector2?,
	screenStretchUI: Vector2?,
	pullLenRaw: number?,
	atMaxPower: boolean?,
}

local GolfDebug = {}
GolfDebug.ENABLED = true
GolfDebug.PRINT_ON_SHOT = false
GolfDebug._visible = false
GolfDebug._lastText = ""
GolfDebug._lastPrint = 0
GolfDebug._textBox = nil :: TextBox?
GolfDebug._statusLabel = nil :: TextLabel?

local PRINT_COOLDOWN = 0.4

local function fmt2(v: Vector2?): string
	if not v then
		return "nil"
	end
	return string.format("(%.1f, %.1f)", v.X, v.Y)
end

local function fmt3(v: Vector3?): string
	if not v then
		return "nil"
	end
	return string.format("(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z)
end

function GolfDebug.computePull(ballWorld: Vector3, dragOverlay: Vector2, camera: Camera): (Vector3?, number, number)
	local ballVp = camera:WorldToViewportPoint(ballWorld)
	local ballScreen = Vector2.new(ballVp.X, ballVp.Y)
	local ballOnPlane = PlaneUtils.screenToWorldOnPlane(ballScreen, camera)
	local dragOnPlane = PlaneUtils.screenToWorldOnPlane(dragOverlay, camera)
	if not ballOnPlane or not dragOnPlane then
		return nil, 0, 0
	end
	local pull = Vector3.new(dragOnPlane.X - ballOnPlane.X, dragOnPlane.Y - ballOnPlane.Y, 0)
	local rawLen = pull.Magnitude
	if rawLen < 1e-4 then
		return pull, 0, 0
	end
	local usedLen = math.min(rawLen, Constants.MAX_DRAG_STUDS)
	return pull.Unit * usedLen, usedLen, rawLen
end

function GolfDebug.buildReport(ctx: DebugContext): string
	local lines = {
		"=== GOLF DEBUG ===",
		`event: {ctx.event or "update"}`,
		`time: {string.format("%.2f", os.clock())}`,
		"",
		"[estado]",
		`ballState: {ctx.ballState or "?"}`,
		`aiming: {tostring(ctx.aiming)}`,
		`panning: {tostring(ctx.panning)}`,
		`gameProcessed: {tostring(ctx.gameProcessed)}`,
		"",
		"[pantalla]",
		`guiInset: {fmt2(ctx.inset)}`,
		`mouseGui (GetMouseLocation): {fmt2(ctx.mouseGui)}`,
		`mouseOverlay (gui+inset): {fmt2(ctx.mouseOverlay)}`,
		`dragOverlay (ratón): {fmt2(ctx.dragOverlay)}`,
		`visualDrag (UI clamp): {fmt2(ctx.visualDrag)}`,
		`drag vs mouse delta: {fmt2(ctx.dragVsMouseDelta)}`,
		`ballScreenOverlay: {fmt2(ctx.ballScreenOverlay)}`,
		`ballScreenRaw (WorldToViewport): {fmt2(ctx.ballScreenRaw)}`,
		`screenStretch ratón: {fmt2(ctx.screenStretch)}`,
		`screenStretch UI: {fmt2(ctx.screenStretchUI)}`,
		`overlay mismatch (raw-overlay ball): {if ctx.ballScreenOverlay and ctx.ballScreenRaw then fmt2(ctx.ballScreenRaw - ctx.ballScreenOverlay) else "n/a"}`,
		"",
		"[mundo]",
		`ballWorld: {fmt3(ctx.ballWorld)}`,
		`pullWorld: {fmt3(ctx.pullWorld)}`,
		`pullLen raw: {ctx.pullLenRaw and string.format("%.2f", ctx.pullLenRaw) or "nil"}`,
		`pullLen usado (max {Constants.MAX_DRAG_STUDS}): {ctx.pullLen and string.format("%.2f", ctx.pullLen) or "nil"}`,
		`atMaxDrag (pull cap): {tostring(ctx.atMaxPower)}`,
		`shotDir: {fmt3(ctx.direction)}`,
		`power: {ctx.power and string.format("%.1f", ctx.power) or "nil"} / {string.format("%.1f", Constants.MAX_POWER)}`,
		`trajPoints: {ctx.trajPointCount or 0}`,
		`shotRejected: {ctx.shotRejected or "-"}`,
		"",
		"[camara]",
		`cameraPos: {fmt3(ctx.cameraPos)}`,
		`cameraFocus: {fmt3(ctx.cameraFocus)}`,
		"==================",
	}
	return table.concat(lines, "\n")
end

function GolfDebug.setPanelText(text: string)
	GolfDebug._lastText = text
	if GolfDebug._textBox then
		GolfDebug._textBox.Text = text
	end
end

function GolfDebug.copyOrPrint(text: string): string
	if typeof(setclipboard) == "function" then
		setclipboard(text)
		return "Copiado al portapapeles"
	end

	print("\n" .. string.rep("=", 50))
	print(text)
	print(string.rep("=", 50) .. "\n")
	return "Impreso en Output (F9) — copia desde ahí"
end

function GolfDebug.update(ctx: DebugContext)
	if not GolfDebug.ENABLED then
		return
	end
	GolfDebug.setPanelText(GolfDebug.buildReport(ctx))
end

function GolfDebug.flush(ctx: DebugContext, forcePrint: boolean?)
	if not GolfDebug.ENABLED then
		return
	end

	local text = GolfDebug.buildReport(ctx)
	GolfDebug.setPanelText(text)

	local wantPrint = forcePrint == true and (GolfDebug.PRINT_ON_SHOT or ctx.event ~= "shot_fired")
	if wantPrint then
		local msg = GolfDebug.copyOrPrint(text)
		if GolfDebug._statusLabel then
			GolfDebug._statusLabel.Text = msg
		end
	end
end

function GolfDebug.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "GolfDebug"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 200
	gui.IgnoreGuiInset = true
	gui.Enabled = GolfDebug._visible
	gui.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.Name = "Panel"
	frame.AnchorPoint = Vector2.new(1, 1)
	frame.Position = UDim2.new(1, -12, 1, -12)
	frame.Size = UDim2.fromOffset(340, 280)
	frame.BackgroundColor3 = Color3.fromRGB(15, 18, 22)
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -8, 0, 22)
	title.Position = UDim2.fromOffset(8, 6)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Code
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(120, 220, 140)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "GOLF DEBUG  |  F3 ocultar"
	title.Parent = frame

	local textBox = Instance.new("TextBox")
	textBox.Name = "Report"
	textBox.Position = UDim2.fromOffset(8, 30)
	textBox.Size = UDim2.new(1, -16, 1, -92)
	textBox.BackgroundColor3 = Color3.fromRGB(8, 10, 12)
	textBox.TextColor3 = Color3.fromRGB(210, 220, 210)
	textBox.Font = Enum.Font.Code
	textBox.TextSize = 11
	textBox.TextXAlignment = Enum.TextXAlignment.Left
	textBox.TextYAlignment = Enum.TextYAlignment.Top
	textBox.TextWrapped = true
	textBox.MultiLine = true
	textBox.ClearTextOnFocus = false
	textBox.TextEditable = true
	textBox.Text = "Arrastra para apuntar...\nF4 = copiar ahora"
	textBox.Parent = frame
	GolfDebug._textBox = textBox

	local status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, -16, 0, 16)
	status.Position = UDim2.new(0, 8, 1, -58)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.Gotham
	status.TextSize = 11
	status.TextColor3 = Color3.fromRGB(180, 190, 180)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Text = ""
	status.Parent = frame
	GolfDebug._statusLabel = status

	local function makeButton(name: string, x: number, label: string, fn: () -> ())
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Position = UDim2.fromOffset(x, 228)
		btn.Size = UDim2.fromOffset(100, 28)
		btn.BackgroundColor3 = Color3.fromRGB(50, 90, 65)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Text = label
		btn.Parent = frame
		btn.MouseButton1Click:Connect(fn)
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	end

	makeButton("CopyBtn", 8, "Copiar", function()
		local msg = GolfDebug.copyOrPrint(textBox.Text)
		status.Text = msg
	end)

	makeButton("PrintBtn", 116, "Output", function()
		print("\n" .. string.rep("=", 50))
		print(textBox.Text)
		print(string.rep("=", 50) .. "\n")
		status.Text = "En Output (F9)"
	end)

	makeButton("ClearBtn", 224, "Limpiar", function()
		textBox.Text = ""
		status.Text = ""
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F3 then
			GolfDebug._visible = not GolfDebug._visible
			gui.Enabled = GolfDebug._visible
		elseif input.KeyCode == Enum.KeyCode.F4 then
			GolfDebug.copyOrPrint(GolfDebug._lastText ~= "" and GolfDebug._lastText or textBox.Text)
			status.Text = "Dump copiado / en Output"
		end
	end)

	print("[Golf] Debug ON — F3 panel, F4 copiar dump, botones Copiar/Output (tiro ya no spamea Output)")
end

return GolfDebug
