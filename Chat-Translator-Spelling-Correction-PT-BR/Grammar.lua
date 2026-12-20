-- Chat-Translator-Spelling-Correction-PT-BR - Grammar.lua
-- Regras de gramática para o inglês que sai do português (pt -> en). O Chat-Translator traduz palavra por palavra
-- e chama, no fim, o gancho D.Reorder do pacote com cada pedaço traduzido E a palavra portuguesa de onde ele veio
-- (items[k] = { text, k = "w"/"u"/"s"/..., src, norm, tier, n }). Este arquivo acrescenta regras a esse gancho
-- (Core.lua envolve D.Reorder; a regra original do pacote roda antes) e um acabamento no texto final.
-- Regras, na ordem em que rodam, cada uma dentro de um trecho de palavras separadas só por espaço:
--   1. futuro       "ela vai curar"  she go heal   -> she will heal;  "nós vamos fazer" we let's do -> we will do
--                   "vamos expulsar" let's go kick -> let's kick
--   2. pronome      "te expulsar"    you kick      -> kick you;       "me convidar" me invite -> invite me
--   3. negação      "não sabem"      no know       -> don't know;     "não vi" no saw -> didn't see
--   4. concordância "a gente faz"    we does       -> we do;          "a gente não tem" we there's no -> we don't have
--   5. objeto       "curar a gente"  heal we       -> heal us
--   6. infinitivo   "quero ir"       want go       -> want to go;     "sem precisar" without need -> without needing
--                   "esqueci de pegar" forgot of get -> forgot to get; "não sei fazer" know do -> know how to do
--   7. movimento    "foram pra"      were for      -> went to;        "tô indo pra" on my way for -> on my way to
local _, ns = ...
local Grammar = {}
ns.Grammar = Grammar

local find, sub, gsub, lower, match, gmatch = string.find, string.sub, string.gsub, string.lower, string.match, string.gmatch

local function set(list)
  local t = {}
  for w in gmatch(list, "%S+") do t[w] = true end
  return t
end

---------------------------------------------------------------------------------------------------
-- É verbo? (palavra portuguesa normalizada)
---------------------------------------------------------------------------------------------------

-- formas que não seguem a terminação, ou que a terminação não acha
local FINITE = set([[
posso pode podem podemos pude pôde sou é eh são somos era eram foi fui foram fomos estou tô to ta tá está esta
estão estao estamos tava tavam vou vai vamos vão vao tenho tem têm temos tive teve tiveram faço faz fazem fazemos
fiz fez fizeram sei sabe sabem soube vi viu vimos vejo vê ve dou dá dei deu deram digo diz disse disseram venho vem
vêm vim veio vieram ponho pôs trago trouxe consigo conseguiu consegui caí cai caiu morri morreu li leu odeio gosto
preciso precisa precisam precisamos quero quer querem queremos quis acho achei sai saio saiu saí
]])

-- parecem verbo pela terminação, mas no chat quase nunca são
local NOT_VERB = set([[
como para pra pro nada entre sobre casa cara fora cada toda todo junto logo bem mal so só assim ainda depois antes
mas mais menos quanto quando onde porque pq que se me te nos de do da dos das no na em um uma o a os as e ou ja já
sem com por pelo pela pelos pelas até ate desde contra sob após apos perto longe atrás atras
tank heal healer dps boss key raid grupo missão missao hora horas obrigado obrigada valeu vlw blz beleza boa bom
mano cara galera gente pessoal alguém alguem ninguém ninguem tudo isso isto aquilo aqui ali lá la sim não nao
]])

-- formas irregulares -> infinitivo (a terminação erraria: "vem" pareceria "ver")
local IRREGULAR = {}
for lemma, forms in pairs({
  ir = "vou vai vamos vão vao fui foi foram fomos indo ia iam",
  vir = "venho vem vêm vim veio vieram vindo",
  estar = "estou tô to ta tá está esta estão estao estamos tava tavam",
  ser = "sou é eh são somos era eram",
  ter = "tenho tem têm temos tive teve tiveram tinha",
  poder = "posso pode podem podemos pude pôde",
  saber = "sei sabe sabem soube",
  ver = "vejo vê ve vi viu vimos",
  fazer = "faço faz fazem fazemos fiz fez fizeram",
  dar = "dou dá dei deu deram",
  dizer = "digo diz disse disseram",
  trazer = "trago trouxe", ["pôr"] = "ponho pôs", cair = "caí cai caiu", sair = "sai saio saiu saí",
  querer = "quero quer querem queremos quis", conseguir = "consigo consegue conseguiu consegui",
}) do
  for f in gmatch(forms, "%S+") do IRREGULAR[f] = lemma end
