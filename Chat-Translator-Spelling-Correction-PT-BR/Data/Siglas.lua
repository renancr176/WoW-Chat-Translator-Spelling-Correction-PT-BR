-- Chat-Translator-Spelling-Correction-PT-BR - Data/Siglas.lua
-- Siglas e gírias do WoW no sentido inglês -> português (o que o jogador brasileiro lê).
-- EN_ADD:     palavras que o pacote ChatTranslator_ptBR não conhece ou traduz errado no contexto do jogo.
--             Sempre aplicadas.
-- EN_EXPLAIN: siglas que o pacote deixa como estão. Com a opção "explicar siglas" ligada (padrão), aparecem
--             com a explicação entre parênteses: "HC" -> "HC (heroico)". /ctpt siglas desliga.
-- EN_PHRASES: frases (palavras em inglês separadas por um espaço, minúsculas).
-- Chaves sempre em minúsculas.
local _, ns = ...

ns.EN_ADD = {
  ["bres"]      = "ress em combate",
  ["bresses"]   = "ress em combate",
  ["mplus"]     = "M+",                             -- "m+" vira "mplus" antes da tradução (ver Core.lua)
  ["mythicplus"] = "mítica+",
  ["keystone"]  = "pedra-chave",
  ["keystones"] = "pedras-chave",
  ["vault"]     = "Grande Cofre",
  ["transmog"]  = "transmog",
  ["prog"]      = "progressão",
  ["progging"]  = "progredindo",
  ["mounts"]    = "montarias",
  ["dal"]       = "Dalaran",
  ["aug"]       = "Aumentação",
  ["dev"]       = "Devastação",
  ["n00b"]      = "noob",
  ["lagg"]      = "lag",
  ["lagging"]   = "com lag",
  ["wqs"]       = "missões mundiais",
  ["teh"]       = "o",                              -- erro de digitação clássico de "the"
}

ns.EN_EXPLAIN = {
  ["hc"]    = "HC (heroico)",
  ["gs"]    = "GS (nível do equipamento)",
  ["cr"]    = "CR (ress em combate)",
  ["sr"]    = "SR (loot reservado)",
  ["hr"]    = "HR (item reservado)",
  ["cd"]    = "CD (recarga)",
  ["cds"]   = "CDs (recargas)",
  ["dot"]   = "DoT (dano contínuo)",
  ["dots"]  = "DoTs (danos contínuos)",
  ["hot"]   = "HoT (cura contínua)",
  ["hots"]  = "HoTs (curas contínuas)",
  ["bis"]   = "BiS (melhor item)",
  ["lfr"]   = "LFR (localizador de raide)",
  ["bg"]    = "BG (campo de batalha)",
  ["bgs"]   = "BGs (campos de batalha)",
  ["rbg"]   = "RBG (campo de batalha ranqueado)",
  ["rdf"]   = "RDF (localizador de masmorra)",
  ["wq"]    = "WQ (missão mundial)",
  ["aoe"]   = "AoE (dano em área)",
  ["cc"]    = "CC (controle de grupo)",
  ["bl"]    = "BL (Sede de Sangue/Heroísmo)",
  ["lust"]  = "BL (Sede de Sangue/Heroísmo)",
  ["kos"]   = "KOS (matar assim que ver)",
  ["rp"]    = "RP (interpretação de personagem)",
  ["rio"]   = "RIO (pontuação Raider.IO)",
  ["io"]    = "IO (pontuação Raider.IO)",
  ["m0"]    = "M0 (mítica nível 0)",
  ["tw"]    = "TW (Caminhada Temporal)",
  ["ksm"]   = "KSM (conquista Mestre das Chaves)",
  ["ksh"]   = "KSH (conquista Herói das Chaves)",
  ["gb"]    = "GB (banco da guilda)",
  ["pug"]   = "pug (grupo aleatório)",
  ["mplus"] = "M+ (masmorra mítica+)",
  ["ilvl"]  = "ilvl (nível de item)",
  ["mt"]    = "MT (tanque principal)",
  ["ot"]    = "OT (tanque secundário)",
  ["ms"]    = "MS (spec principal)",
  ["os"]    = "OS (spec secundária)",
  ["proc"]  = "proc (efeito ativado)",
  ["kite"]  = "kitar (atacar se afastando)",
  ["trash"] = "trash (mobs comuns)",
  ["wipe"]  = "wipe (grupo todo morreu)",
  ["carry"] = "carry (levar nas costas)",
  ["boost"] = "boost (upar outro jogador)",
  ["gank"]  = "gank (matar jogador mais fraco)",
  ["mats"]  = "mats (materiais)",
  ["alt"]   = "alt (personagem secundário)",
}

ns.EN_PHRASES = {
  ["kick the caster"]   = "interrompe o caster",
  ["kick the cast"]     = "interrompe o feitiço",
  ["kick that"]         = "interrompe isso",
  ["need kick"]         = "precisa de interrupção",
  ["stand in fire"]     = "ficar no fogo",
  ["stand in the fire"] = "ficar no fogo",
  ["dont stand in fire"] = "não fique no fogo",
  ["dont stand in the fire"] = "não fique no fogo",
}
