-- Chat-Translator-Spelling-Correction-PT-BR - Core.lua
-- Liga o corretor ao Chat-Translator SEM alterar nenhum arquivo dele: envolve ChatTranslator.Engine.Translate
-- (todos os módulos do Chat-Translator chamam a tradução por esse campo).
--
-- Português -> inglês (o que você digita, e as linhas de outros brasileiros para quem lê em inglês):
--   1. Data/Corrections.lua e o contexto ("agente" -> "a gente") são aplicados na linha inteira;
--   2. a linha é traduzida; as palavras que o dicionário não reconheceu passam pelo Spell.lua;
--   3. se alguma foi corrigida, a linha corrigida é traduzida de novo.
-- Inglês -> português (o que você lê): as siglas do Data/Siglas.lua entram no dicionário do pacote
-- ChatTranslator_ptBR quando ele é carregado.
local ADDON, ns = ...
local CT = ChatTranslator
if not (CT and CT.Engine and CT.Engine.Translate and CT.Utf8 and CT.Data) then return end
if CT.Engine.SpellPTInstalled then return end
CT.Engine.SpellPTInstalled = true

local Engine, Utf8, Data, Spell = CT.Engine, CT.Utf8, CT.Data, ns.Spell
local find, gsub, upper = string.find, string.gsub, string.upper

local DEFAULTS = { enabled = true, siglas = true, revisao = true, verbose = false }

local function DB()
  if type(ChatTranslatorSpellPTDB) ~= "table" then ChatTranslatorSpellPTDB = {} end
  local db = ChatTranslatorSpellPTDB
  for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
  return db
end
ns.DB = DB

local function Print(msg)
  local frame = rawget(_G, "DEFAULT_CHAT_FRAME")
  local text = "|cff33ccffCorretor PT-BR:|r " .. msg
  if frame and frame.AddMessage then frame:AddMessage(text) else print(text) end
end

---------------------------------------------------------------------------------------------------
-- Dicionário inglês -> português: aplicar e desfazer
---------------------------------------------------------------------------------------------------
local applied = setmetatable({}, { __mode = "k" })   -- D -> { enSlang = {chave = valor original}, ... }
local NONE = {}                                       -- marca "a chave não existia"

local function set(D, tbl, k, v, saved)
  if saved[k] == nil then
    local old = D[tbl][k]
    saved[k] = (old == nil) and NONE or old
  end
  D[tbl][k] = v
end

local function restore(D, tbl, k, saved)
  local old = saved[k]
  if old == nil then return end
  if old == NONE then D[tbl][k] = nil else D[tbl][k] = old end
  saved[k] = nil
end

-- O gancho de reordenação do pacote ganha as regras de gramática pt -> en (Grammar.lua). A regra do próprio pacote
-- roda antes; um erro nas regras novas nunca desliga a do pacote (o motor desliga o gancho inteiro se ele falhar).
local function wrapReorder(D)
  if D.SpellPTReorder then return end
  D.SpellPTReorder = true
  local orig = D.Reorder
  D.Reorder = function(items, D2, toEn)
    if type(orig) == "function" then
      local res = orig(items, D2, toEn)
      if type(res) == "table" then items = res end
    end
    if toEn and DB().enabled and ns.Grammar then
      local ok, err = pcall(ns.Grammar.Apply, items, D2, CT)
      if not ok then ns.lastError = "Grammar: " .. tostring(err) end
    end
    return items
  end
end

function ns.ApplyPack(D)
  if type(D) ~= "table" or type(D.enSlang) ~= "table" or type(D.enPhrases) ~= "table" then return end
  local st = applied[D]
  if not st then st = { enSlang = {}, enPhrases = {}, slang = {}, phrases = {} }; applied[D] = st end
  local db = DB()
  wrapReorder(D)
  for k, v in pairs(ns.PT_SLANG or {}) do
    if db.enabled then set(D, "slang", k, v, st.slang) else restore(D, "slang", k, st.slang) end
  end
  for k, v in pairs(ns.PT_PHRASES or {}) do
    if db.enabled then set(D, "phrases", k, v, st.phrases) else restore(D, "phrases", k, st.phrases) end
  end
  for k, v in pairs(ns.EN_ADD) do
    if db.enabled then set(D, "enSlang", k, v, st.enSlang) else restore(D, "enSlang", k, st.enSlang) end
  end
  for k, v in pairs(ns.EN_PHRASES) do
    if db.enabled then set(D, "enPhrases", k, v, st.enPhrases) else restore(D, "enPhrases", k, st.enPhrases) end
  end
  for k, v in pairs(ns.EN_EXPLAIN) do
    if db.enabled and db.siglas then
      set(D, "enSlang", k, v, st.enSlang)
    elseif not ns.EN_ADD[k] or not db.enabled then
      restore(D, "enSlang", k, st.enSlang)
    end
  end
  st.on = db.enabled
  st.siglas = db.siglas
