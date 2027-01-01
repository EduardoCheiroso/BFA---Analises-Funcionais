# Formato de Arquivo — BFA (Análise Funcional do Comportamento)

Este documento descreve o formato portátil utilizado pelo **BFA v1.0.0** para armazenar casos clínicos, comportamentos-alvo, contingências (`A → R → C`), layout do grafo interativo (modos **Cartões** e **Solto**) e caderno de hipóteses.

## 1. Formato Claro (JSON UTF-8 sem BOM)

Quando nenhuma senha está definida, o arquivo é salvo em JSON UTF-8 sem BOM, indentado para facilitar auditoria, versionamento e interoperabilidade.

### Estrutura Raiz (`TDocumentoAC`)

```json
{
  "versao_formato": 1,
  "criado_em": "2026-12-15T13:30:00",
  "atualizado_em": "2026-12-17T19:00:00",
  "configuracoes": {
    "tema_escuro": true,
    "snap_grade": true,
    "tamanho_grade": 20,
    "ultimo_caso_id": "c-...",
    "mostrar_minimapa": true,
    "caderno_aberto": true,
    "largura_caderno": 340,
    "analises_aberto": true,
    "largura_analises": 280,
    "mostrar_barra_simbolos": false,
    "tamanho_fonte": 10,
    "modo_grafo_solto": false,
    "janela_salva": true,
    "janela_x": 140,
    "janela_y": 80,
    "janela_largura": 1360,
    "janela_altura": 820,
    "janela_estado": "normal",
    "larguras_colunas": [50, 104, 118, 165, 230, 230, 230, 118, 200]
  },
  "casos": [
    {
      "id": "c-550e8400-e29b-41d4-a716-446655440000",
      "codigo": "CASO-001",
      "observacoes": "Observações gerais do caso (sem dados identificáveis desnecessários).",
      "criado_em": "2026-12-15T13:30:00",
      "comportamentos": [
        {
          "id": "b-...",
          "nome": "Esquiva de tarefa",
          "definicao_operacional": "Afastar-se da mesa ou mudar de assunto ao receber demanda acadêmica.",
          "cor_hex": "#1D6FD8",
          "status": "ativo"
        }
      ],
      "linhas": [
        {
          "id": "l-...",
          "numero_curto": 1,
          "comportamento_id": "b-...",
          "data": "2026-12-15",
          "fase": "Linha de Base",
          "antecedente": "Apresentação de atividade escrita complexa (Sᴰ)",
          "resposta": "Levanta da cadeira e pede para ir ao banheiro",
          "consequencia": "Adia a execução da tarefa por 10 minutos",
          "funcao": "Sᴿ⁻",
          "operacao_motivadora": "Privação de sono / alta dificuldade da tarefa",
          "contagem": 3,
          "liga_se_a": ["l-..."],
          "ligacoes": [
            {
              "destino_id": "l-...",
              "modo": "curva",
              "rotulo": "liga-se a",
              "cor": "#2F75FF",
              "espessura": 2,
              "z_ordem": "tras",
              "pontos": [
                {"x": 420.0, "y": 140.0}
              ]
            }
          ],
          "observacoes": "Ocorre com maior frequência no período da tarde.",
          "historico": [
            "2026-12-15T13:35:00 | Linha criada"
          ]
        }
      ],
      "posicoes_grafo": [
        {
          "linha_id": "l-...",
          "x": 80.0,
          "y": 80.0,
          "largura": 290.0,
          "altura": 175.0
        },
        {
          "linha_id": "l-...#A",
          "x": 80.0,
          "y": 80.0,
          "largura": 215.0,
          "altura": 108.0
        },
        {
          "linha_id": "l-...#R",
          "x": 343.0,
          "y": 80.0,
          "largura": 215.0,
          "altura": 108.0
        },
        {
          "linha_id": "l-...#C",
          "x": 606.0,
          "y": 80.0,
          "largura": 215.0,
          "altura": 108.0
        }
      ],
      "notas_caderno": [
        {
          "id": "n-...",
          "tipo": "hipotese_funcional",
          "status": "aberta",
          "texto": "Possível manutenção por fuga de demanda aversiva conforme #1.",
          "referencias": ["#1"],
          "data_hora": "2026-12-15T13:40:00"
        }
      ]
    }
  ]
}
```