end

-- verbo de movimento: "pra/para" depois dele é "to"
local MOTION = set("ir vir voltar chegar correr voar levar mandar convidar chamar subir descer viajar teleportar")

-- terminações verbais -> terminação do infinitivo (a mesma ideia do Morph.lua do pacote ptBR)
local ENDINGS = {
  { "ávamos", "ar" }, { "avamos", "ar" }, { "aremos", "ar" }, { "aram", "ar" }, { "ando", "ar" }, { "amos", "ar" },
  { "avam", "ar" }, { "ava", "ar" }, { "ado", "ar" }, { "ada", "ar" }, { "ou", "ar" }, { "ei", "ar" },
  { "am", "ar" }, { "emos", "er" }, { "endo", "er" }, { "eram", "er ir" }, { "indo", "ir" }, { "imos", "ir" },
  { "iam", "er ir" }, { "ido", "er ir" }, { "ia", "er ir" }, { "eu", "er" }, { "iu", "ir" }, { "em", "er ir" },
  { "i", "er ir" }, { "a", "ar" }, { "o", "ar er ir" }, { "e", "er ir ar" },
}

local verbLemmas = setmetatable({}, { __mode = "k" })

-- infinitivos com muitas conjugações no dicionário (nomes como "lugar" têm só o plural)
local function verbSet(D)
  local v = verbLemmas[D]
  if not v then
    local count = {}
    for _, lemma in pairs(D.forms) do
      if type(lemma) == "string" and find(lemma, "[aeiô]r$") then count[lemma] = (count[lemma] or 0) + 1 end
    end
    v = {}
    for lemma, c in pairs(count) do if c >= 6 then v[lemma] = true end end
    verbLemmas[D] = v
  end
  return v
end

local function isInfinitiveWord(D, w, Utf8)
  if NOT_VERB[w] or not find(w, "[aeiô]r$") then return false end
  if verbSet(D)[w] then return true end
  -- gíria do jogo terminada em -ar ("upar", "wipar"), mas não um nome ("Orgrimmar" -> "Orgrimmar")
  local g = D.slang[w]
  if type(g) == "string" and not find(g, "^%u") then return true end
  local f = D.folded and D.folded[Utf8.StripAccents(w)]
  return f ~= nil and verbSet(D)[f] == true
end

