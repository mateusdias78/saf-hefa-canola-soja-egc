# Legendas dos esquemas e gráficos

Os SVGs sem legenda permitem inserir título, nota e fonte como texto editável no artigo.
As versões completas já incluem esses elementos.

## Figura 1. Estrutura de um setor do modelo

**Nota.** A estrutura se repete nos 30 setores. A linha tracejada indica as compras entre setores. A demanda final reúne consumo das famílias, consumo do governo e investimento.

**Fonte.** Elaboração própria.

[SVG completo](com-legenda/figura1_arvore-egc.svg) · [SVG sem legenda](sem-legenda/figura1_arvore-egc.svg)

## Figura 2. Atividade HEFA, choques de exportação e fechamentos externos

**Nota.** O projeto usa câmbio fixo. A expansão testa os dois fechamentos. O HEFA compra insumos e vende coprodutos nos mercados de bens compostos. S8 é outros alimentos e S12, refino de petróleo e coquerias.

**Fonte.** Elaboração própria.

[SVG completo](com-legenda/figura2_atividade-hefa.svg) · [SVG sem legenda](sem-legenda/figura2_atividade-hefa.svg)

## Figura 3. Composição do preço requerido do SAF por rota

**Nota.** Esmagamento e conversão incluem os fretes do grão e do óleo, respectivamente. Os outros créditos vêm do diesel verde, da nafta e das correntes leves.

**Fonte.** Elaboração própria com dados da rodada GAMS `20261211T033608Z`, tabela `tab_R8_Vetor.csv`.

[SVG completo](com-legenda/figura3_cascata-preco-saf.svg) · [SVG sem legenda](sem-legenda/figura3_cascata-preco-saf.svg)

## Figura 4. Variação da produção original na expansão

**Nota.** Expansão de 1.500 milhões de litros de SAF por rota. A produção dos setores originais exclui os coprodutos da atividade HEFA.

**Fonte.** Elaboração própria com dados da rodada GAMS `20261211T033608Z`, tabela `tab_R3_Var_setor.csv`.

[SVG completo](com-legenda/figura4_resposta-setorial.svg) · [SVG sem legenda](sem-legenda/figura4_resposta-setorial.svg)

## Figura 5. Contribuições à variação do PIB em volume

**Nota.** Expansão de 1.500 milhões de litros por rota. O peso comum do SAF é de R$ 11,76/L. O saldo dos 30 bens corresponde a exportações menos importações. O PIB em volume soma as cinco contribuições.

**Fonte.** Elaboração própria com dados da rodada GAMS `20261211T033608Z`, tabela `tab_R5_PIB_litro.csv`.

[SVG completo](com-legenda/figura5_decomposicao-pib.svg) · [SVG sem legenda](sem-legenda/figura5_decomposicao-pib.svg)

Os scripts que geram as figuras estão em [scripts/figuras](../scripts/figuras).
