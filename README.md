# SAF de canola e de soja no equilíbrio geral do Brasil

Código, dados e resultados do artigo *Encadeamentos setoriais da exportação de combustível sustentável de aviação de canola e de soja no Brasil: uma análise de equilíbrio geral*, trabalho final da disciplina PE182-I Equilíbrio Geral (Unicamp, 2º semestre de 2026).

O estudo compara a exportação do mesmo volume de combustível sustentável de aviação (SAF), produzido pela rota HEFA a partir de canola ou de soja. A atividade HEFA entra como setor latente em um modelo de equilíbrio geral computável do Brasil: estático, de economia aberta, com 30 setores e base em 2021. Por litro de SAF, a atividade compra grão e outros insumos, vende farelo e coprodutos combustíveis no mercado interno e exporta o SAF.

## Conteúdo

| Pasta | O que contém |
|---|---|
| [`modelo/`](modelo) | Código GAMS com a atividade HEFA, planilha de dados da atividade, matriz de 2021 e lançadores da rodada |
| [`resultados/`](resultados) | Rodada completa `20261211T033608Z`: tabelas CSV, GDX, relatório em HTML e PDF, listagem e log do GAMS |
| [`figuras/`](figuras) | As cinco figuras do artigo em SVG, com e sem legenda, os dados de cada gráfico e as legendas |
| [`dados/`](dados) | Dados públicos de origem da planilha: Conab, IBGE, BCB, Comex Stat e SICV Brasil |
| [`scripts/`](scripts) | Scripts das figuras, utilitários de gráficos e planilhas e comparação entre rodadas |
| [`modelo-base/`](modelo-base) | Modelo da disciplina sem a atividade HEFA, para comparação |

## Requisitos

- Windows com Windows PowerShell e permissão de escrita na pasta extraída.
- GAMS 54 com licença válida para a dimensão do modelo e o solver IPOPT. O modelo é resolvido como sistema de equações não lineares (CNS).
- Microsoft Excel, usado pelo `gdxxrw` para ler as planilhas.
- R 4.x para os gráficos e para a regeneração opcional da planilha. Os gráficos usam `pacman`, `ggplot2`, `dplyr`, `tidyr`, `scales`, `systemfonts`, `svglite`, `showtext` e `sysfonts`. A planilha usa `openxlsx` e `jsonlite`. Instale os pacotes do R antes de reproduzir em um computador sem acesso à internet.
- Python 3 com Pillow e Times New Roman do Windows para regenerar os esquemas das figuras 1 e 2.
- Microsoft Edge ou Word para exportar o PDF automaticamente. O GAMS também grava o relatório em HTML.

## Como reproduzir

**1. Rodar o modelo.** Extraia ou clone o repositório inteiro, mantendo suas subpastas. Abra [RODAR.cmd](RODAR.cmd) na raiz do repositório. No terminal aberto na mesma pasta:

```powershell
.\RODAR.cmd
```

O lançador cria `resultados/<data UTC>/`, copia o código e as planilhas para lá e roda o GAMS nessa pasta. Use `-Gams "<caminho do gams.exe>"` para indicar outro GAMS e `-SoCompilar` para conferir apenas a sintaxe. O GAMS é encontrado em `C:\GAMS\54\gams.exe` ou no `PATH`. Feche as planilhas antes de rodar. O lançador da raiz associa temporariamente uma letra de unidade livre à pasta do repositório. O GAMS e o Excel recebem caminhos curtos, e as saídas ficam no `resultados/` do próprio repositório. A associação é removida ao término. O fluxo completo foi testado em uma pasta local de 249 caracteres com espaços e acento. Se o próprio Windows impedir a extração ou a abertura do lançador, extraia o pacote em uma pasta mais curta. Com licença de rede, rode um GAMS por vez e não interrompa a execução.

**2. Refazer as figuras.** Na raiz do repositório:

```powershell
python scripts/figuras/gerar-esquemas-artigo.py figuras-novas
python scripts/figuras/gerar-esquemas-artigo.py figuras-novas --sem-legenda
Rscript --encoding=UTF-8 scripts/figuras/gerar-figuras-artigo.R . figuras-novas
```

