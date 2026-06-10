--!strict
-- NotificationController.luau — anuncios globales + efectos visuales.
-- Recibe señales del servidor (VisualEffect, GlobalAnnouncement) y las
-- convierte en partículas, flashes, sonido y banners en pantalla.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local Debris            = game:GetService("Debris")
local SoundService      = game:GetService("SoundService")

local Shared    = ReplicatedStorage:WaitForChild("Shared")
local Config    = Shared:WaitForChild("Config")
local Animals   = require(Config:WaitForChild("Animals"))
local Rarities  = require(Config:WaitForChild("Rarities"))

local RollController = require(script.Parent.Parent.Controllers.RollController)

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local NotificationController = {}

-- Sonidos desactivados por defecto ("" = no suena).
-- Para activar: pon un ID real del Creator Store, ej. "rbxassetid://TU_ID".
-- Búscalos en Studio → Toolbox → Audio (filtra por "win", "magic", "fanfare").
local SOUND_LEGENDARY = ""
local SOUND_MYTHIC    = ""

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	return inst
end

-- Capa de pantalla propia (encima del HUD), que NO bloquea clicks.
local fxGui = make("ScreenGui", {
	Name = "FarmFX",
	ResetOnSpawn = false,
	DisplayOrder = 50,
	IgnoreGuiInset = true,
	Parent = playerGui,
})

-- ── Sonido (best-effort) ────────────────────────────────────────────
local function playSound(soundId: string)
	if soundId == "" then return end -- sonido desactivado
	local ok = pcall(function()
		local s = make("Sound", { SoundId = soundId, Volume = 1, Parent = SoundService })
		s:Play()
		Debris:AddItem(s, 5)
	end)
	if not ok then end -- si el id no es válido, se ignora en silencio
end

-- ── Partículas sobre el personaje ───────────────────────────────────
local function burstParticles(color: Color3, amount: number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local attach = make("Attachment", { Parent = root })
	local emitter = make("ParticleEmitter", {
		Rate         = 0,
		Lifetime     = NumberRange.new(0.7, 1.4),
		Speed        = NumberRange.new(10, 20),
		SpreadAngle  = Vector2.new(360, 360),
		Color        = ColorSequence.new(color),
		Size         = NumberSequence.new(1.3),
		LightEmission = 1,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = attach,
	})
	emitter:Emit(amount)
	Debris:AddItem(attach, 3)
end

-- ── Flash de color en pantalla ──────────────────────────────────────
local function screenFlash(color: Color3, startTransparency: number)
	local flash = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = color,
		BackgroundTransparency = startTransparency,
		BorderSizePixel = 0,
		Active = false, -- no bloquea clicks
		ZIndex = 1,
		Parent = fxGui,
	})
	TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.8)
end

-- ── Pantalla especial Mythic ────────────────────────────────────────
local function mythicScreen(speciesName: string)
	local holder = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 2,
		Parent = fxGui,
	})
	local scale = make("UIScale", { Scale = 0.2, Parent = holder })

	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 90),
		Position = UDim2.new(0, 0, 0.36, 0),
		BackgroundTransparency = 1,
		Text = "✨ MYTHIC ✨",
		TextColor3 = Color3.fromRGB(255, 60, 60),
		Font = Enum.Font.GothamBlack,
		TextSize = 72,
		TextStrokeTransparency = 0.2,
		ZIndex = 2,
		Parent = holder,
	})
	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 50),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundTransparency = 1,
		Text = speciesName .. " legendaria",
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Font = Enum.Font.GothamBold,
		TextSize = 34,
		TextStrokeTransparency = 0.4,
		ZIndex = 2,
		Parent = holder,
	})

	TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2, function()
		TweenService:Create(holder, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		for _, l in holder:GetChildren() do
			if l:IsA("TextLabel") then
				TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end
	end)
	Debris:AddItem(holder, 3)
end

-- ── Banner de anuncio global (arriba) ───────────────────────────────
local function showAnnouncement(text: string, color: Color3)
	local banner = make("Frame", {
		Size = UDim2.new(0, 560, 0, 54),
		Position = UDim2.new(0.5, -280, 0, -70),
		BackgroundColor3 = Color3.fromRGB(20, 20, 25),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 5,
		Parent = fxGui,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 12), Parent = banner })
	make("UIStroke", { Color = color, Thickness = 3, Parent = banner })
	make("TextLabel", {
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextScaled = false,
		ZIndex = 5,
		Parent = banner,
	})

	-- Entra deslizando, espera, sale.
	TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -280, 0, 16),
	}):Play()
	task.delay(4, function()
		TweenService:Create(banner, TweenInfo.new(0.4), {
			Position = UDim2.new(0.5, -280, 0, -70),
		}):Play()
	end)
	Debris:AddItem(banner, 5)
end

-- ── Reacción a un efecto local (lo que TÚ tiraste) ──────────────────
local EffectTypes = {
	ROLL_RARE      = "roll_rare",
	ROLL_LEGENDARY = "roll_legendary",
	ROLL_MYTHIC    = "roll_mythic",
}

local function onVisualEffect(data: any)
	local effectType = data.effectType
	local payload = data.payload or {}
	local rarity = Rarities.getById(payload.rarityId)
	local color = if rarity then rarity.color else Color3.new(1, 1, 1)
	local species = Animals.getById(payload.speciesId)
	local sName = if species then species.displayName else (payload.speciesId or "Animal")

	if effectType == EffectTypes.ROLL_MYTHIC then
		screenFlash(color, 0.2)
		burstParticles(color, 160)
		mythicScreen(sName)
		playSound(SOUND_MYTHIC)
	elseif effectType == EffectTypes.ROLL_LEGENDARY then
		screenFlash(color, 0.45)
		burstParticles(color, 90)
		playSound(SOUND_LEGENDARY)
	elseif effectType == EffectTypes.ROLL_RARE then
		burstParticles(color, 40)
	end
	-- ROLL_COMMON no produce efecto (evita saturar).
end

-- ── Reacción a un anuncio global (lo que tiró CUALQUIERA) ───────────
local function onAnnouncement(data: any)
	local rarity = Rarities.getById(data.rarityId)
	local species = Animals.getById(data.speciesId)
	local color = if rarity then rarity.color else Color3.new(1, 1, 1)
	local rName = if rarity then rarity.displayName else data.rarityId
	local emoji = if species then species.emoji else ""
	local sName = if species then species.displayName else data.speciesId

	local text = string.format("🌟 %s obtuvo %s %s%s!", data.playerName, rName, emoji, sName)
	showAnnouncement(text, color)
end

function NotificationController.start()
	RollController.OnVisualEffect:Connect(onVisualEffect)
	RollController.OnAnnouncement:Connect(onAnnouncement)
	print("[UI] NotificationController iniciado. ✅")
end

return NotificationController