end

local function ensurePack()
  if not Data.IsComplete("pt") then return nil end
  local D = Data.Get("pt")
  local st = applied[D]
  local db = DB()
  if not st or st.on ~= db.enabled or st.siglas ~= db.siglas then ns.ApplyPack(D) end
  return D
end

---------------------------------------------------------------------------------------------------
-- Português -> inglês
---------------------------------------------------------------------------------------------------

-- A correção com a caixa da palavra digitada: "KERO" -> "QUERO", "Kero" -> "Quero".
local function keepCase(typed, rep)
  if #typed > 1 and not find(typed, "%l") and find(typed, "%u") then return upper(rep) end
  if Utf8.IsUpperFirst(typed) then return Utf8.UpperFirst(rep) end
  return rep
end

local cache, cacheSize = {}, 0
local function correctWord(w, D)
  local c = cache[w]
  if c == nil then
    local fix, how = Spell.Correct(w, D, Utf8)
    c = fix and { fix, how } or false
    if cacheSize > 3000 then cache, cacheSize = {}, 0 end
    cache[w] = c
    cacheSize = cacheSize + 1
  end
  if c then return c[1], c[2] end
  return nil
end

-- Uma palavra que o corretor automático pode mexer: não é inglês, não é nome de jogador, não é sigla em
-- maiúsculas e não é um nome próprio no meio da frase.
local function eligible(tok, w, D, isFirst)
  if D.enSlang[w] or D.enRu[w] then return false end
  if Engine.names and Engine.names[w] then return false end
  if #tok.text >= 2 and not find(tok.text, "%l") then return false end
  if not isFirst and Utf8.IsUpperFirst(tok.text) then return false end
  return true
end

local function join(tokens)
  local t = {}
  for i = 1, #tokens do t[i] = tokens[i].text end
  return table.concat(t)
end

