-- Chat-Translator-Spelling-Correction-PT-BR - Data/Corrections.lua
-- Correções escritas à mão. São aplicadas SEMPRE (antes da tradução), por isso só entram aqui grafias que não têm
-- outra leitura no chat do jogo e que o pacote ChatTranslator_ptBR ainda não conhece (o teste
-- tests/test.lua avisa se uma chave daqui passar a existir no pacote).
-- Não entram: "pq" (o pacote lê "why"), "dps" (é DPS), "tb"/"tbm", "vc", "blz", "obg", "naum", "eh", "vdd",
-- "ngm", "sdds"... que o pacote já traduz.
-- chave: como o jogador digita (minúsculas) -> como deve ser lido (português correto, pode ter espaço).
local _, ns = ...

ns.CORRECTIONS = {
  -- abreviações de chat
  ["qdo"] = "quando", ["qndo"] = "quando",
  ["dnv"] = "de novo", ["dnovo"] = "de novo", ["denovo"] = "de novo",
  ["qro"] = "quero",
  ["bjs"] = "beijos",
  ["oque"] = "o que", ["oqe"] = "o que",
  ["tnk"] = "tank",
  ["rade"] = "raide", ["raidi"] = "raide",
  ["agnt"] = "a gente", ["agt"] = "a gente",
  ["tbem"] = "também",
  ["mtos"] = "muitos", ["mtas"] = "muitas",
  ["fzr"] = "fazer",
  ["prc"] = "preciso",
  ["obgda"] = "obrigada",
  ["blza"] = "beleza",
  ["bamo"] = "vamos",

  -- escrita fonética ("internetês")
  ["kero"] = "quero", ["keria"] = "queria", ["kem"] = "quem", ["ki"] = "que", ["ke"] = "que",
  ["axo"] = "acho", ["axei"] = "achei", ["axa"] = "acha",
  ["xegou"] = "chegou", ["xega"] = "chega", ["xegando"] = "chegando", ["xato"] = "chato",
  ["oje"] = "hoje",
  ["entaum"] = "então", ["intao"] = "então",
  ["mermo"] = "mesmo",
  ["poblema"] = "problema", ["pobrema"] = "problema", ["probrema"] = "problema",
  ["menas"] = "menos",
  ["seje"] = "seja", ["esteje"] = "esteja",

  -- palavras grudadas (o corretor automático também tenta, mas aqui é garantido)
  ["concerteza"] = "com certeza", ["comcerteza"] = "com certeza",
  ["derrepente"] = "de repente", ["dirrepente"] = "de repente",
  ["apartir"] = "a partir",
  ["porisso"] = "por isso", ["poriso"] = "por isso",
  ["encima"] = "em cima",
  ["daki"] = "daqui",
}

-- Correções que dependem da palavra anterior. "agente" é "a gente" (nós), menos depois de artigo, preposição
-- com artigo ou possessivo: "o agente", "um agente", "seu agente" continuam sendo o agente.
ns.CONTEXT = {
  ["agente"] = {
    to = "a gente",
    unlessPrev = { ["o"] = true, ["um"] = true, ["do"] = true, ["no"] = true, ["ao"] = true, ["pelo"] = true,
                   ["seu"] = true, ["meu"] = true, ["teu"] = true, ["nosso"] = true, ["esse"] = true,
                   ["este"] = true, ["aquele"] = true, ["os"] = true, ["dos"] = true, ["agentes"] = true },
  },
}
