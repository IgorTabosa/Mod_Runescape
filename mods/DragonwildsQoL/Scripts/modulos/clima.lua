-- Módulo "clima": frequência de chuva e de tempestade com raios.
--
-- Como o jogo funciona (medido no servidor em 16/12/2026): o clima de cada região é sorteado no
-- SERVIDOR por UDynamicRegionalWeather, a partir dos perfis UDynamicWeatherProfile
-- (WeatherEntries: WeightedProbability int32, WeatherToProvide EWeatherType). O resultado
-- (WeatherType) é replicado para os jogadores, então vale também no console.
-- Perfis vistos: DWP_DryDay*, DWP_RainyDay* (por região: _SW, _DR, _UMS).
-- Este módulo multiplica os pesos das entradas de chuva e de raios, guarda os originais e os devolve
-- ao desligar. Segurança: um perfil nunca fica com soma de pesos 0 (o sorteio ficaria sem opção);
-- nesse caso o perfil é mantido como no jogo. Não grava nada no save.
local M = { rodando = false }
M.classes_necessarias = { "DynamicWeatherProfile" }

-- EWeatherType
local CHUVA = { [2] = true, [3] = true, [4] = true } -- Rain_Light, Rain_Heavy, Rain_Storm
local RAIOS = { [5] = true }                         -- Rain_LightningStorm

local originais = {} -- [nome_do_perfil] = { [indice] = peso original }

function M.verificar()
  local perfis = FindAllOf("DynamicWeatherProfile")
  return perfis ~= nil and #perfis > 0
end

local function perfis()
  local lista = {}
  for _, p in ipairs(FindAllOf("DynamicWeatherProfile") or {}) do
    if p:IsValid() then lista[#lista + 1] = p end
  end
  return lista
end

local function entradas(p)
  local lista = {}
  p.WeatherEntries:ForEach(function(i, elem) lista[#lista + 1] = { i = i, e = elem:get() } end)
  return lista
end

local function aplicar(op)
  local chuva = math.max(0, tonumber(op.chuva_multiplicador) or 1)
  local raios = math.max(0, tonumber(op.raios_multiplicador) or 1)
  local mudados = 0
  for _, p in ipairs(perfis()) do
    local nome = p:GetFullName()
    local orig = originais[nome]
    local lista = entradas(p)
    if not orig then
      orig = {}
      for _, it in ipairs(lista) do orig[it.i] = it.e.WeightedProbability end
      originais[nome] = orig
    end
    -- Calcula os novos pesos do perfil inteiro antes de escrever.
    local novos, soma = {}, 0
    for _, it in ipairs(lista) do
      local tipo = tonumber(it.e.WeatherToProvide)
      local mult = (CHUVA[tipo] and chuva) or (RAIOS[tipo] and raios) or 1
      novos[it.i] = math.floor((orig[it.i] or 0) * mult + 0.5)
      soma = soma + novos[it.i]
    end
    local soma_orig = 0
    for _, v in pairs(orig) do soma_orig = soma_orig + v end
    if soma == 0 and soma_orig > 0 then novos = orig end -- nunca zerar um perfil
    for _, it in ipairs(lista) do
      local v = novos[it.i]
      if v ~= nil and it.e.WeightedProbability ~= v then
        it.e.WeightedProbability = v
        mudados = mudados + 1
      end
    end
  end
  if mudados > 0 then
    M.log.info(string.format("clima: chuva x%.2f, raios x%.2f (%d pesos alterados)", chuva, raios, mudados))
  end
end

function M.iniciar(opcoes) M.opcoes = opcoes; aplicar(opcoes) end
function M.atualizar(opcoes) M.opcoes = opcoes; aplicar(opcoes) end

function M.parar()
  for _, p in ipairs(perfis()) do
    local orig = originais[p:GetFullName()]
    if orig then
      for _, it in ipairs(entradas(p)) do
        if orig[it.i] ~= nil then it.e.WeightedProbability = orig[it.i] end
      end
    end
  end
  originais = {}
  M.opcoes = nil
end

return M
