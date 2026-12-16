-- Módulo "estabilidade": aumenta quantas peças dá para empilhar ou estender antes de a construção
-- ficar instável.
--
-- Como o jogo funciona (dump de 16/12/2026): cada peça usa uma linha das tabelas
-- DT_StabilityProfile / StabilityProfileDataTable (FStabilityProfile: MaxStability, MinStability,
-- VerticalLoss, HorizontalLoss). A estabilidade cai VerticalLoss a cada andar e HorizontalLoss a cada
-- peça para o lado; abaixo de MinStability a peça não se sustenta. Com multiplicador 2, a perda cai
-- pela metade, ou seja, cabem cerca de 2x mais peças.
--
-- LIMITES (dito com franqueza):
-- * O cálculo de estabilidade roda no servidor, mas a pré-visualização de construção pode rodar no
--   aparelho do jogador. No console, sem mod, a peça pode aparecer vermelha (bloqueada) além do limite
--   normal. Isso só dá para confirmar no teste com console.
-- * DESLIGAR depois de construir além do limite normal pode fazer peças caírem. Por isso, ao desligar,
--   o módulo NÃO volta os valores originais na hora: eles voltam só no próximo reinício do servidor,
--   e o bot avisa antes.
-- ESTADO: escrito com base no dump, AINDA NÃO TESTADO num mundo com construções.
local M = { rodando = false }
M.classes_necessarias = {}

local TABELAS = {
  "/Game/Gameplay/BaseBuilding_New/DT_StabilityProfile.DT_StabilityProfile",
  "/Game/Gameplay/BaseBuilding/StabilityProfileDataTable.StabilityProfileDataTable",
}
local originais = {} -- [tabela][linha] = { v = VerticalLoss, h = HorizontalLoss }
local aplicado = nil

local function tabelas()
  local lista = {}
  for _, caminho in ipairs(TABELAS) do
    local t = StaticFindObject(caminho)
    if t ~= nil and t:IsValid() and t.ForEachRow ~= nil then lista[#lista + 1] = { nome = caminho, t = t } end
  end
  return lista
end

function M.verificar() return #tabelas() > 0 end

local function aplicar(mult)
  local n = 0
  for _, tab in ipairs(tabelas()) do
    originais[tab.nome] = originais[tab.nome] or {}
    local orig = originais[tab.nome]
    tab.t:ForEachRow(function(nome_linha, linha)
      local chave = tostring(nome_linha)
      if not orig[chave] then orig[chave] = { v = linha.VerticalLoss, h = linha.HorizontalLoss } end
      linha.VerticalLoss = orig[chave].v / mult
      linha.HorizontalLoss = orig[chave].h / mult
      n = n + 1
    end)
  end
  aplicado = mult
  M.log.info(string.format("estabilidade: limite x%.2f (%d perfis)", mult, n))
end

local function multiplicador(op)
  return math.min(math.max(tonumber(op.multiplicador_limite) or 1, 1), 5)
end

function M.iniciar(opcoes) M.opcoes = opcoes; M.rodando = true; aplicar(multiplicador(opcoes)) end

function M.atualizar(opcoes)
  M.opcoes = opcoes
  local m = multiplicador(opcoes)
  -- Diminuir o limite com o servidor ligado pode derrubar peças: só vale no próximo reinício.
  if aplicado and m < aplicado then
    M.log.aviso("estabilidade: limite menor só vale depois de reiniciar o servidor")
    return
  end
  if m ~= aplicado then aplicar(m) end
end

-- Não restaura em tempo real (ver LIMITES). Os valores originais voltam no próximo reinício.
function M.parar()
  M.rodando = false
  M.opcoes = nil
  M.log.aviso("estabilidade: desligado; os valores normais voltam no próximo reinício do servidor")
end

return M
