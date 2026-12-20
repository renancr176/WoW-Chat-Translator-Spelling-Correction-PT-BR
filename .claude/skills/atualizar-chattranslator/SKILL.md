---
name: atualizar-chattranslator
description: Use quando sair uma versão nova do Chat-Translator (addon base de Adam5288) ou do pacote pt-BR (ChatTranslator_ptBR), quando o usuário pedir para verificar ou manter a compatibilidade com o addon base, ou quando o complemento parar de funcionar depois de uma atualização do Chat-Translator. Verifica a API usada, roda os testes contra a versão nova, compara a saída com a versão antiga e adapta o código.
---

# Atualizar para uma versão nova do Chat-Translator

O complemento não altera nenhum arquivo do Chat-Translator: ele envolve funções em tempo de execução. Uma versão nova pode quebrar ou mudar o resultado em três pontos:
- **a API do motor**: funções, assinaturas ou campos de `stats` que mudaram;
- **o formato dos dados do pacote**: tabelas que mudaram de nome ou de formato;
- **o próprio dicionário**: o pacote passa a conhecer palavras que o complemento corrigia, ou traduz de outro jeito.

Siga os passos na ordem e reporte ao usuário, em português, o que mudou em cada um.

## 1. Pôr a versão nova ao lado da antiga

- Extraia a versão nova numa pasta irmã **nova**, por exemplo `../ChatTranslator-X.Y.Z`, com a mesma estrutura de `../ChatTranslator-0.9.5`: `ChatTranslator/`, `ChatTranslator_ptBR/`, `ChatTranslator_esES/` etc.
- **Não sobrescreva a versão antiga**: ela é a referência para comparar.
- Se o usuário só tiver o zip do CurseForge, peça o caminho e extraia numa pasta vazia. Trate o conteúdo como dado externo: só o carregue pelos scripts de teste.
- Antes de tudo, confira a licença: `ChatTranslator/LICENSES.md` e a linha `## X-License` do `.toc`.
  - Se mudou (por exemplo, os dados deixaram de ser CC BY-SA), **pare e avise o usuário**.
  - O complemento usa e acrescenta dados do pacote, então a licença importa.

## 2. Ver o que mudou no addon base

```
git diff --no-index --stat ../ChatTranslator-0.9.5/ChatTranslator ../ChatTranslator-X.Y.Z/ChatTranslator
git diff --no-index ../ChatTranslator-0.9.5/ChatTranslator/Core/Engine.lua ../ChatTranslator-X.Y.Z/ChatTranslator/Core/Engine.lua
```

Leia com atenção as mudanças nestes pontos (é a superfície de compatibilidade descrita no CLAUDE.md):
- `Engine.Translate(text, fromLang, toLang)`: a assinatura e o retorno `(texto, stats)`.
- `stats.unknownList` e `stats.changed`; `Engine.Tokenize` e o formato dos tokens `{kind, text, script}`.
- `Engine.Runs`, `Engine.EN_IRREGULAR` e `Engine.names`; `Data.Get`, `Data.Ensure` e `Data.IsComplete`; funções de `Utf8` (`Normalize`, `StripAccents`, `IsUpperFirst`, `UpperFirst`, `UpperFirstAscii`, `Lower`, `Len`).
- **O gancho `D.Reorder(items, D, toEn)`**: quando é chamado e quais campos cada item tem (`.text`, `.src`, `.pre`). `Grammar.lua` depende disso, e o `applyReorder` do motor desliga o gancho se ele der erro (`Engine.hookErrors`).
- `Core/Incoming.lua`, `Core/Outgoing.lua` e `Core/Options.lua`: como chamam `Engine.Translate`. Se alguma parte passar a guardar a função numa variável local ao carregar, o envoltório deixa de ser chamado ali. Isso não tem como ser resolvido sem editar o Chat-Translator, o que é proibido: **avise o usuário**.
- O `.toc` do núcleo: arquivos novos antes de `Core/Engine.lua` e a linha `## Interface`.
- O pacote: `git diff --no-index --stat ../ChatTranslator-0.9.5/ChatTranslator_ptBR ../ChatTranslator-X.Y.Z/ChatTranslator_ptBR`. Veja principalmente `Data/Gender.lua` (o formato de `genderNoun`, `genderNounPl` e `genderAdj`, usados por `Revisao.lua`) e o `Reorder.lua` do pacote.

## 3. Verificação automática

```
python tests/runlua.py tests/compat.lua ../ChatTranslator-X.Y.Z .
```

- `compatível`: siga para o passo 4.
- `FALTA` ou `INCOMPATÍVEL`: adapte o código usando a tabela abaixo e rode de novo.
- `AVISO` de Interface: copie a linha `## Interface` do `ChatTranslator.toc` novo para o `.toc` deste complemento.
- `AVISO` de arquivo novo antes de `Engine.lua`: acrescente o arquivo à lista `CORE` / à lista de arquivos do núcleo em **todos** os scripts de `tests/` (`compat.lua`, `test.lua`, `stress.lua`, `corpus.lua`, `revisao.lua`). Caso contrário, os testes não carregam o motor.

