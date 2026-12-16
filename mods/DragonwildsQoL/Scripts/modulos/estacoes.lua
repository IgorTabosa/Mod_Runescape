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

-- Slot de destino: primeiro uma pilha do mesmo item com espaço, senão o primeiro slot vazio.
local function slot_destino(inv, item)
  -- O próprio jogo diz se cabe mais desse item (GetStackSize é o tamanho atual da pilha, não o máximo).
  if espaco(inv, item.ItemData) <= 0 then return nil end
  local nome = item.ItemData:GetFullName()
  local vazio, mesmo, max = nil, nil, tonumber(inv.MaxSlotCount) or 0
  local ocupados = {}
  inv.ItemSlots:ForEach(function(i, elem)
    local it = elem:get()
    if valido(it) and valido(it.ItemData) and (it.Count or 0) > 0 then
      ocupados[i - 1] = true
      if not mesmo and it.ItemData:GetFullName() == nome then
        mesmo = i - 1
      end
    end
  end)
  if mesmo then return mesmo end
  for s = 0, max - 1 do
    if not ocupados[s] then vazio = s; break end
  end
  return vazio
end

local function contar_slot(inv, slot)
  local n = 0
  pcall(function()
    local it = inv.ItemSlots[slot + 1]
    if valido(it) then n = it.Count or 0 end
  end)
  return n
end

local function mover(de, slot, para, qtd, item)
  if qtd <= 0 then return 0 end
  local alvo = slot_destino(para, item)
  if alvo == nil then
    M.log.debug(string.format("estacoes: sem slot em %s (MaxSlotCount=%s)",
      para:GetOwner():GetFName():ToString(), tostring(para.MaxSlotCount)))
    return 0
  end
  local antes = contar_slot(de, slot)
  de:MoveItem(slot, para, alvo, nil, qtd)
  local movido = antes - contar_slot(de, slot)
  M.log.debug(string.format("estacoes: %d de %d (slot %d -> %d) de %s para %s", movido, qtd, slot, alvo,
    de:GetOwner():GetFName():ToString(), para:GetOwner():GetFName():ToString()))
  return math.max(movido, 0)
end

-- Baús linkáveis, destrancados, perto de `pos`.
local function baus_perto(pos, raio_cm, dono_estacao)
  local r2 = raio_cm * raio_cm
  local lista = {}
  for _, link in ipairs(FindAllOf("LinkedInventoryComponent") or {}) do
    if valido(link) and link.bIsLinkable and not link.bIsLocked then
      local bau = link:GetOwner()
      if valido(bau) and bau ~= dono_estacao then
        local okc, inv = pcall(function() return bau:GetComponentByClass(CLASSE_INV) end)
        if not okc then inv = nil end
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
  -- Conta só o que é combustível de verdade (a fogueira guarda cinza no mesmo inventário).
  for _, s in ipairs(itens(fuel)) do
    if est:IsFuelValid(s.item.ItemData) then atual = atual + s.item.Count end
  end
  local falta = minimo - atual
  for _, bau in ipairs(baus) do
    if falta <= 0 then return end
    for _, s in ipairs(itens(bau)) do
      if falta <= 0 then return end
      if est:IsFuelValid(s.item.ItemData) then
        local q = math.min(falta, s.item.Count, espaco(fuel, s.item.ItemData))
        falta = falta - mover(bau, s.slot, fuel, q, s.item)
      end
    end
  end
end

local function puxar_ingredientes(est, baus)
  local res = est.Resources
  -- Só a receita que um jogador escolheu; sem receita, a estação não puxa nada (evita esvaziar baús
  -- em várias estações paradas).
  local receita = est.CurrentRecipe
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
          falta = falta - mover(bau, s.slot, res, math.min(falta, s.item.Count), s.item)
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
      if q > 0 then resta = resta - mover(out, s.slot, bau, q, s.item) end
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
        local tem_receita = valido(est.CurrentRecipe)
        if tem_receita and op.puxar_combustivel ~= false and est:RequiresFuel() then puxar_combustivel(est, baus, tonumber(op.minimo_combustivel) or 5) end
        if tem_receita and op.puxar_ingredientes ~= false then puxar_ingredientes(est, baus) end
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
