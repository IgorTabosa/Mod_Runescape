-- Log com prefixo, no console/arquivo do UE4SS.
local log = { detalhado = false }

local function escrever(nivel, msg)
  print(string.format("[DragonwildsQoL][%s] %s\n", nivel, msg))
end

function log.info(msg) escrever("INFO", msg) end
function log.aviso(msg) escrever("AVISO", msg) end
function log.erro(msg) escrever("ERRO", msg) end
function log.debug(msg) if log.detalhado then escrever("DEBUG", msg) end end

return log
