--!strict
-- Config/Gamepasses.luau
-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  Define los gamepasses del juego en un solo lugar.                ║
-- ║  Para activar uno REAL: crea el pase en la web de Roblox          ║
-- ║  (Creator Dashboard → tu juego → Pases) y pega su ID en `id`.     ║
-- ║  Con id = 0 el pase no se puede comprar, pero SÍ se puede simular ║
-- ║  en Studio para probar sus efectos.                               ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Gamepasses = {}

-- Orden en que se muestran en la tienda.
Gamepasses.order = { "VIP", "Lucky", "AutoSell" }

Gamepasses.passes = {
	VIP = {
		id    = 0, -- ← pega aquí el ID real cuando lo crees
		name  = "VIP",
		desc  = "x2 de todo el dinero + aura dorada",
		icon  = "💎",
		moneyMultiplier = 2,
	},
	Lucky = {
		id    = 0,
		name  = "Lucky",
		desc  = "x2 de probabilidad de animales raros",
		icon  = "🍀",
		luck  = 2,
	},
	AutoSell = {
		id    = 0,
		name  = "Auto-Sell",
		desc  = "vende automáticamente los Common al tirar",
		icon  = "🤖",
	},
}

return Gamepasses
