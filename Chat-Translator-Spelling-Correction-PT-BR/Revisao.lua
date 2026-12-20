-- Chat-Translator-Spelling-Correction-PT-BR - Revisao.lua
-- Revisão gramatical do português que sai da tradução inglês -> português (o que outro jogador escreveu em
-- inglês e você lê em português). O Chat-Translator traduz palavra por palavra; aqui se corrigem os erros que
-- se repetem:
--   concordância   "no guilda" -> "na guilda", "dois espada" -> "duas espadas", "os mobs estão intenso" -> "intensos",
--                  "meu amigo estão" -> "meus amigos estão"
--   colocação      "esperando me" -> "me esperando", "deveria não" -> "não deveria"
--   regência       "entrar nosso grupo" -> "entrar no nosso grupo"
--   verbo          "vão convite você" -> "vão convidar você"
--   repetição      "o o tank" -> "o tank"
-- Gênero e plural vêm das tabelas do próprio pacote ChatTranslator_ptBR (genderNoun, genderNounPl, genderAdj).
-- Revisao.Apply(s, D, Utf8) -> texto revisado, lista com o nome das regras usadas.
local _, ns = ...
local R = {}
ns.Revisao = R

local sub, find, gmatch, concat = string.sub, string.find, string.gmatch, table.concat
local D, U                                        -- dicionário do pacote e Utf8 do Chat-Translator (Apply recebe)

local function set(str)
  local t = {}
  for w in gmatch(str, "%S+") do t[w] = true end
  return t
end

---------------------------------------------------------------------------------------------------
-- Dados
---------------------------------------------------------------------------------------------------
-- determinantes: { masc sg, fem sg, masc pl, fem pl }
local DET_ROWS = {
  { "o", "a", "os", "as" }, { "um", "uma", "uns", "umas" }, { "no", "na", "nos", "nas" },
  { "do", "da", "dos", "das" }, { "ao", "à", "aos", "às" }, { "pelo", "pela", "pelos", "pelas" },
  { "num", "numa", "nuns", "numas" }, { "esse", "essa", "esses", "essas" }, { "este", "esta", "estes", "estas" },
  { "aquele", "aquela", "aqueles", "aquelas" }, { "desse", "dessa", "desses", "dessas" },
  { "nesse", "nessa", "nesses", "nessas" }, { "deste", "desta", "destes", "destas" },
  { "neste", "nesta", "nestes", "nestas" }, { "meu", "minha", "meus", "minhas" }, { "teu", "tua", "teus", "tuas" },
  { "seu", "sua", "seus", "suas" }, { "nosso", "nossa", "nossos", "nossas" }, { "outro", "outra", "outros", "outras" },
  { "primeiro", "primeira", "primeiros", "primeiras" },
  { "último", "última", "últimos", "últimas" },
}
local DET = {}                                   -- forma -> { linha, índice 1..4 }
for _, row in ipairs(DET_ROWS) do for i, f in ipairs(row) do DET[f] = { row, i } end end
-- "a" também é preposição ("ir a pé") e "o" também é pronome: só mudam para concordar com o substantivo, nunca
-- de "a" para "o"
local NEVER_TO_MASC = set("a à as às")
-- "da" também é "dá", "nos" também é pronome ("nos ajuda"), "nossa" também é interjeição: não mudam
local AMBIGUOUS = set("da nos nossa nessa")

-- palavras do jogo que faltam na tabela de gênero do pacote
local EXTRA_GENDER = {
  dungeon = "f|dungeons", key = "f|keys", build = "f|builds", spec = "f|specs", party = "f|partys",
  magia = "f|magias", raid = "f|raids", run = "f|runs", elite = "x|elites", core = "x|cores",
}

