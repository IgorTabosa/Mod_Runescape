-- Módulo "tempo": duração do dia e da noite (em minutos reais), separadas.
--
-- Como o jogo funciona (medido no servidor em 16/12/2026, build 27267061):
--   AInGameTimeActor.RealTimeMinutesPerInGameDay (int) = minutos reais por ciclo de 24 h de jogo.
--   Hora atual (s de jogo) = (StoredTime + segundos reais desde LastSyncTime) * 1440 / RealTimeMinutesPerInGameDay
--   Logo, trocar só a velocidade faz o relógio PULAR. Para não pular, ao trocar de R1 para R2:
--     StoredTime += T * (R2 - R1) / 1440      (T = hora atual em segundos de jogo, acumulada)
--   Dia = de TimeOfDawn a TimeOfDusk (horas de jogo); noite = o resto.
-- O módulo só troca a velocidade nas viradas dia/noite (e quando a config muda). Ao desligar,
-- devolve a velocidade original do jogo, também sem pulo.
local M = { rodando = false }
M.classes_necessarias = { "InGameTimeActor" }

local lib = nil
local original = nil -- velocidade original do jogo (min por dia)

local function ator()
  local a = FindFirstOf("InGameTimeActor")
  if a and a:IsValid() then return a end
  return nil
end

local function segundos_de_jogo(a)
  lib = lib or StaticFindObject("/Script/Dominion.Default__InGameTimeFunctionLibrary")
  if not lib or not lib:IsValid() then return nil end
  local t = lib:GetInGameTime(a)
  local ticks = t and t.Ticks
  if not ticks then return nil end
  return tonumber(ticks) / 1e7
end

function M.verificar()
  local a = ator()
  if not a then return false end
  local ok, s = pcall(segundos_de_jogo, a)
  local r = a.RealTimeMinutesPerInGameDay
  return ok and s ~= nil and type(r) == "number" and r > 0
    and type(a.StoredTime) == "number" and type(a.TimeOfDawn) == "number"
end

-- Troca a velocidade mantendo a hora atual.
local function definir_velocidade(a, r2)
  r2 = math.max(1, math.floor(r2 + 0.5))
  local r1 = a.RealTimeMinutesPerInGameDay
  if r1 == r2 then return end
  local T = segundos_de_jogo(a)
  if not T then error("não consegui ler a hora do jogo") end
  a.StoredTime = a.StoredTime + T * (r2 - r1) / 1440
  a.RealTimeMinutesPerInGameDay = r2
  local T2 = segundos_de_jogo(a)
  M.log.debug(string.format("tempo: velocidade %d -> %d min/dia (hora %.3f -> %.3f)",
    r1, r2, (T / 3600) % 24, ((T2 or 0) / 3600) % 24))
end

local function velocidade_desejada(a, op)
  local T = segundos_de_jogo(a)
  local h = (T / 3600) % 24
  local dawn, dusk = a.TimeOfDawn, a.TimeOfDusk
  local horas_dia = (dusk - dawn) % 24
  if horas_dia <= 0 then horas_dia = 12 end
  local de_dia
  if dawn < dusk then de_dia = h >= dawn and h < dusk else de_dia = h >= dawn or h < dusk end
  if de_dia then
    return op.dia_minutos * 24 / horas_dia
  else
    return op.noite_minutos * 24 / (24 - horas_dia)
  end
end

local function aplicar()
  local a = ator()
  if not a or not M.opcoes then return end
  if original == nil then original = a.RealTimeMinutesPerInGameDay end
  definir_velocidade(a, velocidade_desejada(a, M.opcoes))
end

local laco_ativo = false
local function iniciar_laco()
  if laco_ativo then return end
  laco_ativo = true
  -- Confere a cada 5 s se virou dia/noite. Barato: só lê 4 valores.
  LoopAsync(5000, function()
    if not M.rodando then laco_ativo = false; return true end
    ExecuteInGameThread(function()
      local ok, err = pcall(aplicar)
      if not ok then M.log.erro("tempo: " .. tostring(err)) end
    end)
    return false
  end)
end

local function validar(op)
  op.dia_minutos = tonumber(op.dia_minutos) or 17.5
  op.noite_minutos = tonumber(op.noite_minutos) or 6.5
  op.dia_minutos = math.min(math.max(op.dia_minutos, 2), 240)
  op.noite_minutos = math.min(math.max(op.noite_minutos, 1), 240)
  return op
end

function M.iniciar(opcoes)
  M.opcoes = validar(opcoes)
  M.rodando = true
  aplicar()
  iniciar_laco()
end

function M.atualizar(opcoes)
  M.opcoes = validar(opcoes)
  aplicar()
end

function M.parar()
  M.rodando = false
  local a = ator()
  if a and original then pcall(definir_velocidade, a, original) end
  M.opcoes = nil
end

return M