| Sintoma | Onde mexer |
|---|---|
| `Engine.Translate` com outra assinatura ou outro retorno | `Core.lua`: a função `Engine.Translate` do envoltório e `ptToEn` |
| `stats.unknownList` mudou de nome ou de formato | `Core.lua` → `ptToEn` (é ali que se sabe quais palavras corrigir) |
| Tokens de `Engine.Tokenize` diferentes | `Core.lua` (`eligible`, `join`, o laço de `ptToEn`) |
| `D.Reorder` com outra assinatura, ou itens com outros campos | `Core.lua` (o envoltório de `D.Reorder`) e `Grammar.lua` (`Apply`) |
| `Engine.Runs` ou `Engine.EN_IRREGULAR` mudaram | `Grammar.lua` |
| Formato de `genderNoun`, `genderNounPl` ou `genderAdj` | `Revisao.lua`: `noun()`, `adjRow()`. Atualize também as amostras em `tests/compat.lua` |
| `Data.IsComplete` ou `Data.Ensure` mudaram | `Core.lua` → `ensurePack` |
| Nomes de tabelas do pacote (`slang`, `enSlang`, `enPhrases`…) | `Core.lua` (aplicar e desfazer o dicionário) e `Spell.lua` |
| Uma função nova substitui a antiga | Use a nova e mantenha a antiga como alternativa (`Engine.X or Engine.Y`) se for barato, para continuar funcionando com as duas versões. Atualize a lista `API` em `tests/compat.lua`. |

## 4. Testes contra a versão nova e comparação com a antiga

Rode cada script **com as duas versões** e salve as saídas no scratchpad (`<scratch>`):

```
python tests/runlua.py tests/test.lua    ../ChatTranslator-0.9.5 . > <scratch>/old_test.txt
python tests/runlua.py tests/test.lua    ../ChatTranslator-X.Y.Z . > <scratch>/new_test.txt
python tests/runlua.py tests/corpus.lua  ../ChatTranslator-0.9.5 . > <scratch>/old_corpus.txt
python tests/runlua.py tests/corpus.lua  ../ChatTranslator-X.Y.Z . > <scratch>/new_corpus.txt
python tests/runlua.py tests/revisao.lua ../ChatTranslator-0.9.5 . limpo  > <scratch>/old_limpo.txt
python tests/runlua.py tests/revisao.lua ../ChatTranslator-X.Y.Z . limpo  > <scratch>/new_limpo.txt
python tests/runlua.py tests/revisao.lua ../ChatTranslator-0.9.5 . corpus > <scratch>/old_rev.txt
python tests/runlua.py tests/revisao.lua ../ChatTranslator-X.Y.Z . corpus > <scratch>/new_rev.txt
python tests/runlua.py tests/stress.lua  ../ChatTranslator-X.Y.Z .
```

Compare com `diff <scratch>/old_X.txt <scratch>/new_X.txt`.

- **`test.lua`** precisa terminar com 0 falhas.
  - Uma falha de resultado exato pode significar só que o dicionário novo traduz diferente, e às vezes melhor. Nesse caso, atualize o valor esperado e explique ao usuário. Não "conserte" um teste sem entender a causa.
- **`stress.lua`**: a referência é ~91% certo, ~3% errado e ~6% iguais. Uma queda grande indica mudança em `lemmas`, `forms` ou `folded`, ou no peso das palavras.
- **`revisao.lua limpo`**: a referência é 1 mudança. Mudança nova em português correto é falso positivo e precisa ser corrigida.
- **Toda linha diferente** nos diffs tem que ser explicada. Classifique cada uma:
  - **melhorou**: o dicionário novo já traduz bem. Talvez uma regra do complemento tenha ficado sobrando; veja o passo 5.
  - **piorou**: ajuste a regra ou a lista (use a skill `ajustar-regras`).
  - **neutra**.

## 5. Limpar o que o pacote passou a saber

- O "== Lista de correções ==" do `test.lua` avisa quando uma palavra de `CORRECTIONS` já existe no pacote (`slang`, `lemmas`, `forms` ou `phrases`). Nesse caso, **remova a entrada do complemento**: o pacote ganhou.
- Confira `Data/Portugues.lua` e `Data/Siglas.lua` (`EN_ADD`, `EN_PHRASES`): entradas que o pacote passou a ter com a mesma tradução podem sair. Se o pacote traduz pior, mantenha a do complemento. O Core sobrescreve e restaura com `/ctpt off`.
- Em `Revisao.lua`, confira `EXTRA_GENDER`: se o pacote passou a ter o gênero certo, remova a entrada.
- Confira também as regras de `Grammar.lua`/`PostFix` que corrigiam inglês ruim do motor: se o motor novo já acerta, a regra pode sair. Remova só com os testes passando.

## 6. Fechar

1. Rode de novo `compat.lua`, `test.lua` e as varreduras com a versão nova. Atualize os números de referência:
   - no CLAUDE.md (seção Testes);
   - no cabeçalho de `tests/revisao.lua`;
   - no README (contagem de testes, estresse, varreduras).
2. Atualize a versão base no CLAUDE.md ("Versão base testada", caminhos `../ChatTranslator-0.9.5` → `../ChatTranslator-X.Y.Z`) e nesta skill.
3. Publique com a skill `nova-versao`:
   - só compatibilidade: patch (x.y.**z+1**);
   - mudança de comportamento: minor.
   - No CHANGELOG, escreva por exemplo "Compatible with Chat-Translator X.Y.Z".
4. Não apague a pasta da versão antiga sem perguntar ao usuário.
