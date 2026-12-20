-- Testes do Chat-Translator-Spelling-Correction-PT-BR fora do jogo (Lua 5.1 / LuaJIT).
-- Rodar: python tests/runlua.py tests/test.lua <pasta do ChatTranslator-0.9.5> <pasta deste projeto>
-- arg[3] = "show" mostra também a tradução SEM o corretor, para comparar.
local ctRoot, projRoot, mode = arg[1], arg[2], arg[3]
local ADDON = "Chat-Translator-Spelling-Correction-PT-BR"

local function run(path, ...)
  local f, err = loadfile(path)
  if not f then error(err) end
  return f(...)
end

-- 1. Chat-Translator (motor) e o pacote pt-BR, na ordem dos .toc
local ns = {}
for _, file in ipairs({ "Core/Namespace.lua", "Locales/Locale.lua", "Core/Utf8.lua", "Core/Script.lua", "Core/Engine.lua" }) do
  run(ctRoot .. "/ChatTranslator/" .. file, "ChatTranslator", ns)
end
ChatTranslator.Print = print
local packDir = ctRoot .. "/ChatTranslator_ptBR/"
for line in io.open(packDir .. "ChatTranslator_ptBR.toc"):read("*a"):gmatch("[^\r\n]+") do
  if not line:find("^#") and line:find("%.lua%s*$") then
    run(packDir .. line:gsub("\\", "/"):gsub("%s+$", ""), "ChatTranslator_ptBR", {})
  end
end

-- 2. Este addon, na ordem do .toc
local mine = {}
local addonDir = projRoot .. "/" .. ADDON .. "/"
for line in io.open(addonDir .. ADDON .. ".toc"):read("*a"):gmatch("[^\r\n]+") do
  if not line:find("^#") and line:find("%.lua%s*$") then
    run(addonDir .. line:gsub("\\", "/"):gsub("%s+$", ""), ADDON, mine)
  end
end

local Engine = ChatTranslator.Engine
local D = ChatTranslator.Data.Get("pt")
local pass, fail = 0, 0

