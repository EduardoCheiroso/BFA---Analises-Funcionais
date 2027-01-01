# BFA — Análises Funcionais

Software desktop nativo, **100% offline-first**, desenvolvido em **Lazarus / Free Pascal (LCL)** para **Análise Funcional do Comportamento** na Psicologia e na Análise do Comportamento.

Pensado tanto para **profissionais da Psicologia** (na prática clínica, organizacional e de supervisão) quanto para **estudantes** que querem aprender e treinar a construção de Análises Funcionais na prática, o BFA reúne em um único programa registro estruturado de contingências, grafos interativos, ferramentas de OBM e uma função independente de **Quadro Livre / Quadro Branco interativo** — versátil o suficiente para criar até **Mapas Mentais, Mapas Conceituais e Organogramas** (com imagens portáveis e exportação em PNG, JPG, PDF e SVG), podendo ser usado livremente mesmo fora de um caso clínico.

O BFA foi projetado para lidar com análises funcionais extensas com fluidez, segurança local e portabilidade — sem nuvem obrigatória, sem contas e sem telemetria.

---

## Principais recursos

### Análise Funcional e Registro Clínico
- **Tabela de Contingências (`A → R → C`)**: registro estruturado de antecedentes, respostas, consequências, função, fase, contexto e observações, com edição sincronizada em tempo real com o grafo.
- **Diagrama `A → R → C` e Grafo Interativo**: visualização nos modos **Cartões** e **Solto**, com nós arrastáveis, setas flexíveis com desvio automático de obstáculos, retroalimentações tracejadas, pontos de dobra manuais, auto-organização (*Em camadas*, *Linha reta* ou *Manter livre*), zoom e pilha global de Desfazer/Refazer (`Ctrl+Z` / `Ctrl+Y`).
- **Painéis retráteis**: **Análises Descritivas** (`Ctrl+D`, contagens de frequência, padrões e comparação entre fases) e **Caderno de Hipóteses** (`Ctrl+B`), além de barra de símbolos da Análise do Comportamento (`Sᴰ`, `S^Δ`, `Sᴿ⁺`, `Sᴿ⁻`, `Sᴾ⁺`, `Sᴾ⁻`, etc.).
- **Pinpoints & OBM**: aba dedicada para *Queixas → Evidências → Medidas*, *Pinpoints & Recorte Prioritário*, *Timeline `A → B → A'`*, *Plano de Intervenção* e **Organograma Funcional** interativo.
- **Armazenamento local e criptografia opcional**:
  - Salva em JSON UTF-8 com escrita atômica (`.tmp`) e rotação automática de backups.
  - Proteção opcional por senha com envelope autenticado `ACENC001` (**Argon2id + XChaCha20-Poly1305** via `libsodium` carregada dinamicamente). A proteção por senha aplica-se aos arquivos de casos clínicos (`.bfa`), enquanto o Quadro Branco independente (`.bfaboard`) é salvo em JSON padrão.

### Quadro Branco Interativo (Independente)
- **Aba dedicada (`Alt+Q`)** 100% isolada do caso clínico, com arquivo próprio (`.bfaboard`) e pilha independente de Desfazer/Refazer.
- **Formas e anotações**: post-its, retângulos, elipses, texto livre, traço à mão livre, borracha e conectores magnéticos (*Reto* e *Cotovelo*) com âncoras nas 4 bordas.
- **Imagens portáveis (PNG/JPG)**: embutidas diretamente no arquivo `.bfaboard`, com recorte interativo não destrutivo, cantos arredondados ou máscara circular, ajustes de brilho e contraste, rotação (`-90°/+90°`), espelhamento horizontal/vertical, opacidade e borda opcional.
- **Exportação do Quadro Branco**: **PNG** (fundo transparente, branco ou tema), **JPG**, **PDF** e **SVG**.

### Exportação do Caso Clínico
- **CSV** (tabela de contingências), **SVG / PNG / JPG** (grafo e organograma funcional), **PDF** (relatório completo), **Markdown** e **Word (`.docx`)** (caderno e relatório).
- Interface com tema claro/escuro, tamanho de fonte ajustável e modo tela cheia (`F11`).

