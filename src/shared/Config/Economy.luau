--!strict
-- Config/Economy.luau
-- Parámetros económicos del juego.

local Economy = {}

-- Cada cuántos segundos los animales generan ingresos (tick económico).
-- 5s = cada 5 segundos todos los animales del rancho producen.
Economy.IncomeTick = 5

-- Precio de venta de un animal = baseIncome * multiplier * este factor.
-- Permite que vender sea rentable pero inferior a mantenerlo produciendo.
Economy.SellPriceFactor = 10

-- Máximo de animales por parcela (evita lag en servidor con miles de partes).
Economy.MaxAnimalsPerPlot = 100

-- Moneda inicial del jugador al crear cuenta nueva.
Economy.StartingMoney = 50

return Economy