-- Devolve tradução, stats. stats.spell = { {de, para, como}, ... } com as correções feitas.
local function ptToEn(orig, text, D)
  local tokens = Engine.Tokenize(text, false, true)
  local fixes = {}
  local prev, changed = nil, false
  for i = 1, #tokens do
    local tok = tokens[i]
    if tok.kind == "word" and tok.script == "latin" then
      local w = Utf8.Normalize(tok.text, "pt")
      local rep = ns.CORRECTIONS[w]
      local ctx = not rep and ns.CONTEXT[w]
      if ctx and not (prev and ctx.unlessPrev[prev]) then rep = ctx.to end
      if rep then
        fixes[#fixes + 1] = { tok.text, rep, "lista" }
        tok.text = keepCase(tok.text, rep)
        changed = true
      end
      prev = w
    elseif not (tok.kind == "sep" and not find(tok.text, "[^ ]")) then
      prev = nil                                    -- pontuação, número, link: o contexto recomeça
    end
  end
  local fixed = changed and join(tokens) or text
  local out, stats = orig(fixed, "pt", "en")
  if #stats.unknownList > 0 then
    local unknown = {}
    for _, u in ipairs(stats.unknownList) do unknown[u] = true end
    local tokens2 = changed and Engine.Tokenize(fixed, false, true) or tokens
    local any, firstSeen = false, false
    for i = 1, #tokens2 do
      local tok = tokens2[i]
      if tok.kind == "word" and tok.script == "latin" then
        local isFirst = not firstSeen
        firstSeen = true
        if unknown[tok.text] then
          local w = Utf8.Normalize(tok.text, "pt")
          if eligible(tok, w, D, isFirst) then
            local fix, how = correctWord(w, D)
            if fix then
              fixes[#fixes + 1] = { tok.text, fix, how }
              tok.text = keepCase(tok.text, fix)
              any = true
            end
          end
        end
      end
    end
    if any then
      fixed = join(tokens2)
      out, stats = orig(fixed, "pt", "en")
    end
  end
  if ns.Grammar then out = ns.Grammar.PostFix(out) end
  stats.spell = fixes
  stats.corrected = fixed
  stats.changed = out ~= text
  return out, stats
end
ns.PtToEn = ptToEn

---------------------------------------------------------------------------------------------------
-- Inglês -> português: "m+" vira a palavra "mplus" (o tokenizador separa "m" do "+")
---------------------------------------------------------------------------------------------------
local function mplus(text)
  if not find(text, "[mM]%+") then return text end
  return (gsub(text, "%f[%w][mM]%+(%d?)", function(d)
    if d ~= "" then return "mplus " .. d end
    return "mplus"
  end))
end
ns.MPlus = mplus

---------------------------------------------------------------------------------------------------
-- O envoltório
---------------------------------------------------------------------------------------------------
local origTranslate = Engine.Translate
ns.OrigTranslate = origTranslate

function Engine.Translate(text, fromLang, toLang)
  if type(text) ~= "string" or text == "" then return origTranslate(text, fromLang, toLang) end
  local ok, out, stats = pcall(function()
    local D = ensurePack()
    if not D or not DB().enabled then return origTranslate(text, fromLang, toLang) end
    if fromLang == "pt" and toLang == "en" then return ptToEn(origTranslate, text, D) end
    if fromLang == "en" and toLang == "pt" then
      local o, s = origTranslate(mplus(text), fromLang, toLang)
      if ns.Revisao and DB().revisao then
        local r, used = ns.Revisao.Apply(o, D, Utf8)
        if r ~= o then s.revisao, s.beforeRevisao, o = used, o, r end
      end
      s.changed = o ~= text
      return o, s
    end
    return origTranslate(text, fromLang, toLang)
  end)
  if ok then return out, stats end
  -- um erro aqui nunca pode quebrar o chat: desliga o corretor nesta sessão e traduz como antes
  DB().enabled = false
  ns.lastError = tostring(out)
  Print("erro, corretor desligado nesta sessão: " .. ns.lastError)
  return origTranslate(text, fromLang, toLang)
end

---------------------------------------------------------------------------------------------------
-- Eventos e comando /ctpt
---------------------------------------------------------------------------------------------------
local CreateFrame = rawget(_G, "CreateFrame")
if CreateFrame then
  local f = CreateFrame("Frame")
  f:RegisterEvent("ADDON_LOADED")
  f:SetScript("OnEvent", function(_, _, name)
    if name == ADDON then DB() end
    if name == ADDON or name == "ChatTranslator_ptBR" then ensurePack() end
  end)
end

local function onOff(v) return v and "|cff00ff00ligado|r" or "|cffff4444desligado|r" end

local function Slash(msg)
  msg = gsub(msg or "", "^%s+", "")
  local cmd, rest = string.match(msg, "^(%S*)%s*(.-)$")
  cmd = string.lower(cmd or "")
  local db = DB()
  if cmd == "on" or cmd == "off" then
    db.enabled = (cmd == "on")
    ensurePack()
    Print("corretor " .. onOff(db.enabled))
  elseif cmd == "siglas" then
    db.siglas = not db.siglas
    ensurePack()
    Print("explicar siglas " .. onOff(db.siglas))
  elseif cmd == "revisao" or cmd == "revisão" then
    db.revisao = not db.revisao
    Print("revisar o português traduzido do inglês " .. onOff(db.revisao))
  elseif cmd == "en" then
    if rest == "" then Print("use: /ctpt en <frase em inglês>") return end
    if not Data.Ensure("pt") then Print("o pacote ChatTranslator_ptBR não está carregado.") return end
    local out, st = Engine.Translate(rest, "en", "pt")
    if st.beforeRevisao then Print("antes: " .. st.beforeRevisao .. " (" .. table.concat(st.revisao, ", ") .. ")") end
    Print("português: " .. out)
  elseif cmd == "teste" or cmd == "test" then
    if rest == "" then Print("use: /ctpt teste <frase em português>") return end
    if not Data.Ensure("pt") then Print("o pacote ChatTranslator_ptBR não está carregado.") return end
    local out, st = Engine.Translate(rest, "pt", "en")
    for _, f in ipairs(st.spell or {}) do Print(string.format("  %s -> %s (%s)", f[1], f[2], f[3])) end
    Print("corrigido: " .. tostring(st.corrected or rest))
    Print("inglês: " .. out)
  else
    Print("corretor " .. onOff(db.enabled) .. ", explicar siglas " .. onOff(db.siglas) .. ", revisão " .. onOff(db.revisao))
    Print("/ctpt on | off - liga/desliga o corretor")
    Print("/ctpt siglas - explicar siglas do jogo (HC -> HC (heroico))")
    Print("/ctpt teste <frase> - mostra a correção e a tradução")
    Print("/ctpt revisao - revisar o português traduzido do inglês (no guilda -> na guilda)")
    Print("/ctpt en <frase> - traduz do inglês e mostra a revisão")
  end
end

if rawget(_G, "SlashCmdList") then
  SLASH_CTSPELLPT1 = "/ctpt"
  SlashCmdList.CTSPELLPT = Slash
end
ns.Slash = Slash