### Campos Opcionais de `configuracoes` e Preferências Locais (`bfa.prefs.json`)
- Todos os campos de `configuracoes` são **opcionais**. Quando ausentes (como em arquivos antigos), o BFA aplica padrões seguros (`tema_escuro = true`, `caderno_aberto = true`, `analises_aberto = true`, `tamanho_fonte = 10`, `roteamento_ortogonal = false`, etc.).
- O campo `"ligacoes"` em cada linha também é **opcional**: armazena modo de roteamento (`"curva"` ou `"ortogonal"`), rótulo, cor, espessura, ordem Z (`"tras"` ou `"frente"`) e pontos de dobra manuais (`"pontos"`). Arquivos antigos sem `"ligacoes"` abrem normalmente usando roteamento automático com desvio de nós.
- O aplicativo também mantém `bfa.prefs.json` ao lado do executável (ou no diretório de configuração do usuário caso a pasta seja somente leitura) para lembrar tema, tamanho/posição/estado da janela (`normal`, `maximizada`, `tela_cheia`), larguras de painéis e tamanho da fonte entre sessões.

### Convenção de Identificadores e Posições no Grafo
- `c-<uuid>`: Caso clínico (`TCaso`)
- `b-<uuid>`: Comportamento-alvo (`TComportamento`)
- `l-<uuid>`: Linha de contingência (`TLinha`)
- `n-<uuid>`: Nota do caderno de hipóteses (`TNotaCaderno`)
- Em `posicoes_grafo` (sem alterar o esquema):
  - `"linha_id": "<idDaLinha>"` armazena a posição do cartão unificado (modo **Cartões**).
  - `"linha_id": "<idDaLinha>#A"`, `"<idDaLinha>#R"` e `"<idDaLinha>#C"` armazenam as posições independentes de Antecedente, Resposta e Consequência (modo **Solto**).

### Retrocompatibilidade (`CamposExtras`)
Quaisquer campos JSON desconhecidos são preservados integralmente em `CamposExtras` durante leitura e regravação.

### Escrita Atômica e Rotação de Backups
Ao salvar `<arquivo>`:
1. O conteúdo é gravado integralmente em `<arquivo>.tmp`.
2. Os backups existentes são rotacionados (`.bak4 → .bak5`, `.bak3 → .bak4`, `.bak2 → .bak3`, `.bak1 → .bak2`, `<arquivo> → .bak1`).
3. `<arquivo>.tmp` é renomeado atomicamente para `<arquivo>`.

---

## 2. Formato Criptografado (`ACENC001`)

Quando uma senha é definida e `libsodium` (`libsodium.dll` no Windows; `libsodium.so`, `libsodium.so.26` ou `libsodium.so.23` no Linux) está presente, o JSON UTF-8 é criptografado em um envelope binário autenticado:

| Offset | Tamanho | Tipo | Descrição |
|-------:|--------:|------|-----------|
| 0 | 8 bytes | ASCII | Magic `ACENC001` |
| 8 | 4 bytes | `UInt32` LE | Flags/Algoritmo (`1` = Argon2id13 + XChaCha20-Poly1305-IETF) |
| 12 | 8 bytes | `UInt64` LE | `OpsLimit` do Argon2id (padrão: `2`) |
| 20 | 8 bytes | `UInt64` LE | `MemLimit` em bytes do Argon2id (padrão: `67108864` = 64 MiB) |
| 28 | 16 bytes | Bytes | `Salt` aleatório (`crypto_pwhash_SALTBYTES`) |
| 44 | 24 bytes | Bytes | `Nonce` aleatório (`crypto_aead_xchacha20poly1305_ietf_NPUBBYTES`) |

**Total do cabeçalho:** `68 bytes` (autenticado integralmente como AAD).

## 3. Exportações

Todas as exportações (CSV, SVG, PNG, JPG, PDF, Markdown e DOCX) são geradas **sempre descriptografadas** para visualização, supervisão clínica e compartilhamento controlado pelo profissional.
