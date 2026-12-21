# Chat-Translator - Corretor PT-BR

Complemento **não oficial** do addon de WoW **Chat-Translator** (de Adam5288), um tradutor de chat offline que usa dicionário.
Este complemento:
- corrige a ortografia do português **antes** da tradução pt→en;
- melhora a gramática do inglês que sai;
- revisa o português que chega traduzido do inglês (en→pt);
- explica as siglas do jogo para quem lê em português.

- **Dono:** renancr176 (GitHub). Ele é brasileiro e joga só **WoW Forever** (Interface 16001). **Responda em português.**
- **Repositório:** https://github.com/renancr176/WoW-Chat-Translator-Spelling-Correction-PT-BR (branch `main`).
- **Versão base testada:** Chat-Translator **0.9.5**. A cópia dela fica na pasta irmã `../ChatTranslator-0.9.5`.
- **Família.** Os três projetos ficam em pastas irmãs no Desktop e cada um tem o próprio CLAUDE.md:
  - `Chat-Translator-Spelling-Correction-PT-BR` (este)
  - `Chat-Translator-Spelling-Correction-ES`
  - `Chat-Translator-Output-Grammar-Correction`, que corrige o inglês de saída e envolve por último. Por isso ele corrige o inglês final de pt→en. Desde a versão 0.3.0 ele também corrige a ortografia do inglês recebido **antes** de en→pt: a `Revisao.lua` deste projeto recebe a tradução do texto já corrigido.

## Regras que não se quebram

1. **Nunca editar, copiar ou redistribuir código ou Media do Chat-Translator.**
   - O código e o Media dele são *All Rights Reserved*. Só as pastas `Data` dos pacotes são CC BY-SA 4.0 / MPL 2.0 (veja o `LICENSES.md` dele).
   - Tudo é feito **em tempo de execução**: o complemento envolve `ChatTranslator.Engine.Translate` e o gancho `D.Reorder`, e acrescenta/desfaz entradas no dicionário do pacote.
2. **O logo original não vai para o git.** O `/logo.png` está no `.gitignore`.
   - `Media/logo.tga` e `Media/logo.png` são o logo do Chat-Translator com uma faixa "PT-BR", gerados por `tools/make_logo.py`.
   - Esse uso do logo depende de permissão do autor. Avise o usuário se o assunto surgir.
3. **Um erro nunca pode quebrar o chat.**
   - Todo o envoltório roda em `pcall`. Em caso de erro, o corretor se desliga na sessão (`DB().enabled = false`) e devolve o `Translate` original.
   - O gancho de Reorder também roda em `pcall`.
4. **Uma regra nunca pode estragar texto correto.**
   - Toda regra nova ganha teste exato **e** teste negativo (texto correto que não muda).
   - Ela também passa pelas varreduras (veja "Testes"). Na dúvida, a regra não age.
5. Sem linha `## Author` no `.toc`. Nunca coloque o e-mail do usuário em arquivos, commits ou serviços externos.
6. Commit e push só quando o usuário pedir. Mensagem de commit em inglês. Avisos de LF→CRLF do git são normais.

## Arquitetura

Ordem de carga no `.toc`: `Spell.lua`, `Grammar.lua`, `Revisao.lua`, `Data\Corrections.lua`, `Data\Siglas.lua`, `Data\Portugues.lua`, `Core.lua`.

| Arquivo | Papel |
|---|---|
| `Core.lua` | Envolve `Engine.Translate` (a flag `Engine.SpellPTInstalled` impede instalar duas vezes). |
| | **pt→en** (`ptToEn`): CORRECTIONS + CONTEXT, depois traduz, corrige com `Spell` as palavras que o motor não conheceu (`stats.unknownList`), traduz de novo e aplica `Grammar.PostFix`. |
| | **en→pt**: `mplus()` ("m+" → "mplus"), depois traduz e aplica `Revisao.Apply`. |
| | Aplica e desfaz entradas no dicionário do pacote (set/restore com a marca `NONE`, para que `/ctpt off` volte tudo). |
| | Envolve `D.Reorder` (flag `D.SpellPTReorder`) para rodar `Grammar.Apply`. |
| | DB: `ChatTranslatorSpellPTDB {enabled, siglas, revisao, verbose}`. Comando `/ctpt on\|off\|siglas\|revisao\|teste <pt>\|en <en>`. |
| `Spell.lua` | `Spell.Correct(w, D, Utf8)`: regras fonéticas do PT, palavra grudada e distância de edição 1. Quando a fonética e a digitação sugerem palavras diferentes, ganha a de maior peso (a mais comum). Só aceita palavras que existem no dicionário. |
| `Grammar.lua` | Regras pt→en dentro do Reorder: itens com `.text`, `.src` (palavra pt de origem) e `.pre` (tempo verbal). Usa `Engine.Runs` e `Engine.EN_IRREGULAR`. `PostFix` limpa o inglês final. |
| `Revisao.lua` | Revisão do português en→pt, palavra a palavra. Usa as tabelas do pacote `genderNoun`, `genderNounPl` e `genderAdj`. |
| | Regras, em ordem: repetida, negacao, verbo, pronome, regencia, numeral, determinante, sujeito, predicativo. |
| | Listas de proteção: `AMBIGUOUS`, `NOT_ADJ`, `SING_PRON`, `EXTRA_GENDER` (palavras do jogo sem gênero no pacote). |
| `Data/Corrections.lua` | `CORRECTIONS` (palavra → palavra) e `CONTEXT` (com `ifNext` / `ifPrev` / `unlessPrev`). |
| `Data/Siglas.lua` | `EN_ADD`, `EN_EXPLAIN` (explicação das siglas, desliga com `/ctpt siglas`) e `EN_PHRASES`. |
| `Data/Portugues.lua` | Gírias e frases pt→en que faltam no pacote. |