---

## Privacidade e Acesso à Internet

O BFA é um aplicativo **100% offline-first**:

- Todos os dados de casos, quadros brancos e preferências ficam armazenados exclusivamente no dispositivo do usuário.
- O aplicativo **nunca** envia dados clínicos, telemetria, estatísticas de uso ou informações da máquina para servidores externos.
- O aplicativo **nunca** acessa a internet automaticamente ao iniciar.
- A única conexão de rede existente ocorre **exclusivamente quando o usuário clica manualmente** em **Ajuda → Verificar atualizações…** (ou no botão *Verificar atualizações…* na aba *Sobre*). Essa consulta faz apenas um `GET` público à API de releases do GitHub para comparar a versão instalada com a última release publicada. Caso haja atualização, o programa apenas exibe o resumo e oferece um botão para abrir a página oficial no navegador — **nenhum executável é baixado ou instalado automaticamente**.

---

## Transparência de Desenvolvimento

O código-fonte deste projeto foi desenvolvido com apoio de **Inteligência Artificial**, sob acompanhamento contínuo, revisão e testes realizados por um humano. Todas as decisões criativas, clínicas, conceituais, de produto, arquitetura funcional e experiência do usuário (UX) foram definidas e conduzidas pelo criador do projeto.

---

## Aviso Ético e Profissional

O BFA é uma **ferramenta de apoio ao registro, estudo, supervisão e prática profissional** em Psicologia e Análise do Comportamento.

- O aplicativo **não realiza diagnóstico**, **não substitui a avaliação nem o julgamento clínico** e suas contagens descritivas **não constituem prova experimental**.
- O **sigilo profissional**, a proteção de dados sensíveis (recomenda-se anonimização dos casos e uso da criptografia com senha), o backup e todo o **manejo clínico** são de responsabilidade exclusiva do profissional usuário.

---

## Baixar e Usar

Os executáveis prontos para **Linux (64 bits)** e **Windows (64 bits)** podem ser baixados diretamente na aba **Releases** deste repositório no GitHub:

- **Windows (64 bits):** baixe o `BFA.exe` (mantenha `libsodium.dll` 64 bits na mesma pasta caso deseje utilizar a proteção por senha).
- **Linux (64 bits):** baixe o executável `BFA`, conceda permissão de execução (`chmod +x BFA`) e execute. Para proteção por senha, certifique-se de ter a `libsodium` instalada no sistema.

Para conhecer o funcionamento rapidamente sem inserir dados reais, utilize **Ajuda → Abrir caso de exemplo…** dentro do aplicativo.

---

## Compilação a partir do Código-Fonte

### Requisitos
- **Lazarus 4.0+** e **Free Pascal (FPC 3.2.2+)** com **LCL**.
- **Linux (Debian / Ubuntu / derivados):**
  ```bash
  sudo apt install lazarus libgtk2.0-dev libsodium-dev
  ```
- **Windows:**
  - Lazarus/FPC para Windows (64 bits) ou cross-compiler `x86_64-win64` no Linux.
  - A verificação manual de atualizações no Windows utiliza a API nativa **WinINet** do próprio sistema operacional, **sem depender de DLLs externas do OpenSSL**.
  - Para habilitar a criptografia opcional por senha no Windows, mantenha `libsodium.dll` (64 bits) na mesma pasta do executável `BFA.exe`.

### Comandos de compilação

```bash
# Linux 64 bits (Release)
lazbuild -B --bm=Release BFA.lpi

# Windows 64 bits (Release / cross-compile)
lazbuild -B --bm=Release-Win64 BFA.lpi
```

Também é possível abrir o arquivo `BFA.lpi` diretamente na IDE do Lazarus, selecionar o modo de compilação desejado (`Release` ou `Release-Win64`) e compilar normalmente.

---

## Licença

Este projeto é software livre, distribuído sob a licença **GNU General Public License v3.0 (GPL-3.0)**. Consulte o arquivo [LICENSE](LICENSE) para mais detalhes.