local NUM = set("dois duas três quatro cinco seis sete oito nove dez onze doze vinte trinta cem mil vários várias")
local PLURAL_VERB = set([[
estão são ficam ficaram estavam eram foram serão estarão parecem continuam viraram andam
]])
local SING_VERB = set("está é fica ficou estava era foi será estará parece continua virou anda tá")
local INTENS = set("muito bem tão mais super meio bastante menos pouco bem")
local FEM_PRON = set("ela elas")
local PLURAL_PRON = set("eles elas vocês")
-- sujeito no singular: com verbo no plural a frase já está confusa, melhor não mexer
local SING_PRON = set("você eu isso isto aquilo tudo ele ela gente")
-- formas que a tabela de adjetivos tem mas que aqui quase sempre são outra coisa ("estão vindo", "é todo")
local NOT_ADJ = set("vindo vinda vindos vindas todo toda todos todas batedor")
local OBJ_PRON = set("ele ela eles elas isso isto você vocês")
local OF = set("de do da dos das")
local MASC_PRON = set("ele eles")

-- só "dever": "pode não funcionar" (talvez não funcione) é diferente de "não pode funcionar"
local MODAL = set("deveria deveriam devia deviam deve devem deveríamos devemos")
local AUX = set([[
vai vão vou vamos pode posso podem podemos quer quero querem deve devem deveria deveriam
consegue consigo conseguem tenta tento ia iam
]])
-- substantivo que o tradutor pôs no lugar do verbo ("they will invite" -> "vão convite")
local NOUN2VERB = {
  convite = "convidar", estande = "ficar", ajuda = "ajudar", compra = "comprar", venda = "vender", uso = "usar",
  cura = "curar", morte = "morrer", luta = "lutar", espera = "esperar", volta = "voltar",
}
local CLITIC = set("me te nos")

-- infinitivo de verbo: termina em -ar/-er/-ir, o pacote conhece e não é substantivo ("mulher", "prazer")
local function isInfinitive(w)
  return #w >= 4 and find(w, "[aei]r$") ~= nil and D.lemmas and D.lemmas[w] ~= nil
    and not (D.genderNoun and D.genderNoun[w])
end
local function isVerbForm(w)
  if isInfinitive(w) then return true end
  local l = D.forms and D.forms[w]
  return l ~= nil and find(l, "[aei]r$") ~= nil
end
local ENTRAR = set("entrar entra entro entrou entramos entraram entrando entrei")
local POSS = set("meu minha meus minhas teu tua teus tuas seu sua seus suas nosso nossa nossos nossas")
local DEDUPE = set("o a os as um uma no na nos nas do da dos das de em para que")

---------------------------------------------------------------------------------------------------
-- Palavras
---------------------------------------------------------------------------------------------------
local NOT_WORD = { ["¿"] = true, ["¡"] = true, ["«"] = true, ["»"] = true, ["…"] = true, ["–"] = true, ["—"] = true }

