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

-- Sonda de construções: estações, baús e portas no mundo carregado.
local function conteudo(inv)
  local partes, n = {}, 0
  pcall(function()
    inv.ItemSlots:ForEach(function(i, elem)
      local it = elem:get()
      if it:IsValid() and it.ItemData:IsValid() then
        n = n + 1
        if n <= 6 then partes[#partes + 1] = it.ItemData:GetFName():ToString() .. "x" .. tostring(it.Count) end
      end
    end)
  end)
  return n .. " [" .. table.concat(partes, ", ") .. "]"
end
local function sonda_construcoes(rotulo)
  local ests = FindAllOf("ProcessingStationComponent") or {}
  local links = FindAllOf("LinkedInventoryComponent") or {}
  local dobr = FindAllOf("HingeComponent") or {}
  local pcs = FindAllOf("DominionPlayerCharacter") or {}
  print(string.format("[RSDWDump] construcoes %s: %d estacoes, %d baus linkaveis, %d portas, %d jogadores\n", rotulo, #ests, #links, #dobr, #pcs))
  local cls = StaticFindObject("/Script/Dominion.InventoryComponent")
  for k, e in ipairs(ests) do
    if k > 15 then break end
    pcall(function()
      local dono = e:GetOwner()
      local p = dono:K2_GetActorLocation()
      local rec = e.CurrentRecipe:IsValid() and e.CurrentRecipe:GetFName():ToString() or (e.LastValidRecipe:IsValid() and ("ult:" .. e.LastValidRecipe:GetFName():ToString()) or "-")
      print(string.format("[RSDWDump]   est %s @(%.0f,%.0f,%.0f) receita=%s rodando=%s res=%s fuel=%s out=%s\n",
        dono:GetClass():GetFName():ToString(), p.X, p.Y, p.Z, rec, tostring(e.bStationRunning),
        conteudo(e.Resources), conteudo(e.Fuel), conteudo(e.OutputInventory)))
    end)
  end
  for k, l in ipairs(links) do
    if k > 15 then break end
    pcall(function()
      local dono = l:GetOwner()
      local p = dono:K2_GetActorLocation()
      local inv = dono:GetComponentByClass(cls)
      print(string.format("[RSDWDump]   bau %s @(%.0f,%.0f,%.0f) linkavel=%s trancado=%s itens=%s\n",
        dono:GetClass():GetFName():ToString(), p.X, p.Y, p.Z, tostring(l.bIsLinkable), tostring(l.bIsLocked), conteudo(inv)))
    end)
  end
  for k, h in ipairs(dobr) do
    if k > 5 then break end
    pcall(function()
      print(string.format("[RSDWDump]   porta %s estado=%s pronta=%s\n", h:GetOwner():GetClass():GetFName():ToString(), tostring(h.HingeState), tostring(h.bIsReady)))
    end)
  end
end


-- Um só laço agenda as sondas (vários ExecuteWithDelay davam "Ref was not function" no UE4SS).
local passo = 0
local agenda = {
  [4] = function() sonda_construcoes("60s") end,
  [6] = function() sonda_clima("90s") end,
  [12] = function() sonda_construcoes("180s") end,
  [20] = function() sonda_construcoes("300s") end,
}
LoopAsync(15000, function()
  passo = passo + 1
  local f = agenda[passo]
  if f then ExecuteInGameThread(function() pcall(f) end) end
  return passo >= 20
end)
