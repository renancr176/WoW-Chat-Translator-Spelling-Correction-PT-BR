-- Mostra a tradução pt -> en de frases típicas do chat, para revisar a qualidade do inglês.
-- Rodar: python tests/runlua.py tests/corpus.lua <pasta do ChatTranslator> <pasta deste projeto> [orig]
local ctRoot, projRoot, mode = arg[1], arg[2], arg[3]
local ADDON = "Chat-Translator-Spelling-Correction-PT-BR"
local function run(path, ...) local f = assert(loadfile(path)); return f(...) end
local ns = {}
for _, file in ipairs({ "Core/Namespace.lua", "Locales/Locale.lua", "Core/Utf8.lua", "Core/Script.lua", "Core/Engine.lua" }) do run(ctRoot .. "/ChatTranslator/" .. file, "ChatTranslator", ns) end
local packDir = ctRoot .. "/ChatTranslator_ptBR/"
for line in io.open(packDir .. "ChatTranslator_ptBR.toc"):read("*a"):gmatch("[^\r\n]+") do
  if not line:find("^#") and line:find("%.lua%s*$") then run(packDir .. line:gsub("\\", "/"):gsub("%s+$", ""), "x", {}) end
end
local mine = {}
for line in io.open(projRoot .. "/" .. ADDON .. "/" .. ADDON .. ".toc"):read("*a"):gmatch("[^\r\n]+") do
  if not line:find("^#") and line:find("%.lua%s*$") then run(projRoot .. "/" .. ADDON .. "/" .. line:gsub("\\", "/"):gsub("%s+$", ""), ADDON, mine) end
end
CORPUS = arg[4] == "novo" and {
  "eu não quero fazer essa raide", "você vai tankar hoje?", "a gente pode tentar de novo", "ele esqueceu de usar o pote",
  "sem matar o boss não dá", "vocês sabem onde fica o vendedor?", "eu não vi nada", "não fala nada pra ele",
  "ela não pode entrar agora", "vou te convidar", "me ajuda a matar esse elite", "nós não temos tank",
  "o healer não curou ninguém", "preciso aprender a jogar de healer", "tô tentando fazer a missão", "quero comprar uma montaria",
  "eles vão voltar amanhã", "não precisa pagar", "tenta não morrer", "começamos a raide às 20h",
  "obrigado por esperar", "ele vai sair do grupo", "você quer ir comigo?", "a gente vai fazer a key +12",
  "parem de puxar sem o tank", "eu gosto de farmar", "não consigo achar o npc", "vamos pra Orgrimmar",
  "eu sei curar", "Arthas morreu de novo", "o mago vai abrir o portal", "esse boss tem que ser kitado",
} or {
  "Eu consegui fazer sem precisar te espulsar.", "kero ir na dg", "vc vem pra raid hj?", "oje n posso, flw",
  "a gente faz a key depois", "eu quero fazer a mítica", "preciso comprar poção", "vou tentar matar o boss",
  "não sei fazer essa missão", "você pode me ajudar?", "me chama no pv", "te chamo depois", "me convida pro grupo",
  "eles não sabem jogar", "nós vamos fazer a raide amanhã", "a gente precisa de mais um healer",
  "eu gosto de jogar de tank", "ele saiu do grupo sem falar nada", "esqueci de pegar a chave", "comecei a upar ontem",
  "ela vai curar a gente", "não consigo entrar na masmorra", "pra fazer essa missão precisa de grupo",
  "fui expulso do grupo", "vamos expulsar o hunter", "o tank não sabe puxar", "acho que o healer caiu",
  "tem alguém pra ajudar?", "quanto custa o carry?", "não posso agora, to ocupado", "eu te ajudo depois",
  "precisamos de um tank pra key", "ele não quer ir", "a gente não tem healer", "vocês querem fazer a raide?",
  "posso entrar?", "dá pra me convidar?", "parei de jogar faz tempo", "voltei a jogar essa semana",
  "esqueci de comer antes do boss", "obrigado por me ajudar", "desculpa, eu não vi", "fica atrás do boss",
  "não fica no fogo", "eles foram pra Orgrimmar", "a gente vai wipar de novo", "tô indo pra Ventobravo",
  "quem quer vir comigo?", "vou sair, tenho que trabalhar amanhã", "não esquece de usar o BL",
}
for _, s in ipairs(CORPUS) do
  local out = (mode == "orig") and mine.OrigTranslate(s, "pt", "en") or ChatTranslator.Engine.Translate(s, "pt", "en")
  print(string.format("%-44s -> %s", s, out))
end
