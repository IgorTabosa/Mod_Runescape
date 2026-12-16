-- Decodificador/codificador JSON mínimo (sem dependências) para o config.json do mod.
local json = {}

local function erro(s, i, msg)
  error(string.format("JSON inválido na posição %d: %s", i, msg), 0)
end

local function pular(s, i)
  return s:find("[^ \t\r\n]", i) or (#s + 1)
end

local decodificar

local function ler_string(s, i)
  local out, j = {}, i + 1
  while true do
    local c = s:sub(j, j)
    if c == "" then erro(s, j, "string sem fim") end
    if c == '"' then return table.concat(out), j + 1 end
    if c == "\\" then
      local e = s:sub(j + 1, j + 1)
      local map = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
      if map[e] then
        out[#out + 1] = map[e]; j = j + 2
      elseif e == "u" then
        local cp = tonumber(s:sub(j + 2, j + 5), 16) or erro(s, j, "\\u inválido")
        out[#out + 1] = utf8.char(cp); j = j + 6
      else
        erro(s, j, "escape inválido")
      end
    else
      out[#out + 1] = c; j = j + 1
    end
  end
end

decodificar = function(s, i)
  i = pular(s, i)
  local c = s:sub(i, i)
  if c == "{" then
    local obj = {}
    i = pular(s, i + 1)
    if s:sub(i, i) == "}" then return obj, i + 1 end
    while true do
      if s:sub(i, i) ~= '"' then erro(s, i, "esperava chave") end
      local k; k, i = ler_string(s, i)
      i = pular(s, i)
      if s:sub(i, i) ~= ":" then erro(s, i, "esperava ':'") end
      obj[k], i = decodificar(s, i + 1)
      i = pular(s, i)
      local d = s:sub(i, i)
      if d == "}" then return obj, i + 1 end
      if d ~= "," then erro(s, i, "esperava ',' ou '}'") end
      i = pular(s, i + 1)
    end
  elseif c == "[" then
    local arr = {}
    i = pular(s, i + 1)
    if s:sub(i, i) == "]" then return arr, i + 1 end
    while true do
      arr[#arr + 1], i = decodificar(s, i)
      i = pular(s, i)
      local d = s:sub(i, i)
      if d == "]" then return arr, i + 1 end
      if d ~= "," then erro(s, i, "esperava ',' ou ']'") end
      i = i + 1
    end
  elseif c == '"' then
    return ler_string(s, i)
  elseif s:sub(i, i + 3) == "true" then
    return true, i + 4
  elseif s:sub(i, i + 4) == "false" then
    return false, i + 5
  elseif s:sub(i, i + 3) == "null" then
    return nil, i + 4
  else
    local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
    if not num or num == "" then erro(s, i, "valor inesperado") end
    return tonumber(num), i + #num
  end
end

function json.decode(s)
  local ok, v = pcall(function()
    local valor, i = decodificar(s, 1)
    i = pular(s, i)
    if i <= #s then erro(s, i, "texto sobrando") end
    return valor
  end)
  if ok then return v end
  return nil, v
end

return json