local function check(text, from, to, want, wantNot)
  local out, st = Engine.Translate(text, from, to)
  local low = out:lower()
  local ok = true
  for _, w in ipairs(want or {}) do if not low:find(w:lower(), 1, true) then ok = false end end
  for _, w in ipairs(wantNot or {}) do if low:find(w:lower(), 1, true) then ok = false end end
  if ok then pass = pass + 1 else fail = fail + 1 end
  local fixes = {}
  for _, f in ipairs(st.spell or {}) do fixes[#fixes + 1] = f[1] .. ">" .. f[2] end
  print(string.format("%s %-36s -> %s%s", ok and "ok  " or "FALHA", text, out,
    #fixes > 0 and ("   {" .. table.concat(fixes, ", ") .. "}") or ""))
  if mode == "show" then
    print(string.format("      %-36s    sem corretor: %s", "", (mine.OrigTranslate(text, from, to))))
  end
end

print("== Português -> inglês: erros de digitação ==")
check("kero ir na dg", "pt", "en", { "want" }, { "kero" })
check("axo q o tank caiu", "pt", "en", { "think" }, { "axo" })
check("oje n posso, flw", "pt", "en", { "today" }, { "oje" })
check("concerteza vou", "pt", "en", nil, { "concerteza" })
check("derrepente a gente faz a key", "pt", "en", nil, { "derrepente" })
check("agente precisa de heal", "pt", "en", { "we" }, { "agent" })
check("o agente da missao sumiu", "pt", "en", { "agent" })
check("presiso de healer", "pt", "en", { "need" }, { "presiso" })
check("qdo vcs forem me chama", "pt", "en", { "when" }, { "qdo" })
check("wipamos dnv", "pt", "en", { "again" }, { "dnv" })
check("obrigdo pelo carry", "pt", "en", { "thank" }, { "obrigdo" })
check("vamos fazer a mascmorra", "pt", "en", { "dungeon" }, { "mascmorra" })
check("alguem quer ir na rade?", "pt", "en", { "raid" }, { "rade" })
check("ta dificiu esse boss", "pt", "en", { "hard" }, { "dificiu" })
check("xegou o healer", "pt", "en", { "arrived" }, { "xegou" })
check("tanbem quero", "pt", "en", { "also" }, { "tanbem" })
check("nesesario mais dps", "pt", "en", { "necessary" }, { "nesesario" })

print("\n== Português -> inglês: nada pode piorar ==")
check("vc vem pra raid hj?", "pt", "en", { "you", "raid", "today" })
check("valeuuu galera kkkkk", "pt", "en", { "thanks" })
check("to sem mana, espera ai", "pt", "en", { "OOM" })
check("Thrall e Jaina na raid", "pt", "en", { "Thrall", "Jaina" })
check("pq vc saiu?", "pt", "en", { "why" })
check("KERO TANK", "pt", "en", { "WANT" })
check("bora dps", "pt", "en", { "DPS" })
check("blz, tmj", "pt", "en", { "ok" })

print("\n== Português -> inglês: gramática ==")
check("Eu consegui fazer sem precisar te espulsar.", "pt", "en", { "managed to do", "without needing to kick you" })
check("eu quero fazer a mítica", "pt", "en", { "want to do" })
check("vou tentar matar o boss", "pt", "en", { "try to kill" })
check("não sei fazer essa missão", "pt", "en", { "don't know how to do" })
check("eles não sabem jogar", "pt", "en", { "they don't know how to play" })
check("o tank não sabe puxar", "pt", "en", { "doesn't know how to pull" })
check("ele não quer ir", "pt", "en", { "he doesn't want to go" })
check("desculpa, eu não vi", "pt", "en", { "didn't see" })
check("eu não vi nada", "pt", "en", { "didn't see anything" })
check("nós vamos fazer a raide amanhã", "pt", "en", { "we will do" })
check("ela vai curar a gente", "pt", "en", { "she will heal us" })
check("a gente faz a key depois", "pt", "en", { "we do the key" })
check("a gente não tem healer", "pt", "en", { "we don't have" })
check("nós não temos tank", "pt", "en", { "we don't have" }, { "we we" })
check("esqueci de pegar a chave", "pt", "en", { "forgot to get" })
check("comecei a upar ontem", "pt", "en", { "started to level up" })
check("obrigado por me ajudar", "pt", "en", { "thanks for helping me" })
check("tenta não morrer", "pt", "en", { "try not to die" })
check("ele esqueceu de usar o pote", "pt", "en", { "he forgot to use" })
check("dá pra me convidar?", "pt", "en", { "invite me" })
check("eles foram pra Orgrimmar", "pt", "en", { "went to Orgrimmar" }, { "ing" })
check("tô indo pra Ventobravo", "pt", "en", { "way to Stormwind" })
check("fica atrás do boss", "pt", "en", { "behind the boss" }, { "behind of" })
check("fui expulso do grupo", "pt", "en", { "got kicked from the group" })
check("não fala nada pra ele", "pt", "en", { "don't say anything", "for him" })
check("ele vai sair do grupo", "pt", "en", { "will leave" })
check("eu gosto de jogar de tank", "pt", "en", { "play as tank" })
check("Arthas morreu de novo", "pt", "en", { "Arthas died again" })

print("\n== Inglês -> português: siglas ==")
check("need bres and lust", "en", "pt", { "ress em combate", "Sede de Sangue" })
check("LFM m+ key +15, need tank", "en", "pt", { "M+" }, { "mplus" })
check("lf m+15 tank", "en", "pt", { "M+" }, { "mplus" })
check("kick the caster", "en", "pt", { "interrompe" }, { "expulsar" })
check("hot the tank", "en", "pt", { "cura contínua" }, { "quente" })
check("lf rdf group", "en", "pt", { "localizador de masmorra" })
check("heading to dal, need summ", "en", "pt", { "Dalaran" })
check("HC run GS 500+", "en", "pt", { "heroico", "nível do equipamento" })
check("teh boss is ez", "en", "pt", { "fácil" }, { "teh" })
check("dont stand in fire", "en", "pt", { "fogo" }, { "estande" })

-- revisão do português traduzido do inglês: resultado exato
local function exact(text, want)
  local out = Engine.Translate(text, "en", "pt")
  local ok = out == want
  if ok then pass = pass + 1 else fail = fail + 1 end
  print(string.format("%s %-36s -> %s%s", ok and "ok  " or "FALHA", text, out, ok and "" or ("   (esperado: " .. want .. ")")))
end
print("\n== Inglês -> português: revisão gramatical ==")
exact("she is the best healer in the guild", "ela é o melhor healer na guilda")
exact("the the tank died again", "o tank morreu de novo")
exact("do you want to join our group?", "quer entrar no nosso grupo?")
exact("they will invite you later", "eles vão convidar você mais tarde")
exact("he has two swords", "ele tem duas espadas")
exact("the mobs are very strong", "os mobs estão muito intensos")
exact("my friend are waiting for me", "meus amigos estão me esperando")
exact("you should not stand in the fire", "você não deveria ficar no fogo")
exact("the guild is good", "a guilda tá boa")
exact("the quests are easy", "as quests estão fáceis")
exact("my sword is broken", "minha espada tá quebrada")
exact("our raid is ready", "nossa raide tá pronta")
exact("she is very tired", "ela tá muito cansada")
exact("they are very tired", "eles tão muito cansados")
exact("the armor of the warrior is broken", "a armadura do guerreiro tá quebrada")
exact("I want to join your guild", "Eu quero entrar na sua guilda")
exact("I can't stand him", "Eu não posso aguentar ele")
-- e o que já está certo fica igual
exact("I need a healer for the dungeon", "Preciso de um healer para a masmorra")
exact("I have three potions", "Eu tenho três poções")
exact("the boss is dead", "o boss tá morto")
exact("this is my new mount", "isso é minha nova montaria")
exact("can you help me?", "pode me ajudar?")

-- frases em português correto: a revisão não pode mexer
local R, untouched = mine.Revisao, 0
local goodPt = {
  "minhas costas doem", "das férias eu volto", "nos ajuda aqui", "todos são bem-vindos", "pode não funcionar",
  "a gente tá bom", "eles estão vindo", "tô indo nessa", "você é um salva-vidas", "minha mulher me chamando",
  "tentando me convidar", "isso é tudo", "um elite apareceu", "a armadura do guerreiro está quebrada",
}
for _, s in ipairs(goodPt) do
  local o = R.Apply(s, D, ChatTranslator.Utf8)
  if o ~= s then print("mexeu  " .. s .. " -> " .. o) else untouched = untouched + 1 end
end
if untouched == #goodPt then pass = pass + 1 else fail = fail + 1 end
print(untouched == #goodPt and ("ok   nenhuma das " .. #goodPt .. " frases corretas foi alterada") or "FALHA revisão mexeu em português correto")

-- desligando só a revisão
ChatTranslatorSpellPTDB.revisao = false
exact("he has two swords", "ele tem dois espada")
ChatTranslatorSpellPTDB.revisao = true

-- desligando a explicação de siglas
ChatTranslatorSpellPTDB.siglas = false
check("HC run GS 500+", "en", "pt", { "HC", "GS" }, { "heroico" })
ChatTranslatorSpellPTDB.siglas = true

-- desligando o corretor inteiro: tudo volta ao original
ChatTranslatorSpellPTDB.enabled = false
check("kero ir", "pt", "en", { "kero" })
check("hot the tank", "en", "pt", { "quente" })
ChatTranslatorSpellPTDB.enabled = true

-- frases corretas: o corretor não deve mudar NADA nelas (cada diferença é mostrada para revisão)
print("\n== Frases corretas: o corretor não pode mexer ==")
local clean = {
  "alguém pra fazer a mítica comigo?", "preciso de um tank e um healer", "vou upar meu druida hoje",
  "quanto custa o carry da raide?", "o boss tem duas fases", "cuidado com o fogo no chão",
  "vendo materiais de alfaiataria", "a guilda está recrutando para a próxima temporada",
  "esperem eu voltar do banheiro", "meu ilvl é 480", "quem tem a chave +10?", "o mago abre portal pra Ventobravo",
  "Arthas e Sylvanas", "sorry galera, caí", "boa noite pessoal", "estou farmando ouro em Nazjatar",
  "o caçador puxou sem querer", "posso entrar no grupo?", "valeu pela ajuda", "não sei onde fica a missão",
  "kkkkkk morri de novo", "o drop foi bom", "tô sem poção", "dps baixo demais", "passa o loot pro tank",
  "cadê o healer?", "vou dar ress", "esse addon é muito bom", "Zuljin morreu", "partiu dungeon",
}
local touched = 0
for _, s in ipairs(clean) do
  local _, st = Engine.Translate(s, "pt", "en")
  if #(st.spell or {}) > 0 then
    touched = touched + 1
    local f = {}
    for _, x in ipairs(st.spell) do f[#f + 1] = x[1] .. ">" .. x[2] end
    print("mexeu  " .. s .. "   {" .. table.concat(f, ", ") .. "}")
  end
end
if touched == 0 then pass = pass + 1 else fail = fail + 1 end
print(touched == 0 and ("ok   nenhuma das " .. #clean .. " frases foi alterada") or (touched .. " frases alteradas"))

-- a lista de correções não deve repetir o que o pacote já conhece
print("\n== Lista de correções ==")
local known = 0
for k in pairs(mine.CORRECTIONS) do
  if D.slang[k] or D.lemmas[k] or D.forms[k] or D.phrases[k] then
    print("aviso: '" .. k .. "' já existe no pacote ptBR"); known = known + 1
  end
end
print(known == 0 and "ok   nenhuma correção repete o pacote" or (known .. " correções repetem o pacote"))

-- desempenho: 2000 linhas com erros
local t0 = os.clock()
for _ = 1, 200 do
  Engine.Translate("kero ir na mascmorra oje com vcs, presiso de healer qdo der", "pt", "en")
end
local ms = (os.clock() - t0) * 1000 / 200
print(string.format("\ndesempenho: %.2f ms por linha (cache quente)", ms))

print(string.format("\n%d ok, %d falhas", pass, fail))
