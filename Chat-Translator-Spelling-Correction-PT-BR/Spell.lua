-- Chat-Translator-Spelling-Correction-PT-BR - Spell.lua
-- Corretor ortográfico do português do Brasil, em Lua 5.1 puro (sem API do WoW).
-- Recebe uma palavra que o dicionário do Chat-Translator não conhece e devolve a grafia correta, ou nil.
-- Só aceita uma correção que exista no próprio dicionário do pacote ChatTranslator_ptBR (D), então ela
-- nunca inventa palavra. Ordem das tentativas, da mais segura para a mais arriscada:
--   1. regras fonéticas   "kero" -> "quero", "oje" -> "hoje", "xegou" -> "chegou", "presiso" -> "preciso"
--   2. palavras grudadas  "concerteza" -> "com certeza", "derrepente" -> "de repente"
--   3. um erro de digitação (distância de edição 1: letra a mais, a menos, trocada ou invertida),
--      com preferência para teclas vizinhas no teclado ABNT2: "obrigdo" -> "obrigado"
-- Em caso de empate entre duas palavras diferentes, não corrige nada.
local _, ns = ...
local Spell = {}
ns.Spell = Spell

local sub, find, gsub, gmatch, concat = string.sub, string.find, string.gsub, string.gmatch, table.concat

local CHAR = "[%z\1-\127\194-\244][\128-\191]*"

