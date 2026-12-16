-- Módulo "estabilidade" (esqueleto). As classes/funções do jogo serão mapeadas na fase 3.3
-- (dump de objetos do UE4SS). Até lá, verificar() devolve false e o módulo fica desligado,
-- sem tocar em nada do jogo.
local M = { rodando = false }

-- Nomes de classes a confirmar no dump (preencher na fase 3.3).
M.classes_necessarias = {}

function M.verificar()
  if #M.classes_necessarias == 0 then return false end
  for _, nome in ipairs(M.classes_necessarias) do
    local ok, obj = pcall(FindFirstOf, nome)
    if not ok or obj == nil or not obj:IsValid() then return false end
  end
  return true
end

function M.iniciar(opcoes) M.opcoes = opcoes end
function M.atualizar(opcoes) M.opcoes = opcoes end
function M.parar() M.opcoes = nil end

return M