-- o infinitivo de uma forma conjugada, ou nil
local function lemmaOf(D, w, Utf8)
  if NOT_VERB[w] then return nil end
  if IRREGULAR[w] then return IRREGULAR[w] end
  if isInfinitiveWord(D, w, Utf8) then return w end
  local l = D.forms[w]
  if l and verbSet(D)[l] then return l end
  for _, e in ipairs(ENDINGS) do
    local ending = e[1]
    if #w > #ending and sub(w, -#ending) == ending then
      local stem = sub(w, 1, #w - #ending)
      for inf in gmatch(e[2], "%a+") do
        local c = stem .. inf
        if verbSet(D)[c] or isInfinitiveWord(D, c, Utf8) then return c end
        local f = D.folded and D.folded[Utf8.StripAccents(c)]
        if f and verbSet(D)[f] then return f end
        if find(stem, "c$") and inf == "ar" then              -- comecei -> começar
          local f2 = D.folded and D.folded[Utf8.StripAccents(sub(stem, 1, -2) .. "car")]
          if f2 and verbSet(D)[f2] then return f2 end
        end
      end
    end
  end
  return nil
end

local function isVerbWord(D, w, Utf8)
  if NOT_VERB[w] then return false end
  if FINITE[w] then return true end
  -- uma palavra que o dicionário tem como verbete (nome, adjetivo) só conta se for gíria ("gosto" = I like)
  if D.lemmas[w] and not D.slang[w] and not isInfinitiveWord(D, w, Utf8) then return false end
  return lemmaOf(D, w, Utf8) ~= nil
end

Grammar.IsVerb = isVerbWord
Grammar.LemmaOf = lemmaOf

---------------------------------------------------------------------------------------------------
-- Inglês
---------------------------------------------------------------------------------------------------
local function englishKnows(D, w) return D.enRu[w] ~= nil or D.enSlang[w] ~= nil end

local GERUND_DOUBLE = set([[get put sit cut hit run win set let stop plan shop chat drop swim begin forget quit grab
rob jog dig stab admit regret prefer skip slip trip wrap nod pat pop rub tap spam]])

local function gerund(w)
  local l = lower(w)
  if l == "be" or l == "see" or l == "flee" or l == "agree" then return w .. "ing" end
  if find(l, "ie$") then return sub(w, 1, -3) .. "ying" end
  if GERUND_DOUBLE[l] then return w .. sub(w, -1) .. "ing" end
  if find(l, "[^aeiouy]e$") then return sub(w, 1, -2) .. "ing" end
  if find(l, "ing$") then return w end
  return w .. "ing"
end
Grammar.Gerund = gerund

-- forma base de um verbo inglês: "knows" -> "know", "saw" -> "see", "wanted" -> "want"
local function base(D, w, Engine)
  local l = lower(w)
  local irr = Engine.EN_IRREGULAR and Engine.EN_IRREGULAR[l]
  if irr then return irr, "past" end
  local IRR = { does = "do", has = "have", is = "be", was = "be", were = "be", goes = "go", did = "do", had = "have" }
  if IRR[l] then return IRR[l], (l == "did" or l == "had" or l == "was" or l == "were") and "past" or "s" end
  if find(l, "ied$") and englishKnows(D, sub(l, 1, -4) .. "y") then return sub(l, 1, -4) .. "y", "past" end
  if find(l, "ed$") then
    for _, c in ipairs({ sub(l, 1, -3), sub(l, 1, -2), sub(l, 1, -4) }) do
      if #c >= 2 and englishKnows(D, c) then return c, "past" end
    end
  end
  if find(l, "ies$") and englishKnows(D, sub(l, 1, -4) .. "y") then return sub(l, 1, -4) .. "y", "s" end
  if find(l, "es$") and englishKnows(D, sub(l, 1, -3)) then return sub(l, 1, -3), "s" end
  if find(l, "[^s]s$") and englishKnows(D, sub(l, 1, -2)) then return sub(l, 1, -2), "s" end
  return l, "base"
end

-- passado de um verbo inglês: o inverso da tabela de irregulares do motor, senão +ed
local PAST_OF
local function past(D, w)
  if not PAST_OF then
    PAST_OF = {}
    local CT = ChatTranslator
    for form, b in pairs(CT.Engine.EN_IRREGULAR or {}) do
      -- a primeira forma em ordem alfabética, para ser estável; "forgot" antes de "forgotten"
      if not PAST_OF[b] or #form < #PAST_OF[b] then PAST_OF[b] = form end
    end
    PAST_OF.go = "went"; PAST_OF.leave = "left"; PAST_OF.die = "died"; PAST_OF.run = "ran"; PAST_OF["do"] = "did"
    PAST_OF.have = "had"; PAST_OF.get = "got"; PAST_OF.put = "put"; PAST_OF.cut = "cut"; PAST_OF.hit = "hit"
  end
  if PAST_OF[w] then return PAST_OF[w] end
  if find(w, "e$") then return w .. "d" end
  if find(w, "[^aeiou]y$") then return sub(w, 1, -2) .. "ied" end
  if GERUND_DOUBLE[w] then return w .. sub(w, -1) .. "ed" end
  return w .. "ed"
end
Grammar.Past = past

local SUBJECT = { i = "1", you = "2", we = "p", they = "p", ["you all"] = "p", he = "3", she = "3", it = "3" }
local NEG_AUX = { can = "can't", could = "couldn't", will = "won't", would = "wouldn't", should = "shouldn't",
                  is = "isn't", are = "aren't", was = "wasn't", were = "weren't", must = "mustn't",
                  ["i'll"] = "I won't", ["i'm"] = "I'm not", ["it's"] = "it isn't", ["let's"] = "let's not" }
-- depois destas palavras o infinitivo inglês vem sem "to"
local NO_TO = set([[can could will would should must may might let's let lets i'll you'll we'll he'll she'll they'll
i'd can't won't don't didn't doesn't couldn't to help make go come gonna wanna gotta please pls i you we they he she
it]])
local HOW_TO = set("know knows knew learn learned teach taught")
local GERUND_AFTER = set("stop stopped quit finish finished keep kept enjoy avoid before after")

---------------------------------------------------------------------------------------------------
-- As regras
---------------------------------------------------------------------------------------------------
local function lastWord(s) return lower(match(s, "([%a']+)%s*$") or "") end
local function firstWord(s) return match(s, "^%s*([%a']+)") end

-- Apply(items, D, CT): muda os textos dos itens no lugar.
function Grammar.Apply(items, D, CT)
  local Utf8, Engine = CT.Utf8, CT.Engine
  for _, runIdx in ipairs(Engine.Runs(items)) do
    -- o trecho como lista de itens de palavra
    local R = {}
    for _, k in ipairs(runIdx) do R[#R + 1] = items[k] end
    local function srcOf(it) return it and it.src and Utf8.Normalize(it.src, "pt") or "" end
    local function firstSrc(it) return match(srcOf(it), "^(%S+)") or "" end
    local function lastSrc(it) return match(srcOf(it), "(%S+)$") or "" end
    local CLITICS = { te = true, me = true, nos = true, lhe = true, lhes = true, vos = true }
    -- o item é (ou começa com) um verbo: "sabem", "sei fazer"
    local function verb(it) return it and it.k == "w" and isVerbWord(D, firstSrc(it), Utf8) end
    -- o item termina com um verbo: "eu quero", "não sei"
    local function verbEnd(it) return it and it.k == "w" and isVerbWord(D, lastSrc(it), Utf8) end
    -- o item é um infinitivo, ou começa com um ("ir na" -> "go to the"; "me ajudar" -> "help me")
    local function inf(it)
      if not (it and it.k == "w") then return false end
      local w1, w2 = match(srcOf(it), "^(%S+)%s*(%S*)")
      if isInfinitiveWord(D, w1 or "", Utf8) then return true end
      return CLITICS[w1 or ""] and w2 ~= "" and isInfinitiveWord(D, w2, Utf8)
    end
    local function subj(it) return it and SUBJECT[lower(it.text)] end
    local function drop(j)                         -- tira a palavra j e o espaço antes dela
      local k = runIdx[j]
      items[k].text = ""
      if j > 1 then items[k - 1].text = "" elseif items[k + 1] then items[k + 1].text = "" end
    end

    -- 2. pronome oblíquo antes do verbo vai para depois: "te expulsar" -> "kick you"
    local CLITIC = { te = "you", me = "me", nos = "us", lhe = "him", lhes = "them", vos = "you" }
    for j = 1, #R - 1 do
      local c = CLITIC[srcOf(R[j])]
      if c and (R[j].n or 1) == 1 and verb(R[j + 1]) and (R[j + 1].n or 1) == 1 then
        -- os itens trocam de lugar (o verbo leva consigo a palavra portuguesa, para as regras seguintes)
        local capital = Utf8.IsUpperFirst(R[j].text)
        R[j].text = c
        if capital then R[j + 1].text = Utf8.UpperFirstAscii(R[j + 1].text) end
        R[j], R[j + 1] = R[j + 1], R[j]
        items[runIdx[j]], items[runIdx[j + 1]] = R[j], R[j + 1]
      end
    end

    -- 1. futuro: "vai/vamos/vão + infinitivo", também numa expressão ("vamos fazer" -> "let's do")
    local GO = { vai = true, vamos = true, ["vão"] = true, vao = true }
    for j = 1, #R do
      local s = firstSrc(R[j])
      local whole = srcOf(R[j]) == s
      if GO[s] and ((whole and inf(R[j + 1])) or (not whole and isInfinitiveWord(D, match(srcOf(R[j]), "^%S+%s+(%S+)") or "", Utf8))) then
        local hasSubject = j > 1 and (subj(R[j - 1]) or srcOf(R[j - 1]) == "a gente")
        if hasSubject then
          if whole then R[j].text = "will"
          else
            local t = gsub(R[j].text, "^[Ll]et's go ", "will ")
            if t == R[j].text then t = gsub(R[j].text, "^[Ll]et's ", "will ") end
            if t == R[j].text then t = gsub(R[j].text, "^[Gg]o ", "will ") end
            R[j].text = t
          end
        elseif whole and s == "vamos" then
          R[j].text = Utf8.IsUpperFirst(R[j].text) and "Let's" or "let's"
        end
      end
    end

    -- 3. negação: "não + verbo"
    for j = #R - 1, 1, -1 do
      local s = srcOf(R[j])
      local isNot = (s == "não" or s == "nao" or s == "n" or s == "naum") and (R[j].n or 1) == 1
      if isNot and inf(R[j + 1]) and j > 1 and verbEnd(R[j - 1]) then
        -- "tenta não morrer" -> "try not to die"
        local before = lastWord(R[j - 1].text)
        R[j + 1].text = (NO_TO[before] and "not " or "not to ") .. R[j + 1].text
        R[j + 1].negInf = true
        drop(j)
        table.remove(R, j); table.remove(runIdx, j)
      elseif isNot and verb(R[j + 1]) then
        local g = R[j + 1].text
        local pron, rest = match(g, "^(%a+) (.+)$")
        if not (pron and SUBJECT[lower(pron)] and lower(pron) ~= "it") then pron, rest = nil, g end
        local w1, tail = match(rest, "^([%a']+)(.*)$")
        local neg
        if w1 then
          local l1 = lower(w1)
          if l1 == "can" and lower(tail) == " i" then
            neg = "I can't"; tail = ""
          elseif NEG_AUX[l1] then
            neg = NEG_AUX[l1]
          elseif l1 == "there's" and find(lower(tail), "^ no") then
            local who = j > 1 and subj(R[j - 1])
            if who then
              neg = who == "3" and "doesn't have" or "don't have"
              tail = gsub(tail, "^ no", "")
            end
          else
            local b, kind = base(D, w1, Engine)
            local who = j > 1 and subj(R[j - 1])
            if kind == "past" then neg = "didn't " .. b
            elseif kind == "s" or who == "3" then neg = "doesn't " .. b
            else neg = "don't " .. b end
            if who and who ~= "3" and kind == "s" then neg = "don't " .. b end
          end
        end
        if neg then
          -- "nós não temos" -> "we" + "we don't have": o pronome já está antes
          if pron and j > 1 and lower(R[j - 1].text) == lower(pron) then pron = nil end
          if pron then neg = pron .. " " .. neg end
          if Utf8.IsUpperFirst(R[j].text) then neg = Utf8.UpperFirstAscii(neg) end
          R[j + 1].text = neg .. tail
          drop(j)
          table.remove(R, j); table.remove(runIdx, j)
        end
      end
    end

    -- 4. concordância depois de I / you / we / they: "we does" -> "we do"
    for j = 2, #R do
      local who = subj(R[j - 1])
      if who and find(lower(R[j].text), "^there's no") then
        R[j].text = (who == "3" and "doesn't have" or "don't have") .. sub(R[j].text, 11)
      elseif who and who ~= "3" and verb(R[j]) then
        local w1, tail = match(R[j].text, "^([%a']+)(.*)$")
        if w1 then
          local l1 = lower(w1)
          if l1 == "is" then R[j].text = (who == "1" and "am" or "are") .. tail
          elseif l1 == "was" and who ~= "1" then R[j].text = "were" .. tail
          elseif l1 == "there's" and find(lower(tail), "^ no") then R[j].text = "don't have" .. gsub(tail, "^ no", "")
          else
            local b, kind = base(D, w1, Engine)
            if kind == "s" then R[j].text = b .. tail end
          end
        end
      end
    end

    -- 5. "a gente" depois de verbo é objeto: "heal we" -> "heal us"
    for j = 2, #R do
      if srcOf(R[j]) == "a gente" and verbEnd(R[j - 1]) then R[j].text = "us" end
    end

    -- 6. infinitivo depois de outro verbo, de "de/a" ou de "sem/por"
    for j = 2, #R do
      if inf(R[j]) and not R[j].negInf then
        local p = R[j - 1]
        local ps = srcOf(p)
        local pl = lastWord(p.text)
        local w1 = firstWord(R[j].text)
        if (ps == "de" or ps == "a") and j > 2 and verbEnd(R[j - 2]) then
          local ppl = lastWord(R[j - 2].text)
          if GERUND_AFTER[ppl] then
            p.text = ""; items[runIdx[j - 1] - 1].text = ""
            if w1 then R[j].text = gsub(R[j].text, "^" .. w1, gerund(w1), 1) end
          else
            p.text = HOW_TO[ppl] and "how to" or "to"
          end
        elseif (ps == "sem" or ps == "por" or GERUND_AFTER[pl]) and not verbEnd(p) and w1 then
          R[j].text = gsub(R[j].text, "^" .. w1, gerund(w1), 1)
        elseif verbEnd(p) and not NO_TO[pl] and not find(lower(R[j].text), "^to ") and pl ~= "" then
          R[j].text = (HOW_TO[pl] and "how to " or "to ") .. R[j].text
        end
      end
    end

    -- 8. pretérito: uma forma no passado ("esqueceu", "saíram") cujo inglês veio no presente ("forget")
    for j = 1, #R do
      local it = R[j]
      local w = srcOf(it)
      if it.k == "w" and (it.n or 1) == 1 and (find(w, "[oei]u$") or find(w, "[aei]ram$")) and not IRREGULAR[w]
         and lemmaOf(D, w, Utf8) then
        local g = it.text
        if find(g, "^%l+$") and englishKnows(D, g) then
          local b, kind = base(D, g, Engine)
          if kind == "base" and b == g then it.text = past(D, g) end
        end
      end
    end

    -- 7. "pra/para" depois de verbo de movimento é "to"; "foram/fui pra" é "went to"
    local WENT = { foram = "went", fui = "I went", foi = "went", fomos = "we went" }
    for j = 1, #R - 1 do
      local ps, ns_ = lastSrc(R[j]), srcOf(R[j + 1])
      local isPra = (ns_ == "pra" or ns_ == "para" or ns_ == "pro" or ns_ == "pros")
      if isPra then
        local l = lemmaOf(D, ps, Utf8) or ps
        if WENT[ps] then
          R[j].text = (j > 1 and subj(R[j - 1]) and "went") or WENT[ps]
        end
        if MOTION[l] or WENT[ps] or lastWord(R[j].text) == "way" then
          R[j + 1].text = (ns_ == "pro" or ns_ == "pros") and "to the" or "to"
        end
      end
    end
  end
end

---------------------------------------------------------------------------------------------------
-- Acabamento no texto final (inglês)
---------------------------------------------------------------------------------------------------
local ROLES = set("tank healer heal dps support melee ranged caster")

function Grammar.PostFix(s)
  if type(s) ~= "string" or s == "" then return s end
  s = gsub(s, "%f[%a](behind) of%f[%A]", "%1")
  s = gsub(s, "%f[%a](before) of%f[%A]", "%1")
  s = gsub(s, "%f[%a](after) of%f[%A]", "%1")
  s = gsub(s, "%f[%a](near) of%f[%A]", "%1")
  s = gsub(s, "%f[%a]far of%f[%A]", "far from")
  s = gsub(s, "%f[%a](join) in the%f[%A]", "%1 the")
  s = gsub(s, "%f[%a](kicked) of the%f[%A]", "%1 from the")
  s = gsub(s, "%f[%a](left) of the%f[%A]", "%1 the")
  -- dupla negação do português: "sem falar nada" -> "without talking anything"; "didn't see nothing" -> "anything"
  s = gsub(s, "%f[%a](without %a+) nothing%f[%A]", "%1 anything")
  s = gsub(s, "(n't %a+) nothing%f[%A]", "%1 anything")
  s = gsub(s, "(n't %a+) nobody%f[%A]", "%1 anybody")
  s = gsub(s, "(n't %a+) no one%f[%A]", "%1 anyone")
  -- pronome depois de preposição: "for he" -> "for him"
  for pron, obj in pairs({ he = "him", she = "her", they = "them", we = "us" }) do
    for _, prep in ipairs({ "for", "to", "with", "from", "about", "of" }) do
      s = gsub(s, "%f[%a](" .. prep .. ") " .. pron .. "%f[%A]", "%1 " .. obj)
    end
  end
  s = gsub(s, "%f[%a](play[%a]*) of (%a+)", function(v, r) if ROLES[lower(r)] then return v .. " as " .. r end end)
  s = gsub(s, "  +", " ")
  s = gsub(s, "^ +", "")
  s = gsub(s, " +([,%.!%?])", "%1")
  return s
end