local function chars(w)
  local t = {}
  for c in gmatch(w, CHAR) do t[#t + 1] = c end
  return t
end

---------------------------------------------------------------------------------------------------
-- Dicionário
---------------------------------------------------------------------------------------------------

-- A chave real da palavra no pacote (com acentos), ou nil. "nao" -> "não" pelo D.folded.
local function realKey(D, w, Utf8)
  if w == "" then return nil end
  if D.slang[w] or D.lemmas[w] or D.forms[w] then return w end
  local f = D.folded and D.folded[Utf8.StripAccents(w)]
  if f and (D.slang[f] or D.lemmas[f] or D.forms[f]) then return f end
  return nil
end
Spell.RealKey = realKey

-- Peso de uma chave: gíria do jogo (tabela feita à mão) > verbete > forma conjugada.
local function weight(D, k)
  if D.slang[k] then return 3 end
  if D.lemmas[k] then return 2 end
  return 1
end

---------------------------------------------------------------------------------------------------
-- 1. Regras fonéticas: erros que o brasileiro comete porque a palavra "soa igual".
-- { de, para, onde }: onde = "any" (qualquer ocorrência), "start" (início) ou "end" (fim).
---------------------------------------------------------------------------------------------------
local PHONETIC = {
  { "k", "qu", "any" }, { "k", "c", "any" },          -- kero, kasa
  { "x", "ch", "any" },                               -- xegou, axo
  { "", "h", "start" },                               -- oje, ora, umano
  { "s", "c", "any" }, { "c", "s", "any" },           -- presiso, nesesario
  { "ss", "ç", "any" }, { "ç", "ss", "any" },         -- comesso, paçar
  { "s", "ç", "any" }, { "c", "ç", "any" },           -- comeso
  { "s", "ss", "any" }, { "ss", "s", "any" },         -- pasar, cassa
  { "s", "z", "any" }, { "z", "s", "any" },           -- fiseram, caza
  { "rr", "r", "any" }, { "r", "rr", "any" },         -- corer, carregar
  { "q", "qu", "any" }, { "g", "gu", "any" },         -- qero, pegei
  { "aum", "ão", "end" }, { "am", "ão", "end" }, { "ao", "ão", "end" }, { "ão", "am", "end" },
  { "u", "l", "end" }, { "l", "u", "end" },           -- legau, ficol
  { "i", "e", "any" }, { "u", "o", "any" },           -- pidir, tudu
  { "n", "m", "any" }, { "m", "n", "any" },           -- tanbem, sinples
  { "li", "lh", "any" }, { "ni", "nh", "any" },       -- trabalio
  { "is", "z", "end" }, { "es", "ez", "end" },        -- feis -> fez
  { "h", "", "any" },                                 -- ehle
}

-- Todas as palavras que saem de w trocando UMA ocorrência de `from` por `to`, e também todas de uma vez.
local function replaceEach(w, from, to, out)
  local pos = 1
  local any = false
  while true do
    local s, e = find(w, from, pos, true)
    if not s then break end
    out[#out + 1] = sub(w, 1, s - 1) .. to .. sub(w, e + 1)
    any = true
    pos = s + 1
  end
  if any then
    local all = gsub(w, gsub(from, "%p", "%%%0"), (gsub(to, "%%", "%%%%")))
    out[#out + 1] = all
  end
end

local function phoneticCandidates(w)
  local out = {}
  for _, r in ipairs(PHONETIC) do
    local from, to, where = r[1], r[2], r[3]
    if where == "start" then
      if from == "" then out[#out + 1] = to .. w
      elseif sub(w, 1, #from) == from then out[#out + 1] = to .. sub(w, #from + 1) end
    elseif where == "end" then
      if #w > #from and sub(w, -#from) == from then out[#out + 1] = sub(w, 1, #w - #from) .. to end
    else
      replaceEach(w, from, to, out)
    end
  end
  return out
end

-- Duas regras seguidas ("kazinha", "xeguei" com outra troca): as candidatas da primeira passam de novo
-- pelas regras. Só para palavras de 5 letras ou mais, para não virar loteria.
local function phonetic(D, w, Utf8)
  local first = phoneticCandidates(w)
  local best, bestW = nil, 0
  for _, c in ipairs(first) do
    local k = realKey(D, c, Utf8)
    if k and k ~= w then
      local wt = weight(D, k)
      if wt > bestW then best, bestW = k, wt end
    end
  end
  if best then return best, 1 end
  if #w < 5 then return nil end
  for _, c in ipairs(first) do
    for _, c2 in ipairs(phoneticCandidates(c)) do
      local k = realKey(D, c2, Utf8)
      if k and k ~= w and weight(D, k) >= 2 then return k, 2 end
    end
  end
  return nil
end

---------------------------------------------------------------------------------------------------
-- 2. Palavras grudadas. Aceita a divisão só quando as duas partes formam uma frase conhecida do pacote
-- ("com certeza", "de repente").
---------------------------------------------------------------------------------------------------
local function leftVariants(a)
  local v = { a }
  if sub(a, -1) == "n" then v[#v + 1] = sub(a, 1, -2) .. "m" end     -- "con certeza" -> "com certeza"
  return v
end

local function rightVariants(b)
  local v = { b }
  if sub(b, 1, 2) == "rr" then v[#v + 1] = sub(b, 2) end              -- "de rrepente" -> "de repente"
  if sub(b, 1, 2) == "ss" then v[#v + 1] = sub(b, 2) end              -- "pra ssalvar" -> "pra salvar"
  return v
end

local function split(D, w, Utf8)
  local cs = chars(w)
  local n = #cs
  if n < 5 then return nil end
  for i = 1, n - 1 do
    local a0, b0 = concat(cs, "", 1, i), concat(cs, "", i + 1, n)
    for _, a in ipairs(leftVariants(a0)) do
      for _, b in ipairs(rightVariants(b0)) do
        local ka, kb = realKey(D, a, Utf8), realKey(D, b, Utf8)
        local phrase = (ka or a) .. " " .. (kb or b)
        -- só uma frase que o pacote conhece: duas palavras quaisquer erram demais ("seana" -> "se anã")
        if D.phrases[phrase] then return phrase end
      end
    end
  end
  return nil
end

---------------------------------------------------------------------------------------------------
-- 3. Distância de edição 1 (Damerau): apagar, inverter, trocar ou inserir uma letra.
---------------------------------------------------------------------------------------------------
local ALPHABET = chars("abcdefghijklmnopqrstuvwxyzçãáàâéêíóôõú")

-- Teclas vizinhas no ABNT2 (a troca de uma tecla pela do lado é o erro de digitação mais comum).
local ROWS = { "qwertyuiop", "asdfghjklç", "zxcvbnm" }
local NEAR = {}
do
  local pos = {}
  for r, row in ipairs(ROWS) do
    local cs = chars(row)
    for c, ch in ipairs(cs) do pos[ch] = { r, c } end
  end
  for a, pa in pairs(pos) do
    NEAR[a] = {}
    for b, pb in pairs(pos) do
      if a ~= b and math.abs(pa[1] - pb[1]) <= 1 and math.abs(pa[2] - pb[2]) <= 1 then NEAR[a][b] = true end
    end
  end
end

-- Pesos da pontuação (ajustados com tests/stress.lua). Uma correção só é aceita quando a melhor candidata
-- tem pelo menos `margin` pontos a mais que a segunda: na dúvida, a palavra fica como foi digitada.
Spell.W = {
  weight = 3,          -- x peso da chave (gíria 3, verbete 2, forma 1)
  repeatDel = 5,       -- apagar uma letra repetida sem querer ("problemaa")
  transpose = 4,       -- inverter duas letras vizinhas ("qeuro")
  nearSub = 4,         -- trocar por uma tecla vizinha ("qieto")
  insert = 3,          -- letra esquecida ("obrigdo")
  delete = 1,          -- letra a mais
  farSub = 0,          -- trocar por uma tecla longe
  first = 0,           -- desconto para erro na primeira letra (0: medido, não ajudou)
  margin = 2,
}

local function edits(w)
  local W = Spell.W
  local cs = chars(w)
  local n = #cs
  local out = {}            -- { palavra, bônus da operação }
  for i = 1, n do                                                       -- apagar (letra a mais)
    local b = (cs[i] == cs[i - 1] or cs[i] == cs[i + 1]) and W.repeatDel or W.delete
    if i == 1 then b = b - W.first end
    out[#out + 1] = { concat(cs, "", 1, i - 1) .. concat(cs, "", i + 1, n), b }
  end
  for i = 1, n - 1 do                                                   -- inverter duas vizinhas
    local t = { unpack(cs) }
    t[i], t[i + 1] = t[i + 1], t[i]
    out[#out + 1] = { concat(t), W.transpose - (i == 1 and W.first or 0) }
  end
  for i = 1, n do                                                       -- trocar uma letra
    local pre, post = concat(cs, "", 1, i - 1), concat(cs, "", i + 1, n)
    for _, ch in ipairs(ALPHABET) do
      if ch ~= cs[i] then
        local near = NEAR[cs[i]] and NEAR[cs[i]][ch]
        local b = near and W.nearSub or W.farSub
        if i == 1 then b = b - W.first end
        out[#out + 1] = { pre .. ch .. post, b }
      end
    end
  end
  for i = 0, n do                                                       -- inserir (letra esquecida)
    local pre, post = concat(cs, "", 1, i), concat(cs, "", i + 1, n)
    local b = W.insert - (i == 0 and W.first or 0)
    for _, ch in ipairs(ALPHABET) do out[#out + 1] = { pre .. ch .. post, b } end
  end
  return out
end

local function editDistance1(D, w, Utf8)
  local W = Spell.W
  local scores = {}
  for _, e in ipairs(edits(w)) do
    local k = realKey(D, e[1], Utf8)
    if k and k ~= w then
      local wt = weight(D, k)
      if wt >= 2 or #w >= 6 then                     -- uma forma conjugada só em palavra comprida
        local s = wt * W.weight + e[2]
        if not scores[k] or s > scores[k] then scores[k] = s end
      end
    end
  end
  local best, bestS, second = nil, -math.huge, -math.huge
  for k, s in pairs(scores) do
    if s > bestS then best, second, bestS = k, bestS, s
    elseif s > second then second = s end
  end
  if best and bestS - second >= W.margin then return best end
  return nil                                         -- empate ou quase: melhor não corrigir
end

---------------------------------------------------------------------------------------------------
-- Correct(word, D, Utf8) -> correção, como | nil. `word` já normalizada (minúsculas).
---------------------------------------------------------------------------------------------------
function Spell.Correct(w, D, Utf8)
  if type(w) ~= "string" or w == "" then return nil end
  local n = Utf8.Len(w)
  if n < 3 or n > 20 then return nil end
  local p, round = phonetic(D, w, Utf8)
  local e = n >= 4 and editDistance1(D, w, Utf8) or nil
  -- as duas acharam palavras diferentes: ganha a de maior peso no dicionário (a digitação antes de uma troca
  -- fonética que cai numa forma conjugada qualquer); a fonética de duas etapas só se a digitação não achou nada
  if p and e and p ~= e and (round == 2 or weight(D, e) > weight(D, p)) then return e, "digitacao" end
  if p then return p, "fonetica" end
  local c = split(D, w, Utf8)
  if c then return c, "grudada" end
  if e then return e, "digitacao" end
  return nil
end

return Spell
