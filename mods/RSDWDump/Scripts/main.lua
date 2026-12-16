-- Ferramenta de desenvolvimento (NÃO usar no servidor do host).
-- 60 s depois de iniciar, gera dump de objetos e cabeçalhos C++ do jogo para mapear classes.
-- Só lê o jogo; não altera nada.
local feito = false
ExecuteWithDelay(60000, function()
  if feito then return end
  feito = true
  print("[RSDWDump] gerando dump de objetos...\n")
  pcall(DumpAllObjects)
  print("[RSDWDump] gerando SDK (cabeçalhos)...\n")
  pcall(GenerateSDK)
  print("[RSDWDump] concluído\n")
end)
