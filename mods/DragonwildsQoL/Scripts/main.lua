-- DragonwildsQoL — mod server-side (UE4SS Lua) para RuneScape: Dragonwilds.
-- Regras: só roda no servidor dedicado; não grava nada no save; cada módulo liga/desliga
-- pelo config.json (recarga a quente) e se desliga sozinho se o jogo mudar ("falhar fechado").

local PASTA_SCRIPTS = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") or "."
local PASTA_MOD = PASTA_SCRIPTS:match("^(.*)[/\\]Scripts$") or (PASTA_SCRIPTS .. "/..")
package.path = PASTA_SCRIPTS .. "/?.lua;" .. PASTA_SCRIPTS .. "/modulos/?.lua;" .. package.path

local json = require("json")
local log = require("log")

local ARQ_CONFIG = PASTA_MOD .. "/config.json"
local ARQ_PADRAO = PASTA_MOD .. "/config.default.json"

local NOMES_MODULOS = { "tempo", "clima", "estacoes", "portas", "estabilidade" }
local modulos = {}      -- nome -> tabela do módulo
local desativados = {}  -- nome -> motivo (falhou na verificação)
local tentativas = {}   -- nome -> vezes que as classes do jogo não apareceram
local MAX_TENTATIVAS = 30 -- 30 x 10 s = 5 min: o mundo pode demorar a carregar
local config = nil
local assinatura_config = nil

local function ler_arquivo(caminho)
  local f = io.open(caminho, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

local function carregar_config()
  local texto = ler_arquivo(ARQ_CONFIG) or ler_arquivo(ARQ_PADRAO)
  if not texto then
    log.aviso("config.json não encontrado; todos os módulos ficam desligados")
    return nil
  end
  if texto == assinatura_config then return config end
  local cfg, err = json.decode(texto)
  if not cfg then
    log.erro("config.json inválido, mantendo a configuração anterior: " .. tostring(err))
    return config
  end
  assinatura_config = texto
  log.info("configuração carregada")
  return cfg
end

local function servidor_dedicado()
  -- O mod só deve agir no servidor dedicado (nunca num cliente).
  local ok, gm = pcall(FindFirstOf, "GameModeBase")
  return ok and gm ~= nil and gm:IsValid()
end

local function aplicar(cfg)
  for _, nome in ipairs(NOMES_MODULOS) do
    local m = modulos[nome]
    local opcoes = cfg and cfg.modulos and cfg.modulos[nome] or {}
    local querer = opcoes.ativo == true and m ~= nil and not desativados[nome]
    if m then
      local ok, err = pcall(function()
        if querer and not m.rodando then
          if m.verificar() then
            m.iniciar(opcoes); m.rodando = true
            log.info("módulo ligado: " .. nome)
          else
            tentativas[nome] = (tentativas[nome] or 0) + 1
            if tentativas[nome] >= MAX_TENTATIVAS then
              desativados[nome] = "classes do jogo não encontradas"
              log.aviso("módulo desligado (jogo mudou?): " .. nome)
            end
          end
        elseif querer and m.rodando then
          m.atualizar(opcoes)
        elseif not querer and m.rodando then
          m.parar(); m.rodando = false
          log.info("módulo desligado: " .. nome)
        end
      end)
      if not ok then
        desativados[nome] = tostring(err)
        pcall(m.parar); m.rodando = false
        log.erro("erro no módulo " .. nome .. ", desligado: " .. tostring(err))
      end
    end
  end
  -- Estado para o bot do Telegram ler.
  local f = io.open(PASTA_MOD .. "/estado.txt", "w")
  if f then
    for _, nome in ipairs(NOMES_MODULOS) do
      local m = modulos[nome]
      local st = desativados[nome] and ("erro: " .. desativados[nome])
        or (m and m.rodando and "ligado")
        or (tentativas[nome] and cfg and cfg.modulos and cfg.modulos[nome]
            and cfg.modulos[nome].ativo == true and "aguardando o mundo carregar")
        or "desligado"
      f:write(nome, "=", st, "\n")
    end
    f:close()
  end
end

for _, nome in ipairs(NOMES_MODULOS) do
  local ok, m = pcall(require, nome)
  if ok and type(m) == "table" then
    m.log = log
    modulos[nome] = m
  else
    log.erro("não carregou o módulo " .. nome .. ": " .. tostring(m))
  end
end

log.info("DragonwildsQoL iniciado em " .. PASTA_MOD)

local intervalo_ms = 10000
-- O laço roda fora do jogo; todo acesso a objetos do jogo vai para a thread do jogo.
LoopAsync(intervalo_ms, function()
  ExecuteInGameThread(function()
    if not servidor_dedicado() then return end
    config = carregar_config()
    if config and config.log_detalhado ~= nil then log.detalhado = config.log_detalhado end
    local ok, err = pcall(aplicar, config)
    if not ok then log.erro("falha ao aplicar configuração: " .. tostring(err)) end
  end)
  return false -- continua o loop
end)
