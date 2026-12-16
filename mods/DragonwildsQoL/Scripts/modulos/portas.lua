-- Módulo "portas": portas construídas pelos jogadores abrem sozinhas quando um JOGADOR chega perto e
-- fecham depois que todos se afastam. Monstros e NPCs não contam (só ADominionPlayerCharacter).
--
-- Como o jogo funciona (dump de 16/12/2026): as portas de construção têm um UHingeComponent com
-- HingeState (0 aberta para frente, 1 aberta para trás, 2 fechada) e a função de servidor
-- Server_TryToggling(jogador), a mesma que roda quando o jogador interage com a porta. Ela já
-- replica a animação para todos, inclusive no console. O módulo só fecha portas que ele mesmo abriu;
-- uma porta aberta à mão continua aberta.
-- ESTADO: escrito com base no dump, AINDA NÃO TESTADO num mundo com portas.
local M = { rodando = false }
M.classes_necessarias = {}

local FECHADA = 2
local abertas = {}  -- [nome da porta] = { porta, jogador, longe_desde }
local cache = { portas = {}, quando = -1e9 }
local relogio = 0   -- segundos desde que o módulo ligou (contado pelo próprio laço)

function M.verificar()
  local c = StaticFindObject("/Script/Dominion.HingeComponent")
  local p = StaticFindObject("/Script/Dominion.DominionPlayerCharacter")
  return c ~= nil and c:IsValid() and p ~= nil and p:IsValid()
end

local function valido(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

local function d2(a, b)
  local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
  return dx * dx + dy * dy + dz * dz
end

local function portas()
  if relogio - cache.quando >= 10 then
    cache.portas, cache.quando = {}, relogio
    for _, h in ipairs(FindAllOf("HingeComponent") or {}) do
      if valido(h) then cache.portas[#cache.portas + 1] = h end
    end
  end
  return cache.portas
end

local function jogadores()
  local lista = {}
  for _, p in ipairs(FindAllOf("DominionPlayerCharacter") or {}) do
    -- Só personagens controlados por um jogador de verdade.
    if valido(p) and valido(p.Controller) and p.Controller:IsA(StaticFindObject("/Script/Engine.PlayerController")) then
      lista[#lista + 1] = { p = p, pos = p:K2_GetActorLocation() }
    end
  end
  return lista
end

local function ciclo(passo)
  relogio = relogio + passo
  local op = M.opcoes
  local raio = math.min(math.max(tonumber(op.distancia_metros) or 3, 1), 10) * 100
  local r2 = raio * raio
  local espera = math.min(math.max(tonumber(op.fechar_apos_segundos) or 3, 1), 60)
  local gente = jogadores()
  for _, h in ipairs(portas()) do
    if valido(h) and h.bIsReady then
      local dono = h:GetOwner()
      if valido(dono) then
        local pos = dono:K2_GetActorLocation()
        local perto = nil
        for _, j in ipairs(gente) do
          if d2(j.pos, pos) <= r2 then perto = j.p; break end
        end
        local nome = h:GetFullName()
        local reg = abertas[nome]
        local estado = tonumber(h.HingeState)
        if perto and estado == FECHADA then
          h:Server_TryToggling(perto)
          abertas[nome] = { porta = h, jogador = perto, longe_desde = nil }
        elseif reg and estado ~= FECHADA then
          if perto then
            reg.longe_desde = nil; reg.jogador = perto
          elseif not reg.longe_desde then
            reg.longe_desde = relogio
          elseif relogio - reg.longe_desde >= espera then
            local quem = valido(reg.jogador) and reg.jogador or (gente[1] and gente[1].p)
            if quem then h:Server_TryToggling(quem) end
            abertas[nome] = nil
          end
        elseif reg and estado == FECHADA then
          abertas[nome] = nil -- alguém fechou à mão
        end
      end
    end
  end
end

local laco = false
function M.iniciar(opcoes)
  M.opcoes = opcoes
  M.rodando = true
  if laco then return end
  laco = true
  LoopAsync(500, function()
    if not M.rodando then laco = false; return true end
    ExecuteInGameThread(function()
      local ok, err = pcall(ciclo, 0.5)
      if not ok then M.log.debug("portas: " .. tostring(err)) end
    end)
    return false
  end)
end

function M.atualizar(opcoes) M.opcoes = opcoes end

-- Ao desligar, fecha o que o módulo abriu.
function M.parar()
  M.rodando = false
  for _, reg in pairs(abertas) do
    pcall(function()
      if valido(reg.porta) and tonumber(reg.porta.HingeState) ~= FECHADA and valido(reg.jogador) then
        reg.porta:Server_TryToggling(reg.jogador)
      end
    end)
  end
  abertas = {}
  M.opcoes = nil
end

return M
