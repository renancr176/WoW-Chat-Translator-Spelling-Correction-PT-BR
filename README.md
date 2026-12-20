# Chat-Translator - Corretor PT-BR

Complemento **não oficial** para o addon [Chat-Translator](https://www.curseforge.com/wow/addons) (de Adam5288).
Ele corrige a ortografia do português **antes** da tradução, revisa a gramática do português que chega traduzido do inglês e explica as siglas do jogo para quem lê em português.

> Precisa do **Chat-Translator** e do pacote **Chat-Translator - Portuguese** instalados.

## O que ele faz

### Você digita em português, com erros, e a tradução sai certa

| Você digita | Sem o corretor | Com o corretor |
|---|---|---|
| kero ir na dg | kero go to the dungeon | I want to go to the dungeon |
| presiso de healer | presiso of healer | I need healer |
| agente precisa de heal | agent need healer | we need healer |
| concerteza vou | concerteza I'll | for sure I'll |
| wipamos dnv | we wiped dnv | we wiped again |
| obrigdo pelo carry | obrigdo by the carry | thanks for the carry |
| Eu consegui fazer sem precisar te espulsar. | I managed do without need you espulsar. | I managed to do without needing to kick you. |

Como funciona:
1. **Lista de correções** feita à mão: internetês e abreviações que faltam (kero, axo, oje, xegou, qdo, dnv,
   concerteza, derrepente...). "agente" vira "a gente", mas "o agente" continua sendo o agente.
2. **Regras fonéticas** do português brasileiro: k→qu, x→ch, h esquecido, s/ss/ç/z, n/m...
3. **Palavras grudadas** que formam uma expressão conhecida ("com certeza", "de repente").
4. **Erros de digitação**: letra a mais, a menos, trocada ou invertida, com preferência para teclas vizinhas
   do teclado ABNT2.

O corretor só mexe em palavras que o dicionário não reconheceu. Ele nunca troca nomes de jogadores, palavras em
inglês ou siglas em maiúsculas. Na dúvida, deixa a palavra como foi digitada.
Medido com 2.000 erros de digitação aleatórios, em 3 sementes: cerca de **91% corrigidos certo, 2–3% errado**.
91 testes automáticos, 0,3 ms por linha.

### E o inglês sai com gramática

O Chat-Translator traduz palavra por palavra. O complemento acrescenta regras de gramática que olham a palavra
portuguesa de onde cada pedaço veio:

| Você digita | Sem o complemento | Com o complemento |
|---|---|---|
| eles não sabem jogar | they no know play | they don't know how to play |
| eu quero fazer a mítica | I want do the mythic | I want to do the mythic |
| ela vai curar a gente | she go heal we | she will heal us |
| nós vamos fazer a raide amanhã | we let's do the raid tomorrow | we will do the raid tomorrow |
| esqueci de pegar a chave | I forgot of get the key | I forgot to get the key |
| obrigado por me ajudar | thanks for help me | thanks for helping me |
| desculpa, eu não vi | sorry, I no saw | sorry, I didn't see |
| tenta não morrer | try no die | try not to die |
| a gente não tem healer | we there's no healer | we don't have healer |
| eles foram pra Orgrimmar | they were for Orgrimmar | they went to Orgrimmar |
| fui expulso do grupo | gone expel of the group | I got kicked from the group |

Regras: "to" antes do infinitivo, negação (don't / doesn't / didn't / can't), futuro com vai/vamos (will),
pronome antes do verbo ("te expulsar" → "kick you"), "sem/por + verbo" (without needing), concordância
(we do, não "we does"), "a gente" como objeto (us), pretérito perdido (forgot), "pra" com verbo de movimento (to).

### Você lê em inglês, e as siglas aparecem explicadas

| Inglês | Sem o complemento | Com o complemento |
|---|---|---|
| need bres and lust | precisa bres e BL | precisa ress em combate e BL (Sede de Sangue/Heroísmo) |
| LFM m+ key +15 | procuram mais m+ chave +15 | procuram mais M+ (masmorra mítica+) chave +15 |
| hot the tank | quente o tank | HoT (cura contínua) o tank |
| kick the caster | expulsar o caster | interrompe o caster |
| HC run GS 500+ | HC run GS 500+ | HC (heroico) run GS (nível do equipamento) 500+ |

### E o português que chega do inglês sai revisado

O Chat-Translator traduz palavra por palavra, então o português que você lê muitas vezes sai com concordância
errada. A revisão usa as tabelas de gênero e plural do próprio pacote pt-BR:

| Inglês | Sem o complemento | Com o complemento |
|---|---|---|
| she is the best healer in the guild | ela é o melhor healer no guilda | ela é o melhor healer na guilda |
| he has two swords | ele tem dois espada | ele tem duas espadas |
| the mobs are very strong | os mobs estão muito intenso | os mobs estão muito intensos |
| my friend are waiting for me | meu amigo estão esperando me | meus amigos estão me esperando |
| you should not stand in the fire | você deveria não ficar no fogo | você não deveria ficar no fogo |
| do you want to join our group? | quer entrar nosso grupo? | quer entrar no nosso grupo? |
| they will invite you later | eles vão convite você mais tarde | eles vão convidar você mais tarde |
| the tank died again | o o tank morreu de novo | o tank morreu de novo |

Em 19.770 frases em inglês dos pacotes do Chat-Translator, a revisão mudou 273 traduções, todas conferidas. Em
7.879 frases em português correto do pacote, mudou só 1 ("covil do asa negra" → "covil da asa negra").

## Comandos

| Comando | O que faz |
|---|---|
| `/ctpt` | mostra o estado e a ajuda |
| `/ctpt on` / `/ctpt off` | liga / desliga o corretor (desligado, tudo volta a ser como no Chat-Translator) |
| `/ctpt siglas` | liga / desliga a explicação das siglas |
| `/ctpt teste <frase>` | mostra as correções e a tradução de uma frase |
| `/ctpt revisao` | liga / desliga a revisão do português que chega traduzido do inglês |
| `/ctpt en <frase em inglês>` | mostra a tradução para o português e o que a revisão mudou |

## Instalação manual

Copie a pasta `Chat-Translator-Spelling-Correction-PT-BR` (a que tem o arquivo `.toc`) para
`World of Warcraft\_retail_\Interface\AddOns\` (ou `_classic_`, `_classic_era_`) e reinicie o jogo.

## Para desenvolvedores

O complemento não altera nenhum arquivo do Chat-Translator: ele envolve a função
`ChatTranslator.Engine.Translate` e o gancho `D.Reorder` do pacote pt-BR, e acrescenta entradas ao dicionário do
pacote quando ele é carregado.

Testes fora do jogo (Python 3 + `pip install lupa`, que traz o LuaJIT, compatível com o Lua 5.1 do WoW):

```
python tests/runlua.py tests/compat.lua  <pasta do ChatTranslator> .   # compatibilidade com a versão do Chat-Translator
python tests/runlua.py tests/revisao.lua <pasta do ChatTranslator> . limpo|corpus   # varreduras da revisão en→pt
python tests/runlua.py tests/test.lua   <pasta do ChatTranslator> <pasta deste projeto>
python tests/runlua.py tests/stress.lua <pasta do ChatTranslator> <pasta deste projeto>
python tests/runlua.py tests/stress.lua <pasta do ChatTranslator> <pasta deste projeto> sweep
python build.py      # gera dist/Chat-Translator-Spelling-Correction-PT-BR-<versão>.zip
python tools/make_logo.py <pasta do ChatTranslator>   # refaz Media/logo.tga (logo + faixa PT-BR)
```

Para acrescentar correções: `Data/Corrections.lua`. Siglas (en → pt): `Data/Siglas.lua`.
Palavras e expressões portuguesas (pt → en): `Data/Portugues.lua`. Regras de gramática: `Grammar.lua`.
`python tests/runlua.py tests/corpus.lua <ChatTranslator> <projeto> [orig|x] [novo]` mostra a tradução de frases
típicas para revisar.

Para manter o projeto com o [Claude Code](https://claude.com/claude-code): o `CLAUDE.md` descreve a arquitetura e as
regras, e `.claude/skills/` tem os passos para atualizar quando sair uma versão nova do Chat-Translator
(`atualizar-chattranslator`), publicar uma versão (`nova-versao`) e ajustar regras (`ajustar-regras`).
