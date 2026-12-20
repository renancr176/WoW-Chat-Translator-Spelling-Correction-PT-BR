-- Chat-Translator-Spelling-Correction-PT-BR - Data/Portugues.lua
-- Palavras e expressões portuguesas (pt -> en) que o pacote ChatTranslator_ptBR não tem ou traduz fora do
-- contexto do jogo. Entram no dicionário do pacote quando ele é carregado (Core.lua) e saem com /ctpt off.
-- PT_SLANG:   palavra normalizada (minúsculas, com acento) -> inglês
-- PT_PHRASES: palavras separadas por um espaço -> inglês (até 6 palavras)
local _, ns = ...

ns.PT_SLANG = {
  -- "expulsar" no jogo é tirar do grupo: kick (o dicionário diz "expel")
  ["expulsar"] = "kick", ["expulsa"] = "kick", ["expulse"] = "kick", ["expulsem"] = "kick",
  ["expulsei"] = "I kicked", ["expulsou"] = "kicked", ["expulsaram"] = "kicked", ["expulsando"] = "kicking",
  ["expulso"] = "kicked", ["expulsos"] = "kicked",
  -- "sair" do grupo, da raide, do jogo: leave (o dicionário diz "come out")
  ["sair"] = "leave",
}

ns.PT_PHRASES = {
  ["fui expulso"] = "I got kicked", ["fui expulsa"] = "I got kicked",
  ["foi expulso"] = "got kicked", ["foi expulsa"] = "got kicked",
  ["fomos expulsos"] = "we got kicked", ["foram expulsos"] = "got kicked",
  ["me expulsaram"] = "they kicked me", ["me expulsou"] = "kicked me",
  ["não esquece de"] = "don't forget to", ["não esqueça de"] = "don't forget to",
  ["nao esquece de"] = "don't forget to",
  ["esquece de"] = "forget to", ["esqueça de"] = "forget to",
  ["dá pra"] = "can you", ["da pra"] = "can you",
  ["vai sair"] = "will leave", ["vão sair"] = "will leave", ["vao sair"] = "will leave",
  ["sair do"] = "leave the", ["sair da"] = "leave the", ["sai do"] = "leave the", ["sai da"] = "leave the",
  ["jogar de"] = "play as", ["joga de"] = "plays as",
  -- "fala" sozinho é cumprimento ("fala, galera" = hey); negado ou com objeto é o verbo
  ["não fala"] = "don't say", ["nao fala"] = "don't say", ["não fale"] = "don't say", ["n fala"] = "don't say",
}
