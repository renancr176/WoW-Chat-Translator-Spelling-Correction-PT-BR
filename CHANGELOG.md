# Changelog

## 0.3.0

**English**
- New: grammar review of the Portuguese you read when another player writes in English (English → Portuguese). It uses the gender and plural tables of the Chat-Translator pt-BR pack:
  - agreement: "no guilda" → "na guilda", "dois espada" → "duas espadas", "os mobs estão intenso" → "intensos", "meu amigo estão" → "meus amigos estão"
  - word order: "esperando me" → "me esperando", "deveria não" → "não deveria"
  - "entrar nosso grupo" → "entrar no nosso grupo", "vão convite você" → "vão convidar você", "o o tank" → "o tank"
- Checked on 19,770 English sentences (278 translations improved) and on 7,879 correct Portuguese sentences (1 change).
- Commands: `/ctpt revisao` turns the review on/off; `/ctpt en <sentence>` shows the translation and what was changed.

**Português**
- Novo: revisão gramatical do português que você lê quando outro jogador escreve em inglês (inglês → português). Usa as tabelas de gênero e plural do pacote pt-BR do Chat-Translator:
  - concordância: "no guilda" → "na guilda", "dois espada" → "duas espadas", "os mobs estão intenso" → "intensos", "meu amigo estão" → "meus amigos estão"
  - ordem das palavras: "esperando me" → "me esperando", "deveria não" → "não deveria"
  - "entrar nosso grupo" → "entrar no nosso grupo", "vão convite você" → "vão convidar você", "o o tank" → "o tank"
- Conferido em 19.770 frases em inglês (278 traduções melhoradas) e em 7.879 frases em português correto (1 mudança).
- Comandos: `/ctpt revisao` liga/desliga a revisão; `/ctpt en <frase>` mostra a tradução e o que foi mudado.

## 0.2.1

**English**
- Better typo correction: when the phonetic rules and the typo check suggest different words, the more common word now wins. About 22% fewer wrong corrections in the stress test (2,000 random typos, 3 seeds); about 91% are now fixed correctly.
- No change to sentences that were already translated correctly.

**Português**
- Correção de digitação melhor: quando as regras fonéticas e a verificação de digitação sugerem palavras diferentes, agora ganha a palavra mais comum. Cerca de 22% menos correções erradas no teste de estresse (2.000 erros aleatórios, 3 sementes); cerca de 91% agora são corrigidos certo.
- Nenhuma mudança em frases que já eram traduzidas corretamente.

## 0.2.0

**English**
- Grammar rules for the Portuguese → English translation: clitic pronouns ("te ajudo" → "I'll help you"), future with "vai/vamos" → "will", negation, verb agreement, infinitives ("sem precisar" → "without needing to"), past tense, and "pra/para" after motion verbs.
- English clean-up after translation: "behind of", "kicked of the", "play of tank", double negatives, "with he" → "with him".
- Game phrases: "fui expulso" → "I got kicked", "sair do grupo" → "leave the group", "jogar de tank" → "play as tank", "não esquece de" → "don't forget to".
- New icon: the Chat-Translator logo with a "PT-BR" banner.

**Português**
- Regras de gramática na tradução português → inglês: pronomes oblíquos ("te ajudo" → "I'll help you"), futuro com "vai/vamos" → "will", negação, concordância verbal, infinitivo ("sem precisar" → "without needing to"), passado e "pra/para" depois de verbos de movimento.
- Limpeza do inglês depois da tradução: "behind of", "kicked of the", "play of tank", negativa dupla, "with he" → "with him".
- Expressões do jogo: "fui expulso" → "I got kicked", "sair do grupo" → "leave the group", "jogar de tank" → "play as tank", "não esquece de" → "don't forget to".
- Ícone novo: o logo do Chat-Translator com uma faixa "PT-BR".

## 0.1.0

**English**
- First release.
- Portuguese spelling correction before translating: a hand-written list of chat abbreviations, phonetic rules ("kero" → "quero", "oje" → "hoje"), glued words ("concerteza" → "com certeza") and typos on the ABNT2 keyboard. It only accepts words that exist in Chat-Translator's dictionary.
- English → Portuguese: explanations for about 40 WoW acronyms ("HC" → "HC (heroico)"), which you can turn off with `/ctpt siglas`.
- Commands: `/ctpt on | off | siglas | teste <frase>`.

**Português**
- Primeira versão.
- Correção ortográfica do português antes de traduzir: lista de abreviações do chat, regras fonéticas ("kero" → "quero", "oje" → "hoje"), palavras grudadas ("concerteza" → "com certeza") e erros de digitação no teclado ABNT2. Só aceita palavras que existem no dicionário do Chat-Translator.
- Inglês → português: cerca de 40 siglas do WoW ganham explicação ("HC" → "HC (heroico)"), que você pode desligar com `/ctpt siglas`.
- Comandos: `/ctpt on | off | siglas | teste <frase>`.