-- parts alterna separador, palavra, separador, palavra, ..., separador
local function parse(s, Utf8)
  local parts, cur, inWord = {}, {}, false
  local function flush()
    parts[#parts + 1] = concat(cur)
    cur = {}
  end
  for c in gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do
    local isWord = find(c, "^[%w]$") ~= nil or (#c > 1 and not NOT_WORD[c])
    if c == "-" and inWord then isWord = true end            -- "salva-vidas", "bem-vindos"
    if isWord ~= inWord then flush(); inWord = isWord end
    cur[#cur + 1] = c
  end
  flush()
  if inWord then parts[#parts + 1] = "" end
  -- parts[1] é sempre separador (pode ser "")
  local words = {}
  for i = 2, #parts, 2 do
    local sep = parts[i - 1]
    words[#words + 1] = {
      i = i, t = parts[i], l = Utf8.Lower(parts[i]),
      cb = #words == 0 or find(sep, "[^ ]") ~= nil,                     -- começa oração
      sb = #words == 0 or find(sep, "[%.!%?]") ~= nil,                  -- começa frase
    }
  end
  return { parts = parts, words = words }
end

local function render(ctx) return concat(ctx.parts) end

local function nextW(ctx, j)
  local w = ctx.words[j + 1]
  if w and not w.cb then return w end
end
local function prevW(ctx, j)
  local w = ctx.words[j]
  if w and not w.cb then return ctx.words[j - 1] end
end

local function cased(orig, rep)
  if #orig > 1 and not find(orig, "%l") and find(orig, "%u") then return string.upper(rep) end
  if U.IsUpperFirst(orig) then return U.UpperFirst(rep) end
  return rep
end
local function setW(ctx, j, rep)
  local w = ctx.words[j]
  ctx.parts[w.i] = cased(w.t, rep)
  ctx.dirty = true
end
local function removeW(ctx, j)
  local w = ctx.words[j]
  if w.sb and U.IsUpperFirst(w.t) and ctx.words[j + 1] then
    local n = ctx.words[j + 1]
    ctx.parts[n.i] = U.UpperFirst(ctx.parts[n.i])
  end
  ctx.parts[w.i] = ""
  if ctx.parts[w.i + 1] == " " then ctx.parts[w.i + 1] = "" elseif ctx.parts[w.i - 1] == " " then ctx.parts[w.i - 1] = "" end
  ctx.dirty = true
end
-- troca duas palavras vizinhas; a maiúscula de começo de frase fica no começo
local function swapW(ctx, j, k)
  local a, b = ctx.words[j], ctx.words[k]
  local ta, tb = a.l, b.l
  if a.sb and U.IsUpperFirst(a.t) then tb = U.UpperFirst(tb) else tb = b.t end
  if a.sb and U.IsUpperFirst(a.t) then ta = a.l else ta = a.t end
  ctx.parts[a.i], ctx.parts[b.i] = tb, ta
  ctx.dirty = true
end
local function insertBefore(ctx, j, add)
  local w = ctx.words[j]
  ctx.parts[w.i] = add .. " " .. ctx.parts[w.i]
  ctx.dirty = true
end

---------------------------------------------------------------------------------------------------
-- Gênero e número
---------------------------------------------------------------------------------------------------

-- substantivo -> gênero ("m", "f" ou "x"), número ("sg"/"pl"), singular, plural; nil se não é substantivo conhecido
local function noun(w)
  local row = EXTRA_GENDER[w] or (D.genderNoun and D.genderNoun[w])
  local sg = D.genderNounPl and D.genderNounPl[w]
  if row and not sg and find(w, "s$") and row:match("|(.+)$") == w then   -- plural que a tabela guarda como singular
    local base = w:sub(1, -2)
    local r2 = EXTRA_GENDER[base] or (D.genderNoun and D.genderNoun[base])
    if r2 then return r2:match("^(%a)|"), "pl", base, w end
  end
  if row and not (sg and row:match("|(.+)$") == w) then        -- "costas" = "f|costas" na tabela: é plural
    local g, pl = row:match("^(%a)|(.+)$")
    if pl == "-" then pl = nil end
    return g, "sg", w, pl
  end
  if sg then
    local r = EXTRA_GENDER[sg] or D.genderNoun[sg]
    if r then
      local g = r:match("^(%a)|")
      return g, "pl", sg, w
    end
  end
  for k, r in pairs(EXTRA_GENDER) do
    local g, pl = r:match("^(%a)|(.+)$")
    if pl == w then return g, "pl", k, w end
  end
  return nil
end

-- infinitivos que a tabela trata como substantivo ("o achar"): não servem para concordância
local function usableNoun(w)
  local g, n, sg, pl = noun(w)
  if not g or g == "x" then return nil end
  if find(sg, "[aei]r$") and D.lemmas and D.lemmas[sg] and not EXTRA_GENDER[sg] then return nil end
  return g, n, sg, pl
end

local function index(g, n) return (g == "f" and 2 or 1) + (n == "pl" and 2 or 0) end

-- qualquer forma do adjetivo ("cansada", "prontos") -> { masc sg, fem sg, masc pl, fem pl }
local adjIndex = setmetatable({}, { __mode = "k" })
local function adjRow(w)
  local idx = adjIndex[D]
  if not idx then
    idx = {}
    for _, r in pairs(D.genderAdj or {}) do
      local t = {}
      for f in gmatch(r, "[^|]+") do t[#t + 1] = f end
      if #t == 4 then for _, f in ipairs(t) do if not idx[f] then idx[f] = t end end end
    end
    adjIndex[D] = idx
  end
  return idx[w]
end

---------------------------------------------------------------------------------------------------
-- Regras
---------------------------------------------------------------------------------------------------
local RULES = {}
local function rule(name, fn) RULES[#RULES + 1] = { name = name, fn = fn } end

rule("repetida", function(ctx)
  for j = 2, #ctx.words do
    local w = ctx.words[j]
    if not w.cb and DEDUPE[w.l] and ctx.words[j - 1].l == w.l then removeW(ctx, j); return end
  end
end)

-- "você deveria não ficar" -> "você não deveria ficar"
rule("negacao", function(ctx)
  for j = 1, #ctx.words do
    local n = nextW(ctx, j)
    if n and n.l == "não" and MODAL[ctx.words[j].l] then swapW(ctx, j, j + 1); return end
  end
end)

-- "vão convite você" -> "vão convidar você", "não deveria estande" -> "não deveria ficar"
rule("verbo", function(ctx)
  for j = 1, #ctx.words do
    local n = nextW(ctx, j)
    if n and AUX[ctx.words[j].l] and NOUN2VERB[n.l] then
      local rep = NOUN2VERB[n.l]
      local o = nextW(ctx, j + 1)
      if n.l == "estande" and o and OBJ_PRON[o.l] then rep = "aguentar" end   -- "can't stand him"
      setW(ctx, j + 1, rep)
      return
    end
  end
end)

-- "esperando me" -> "me esperando", "ajudar me" -> "me ajudar"
rule("pronome", function(ctx)
  for j = 1, #ctx.words do
    local w, n = ctx.words[j], nextW(ctx, j)
    if n and CLITIC[n.l] and #w.l >= 4 then
      local after = nextW(ctx, j + 1)
      local gerund = find(w.l, "[aei]ndo$") ~= nil
      -- "tentando me convida": o "me" é do verbo seguinte
      local p = ctx.words[j - 1]
      local afterAux = p and not w.cb and AUX[p.l] and find(w.l, "[aei]r$") and D.lemmas and D.lemmas[w.l]
      if (gerund and not (after and isVerbForm(after.l))) or isInfinitive(w.l) or afterAux then
        swapW(ctx, j, j + 1)
        return
      end
    end
  end
end)

-- "entrar nosso grupo" -> "entrar no nosso grupo", "entrar o grupo" -> "entrar no grupo"
local CONTRACT = { o = "no", a = "na", os = "nos", as = "nas" }
rule("regencia", function(ctx)
  for j = 1, #ctx.words do
    local n = nextW(ctx, j)
    if n and ENTRAR[ctx.words[j].l] then
      if CONTRACT[n.l] and nextW(ctx, j + 1) then
        setW(ctx, j + 1, CONTRACT[n.l]); return
      elseif POSS[n.l] then
        local d = DET[n.l]
        insertBefore(ctx, j + 1, ({ "no", "na", "nos", "nas" })[d[2]]); return
      elseif n.l == "um" or n.l == "uma" then
        insertBefore(ctx, j + 1, "em"); return
      end
    end
  end
end)

-- "dois espada" -> "duas espadas", "3 poção" -> "3 poções"
rule("numeral", function(ctx)
  for j = 1, #ctx.words do
    local w, n = ctx.words[j], nextW(ctx, j)
    local isNum = NUM[w.l] or (find(w.l, "^%d+$") and tonumber(w.l) and tonumber(w.l) >= 2)
    if n and isNum then
      local g, num, sg, pl = usableNoun(n.l)
      if not g then
        local g2, num2, sg2, pl2 = noun(n.l)          -- gênero "x" ainda dá o plural
        if g2 then g, num, sg, pl = g2, num2, sg2, pl2 end
      end
      if g and num == "sg" and pl then setW(ctx, j + 1, pl); return end
      if g == "f" and w.l == "dois" then setW(ctx, j, "duas"); return end
      if g == "m" and w.l == "duas" then setW(ctx, j, "dois"); return end
    end
  end
end)

-- "no guilda" -> "na guilda", "os espada" -> "as espadas"
rule("determinante", function(ctx)
  for j = 1, #ctx.words do
    local w, n = ctx.words[j], nextW(ctx, j)
    local d = DET[w.l]
    if d and n and not AMBIGUOUS[w.l] and not DET[n.l] then
      local g, num = usableNoun(n.l)
      -- "um boa tempo", "minha pessoal experiência": adjetivo antes do substantivo; o tradutor já errou a ordem
      local n2 = nextW(ctx, j + 1)
      if g and adjRow(n.l) and n2 and usableNoun(n2.l) then g = nil end
      -- o número só sobe (singular -> plural): "minhas costas", "das férias" ficam como estão
      if g and d[2] > 2 then num = "pl" end
      if g then
        local want = d[1][index(g, num)]
        if want ~= w.l and not (g == "m" and NEVER_TO_MASC[w.l]) and not (w.l == "o" and num == "pl") then
          setW(ctx, j, want); return
        end
      end
    end
  end
end)

-- "meu amigo estão" -> "meus amigos estão" (sujeito no singular com verbo no plural)
rule("sujeito", function(ctx)
  for j = 1, #ctx.words do
    local w, n = ctx.words[j], nextW(ctx, j)
    local d = DET[w.l]
    if w.cb and d and n and d[2] <= 2 then
      local v = nextW(ctx, j + 1)
      local g, num, sg, pl = usableNoun(n.l)
      if v and g and num == "sg" and PLURAL_VERB[v.l] and pl then
        setW(ctx, j, d[1][d[2] + 2])
        setW(ctx, j + 1, pl)
        return
      end
    end
  end
end)

-- adjetivo depois de verbo de ligação: "os mobs estão muito intenso" -> "intensos", "a guilda é bom" -> "boa"
rule("predicativo", function(ctx)
  for j = 1, #ctx.words do
    local v = ctx.words[j]
    local plural = PLURAL_VERB[v.l] or (v.l == "tão" and j > 1 and PLURAL_PRON[ctx.words[j - 1].l])
    if plural or SING_VERB[v.l] then
      local k = j + 1
      local a = nextW(ctx, j)
      if a and INTENS[a.l] then a = nextW(ctx, k); k = k + 1 end
      local row = a and not NOT_ADJ[a.l] and adjRow(a.l)
      if row then
        -- gênero do sujeito: o substantivo ou pronome mais perto antes do verbo, na mesma oração
        local g
        local s = j - 1
        while s >= 1 do
          local sw = ctx.words[s]
          if sw.l == "gente" then g = false break end              -- "a gente tá bom"
          local sg = usableNoun(sw.l)
          -- "a armadura do guerreiro": o sujeito é "armadura", não o complemento com "de"
          local p1, p2 = ctx.words[s - 1], ctx.words[s - 2]
          local deCompl = (p1 and OF[p1.l]) or (p1 and DET[p1.l] and p2 and p2.l == "de")
          if sg and not deCompl then g = sg break end
          if plural and SING_PRON[sw.l] then g = false break end
          if FEM_PRON[sw.l] then g = "f" break end
          if MASC_PRON[sw.l] then g = "m" break end
          if sw.cb then break end
          s = s - 1
        end
        if g == nil then                             -- sem sujeito conhecido: só o número
          for i, f in ipairs(row) do if f == a.l then g = (i % 2 == 0) and "f" or "m" end end
        end
        if g then
          local want = row[index(g, plural and "pl" or "sg")]
          if want and want ~= a.l then setW(ctx, k, want); return end
        end
      end
    end
  end
end)

R.RULES = RULES

---------------------------------------------------------------------------------------------------
-- Aplicar
---------------------------------------------------------------------------------------------------
local MAX_STEPS = 30

function R.Apply(s, Dict, Utf8)
  if type(s) ~= "string" or s == "" or type(Dict) ~= "table" then return s, {} end
  D, U = Dict, Utf8
  local applied, steps = {}, 0
  for _, r in ipairs(RULES) do
    local again = true
    while again and steps < MAX_STEPS do
      again = false
      local ctx = parse(s, Utf8)
      r.fn(ctx)
      if ctx.dirty then
        local s2 = render(ctx)
        if s2 ~= s then
          s = s2
          steps = steps + 1
          if applied[#applied] ~= r.name then applied[#applied + 1] = r.name end
          again = true
        end
      end
    end
  end
  return s, applied
end

return R
