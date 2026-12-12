# Dados de origem

Cópias das bases públicas usadas na planilha `modelo/Dados_HEFA_20261210.xlsx`. O arquivo [`proveniencia-das-fontes.json`](proveniencia-das-fontes.json) registra a origem, o tamanho e o SHA-256 de cada arquivo.

## conab

[Série histórica da canola](https://www.gov.br/conab/pt-br/atuacao/informacoes-agropecuarias/safras/series-historicas/graos/canola/), arquivada em 28/10/2026.
- A planilha oficial está em `.xls`, e as extrações de produção, área e produtividade, em CSV.
- As unidades são mil toneladas, mil hectares e kg/ha.
- A linha BRASIL registra 195,5 mil t em 2024 e 344,8 mil t em 2025. Um quarto do aumento, 37.325 t de grão, define o cenário de projeto de 8.209.795 L/ano de SAF, a 219,954 L/t.

## precos-2021

| Arquivo | Uso |
|---|---|
| `ibge_pia-produto-2021.xlsx` | Pesquisa Industrial Anual – Produto 2021, produto 1041.2120. Valor unitário do farelo de soja de R$ 2.223,19/t. |
| `bcb_2021_ptax-diaria-venda.json` | Dólar de venda diário de 2021 (SGS 1), para converter referências em dólares. |
| `bcb_2019-2021_igp-di-mensal.json` | IGP-DI mensal de 2019 a 2021 (SGS 190). Razão de 1,4389 entre as médias de 2021 e de 2019, usada para corrigir os custos industriais. |
| `comissao-europeia_2021_oleaginosas-alemanha.json` | Preços de oleaginosas e derivados na Alemanha em 2021. Comparação externa para os farelos de colza e de soja. |

Os preços dos grãos vêm do Informativo Conjuntural da Emater/RS de 28/10/2021: canola em Ijuí e Santa Rosa e soja na média do Rio Grande do Sul. O farelo de canola vale 75% do farelo de soja, relação histórica registrada pela Embrapa Trigo (De Mori et al., 2014). Esses documentos são citados na planilha e não estão copiados aqui.

## comex-stat

Respostas da API do Comex Stat, com endpoint, data de consulta e filtros.
- **2021:** exportações e importações. A nafta (NCM 27101241) recebe o valor FOB das importações, de US$ 557,53/t.
- **2024 e 2025:** exportações de farelo de colza (NCM 23064100), apenas para comparação.

Para reproduzir, some `metricFOB` e `metricKG` por ano, direção e NCM e divida o valor pelo peso em toneladas.

## balanco-fisico

Inventário do SICV Brasil para o esmagamento de canola no Sul em 2019: 0,34 kg de óleo bruto e 0,60 kg de farelo por kg de grão. Os demais coeficientes físicos e os custos industriais vêm da literatura citada na planilha (Capaz et al., 2021; Silva Capaz, 2021; Lamas et al., 2026).
