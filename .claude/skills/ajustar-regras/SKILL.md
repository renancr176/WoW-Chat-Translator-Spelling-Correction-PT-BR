---
name: ajustar-regras
description: Use quando uma tradução sai errada por causa (ou por falta) deste complemento: palavra mal corrigida, gíria ou sigla faltando, inglês ruim na saída pt→en, ou português errado na revisão en→pt ("no guilda", "dois espada"). Também quando o usuário pedir uma regra nova de ortografia, gramática ou revisão. Ensina a escolher a camada certa, testar e provar que não há falsos positivos.
---

# Corrigir ou adicionar uma regra (PT-BR)

## 1. Reproduzir

Escreva um script no scratchpad. Copie o começo de `tests/test.lua`, que carrega o núcleo, o pacote e o complemento, e imprima:
- `Engine.Translate(frase, "pt", "en")`, com `st.spell` (correções) e `st.corrected`;
- ou `Engine.Translate(frase, "en", "pt")`, com `st.beforeRevisao` e `st.revisao` (regras usadas).

Compare com o complemento desligado (`ChatTranslatorSpellPTDB.enabled = false`) para saber se o erro vem do Chat-Translator ou do complemento. No jogo, o equivalente é `/ctpt teste <frase>` e `/ctpt en <frase>`.

## 2. Escolher a camada

| Problema | Onde |
|---|---|
| Abreviação ou erro sempre igual ("vc", "concerteza") | `Data/Corrections.lua` → `CORRECTIONS` |
| Depende da palavra vizinha ("agente precisa" → "a gente") | `Data/Corrections.lua` → `CONTEXT` (`ifNext`, `ifPrev`, `unlessPrev`) |
| Erro de digitação ou fonético genérico | `Spell.lua` (regras fonéticas e peso). Rode o `stress.lua` antes e depois |
| Gíria ou frase pt→en que o pacote não tem | `Data/Portugues.lua` |
| Sigla ou jargão en→pt | `Data/Siglas.lua` (`EN_ADD`, `EN_EXPLAIN`, `EN_PHRASES`) |
| Ordem ou forma do inglês (tempo verbal, pronome, negação) | `Grammar.lua` (`Apply` no Reorder, quando precisa saber a palavra pt de origem; `PostFix`, quando é só texto) |
| Gramática genérica do inglês (concordância, "a/an", "want go") | O complemento irmão `Chat-Translator-Output-Grammar-Correction`, não este |
| Português errado na tradução en→pt | `Revisao.lua` (regras e listas) |

Uma entrada que o pacote já conhece não deve ir para `CORRECTIONS`: o teste "Lista de correções" acusa.

## 3. Escrever a regra com cuidado

- **`Revisao.lua`:**
  - Use as tabelas do pacote (`genderNoun`, `genderNounPl`, `genderAdj`).
  - Para casos ambíguos, prefira **não agir**: listas `AMBIGUOUS`, `NOT_ADJ`, `SING_PRON`, gênero `"x"`.
  - Palavras do jogo sem gênero vão em `EXTRA_GENDER`.
  - Cada regra devolve logo depois de uma mudança; o `Apply` repete até estabilizar (`MAX_STEPS`).
- Respeite maiúsculas (`setW`/`cased`) e nunca mexa em links `|H...|h`.
- Pense nos falsos positivos clássicos já encontrados:
  - "nos" e "da" como pronome/verbo; "a gente";
  - "você estão", que é o tradutor confuso e por isso fica como está;
  - "estão vindo" (gerúndio, não adjetivo);
  - "pode não", que é diferente de "não pode";
  - "minhas costas" (plural guardado como singular na tabela);
  - "tô indo nessa".

## 4. Testar

1. Em `tests/test.lua`, acrescente:
   - o caso que motivou a regra, com resultado **exato** (`exact(...)` na revisão, `check(...)` no pt→en);
   - pelo menos um caso **negativo**: frase correta que não pode mudar. Na revisão, vai na lista `goodPt`.
2. Rode e compare com a referência (salve antes e depois no scratchpad e faça `diff`):

```
python tests/runlua.py tests/test.lua    ../ChatTranslator-0.9.5 .           # 0 falhas
python tests/runlua.py tests/revisao.lua ../ChatTranslator-0.9.5 . limpo     # referência: 1 mudança em 7.879
python tests/runlua.py tests/revisao.lua ../ChatTranslator-0.9.5 . corpus    # referência: 273 em 19.770 — revise cada linha nova do diff
python tests/runlua.py tests/corpus.lua  ../ChatTranslator-0.9.5 .           # pt→en em frases nunca vistas: nenhuma pode piorar
python tests/runlua.py tests/stress.lua  ../ChatTranslator-0.9.5 .           # se mexeu em Spell.lua ou Corrections: ~91% certo, ~3% errado
```

Critério de aceite:
- o `limpo` não ganha mudança nova;
- toda linha nova do `corpus` é melhora real;
- o estresse não piora.

Mostre ao usuário uma tabela antes → depois com saídas reais.

## 5. Depois

- Se a melhoria for genérica (por exemplo, `Spell.Correct`), pergunte se deve portar para o `Chat-Translator-Spelling-Correction-ES`.
- Para publicar, use a skill `nova-versao`.
