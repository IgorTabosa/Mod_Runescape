-- Ferramenta de desenvolvimento (NÃO usar no servidor do host). Só para a bancada de teste.
-- Sonda o relógio do jogo e testa trocar a velocidade, para validar o módulo "tempo".
local lib = nil

local function hora(a)
  lib = lib or StaticFindObject("/Script/Dominion.Default__InGameTimeFunctionLibrary")
  if not lib or not lib:IsValid() then return "sem-lib" end
  local ok, t = pcall(function() return lib:GetInGameTime(a) end)
  if not ok then return "erro:" .. tostring(t) end
  if type(t) == "userdata" or type(t) == "table" then
    local ok2, ticks = pcall(function() return t.Ticks end)
    if ok2 and ticks then
      local h = (tonumber(ticks) / 1e7 / 3600) % 24
      return string.format("%.3fh(ticks=%s)", h, tostring(ticks))
    end
    return "tipo=" .. type(t)
  end
  return tostring(t)
end

local function sonda(rotulo)
  local a = FindFirstOf("InGameTimeActor")
  if not a or not a:IsValid() then
    print("[RSDWDump] InGameTimeActor ainda não existe\n"); return nil
  end
  print(string.format("[RSDWDump] %s: hora=%s min/dia=%s dawn=%.3f dusk=%.3f stored=%.4f lastSync=%.4f pausado=%s\n",
    rotulo, hora(a), tostring(a.RealTimeMinutesPerInGameDay), a.TimeOfDawn, a.TimeOfDusk,
    a.StoredTime, a.LastSyncTime, tostring(a.bIsTimePaused)))
  return a
end

local n = 0
LoopAsync(15000, function()
  n = n + 1
  local a = sonda("t=" .. (n * 15) .. "s")
  return n >= 40
end)

-- Sonda do clima: lista perfis e pesos (uma vez, 90 s após iniciar), e de novo aos 150 s.
local function sonda_clima(rotulo)
  local perfis = FindAllOf("DynamicWeatherProfile") or {}
  print(string.format("[RSDWDump] clima %s: %d perfis\n", rotulo, #perfis))
  for _, p in ipairs(perfis) do
    local partes = {}
    p.WeatherEntries:ForEach(function(i, elem)
      local e = elem:get()
      partes[#partes + 1] = tostring(e.WeatherToProvide) .. ":" .. tostring(e.WeightedProbability)
    end)
    print("[RSDWDump]   " .. p:GetFullName() .. " -> " .. table.concat(partes, " ") .. "\n")
  end
  local regs = FindAllOf("DynamicRegionalWeather") or {}
  for _, r in ipairs(regs) do
    print("[RSDWDump]   regiao " .. r:GetFullName() .. " clima=" .. tostring(r.WeatherType) .. "\n")
  end
end
ExecuteWithDelay(90000, function() pcall(sonda_clima, "90s") end)
ExecuteWithDelay(150000, function() pcall(sonda_clima, "150s") end)