Fluxo no jogo:
- `Incoming.lua`, `Outgoing.lua` e `Options.lua` do Chat-Translator chamam `Engine.Translate` **pelo campo, na hora da chamada**. É isso que faz o envoltório funcionar.
- Linhas recebidas em outras línguas passam por inglês (X→en→pt). Por isso a revisão en→pt vale também para elas.
- A saída pt→en também serve de pivô para outros idiomas. As regras do inglês não podem estragar inglês correto.

## O que este complemento usa do Chat-Translator (superfície de compatibilidade)

`tests/compat.lua` confere tudo isto automaticamente:
- **Motor:**
  - `Engine.Translate(text, from, to) -> out, stats`, com `stats.unknownList` e `stats.changed`
  - `Engine.Tokenize(text, keepBrackets, keepAngles)`, que devolve tokens `{kind="word"|"sep"|"num", text, script}`
  - `Engine.Runs`, `Engine.EN_IRREGULAR` e `Engine.names`
- **Dados:** `Data.Get`, `Data.Ensure`, `Data.IsComplete`
- **Utf8:** `Utf8.Normalize`, `StripAccents`, `IsUpperFirst`, `UpperFirst`, `UpperFirstAscii`, `Lower`, `Len`
- **Pacote `pt`:**
  - `slang`, `lemmas`, `forms`, `folded`, `phrases`, `phraseMax`, `enSlang`, `enPhrases`, `enRu`
  - `genderNoun` (`"m|plural"` / `"f|plural"` / `"x|plural"`), `genderNounPl` (plural → singular), `genderAdj` (`"msg|fsg|mpl|fpl"`)
  - o gancho `Reorder(items, D, toEn)`

## Testes

Não há Lua instalado. Use Python 3 + `pip install lupa` (traz o LuaJIT, que tem a semântica do Lua 5.1 do WoW) e rode tudo via `tests/runlua.py`.

```
python tests/runlua.py tests/compat.lua  ../ChatTranslator-0.9.5 .          # compatibilidade com a versão do Chat-Translator
python tests/runlua.py tests/test.lua    ../ChatTranslator-0.9.5 . [show]   # 91 ok, 0 falhas
python tests/runlua.py tests/stress.lua  ../ChatTranslator-0.9.5 .          # 2.000 erros aleatórios: ~91% certo, ~3% errado, ~6% iguais
python tests/runlua.py tests/corpus.lua  ../ChatTranslator-0.9.5 . [orig]   # 82 frases de chat nunca vistas (pt→en)
python tests/runlua.py tests/revisao.lua ../ChatTranslator-0.9.5 . limpo    # pt correto do pacote: 7.879 frases, 1 muda
python tests/runlua.py tests/revisao.lua ../ChatTranslator-0.9.5 . corpus   # en→pt de todos os pacotes: 19.770 frases, 273 revisadas
python build.py                                                              # dist/Chat-Translator-Spelling-Correction-PT-BR-<versão>.zip
```

Esses números são a **referência**. Para comparar antes/depois de uma mudança:
1. Redirecione a saída para arquivos no scratchpad.
2. Rode `diff` entre o antes e o depois.
3. Revise cada linha que mudou.

Para ver a mesma frase com e sem o corretor, use o modo `show`. Para comparar com a versão anterior do código, use `git stash`.

## Convenções

- Comentários e mensagens ao jogador em português.
- O README tem a seção principal em **English** e depois **Português**. O CurseForge exige inglês primeiro na descrição e no resumo: a página do projeto foi recusada uma vez por estar só em português. O `## Notes` do `.toc` é em inglês e o `## Notes-ptBR` em português.
- Cada versão do `CHANGELOG.md` tem uma seção **English** e uma **Português**.
- A versão segue semver e fica no `## Version` do `.toc`. O `dist/` e os zips ficam fora do git. A linha `## Interface` é a mesma do Chat-Translator.

## Skills deste projeto

- `atualizar-chattranslator`: saiu uma versão nova do Chat-Translator ou do pacote pt-BR; verificar e restaurar a compatibilidade.
- `nova-versao`: publicar uma versão (versão no `.toc`, CHANGELOG, README, testes, zip, commit/push, CurseForge).
- `ajustar-regras`: corrigir uma tradução ruim ou adicionar uma regra de ortografia, gramática ou revisão sem criar falsos positivos.