Sem carimbo explícito, os scripts usam a rodada válida mais recente em `resultados/`. Para fixar uma rodada, acrescente o carimbo UTC: `--rodada 20261211T033608Z` no Python ou um terceiro argumento no R. Os scripts não gravam sobre arquivos existentes.

Se o R apresentar um erro de codificação de caminho com acentos, ajuste a localidade no PowerShell antes de executar o Rscript:

```powershell
$env:LC_ALL = "English_United States.utf8"
$env:LANG = "en_US.UTF-8"
```

**3. Regerar a planilha de dados (opcional).** Na pasta `modelo`:

```powershell
Rscript --encoding=UTF-8 gerar_planilha_dados_hefa.R
```

O script lê `dados/`, monta a planilha e chama `recalcular_planilha.ps1` para o Excel calcular as fórmulas. Ele não grava sobre `Dados_HEFA_20261210.xlsx`; mova o arquivo existente antes.

## Rodada incluída

As cópias públicas do log e da listagem usam caminhos relativos e omitem os identificadores da licença usada na execução original.

A rodada `20261211T033608Z` usa exatamente o código de `modelo/`. Ela reproduz a rodada `20261211T023656Z`, citada no trabalho: o GDX de resultados e as 12 tabelas CSV coincidem. Diagnóstico:
- 24 cenários válidos, 81 passos de solução, todos com término normal;
- resíduo contábil máximo de 1,56 × 10⁻⁷;
- o Teste 1 reproduz o equilíbrio de 2021.

| Grupo | O que muda | Rotas | Fechamento externo | Cenários |
|---|---|---|---|---:|
| Testes | Nada (T1), numerário +10% (T2), dotações +10% (T3) | sem SAF | câmbio fixo | 3 |
| Projeto | 8.209.795 L/ano de SAF | canola e soja | câmbio fixo | 2 |
| Expansão | 1,5 bilhão de L/ano de SAF | canola e soja | câmbio fixo | 2 |
| Expansão | 1,5 bilhão de L/ano de SAF | canola e soja | poupança externa fixa | 2 |
| Custo da canola | Farelo a 60%, esmagamento por t de óleo, as duas mudanças | canola | câmbio fixo | 3 |
| Elasticidades | Armington e CET de S1 e S8 × 0,6 e × 1,4, separadas e juntas | canola e soja | câmbio fixo | 12 |

| Tabela | Conteúdo |
|---|---|
| `tab_R1_Diagnostico.csv` | Estado do solver, passos e resíduos por cenário |
| `tab_R2_Macro.csv` · `tab_R2_Var_macro.csv` | Agregados macroeconômicos em nível e em variação |
| `tab_R3_Setor.csv` · `tab_R3_Var_setor.csv` | Resultados por setor em nível e em variação |
| `tab_R4_Custo_litro.csv` | Composição do preço requerido do SAF |
| `tab_R5_PIB_litro.csv` | Contribuições ao PIB em volume por litro |
| `tab_R6_Fisico.csv` | Balanço físico de grão, óleo, farelo e coprodutos |
| `tab_R7_Fiscal.csv` | Arrecadação por tributo |
| `tab_R8_Vetor.csv` | Vetor da atividade HEFA por litro |
| `tab_estH.csv` · `tab_testeH.csv` | Escalares da calibração e testes de consistência |

## Dados

A planilha `modelo/Dados_HEFA_20261210.xlsx` reúne as entradas da atividade HEFA, as fórmulas e a fonte de cada valor. A linha 4 de cada aba indica a fonte. O GAMS lê as abas 3.1 e 3.2. As bases públicas de origem estão em [`dados/`](dados), com a proveniência de cada arquivo.

A matriz `IO_M7.xlsx`, de 2021, foi fornecida na disciplina e está sem alterações.

O diretório `modelo-base/` preserva o exercício original e sua configuração MCP/PATH para referência. O [lançador da raiz](RODAR.cmd) executa o modelo do artigo com CNS/IPOPT.

## Licença

Ainda não definida.
