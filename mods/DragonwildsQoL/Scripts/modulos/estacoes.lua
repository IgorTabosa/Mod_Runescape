-- Módulo "estacoes": liga baús próximos às estações de processamento (fornalha, forno, serraria,
-- curtume, tear etc.). No servidor, a cada ciclo:
--   1. puxa combustível dos baús para a estação até `minimo_combustivel`;
--   2. puxa os ingredientes da receita atual da estação;
--   3. manda o que a estação produziu para um baú com espaço (de preferência um que já tenha o item).
-- Usa só a função do próprio jogo para mover itens (UInventoryComponent:MoveItem), como se um
-- jogador arrastasse o item. Nada é criado nem apagado. Baús trancados (bIsLocked) são ignorados.
--
-- Classes (dump de 16/12/2026): UProcessingStationComponent (Resources, Fuel, OutputInventory,
-- CurrentRecipe, LastValidRecipe, IsFuelValid), ULinkedInventoryComponent (bIsLinkable, bIsLocked),
-- UInventoryComponent (ItemSlots, MoveItem, GetSpaceAvailableForItemByData), UItem (ItemData, Count),
-- URecipeData (ItemsConsumed: ItemData, Count).
-- ESTADO: escrito com base no dump, AINDA NÃO TESTADO num mundo com construções.
local M = { rodando = false }
M.classes_necessarias = {} -- verificado em M.verificar (as classes só existem com construções)

local CLASSE_INV = nil

function M.verificar()
  CLASSE_INV = StaticFindObject("/Script/Dominion.InventoryComponent")
  local a = StaticFindObject("/Script/Dominion.ProcessingStationComponent")
  local b = StaticFindObject("/Script/Dominion.LinkedInventoryComponent")
  return CLASSE_INV ~= nil and CLASSE_INV:IsValid() and a ~= nil and a:IsValid() and b ~= nil and b:IsValid()
end

local function valido(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

local function distancia2(a, b)
  local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
  return dx * dx + dy * dy + dz * dz
end

-- Lista {indice0, item} dos slots ocupados.
local function itens(inv)
  local lista = {}
  inv.ItemSlots:ForEach(function(i, elem)
    local it = elem:get()
    if valido(it) and valido(it.ItemData) and (it.Count or 0) > 0 then
      lista[#lista + 1] = { slot = i - 1, item = it }
    end
  end)
  return lista
end

local function quantidade(inv, item_data)
  local n = 0
  for _, s in ipairs(itens(inv)) do
    if s.item.ItemData:GetFullName() == item_data:GetFullName() then n = n + s.item.Count end
  end
  return n
end

local function espaco(inv, item_data)
  local ok, v = pcall(function() return inv:GetSpaceAvailableForItemByData(item_data) end)
  return (ok and tonumber(v)) or 0
end

local function mover(de, slot, para, qtd)
  if qtd <= 0 then return 0 end
  de:MoveItem(slot, para, -1, nil, qtd)
  return qtd
end

-- Baús linkáveis, destrancados, perto de `pos`.
local function baus_perto(pos, raio_cm, dono_estacao)
  local r2 = raio_cm * raio_cm
  local lista = {}
  for _, link in ipairs(FindAllOf("LinkedInventoryComponent") or {}) do
    if valido(link) and link.bIsLinkable and not link.bIsLocked then
      local bau = link:GetOwner()
      if valido(bau) and bau ~= dono_estacao then
        local inv = bau:GetComponentByClass(CLASSE_INV)
        if valido(inv) and distancia2(bau:K2_GetActorLocation(), pos) <= r2 then
          lista[#lista + 1] = inv
        end
      end
    end
  end
  return lista
end

local function puxar_combustivel(est, baus, minimo)
  local fuel = est.Fuel
  if not valido(fuel) then return end
  local atual = 0
  for _, s in ipairs(itens(fuel)) do atual = atual + s.item.Count end
  local falta = minimo - atual
  for _, bau in ipairs(baus) do
    if falta <= 0 then return end
    for _, s in ipairs(itens(bau)) do
      if falta <= 0 then return end
      if est:IsFuelValid(s.item.ItemData) then
        local q = math.min(falta, s.item.Count, espaco(fuel, s.item.ItemData))
        falta = falta - mover(bau, s.slot, fuel, q)
      end
    end
  end
end

local function puxar_ingredientes(est, baus)
  local res = est.Resources
  local receita = valido(est.CurrentRecipe) and est.CurrentRecipe or est.LastValidRecipe
  if not valido(res) or not valido(receita) then return end
  receita.ItemsConsumed:ForEach(function(_, elem)
    local c = elem:get()
    local dado = c.ItemData
    if not valido(dado) then return end
    local falta = espaco(res, dado)
    for _, bau in ipairs(baus) do
      if falta <= 0 then break end
      for _, s in ipairs(itens(bau)) do
        if falta <= 0 then break end
        if s.item.ItemData:GetFullName() == dado:GetFullName() then
          falta = falta - mover(bau, s.slot, res, math.min(falta, s.item.Count))
        end
      end
    end
  end)
end

local function enviar_produtos(est, baus)
  local out = est.OutputInventory
  if not valido(out) then return end
  for _, s in ipairs(itens(out)) do
    local dado, resta = s.item.ItemData, s.item.Count
    -- Primeiro baús que já têm o item, depois qualquer um com espaço.
    table.sort(baus, function(a, b) return quantidade(a, dado) > quantidade(b, dado) end)
    for _, bau in ipairs(baus) do
      if resta <= 0 then break end
      local q = math.min(resta, espaco(bau, dado))
      if q > 0 then resta = resta - mover(out, s.slot, bau, q) end
    end
  end
end

local function ciclo()
  local op = M.opcoes
  if not op then return end
  local raio_cm = math.min(math.max(tonumber(op.raio_metros) or 12, 2), 30) * 100
  for _, est in ipairs(FindAllOf("ProcessingStationComponent") or {}) do
    if valido(est) then
      local ok, err = pcall(function()
        local dono = est:GetOwner()
        if not valido(dono) then return end
        local baus = baus_perto(dono:K2_GetActorLocation(), raio_cm, dono)
        if #baus == 0 then return end
        if op.puxar_combustivel ~= false then puxar_combustivel(est, baus, tonumber(op.minimo_combustivel) or 5) end
        if op.puxar_ingredientes ~= false then puxar_ingredientes(est, baus) end
        if op.enviar_produtos ~= false then enviar_produtos(est, baus) end
      end)
      if not ok then M.log.debug("estacoes: " .. tostring(err)) end
    end
  end
end

local laco = false
function M.iniciar(opcoes)
  M.opcoes = opcoes
  M.rodando = true
  if laco then return end
  laco = true
  LoopAsync(5000, function()
    if not M.rodando then laco = false; return true end
    ExecuteInGameThread(function()
      local ok, err = pcall(ciclo)
      if not ok then M.log.erro("estacoes: " .. tostring(err)) end
    end)
    return false
  end)
end

function M.atualizar(opcoes) M.opcoes = opcoes end
function M.parar() M.rodando = false; M.opcoes = nil end

return M
