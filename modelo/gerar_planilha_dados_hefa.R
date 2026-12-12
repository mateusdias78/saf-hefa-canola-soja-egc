#
## Conteúdo: planilha dos dados adicionais do M7 com a atividade HEFA (versão simples)
## Objetivo: entradas com fonte, contas e vetor por litro numa planilha com fórmulas; o GAMS lê
##           só as abas 3.1 e 3.2, como faz com a planilha do professor
## Autor: Claude Code, a pedido de Matheus
## Data: 2026.12.10
#
## Uso, na pasta modelo:  Rscript gerar_planilha_dados_hefa.R
## Grava numa pasta temporária e chama recalcular_planilha.ps1 (o Excel calcula e salva). Não sobrescreve.
## Abas: 1.x entradas (fonte na linha 4), 2_calculos, 3.x lidas pelo GAMS, 9.x bases de dados e fontes.

suppressMessages({
  library(openxlsx)
  library(jsonlite)
})

args <- commandArgs(trailingOnly = FALSE)
aqui <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
raiz <- normalizePath(file.path(aqui, ".."))
source(file.path(raiz, "scripts", "utilitarios", "_utils_excel.R"))

arquivo_final <- file.path(aqui, "Dados_HEFA_20261210.xlsx")
if (file.exists(arquivo_final)) stop("a planilha já existe; mova a anterior para a quarentena antes: ", arquivo_final)
base <- file.path(raiz, "dados")
L0 <- 9
q <- function(aba) paste0("'", aba, "'")


# 1. Bases de dados (9.x), lidas dos arquivos arquivados ----------------------------------

ptax <- fromJSON(file.path(base, "precos-2021", "bcb_2021_ptax-diaria-venda.json"))
db_ptax <- data.frame(data = as.Date(ptax$data, "%d/%m/%Y"), ptax_venda = as.numeric(ptax$valor))

igp <- fromJSON(file.path(base, "precos-2021", "bcb_2019-2021_igp-di-mensal.json"))
stopifnot(nrow(igp) == 36)
db_igp <- data.frame(data_mes = as.Date(igp$data, "%d/%m/%Y"), variacao_mensal = as.numeric(igp$valor),
                     indice = NA_real_, ano = NA_real_)

comex_json <- fromJSON(file.path(base, "comex-stat", "comex-stat_2021_import.json"))
comex <- comex_json$resposta$data$list
comex <- comex[comex$coNcm == "27101241", ]
comex <- comex[order(as.integer(comex$monthNumber)), ]
db_comex <- data.frame(ano = as.integer(comex$year), mes = as.integer(comex$monthNumber), ncm = comex$coNcm,
                       valor_fob_usd = as.numeric(comex$metricFOB), peso_kg = as.numeric(comex$metricKG),
                       stringsAsFactors = FALSE)

pia <- read.xlsx(file.path(base, "precos-2021", "ibge_pia-produto-2021.xlsx"),
                 sheet = "Tab_01_2021", colNames = FALSE, skipEmptyCols = FALSE, skipEmptyRows = FALSE)
lp <- which(pia[[1]] == "1041.2120")
stopifnot(length(lp) == 1)
db_pia <- data.frame(codigo_prodlist = pia[lp, 1], descricao_produto = pia[lp, 2], unidade = pia[lp, 3],
                     vendas_quantidade = as.numeric(pia[lp, 7]), vendas_receita_mil_rs = as.numeric(pia[lp, 8]),
                     stringsAsFactors = FALSE)

conab <- read.csv(file.path(base, "conab", "conab_canola-producao_20261028.csv"),
                  header = FALSE, fileEncoding = "UTF-8-BOM", colClasses = "character")
cab <- unlist(conab[which(conab[[1]] == "REGIÃO/UF"), ])
br <- unlist(conab[which(conab[[1]] == "BRASIL"), ])
anos_conab <- suppressWarnings(as.numeric(cab))
sel <- which(!is.na(anos_conab) & anos_conab >= 2016 & anos_conab <= 2025)
db_conab <- data.frame(ano = as.integer(anos_conab[sel]), producao_mil_t = as.numeric(br[sel]))


# 2. Entradas (1.x): nome da célula, descrição, valor e fonte -----------------------------

E <- function(nome, descricao, valor, unidade, fonte, localizacao, observacao = "") {
  data.frame(nome = paste0("e_", nome), descricao, valor, unidade, fonte, localizacao, observacao, stringsAsFactors = FALSE)
}
e_fisico <- rbind(
  E("densSAF_min", "SAF (SPK-HEFA), massa específica mínima", 725.9, "kg/m³ a 20 °C", "ANP2021b", "Resolução nº 856/2021, Tabela IV, item 2.4",
    "Norma vigente no ano-base"),
  E("densSAF_max", "SAF (SPK-HEFA), massa específica máxima", 766.2, "kg/m³ a 20 °C", "ANP2021b", "Resolução nº 856/2021, Tabela IV, item 2.4"),
  E("rendSAF", "SAF por t de óleo na entrada do HEFA", 0.494, "t/t de óleo", "CAPAZ2021a", "Tabela 1, p. 6"),
  E("oleoBruto_canola", "Óleo bruto por t de grão de canola", 0.340, "t/t de grão", "SICV2019", "Inventário de esmagamento de canola"),
  E("rendRefino_canola", "Rendimento do refino do óleo de canola", 0.977, "t/t de óleo bruto", "LAMAS2026", "Seção 2.3, p. 5"),
  E("oleoBruto_soja", "Óleo por t de soja na cadeia integrada", 0.195, "t/t de grão", "CAPAZ2021a", "Tabela 1, p. 6"),
  E("rendRefino_soja", "Refino da soja (já incluído no 0,195)", 1, "t/t", "CAPAZ2021a", "Tabela 1, p. 6"),
  E("fareloGrao_canola", "Farelo seco por t de grão de canola", 0.600, "t/t de grão", "SICV2019", "Inventário de esmagamento de canola"),
  E("fareloGrao_soja", "Farelo por t de soja", 0.805, "t/t de grão", "CAPAZ2021a", "Tabela 1, p. 6"),
  E("coproduto_diesel", "Diesel verde por t de óleo", 0.233, "t/t de óleo", "CAPAZ2021a", "Tabela 1, p. 6"),
  E("coproduto_nafta", "Nafta por t de óleo", 0.070, "t/t de óleo", "CAPAZ2021a", "Tabela 1, p. 6"),
  E("coproduto_glp", "Correntes leves por t de óleo (valoradas como GLP)", 0.102, "t/t de óleo", "CAPAZ2021a", "Tabela 1, p. 6"))
e_precos <- rbind(
  E("precoSaca_canola_Ijui", "Canola, preço médio na região de Ijuí", 145.20, "R$/saca", "EMATER2021", "Informativo 1682, p. 7"),
  E("precoSaca_canola_SantaRosa", "Canola, preço médio na região de Santa Rosa", 156.16, "R$/saca", "EMATER2021", "Informativo 1682, p. 7"),
  E("precoSaca_soja_RS", "Soja, preço médio no RS", 162.47, "R$/saca", "EMATER2021", "Informativo 1682, p. 8"),
  E("pesoSaca", "Peso da saca", 60, "kg/saca", "EMATER2021", "Informativo 1682, p. 7-8"),
  E("vendaPIA", "Farelo de soja vendido em 2021", NA, "t", "IBGE2023", "Tabela 1, produto 1041.2120", "Da aba 9.4"),
  E("receitaPIA", "Receita líquida do farelo de soja em 2021", NA, "R$ mil", "IBGE2023", "Tabela 1, produto 1041.2120", "Da aba 9.4"),
  E("fracFarelo_canola", "Farelo de canola como fração do farelo de soja (central)", 0.75, "fração", "DEMORI2014", "Relação histórica de preços"),
  E("fracFareloSens_canola", "Fração do farelo de canola na sensibilidade", 0.60, "fração", "ESTUDO", "Hipótese de sensibilidade"),
  E("precoDiesel", "Diesel, preço médio de produtores e importadores, 2021", 3.109, "R$/L", "ANP2022", "Tabela 2.42, p. 114"),
  E("densDiesel_min", "Diesel verde, massa específica mínima", 761.2, "kg/m³ a 20 °C", "ANP2021a", "Resolução nº 842/2021, Tabela I, item 2"),
  E("densDiesel_max", "Diesel verde, massa específica máxima", 806.5, "kg/m³ a 20 °C", "ANP2021a", "Resolução nº 842/2021, Tabela I, item 2"),
  E("precoGLP", "GLP, preço médio de produtores e importadores, 2021", 3.468, "R$/kg", "ANP2022", "Tabela 2.43, p. 115"))
e_custos <- rbind(
  E("cambioFonte", "Câmbio médio usado pela fonte", 3.86, "R$/USD de 2019", "CAPAZ2021a", "p. 7"),
  E("taxaCRF", "Taxa mínima de atratividade", 0.12, "ao ano", "CAPAZ2021a", "p. 5"),
  E("vidaCRF", "Horizonte do fluxo de caixa", 25, "anos", "CAPAZ2021a", "p. 7"),
  E("capex_esmagamento", "CAPEX do esmagamento (soja)", 158.7, "USD milhões de 2019", "CAPAZ2021a", "Tabela 2, p. 7"),
  E("capacidade_esmagamento", "Escala do esmagamento", 0.83, "milhões de t de grão/ano", "CAPAZ2021a", "Tabela 2, p. 7"),
  E("opexFrete_esmagamento", "OPEX com frete do esmagamento", 30.1, "USD/t de grão", "CAPAZ2021a", "Tabela 2, p. 7"),
  E("opex_esmagamento", "OPEX sem frete do esmagamento", 20.2, "USD/t de grão", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("capex_refinaria", "CAPEX da refinaria HEFA", 403.5, "USD milhões de 2019", "CAPAZ2021a", "Tabela 2, p. 7"),
  E("capacidade_refinaria", "Escala da refinaria", 0.16, "milhões de t de óleo/ano", "CAPAZ2021a", "Tabela 2, p. 7"),
  E("opexFrete_refinaria", "OPEX com frete da refinaria", 316.7, "USD/t de óleo", "CAPAZ2021a", "Tabela 2, p. 7"),
  E("opex_refinaria", "OPEX sem frete da refinaria", 278.6, "USD/t de óleo", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("fatorTrab", "Trabalho, fração do CAPEX por capacidade", 0.035, "fração", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("fatorTrib", "Tributo geral retirado, fração do CAPEX por capacidade", 0.007, "fração", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("h2Oleo", "Hidrogênio por t de óleo", 0.040, "t/t de óleo", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("precoH2", "Preço do hidrogênio", 1395, "USD/t", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("eletOleo", "Eletricidade por t de óleo", 0.044, "MWh/t de óleo", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("precoElet", "Preço da eletricidade", 190.7, "USD/MWh", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("gasOleo", "Gás natural por t de óleo", 3, "GJ/t de óleo", "SILVACAPAZ2021", "Tabela SM.1, p. 160"),
  E("precoGas", "Preço do gás natural", 15.5, "USD/GJ", "SILVACAPAZ2021", "Tabela SM.1, p. 160"))
e_escalas <- rbind(
  E("producaoCanola_2024", "Produção brasileira de canola em 2024", NA, "t", "CONAB2026", "Série histórica, linha BRASIL", "Da aba 9.5"),
  E("producaoCanola_2025", "Produção brasileira de canola em 2025", NA, "t", "CONAB2026", "Série histórica, linha BRASIL", "Da aba 9.5"),
  E("fracProjeto", "Parcela do acréscimo de canola atribuída ao projeto", 0.25, "fração", "ESTUDO", "Hipótese de escala"),
  E("metaExpansao", "SAF exportado na expansão", 1500, "milhões de L/ano", "EPE2025", "pp. 35-36",
    "Ordem do excedente: oferta anunciada de 2,8 bi L menos demanda de até 1,3 bi L"))


# 3. Cálculos (2_calculos): bloco, nome, descrição, valor e unidade ------------------------

rng <- function(aba, df, v) {
  col <- int2col(1 + match(v, names(df)))
  sprintf("%s!%s%d:%s%d", q(aba), col, L0, col, L0 + nrow(df) - 1)
}
C <- function(bloco, nome, descricao, unidade, formula) {
  data.frame(bloco, nome = paste0("c_", nome), descricao, valor = NA_real_, unidade, formula, stringsAsFactors = FALSE)
}
calc <- rbind(
  C("Preços e câmbio", "ptax2021", "PTAX média de venda de 2021", "R$/USD", sprintf("AVERAGE(%s)", rng("9.1_db_ptax", db_ptax, "ptax_venda"))),
  C("Preços e câmbio", "igpRazao", "IGP-DI: média de 2021 sobre média de 2019", "razão",
    sprintf("AVERAGEIFS(%1$s,%2$s,2021)/AVERAGEIFS(%1$s,%2$s,2019)", rng("9.2_db_igp_di", db_igp, "indice"), rng("9.2_db_igp_di", db_igp, "ano"))),
  C("Preços e câmbio", "convUSD", "Conversão de USD de 2019 para R$ de 2021", "R$/USD", "e_cambioFonte*c_igpRazao"),
  C("Preços e câmbio", "precoGrao_canola", "Grão de canola (média das duas praças)", "R$/t", "(e_precoSaca_canola_Ijui+e_precoSaca_canola_SantaRosa)/2/(e_pesoSaca/1000)"),
  C("Preços e câmbio", "precoGrao_soja", "Grão de soja", "R$/t", "e_precoSaca_soja_RS/(e_pesoSaca/1000)"),
  C("Preços e câmbio", "precoFareloSoja", "Farelo de soja (valor unitário na PIA)", "R$/t", "1000*e_receitaPIA/e_vendaPIA"),
  C("Preços e câmbio", "naftaBRLt", "Nafta: FOB das importações de 2021 pela PTAX", "R$/t",
    sprintf("1000*SUM(%s)/SUM(%s)*c_ptax2021", rng("9.3_db_comex_nafta", db_comex, "valor_fob_usd"), rng("9.3_db_comex_nafta", db_comex, "peso_kg"))),
  C("Físico por litro", "densSAF", "Densidade do SAF (ponto médio da ANP)", "kg/L", "(e_densSAF_min+e_densSAF_max)/2/1000"),
  C("Físico por litro", "densDiesel", "Densidade do diesel verde (ponto médio da ANP)", "kg/L", "(e_densDiesel_min+e_densDiesel_max)/2/1000"),
  C("Físico por litro", "oleoL", "Óleo por litro de SAF (igual nas duas rotas)", "t/L", "c_densSAF/1000/e_rendSAF"),
  C("Físico por litro", "graoL_canola", "Grão de canola por litro", "t/L", "c_oleoL/(e_oleoBruto_canola*e_rendRefino_canola)"),
  C("Físico por litro", "graoL_soja", "Grão de soja por litro", "t/L", "c_oleoL/(e_oleoBruto_soja*e_rendRefino_soja)"),
  C("Físico por litro", "fareloL_canola", "Farelo de canola por litro", "t/L", "c_graoL_canola*e_fareloGrao_canola"),
  C("Físico por litro", "fareloL_soja", "Farelo de soja por litro", "t/L", "c_graoL_soja*e_fareloGrao_soja"),
  C("Orçamento industrial", "crf", "Fator de recuperação do capital", "ao ano", "e_taxaCRF/(1-(1+e_taxaCRF)^(-e_vidaCRF))"),
  C("Orçamento industrial", "esm_capital", "Esmagamento: capital", "USD/t de grão", "e_capex_esmagamento/e_capacidade_esmagamento*c_crf"),
  C("Orçamento industrial", "esm_trabalho", "Esmagamento: trabalho", "USD/t de grão", "e_fatorTrab*e_capex_esmagamento/e_capacidade_esmagamento"),
  C("Orçamento industrial", "esm_frete", "Esmagamento: frete do grão", "USD/t de grão", "e_opexFrete_esmagamento-e_opex_esmagamento"),
  C("Orçamento industrial", "esm_outros", "Esmagamento: outros (S29), sem trabalho e tributo", "USD/t de grão",
    "e_opex_esmagamento-(e_fatorTrib+e_fatorTrab)*e_capex_esmagamento/e_capacidade_esmagamento"),
  C("Orçamento industrial", "ref_hidrogenio", "Refinaria: hidrogênio (S14)", "USD/t de óleo", "e_h2Oleo*e_precoH2"),
  C("Orçamento industrial", "ref_utilidades", "Refinaria: eletricidade e gás (S22)", "USD/t de óleo", "e_eletOleo*e_precoElet+e_gasOleo*e_precoGas"),
  C("Orçamento industrial", "ref_capital", "Refinaria: capital", "USD/t de óleo", "e_capex_refinaria/e_capacidade_refinaria*c_crf"),
  C("Orçamento industrial", "ref_trabalho", "Refinaria: trabalho", "USD/t de óleo", "e_fatorTrab*e_capex_refinaria/e_capacidade_refinaria"),
  C("Orçamento industrial", "ref_frete", "Refinaria: frete do óleo", "USD/t de óleo", "e_opexFrete_refinaria-e_opex_refinaria"),
  C("Orçamento industrial", "ref_outros", "Refinaria: outros (S29), sem itens identificados e tributo", "USD/t de óleo",
    "e_opex_refinaria-(e_fatorTrib+e_fatorTrab)*e_capex_refinaria/e_capacidade_refinaria-c_ref_hidrogenio-c_ref_utilidades"),
  C("Créditos por litro", "cred_diesel", "Diesel verde vendido a S12", "R$/L", "c_oleoL*e_coproduto_diesel*1000/c_densDiesel*e_precoDiesel"),
  C("Créditos por litro", "cred_nafta", "Nafta vendida a S12", "R$/L", "c_oleoL*e_coproduto_nafta*c_naftaBRLt"),
  C("Créditos por litro", "cred_glp", "Correntes leves vendidas a S12", "R$/L", "c_oleoL*e_coproduto_glp*1000*e_precoGLP"),
  C("Metas", "metaProjeto", "Projeto: um quarto do acréscimo de canola de 2024 para 2025", "milhões de L/ano",
    "ROUND(e_fracProjeto*(e_producaoCanola_2025-e_producaoCanola_2024)/c_graoL_canola,0)/1000000"),
  C("Metas", "metaExpansao", "Expansão", "milhões de L/ano", "e_metaExpansao"))
formulas_calc <- calc$formula
calc$formula <- NULL


# 4. Tabelas lidas pelo GAMS (3.x) --------------------------------------------------------

cfgs <- data.frame(configuracao = c("central", "farelo60", "esmOleo75", "esmOleo60"),
                   frac = c("e_fracFarelo_canola", "e_fracFareloSens_canola", "e_fracFarelo_canola", "e_fracFareloSens_canola"),
                   esm = c(0L, 0L, 1L, 1L), stringsAsFactors = FALSE)
col_vetor <- c("configuracao", "rota", "frac_farelo", "esmagamento_por_oleo", "carga_esmagamento_t_L",
               "S1", "S14", "S22", "S26", "S29", "K", "L", "S8", "S12", "preco_base", "diesel", "nafta", "glp",
               "grao_kg_L", "oleo_kg_L", "farelo_kg_L", "litros_t_grao", "esmagamento_sem_frete", "frete_grao", "conversao_e_frete_oleo")
vetor <- data.frame(configuracao = rep(cfgs$configuracao, each = 2), rota = rep(c("canola", "soja"), 4), stringsAsFactors = FALSE)
for (v in col_vetor[-(1:2)]) vetor[[v]] <- NA_real_
vetor$esmagamento_por_oleo <- ifelse(vetor$rota == "soja", 0L, rep(cfgs$esm, each = 2))

estaticos <- data.frame(
  indicador = c("preco_comum", "preco_central_canola", "preco_central_soja", "preco_far60_canola", "preco_esm75_canola",
                "preco_esm60_canola", "acrescimo_esm_oleo", "dpreco_dfrac", "lim_parcial", "lim_grao", "lim_oleo",
                "meta_projeto_ml", "meta_expansao_ml", "safras_canola_expansao",
                "grao_t_projeto_canola", "grao_t_projeto_soja", "farelo_t_projeto_canola", "farelo_t_projeto_soja",
                "grao_t_expansao_canola", "grao_t_expansao_soja", "farelo_t_expansao_canola", "farelo_t_expansao_soja"),
  valor = NA_real_,
  unidade = c(rep("R$/L", 7), "R$/L por unidade da fração", rep("% do farelo de soja", 3), rep("milhões de L/ano", 2),
              "safras de 2025", rep("t", 8)),
  descricao = c("Peso comum do SAF no PIB-volume (média dos preços centrais)", "Preço da canola, central", "Preço da soja",
                "Canola com farelo a 60%", "Canola com esmagamento por t de óleo", "Canola com farelo a 60% e esmagamento por t de óleo",
                "Acréscimo do esmagamento por t de óleo na canola", "Variação do preço da canola por unidade da fração do farelo",
                "Empate do grão líquido do farelo", "Empate do preço, esmagamento por t de grão", "Empate do preço, esmagamento por t de óleo",
                "Meta do projeto", "Meta da expansão", "Grão de canola da expansão em safras de 2025",
                "Grão de canola, projeto", "Grão de soja, projeto", "Farelo de canola, projeto", "Farelo de soja, projeto",
                "Grão de canola, expansão", "Grão de soja, expansão", "Farelo de canola, expansão", "Farelo de soja, expansão"),
  stringsAsFactors = FALSE)


# 5. Fontes (9.6): só links públicos -------------------------------------------------------

Fr <- function(chave, referencia, uso_na_planilha, link = "") data.frame(chave, referencia, uso_na_planilha, link, stringsAsFactors = FALSE)
fontes <- rbind(
  Fr("ANP2021a", "AGÊNCIA NACIONAL DO PETRÓLEO, GÁS NATURAL E BIOCOMBUSTÍVEIS (Brasil). Resolução ANP nº 842, de 14 de maio de 2021. Estabelece a especificação do diesel verde [...]. Diário Oficial da União: seção 1, Brasília, DF, ed. 91, p. 65, 17 maio 2021.",
     "1.2", "https://www.in.gov.br/en/web/dou/-/resolucao-anp-n-842-de-14-de-maio-de-2021-320059616"),
  Fr("ANP2021b", "AGÊNCIA NACIONAL DO PETRÓLEO, GÁS NATURAL E BIOCOMBUSTÍVEIS (Brasil). Resolução ANP nº 856, de 22 de outubro de 2021. Especificações do JET A, do JET A-1, dos querosenes de aviação alternativos e do JET C. Diário Oficial da União: seção 1, Brasília, DF, 25 out. 2021.",
     "1.1", "https://www.legisweb.com.br/legislacao/?id=422075"),
  Fr("ANP2022", "ANP. Anuário estatístico brasileiro do petróleo, gás natural e biocombustíveis 2022. Rio de Janeiro: ANP, 2022.",
     "1.2", "https://www.gov.br/anp/pt-br/centrais-de-conteudo/publicacoes/anuario-estatistico/arquivos-anuario-estatistico-2022/anuario-2022.pdf"),
  Fr("BCB2026", "BCB. Sistema Gerenciador de Séries Temporais: IGP-DI (série 190) e taxa de câmbio PTAX de venda (série 1). Brasília: Banco Central do Brasil, 2026.",
     "9.1, 9.2", "https://www3.bcb.gov.br/sgspub"),
  Fr("CAPAZ2021a", "CAPAZ, R. S. et al. Mitigating carbon emissions through sustainable aviation fuels: costs and potential. Biofuels, Bioproducts and Biorefining, v. 15, n. 2, p. 502-524, 2021.",
     "1.1, 1.3", "https://doi.org/10.1002/bbb.2168"),
  Fr("CONAB2026", "CONAB. Série histórica das safras: canola. Brasília: Companhia Nacional de Abastecimento, 2026.",
     "9.5", "https://www.gov.br/conab/pt-br/atuacao/informacoes-agropecuarias/safras/series-historicas"),
  Fr("DEMORI2014", "DE MORI, C.; TOMM, G. O.; FERREIRA, P. E. P. Aspectos econômicos e conjunturais da cultura da canola no mundo e no Brasil. Passo Fundo: Embrapa Trigo, 2014. (Documentos, 149).",
     "1.2", "https://www.infoteca.cnptia.embrapa.br/handle/doc/988475"),
  Fr("EMATER2021", "EMATER/RS-ASCAR. Informativo conjuntural, n. 1682. Porto Alegre: Emater/RS-Ascar, 28 out. 2021.",
     "1.2", "https://www.agricultura.rs.gov.br/upload/arquivos/202110/29161634-informativo-conjuntural-emater-28-out-2021.pdf"),
  Fr("EPE2025", "EPE. Plano decenal de expansão de energia 2035: caderno de oferta de biocombustíveis. Rio de Janeiro: Empresa de Pesquisa Energética, 2025.",
     "1.4", "https://www.epe.gov.br/sites-pt/publicacoes-dados-abertos/publicacoes/PublicacoesArquivos/publicacao-894/CA-EPE-DPG-SDB-2025-08_Caderno%20de%20Oferta%20de%20Biocombust%C3%ADveis_PDE2035_Final%20%2820102025%29.pdf"),
  Fr("IBGE2023", "IBGE. Pesquisa industrial anual: produto 2021. Rio de Janeiro: Instituto Brasileiro de Geografia e Estatística, 2023.",
     "9.4", "https://ftp.ibge.gov.br/Industrias_Extrativas_e_de_Transformacao/Pesquisa_Industrial_Anual/Produto/Produto2021/tabelas_xls/tabelas_PIAProd_2021_20231030.xlsx"),
  Fr("LAMAS2026", "LAMAS, G. C. et al. Energy-environmental nexus in green hydrogen-assisted conversion of second-crop canola to sustainable aviation fuel. Biomass and Bioenergy, 109149, 2026.",
     "1.1", "https://doi.org/10.1016/j.biombioe.2026.109149"),
  Fr("MDIC2026", "MDIC. Comex Stat: estatísticas de comércio exterior do Brasil. Brasília: Ministério do Desenvolvimento, Indústria, Comércio e Serviços, 2026.",
     "9.3", "https://comexstat.mdic.gov.br"),
  Fr("SICV2019", "SICV BRASIL. Canola meal and crude oil production. Brasília: Ibict, 2019. Inventário de ciclo de vida.",
     "1.1", "https://sicv.acv.ibict.br/datasetdetail/process.xhtml?lang=en&uuid=7db5bdd0-6c1c-4c54-b6fe-2ad2b3016467&version=03.01.065"),
  Fr("SILVACAPAZ2021", "SILVA CAPAZ, R. Alternative aviation fuels in Brazil: environmental performance and economic feasibility. 2021. Tese (Doutorado) - Delft University of Technology, Delft, 2021.",
     "1.3", "https://pure.tudelft.nl/ws/portalfiles/portal/88141121/PhD_Thesis_Rafael_SILVA_CAPAZ.pdf"),
  Fr("ESTUDO", "Hipótese deste estudo, sem fonte externa.", "1.2, 1.4"))


# 6. Abas: dados, conteúdo (linha 2), fonte (linha 4) e nota (linha 5) ----------------------

todas <- list(
  "1.1_balanco_fisico" = list(e_fisico, "rendimentos físicos e densidade do SAF",
    "SICV Brasil (2019); Lamas et al. (2026); Capaz et al. (2021a), Tabela 1; ANP (2021b), Resolução nº 856", "Células amarelas: valores das fontes"),
  "1.2_precos_2021" = list(e_precos, "preços de 2021 do grão, do farelo e dos combustíveis coproduzidos",
    "Emater/RS (2021); IBGE (2023), PIA-Produto; De Mori, Tomm e Ferreira (2014); ANP (2022); ANP (2021a), Resolução nº 842",
    "Células amarelas: valores das fontes; sem cor: fórmula a partir das abas 9.x"),
  "1.3_custos_industriais" = list(e_custos, "custos do esmagamento e da refinaria HEFA, em USD de 2019",
    "Capaz et al. (2021a), Tabela 2 e pp. 5-7; Silva Capaz (2021), Tabela SM.1", "Planta de soja de referência"),
  "1.4_escalas" = list(e_escalas, "escalas do projeto e da expansão", "Conab (2026); EPE (2025), pp. 35-36",
    "Projeto: um quarto do acréscimo de 2024 para 2025"),
  "2_calculos" = list(calc, "contas a partir das entradas e das bases", "abas 1.x e 9.x",
    "A fórmula de cada valor aparece na barra de fórmulas; nomes e_ (entradas) e c_ (cálculos)"),
  "3.1_vetor" = list(vetor, "vetor por litro de SAF, por configuração e rota (lido pelo GAMS)", "aba 2_calculos",
    "R$ de 2021 por litro; positivo = compra ou fator; negativo = venda; preco_base = soma de S1 a S12"),
  "3.2_estaticos" = list(estaticos, "preços, limiares e escalas a preços-base (lido pelo GAMS)", "abas 3.1 e 2_calculos",
    "preco_comum é o peso do SAF no PIB-volume"),
  "9.1_db_ptax" = list(db_ptax, "PTAX de venda diária, 2021", "BCB, SGS, série 1 (dólar, venda, PTAX), 2021", "Uma linha por dia útil"),
  "9.2_db_igp_di" = list(db_igp, "IGP-DI mensal, 2019 a 2021", "BCB/FGV, SGS, série 190 (IGP-DI, variação mensal), 2019-2021",
    "Índice encadeado: base 100 antes de jan. 2019"),
  "9.3_db_comex_nafta" = list(db_comex, "importações mensais de nafta para petroquímica, 2021",
    paste0("MDIC, Comex Stat, importações, NCM 27101241, 2021 (consulta em ", format(as.Date(comex_json$consultado_em), "%d/%m/%Y"), ")"),
    "Meses sem importação não aparecem"),
  "9.4_db_pia_produto" = list(db_pia, "vendas de farelo de soja na indústria, 2021", "IBGE, PIA-Produto 2021, Tabela 1, produto 1041.2120",
    "Inclui tortas, cascas e outros resíduos da extração do óleo de soja"),
  "9.5_db_conab_canola" = list(db_conab, "produção brasileira de canola, 2016 a 2025",
    "Conab, série histórica das safras de canola, linha BRASIL (consulta em 28/10/2026)", "Mil toneladas"),
  "9.6_fontes" = list(fontes, "fontes e referências, com link público", "ver colunas", "Chaves usadas na coluna fonte das abas 1.x"))


# 7. Exportação no padrão da skill ----------------------------------------------------------

geral <- list(natureza = "numerico", formato = "GENERAL", largura = 18)
quatro <- list(natureza = "numerico", formato = "0.0000")
inteiro <- list(natureza = "contagem", formato = "0")
colunas <- c(list(valor = geral, variacao_mensal = list(natureza = "numerico", formato = "0.00"),
                  ptax_venda = quatro, indice = quatro, ano = list(natureza = "ano", formato = "0"), mes = inteiro,
                  ncm = list(natureza = "codigo"), codigo_prodlist = list(natureza = "codigo"),
                  valor_fob_usd = list(natureza = "monetario", formato = "#,##0"), peso_kg = list(natureza = "contagem", formato = "#,##0"),
                  vendas_quantidade = list(natureza = "contagem", formato = "#,##0"),
                  vendas_receita_mil_rs = list(natureza = "monetario", formato = "#,##0.000"),
                  producao_mil_t = list(natureza = "numerico", formato = "#,##0.0"),
                  frac_farelo = quatro, esmagamento_por_oleo = inteiro, unidade = list(natureza = "texto")),
             setNames(rep(list(quatro), length(col_vetor) - 4), col_vetor[-(1:4)]))
dicionario <- c(
  nome = "Nome da célula do valor, usado nas fórmulas", descricao = "O que o valor representa", valor = "Valor; na 2_calculos e na 3.x, resultado da fórmula",
  unidade = "Unidade", fonte = "Chave da referência na aba 9.6_fontes", localizacao = "Tabela, página ou campo da fonte",
  observacao = "Nota", bloco = "Grupo da conta", data = "Data", ptax_venda = "PTAX de venda (R$/USD)", data_mes = "Mês",
  variacao_mensal = "Variação mensal do IGP-DI (%)", indice = "Índice encadeado", ano = "Ano", mes = "Mês", ncm = "Código NCM",
  valor_fob_usd = "Valor FOB importado (USD)", peso_kg = "Peso importado (kg)", codigo_prodlist = "Código do produto na PRODLIST",
  descricao_produto = "Descrição do produto na PIA", vendas_quantidade = "Quantidade vendida (t)",
  vendas_receita_mil_rs = "Receita líquida das vendas (R$ mil)", producao_mil_t = "Produção de canola, Brasil (mil t)",
  configuracao = "Configuração do vetor: central ou sensibilidade", rota = "Rota da atividade HEFA",
  frac_farelo = "Fração aplicada ao valor do farelo (1 na soja)",
  esmagamento_por_oleo = "1 = canola paga o esmagamento pelo custo por t de óleo da soja (célula amarela)",
  carga_esmagamento_t_L = "Grão que paga capital, trabalho e outros do esmagamento (t por L)",
  S1 = "Compra de agricultura (grão), R$/L", S14 = "Compra de químicos (hidrogênio), R$/L", S22 = "Compra de energia e gás, R$/L",
  S26 = "Compra de transporte (frete), R$/L", S29 = "Compra de outros serviços, R$/L", K = "Capital, R$/L", L = "Trabalho, R$/L",
  S8 = "Venda de farelo (negativo), R$/L", S12 = "Venda de diesel, nafta e GLP (negativo), R$/L",
  preco_base = "Preço requerido a preços-base (R$/L)", diesel = "Crédito do diesel (R$/L)", nafta = "Crédito da nafta (R$/L)",
  glp = "Crédito do GLP (R$/L)", grao_kg_L = "Grão por litro (kg/L)", oleo_kg_L = "Óleo por litro (kg/L)", farelo_kg_L = "Farelo por litro (kg/L)",
  litros_t_grao = "Litros por t de grão", esmagamento_sem_frete = "Esmagamento sem frete (R$/L)", frete_grao = "Frete do grão (R$/L)",
  conversao_e_frete_oleo = "Refinaria, com frete do óleo (R$/L)", indicador = "Indicador a preços-base",
  chave = "Chave da fonte", referencia = "Referência (ABNT)", uso_na_planilha = "Abas que usam a fonte", link = "Link público")

tmp_xlsx <- tempfile(fileext = ".xlsx")
exportar_padrao(
  dados = lapply(todas, function(a) a[[1]]), caminho = tmp_xlsx,
  conteudo = "dados adicionais do M7 com a atividade HEFA",
  projeto = "PE182-I Equilíbrio Geral (FEM/Unicamp), trabalho final: SAF de canola e de soja no M7",
  fonte = "ver cada aba", script = "-", colunas = colunas, dicionario = dicionario,
  conteudo_leia_me = "conteúdo e forma de leitura desta planilha",
  conteudo_dicionario = "definição de cada coluna",
  leia_me = c(
    "Para que serve" = "dados que o trabalho acrescenta ao M7 da disciplina para a atividade HEFA (SAF de canola e de soja)",
    "Abas" = "1.x entradas com fonte; 2_calculos; 3.x tabelas lidas pelo GAMS; 9.x bases de dados e fontes",
    "Observação" = "em 1.x, uma linha = um valor de fonte; em 2_calculos, uma conta; em 3.1, uma configuração e rota",
    "Universo" = "dados adicionais ao M7; a planilha do professor (IO_M7.xlsx) fica fora e sem alteração",
    "Fonte" = "linha 4 de cada aba; referências completas e links na aba 9.6_fontes",
    "Cores" = "amarelo = valor da fonte; verde-claro = lido pelo GAMS; sem cor = fórmula",
    "Vetor" = "R$ de 2021 por litro de SAF; positivo = compra ou fator; negativo = venda de coproduto"),
  conteudo_abas = vapply(todas, function(a) a[[2]], ""),
  silencioso = TRUE)


# 8. Linhas 4 e 5, fórmulas, nomes, links, cores e padrão compacto -------------------------

wb <- loadWorkbook(tmp_xlsx)
for (aba in names(todas)) {
  writeData(wb, aba, paste0("Fonte: ", todas[[aba]][[3]]), startCol = 2, startRow = 4)
  writeData(wb, aba, paste0("Nota: ", todas[[aba]][[4]]), startCol = 2, startRow = 5)
}
for (aba in c("leia_me", "dicionario")) {
  writeData(wb, aba, "Fonte: este arquivo", startCol = 2, startRow = 4)
  writeData(wb, aba, "Elaboração própria", startCol = 2, startRow = 5)
}
df <- function(aba) todas[[aba]][[1]]
coluna <- function(aba, v) 1 + match(v, names(df(aba)))
cel <- function(aba, v, linha) paste0(int2col(coluna(aba, v)), linha)
ext <- function(aba, v, linha) paste0(q(aba), "!", cel(aba, v, linha))

## entradas: nome em cada valor; quatro valores vêm das bases 9.4 e 9.5
f_entrada <- c(
  e_vendaPIA = ext("9.4_db_pia_produto", "vendas_quantidade", L0),
  e_receitaPIA = ext("9.4_db_pia_produto", "vendas_receita_mil_rs", L0),
  e_producaoCanola_2024 = paste0("1000*", ext("9.5_db_conab_canola", "producao_mil_t", L0 - 1 + match(2024, db_conab$ano))),
  e_producaoCanola_2025 = paste0("1000*", ext("9.5_db_conab_canola", "producao_mil_t", L0 - 1 + match(2025, db_conab$ano))))
for (aba in grep("^1\\.", names(todas), value = TRUE)) {
  d <- df(aba)
  for (k in seq_len(nrow(d))) {
    createNamedRegion(wb, aba, cols = coluna(aba, "valor"), rows = L0 + k - 1, name = d$nome[k])
    if (d$nome[k] %in% names(f_entrada)) writeFormula(wb, aba, f_entrada[[d$nome[k]]], startCol = coluna(aba, "valor"), startRow = L0 + k - 1)
  }
}

## IGP-DI encadeado
cI <- int2col(coluna("9.2_db_igp_di", "indice")); cV <- int2col(coluna("9.2_db_igp_di", "variacao_mensal"))
cM <- int2col(coluna("9.2_db_igp_di", "data_mes")); n_igp <- nrow(db_igp)
writeFormula(wb, "9.2_db_igp_di", c(sprintf("100*(1+%s%d/100)", cV, L0),
             sprintf("%s%d*(1+%s%d/100)", cI, L0:(L0 + n_igp - 2), cV, (L0 + 1):(L0 + n_igp - 1))),
             startCol = coluna("9.2_db_igp_di", "indice"), startRow = L0)
writeFormula(wb, "9.2_db_igp_di", sprintf("YEAR(%s%d)", cM, L0:(L0 + n_igp - 1)), startCol = coluna("9.2_db_igp_di", "ano"), startRow = L0)

## cálculos
writeFormula(wb, "2_calculos", formulas_calc, startCol = coluna("2_calculos", "valor"), startRow = L0)
for (k in seq_len(nrow(calc))) createNamedRegion(wb, "2_calculos", cols = coluna("2_calculos", "valor"), rows = L0 + k - 1, name = calc$nome[k])

## vetor por litro
for (k in seq_len(nrow(vetor))) {
  r <- vetor$rota[k]; n <- L0 + k - 1
  cv <- function(v) cel("3.1_vetor", v, n)
  frac <- if (r == "soja") "1" else cfgs$frac[match(vetor$configuracao[k], cfgs$configuracao)]
  f <- c(
    frac_farelo = frac,
    carga_esmagamento_t_L = if (r == "soja") "c_graoL_soja" else sprintf("IF(%s=1,c_graoL_soja,c_graoL_canola)", cv("esmagamento_por_oleo")),
    S1 = sprintf("c_graoL_%s*c_precoGrao_%s", r, r),
    S14 = "c_convUSD*c_oleoL*c_ref_hidrogenio",
    S22 = "c_convUSD*c_oleoL*c_ref_utilidades",
    S26 = sprintf("c_convUSD*(c_graoL_%s*c_esm_frete+c_oleoL*c_ref_frete)", r),
    S29 = sprintf("c_convUSD*(%s*c_esm_outros+c_oleoL*c_ref_outros)", cv("carga_esmagamento_t_L")),
    K = sprintf("c_convUSD*(%s*c_esm_capital+c_oleoL*c_ref_capital)", cv("carga_esmagamento_t_L")),
    L = sprintf("c_convUSD*(%s*c_esm_trabalho+c_oleoL*c_ref_trabalho)", cv("carga_esmagamento_t_L")),
    S8 = sprintf("-c_fareloL_%s*c_precoFareloSoja*%s", r, cv("frac_farelo")),
    S12 = "-(c_cred_diesel+c_cred_nafta+c_cred_glp)",
    preco_base = sprintf("SUM(%s:%s)", cv("S1"), cv("S12")),
    diesel = "c_cred_diesel", nafta = "c_cred_nafta", glp = "c_cred_glp",
    grao_kg_L = sprintf("1000*c_graoL_%s", r), oleo_kg_L = "1000*c_oleoL", farelo_kg_L = sprintf("1000*c_fareloL_%s", r),
    litros_t_grao = sprintf("1/c_graoL_%s", r),
    esmagamento_sem_frete = sprintf("c_convUSD*%s*(c_esm_capital+c_esm_trabalho+c_esm_outros)", cv("carga_esmagamento_t_L")),
    frete_grao = sprintf("c_convUSD*c_graoL_%s*c_esm_frete", r),
    conversao_e_frete_oleo = "c_convUSD*c_oleoL*(c_ref_hidrogenio+c_ref_utilidades+c_ref_capital+c_ref_trabalho+c_ref_frete+c_ref_outros)")
  for (v in names(f)) writeFormula(wb, "3.1_vetor", f[[v]], startCol = coluna("3.1_vetor", v), startRow = n)
}

## estáticos
lv <- function(cfg, r) L0 + which(vetor$configuracao == cfg & vetor$rota == r) - 1
P <- function(cfg, r) ext("3.1_vetor", "preco_base", lv(cfg, r))
V <- function(v, cfg, r) ext("3.1_vetor", v, lv(cfg, r))
Es <- function(ind) cel("3.2_estaticos", "valor", L0 + match(ind, estaticos$indicador) - 1)
f_est <- c(
  preco_comum = sprintf("AVERAGE(%s,%s)", P("central", "canola"), P("central", "soja")),
  preco_central_canola = P("central", "canola"), preco_central_soja = P("central", "soja"),
  preco_far60_canola = P("farelo60", "canola"), preco_esm75_canola = P("esmOleo75", "canola"),
  preco_esm60_canola = P("esmOleo60", "canola"),
  acrescimo_esm_oleo = sprintf("%s-%s", P("esmOleo75", "canola"), P("central", "canola")),
  dpreco_dfrac = "c_fareloL_canola*c_precoFareloSoja",
  lim_parcial = sprintf("100*(%s-%s-%s)/%s", V("S1", "central", "canola"), V("S1", "central", "soja"), V("S8", "central", "soja"), Es("dpreco_dfrac")),
  lim_grao = sprintf("100*(e_fracFarelo_canola-(%s-%s)/%s)", P("central", "soja"), P("central", "canola"), Es("dpreco_dfrac")),
  lim_oleo = sprintf("100*(e_fracFarelo_canola-(%s-%s)/%s)", P("central", "soja"), P("esmOleo75", "canola"), Es("dpreco_dfrac")),
  meta_projeto_ml = "c_metaProjeto", meta_expansao_ml = "c_metaExpansao",
  safras_canola_expansao = "c_metaExpansao*1000000*c_graoL_canola/e_producaoCanola_2025",
  grao_t_projeto_canola = "c_metaProjeto*1000000*c_graoL_canola", grao_t_projeto_soja = "c_metaProjeto*1000000*c_graoL_soja",
  farelo_t_projeto_canola = "c_metaProjeto*1000000*c_fareloL_canola", farelo_t_projeto_soja = "c_metaProjeto*1000000*c_fareloL_soja",
  grao_t_expansao_canola = "c_metaExpansao*1000000*c_graoL_canola", grao_t_expansao_soja = "c_metaExpansao*1000000*c_graoL_soja",
  farelo_t_expansao_canola = "c_metaExpansao*1000000*c_fareloL_canola", farelo_t_expansao_soja = "c_metaExpansao*1000000*c_fareloL_soja")
stopifnot(identical(names(f_est), estaticos$indicador))
writeFormula(wb, "3.2_estaticos", unname(f_est), startCol = coluna("3.2_estaticos", "valor"), startRow = L0)

## intervalos lidos pelo GAMS
createNamedRegion(wb, "3.1_vetor", cols = 2:(1 + ncol(vetor)), rows = (L0 - 1):(L0 + nrow(vetor) - 1), name = "vetor_hefa")
createNamedRegion(wb, "3.2_estaticos", cols = 2:3, rows = L0:(L0 + nrow(estaticos) - 1), name = "escalares_hefa")

## links públicos
writeFormula(wb, "9.6_fontes", ifelse(fontes$link == "", "\"\"", sprintf("HYPERLINK(\"%s\",\"%s\")", fontes$link, fontes$link)),
             startCol = coluna("9.6_fontes", "link"), startRow = L0)
addStyle(wb, "9.6_fontes", createStyle(fontColour = "#0563C1", textDecoration = "underline"),
         rows = L0:(L0 + nrow(fontes) - 1), cols = coluna("9.6_fontes", "link"), stack = TRUE)

## padrão compacto: 16 pt, sem quebra, zebra #F7F7F7, bordas #E7E7E7, filtro e congelamento em B9
compacto <- function(aba, n_col, n_lin, filtro = TRUE) {
  cols <- 2:(1 + n_col); fim <- L0 + n_lin - 1
  setRowHeights(wb, aba, rows = L0:fim, heights = 16)
  addStyle(wb, aba, createStyle(valign = "center", wrapText = FALSE), rows = L0:fim, cols = cols, gridExpand = TRUE, stack = TRUE)
  if (fim > L0) {
    addStyle(wb, aba, createStyle(border = c("top", "bottom"), borderColour = c("#E7E7E7", "#E7E7E7")),
             rows = L0:(fim - 1), cols = cols, gridExpand = TRUE, stack = TRUE)
    addStyle(wb, aba, createStyle(fgFill = "#F7F7F7"), rows = seq(L0 + 1, fim, by = 2), cols = cols, gridExpand = TRUE, stack = TRUE)
  }
  freezePane(wb, aba, firstActiveRow = L0, firstActiveCol = 2)
  if (filtro) addFilter(wb, aba, rows = L0 - 1, cols = cols)
}
for (aba in names(todas)) compacto(aba, ncol(df(aba)), nrow(df(aba)))
compacto("leia_me", 2, nrow(readWorkbook(wb, "leia_me", startRow = 8)), filtro = FALSE)
compacto("dicionario", ncol(readWorkbook(wb, "dicionario", startRow = 8)), nrow(readWorkbook(wb, "dicionario", startRow = 8)), filtro = FALSE)

## cores: amarelo = valor da fonte; verde-claro = lido pelo GAMS
amarelo <- createStyle(fgFill = "#FFF2CC"); verde <- createStyle(fgFill = "#E2EFDA")
for (aba in grep("^1\\.", names(todas), value = TRUE)) {
  dig <- which(!(df(aba)$nome %in% names(f_entrada)))
  addStyle(wb, aba, amarelo, rows = L0 + dig - 1, cols = coluna(aba, "valor"), stack = TRUE)
}
addStyle(wb, "3.1_vetor", verde, rows = L0:(L0 + nrow(vetor) - 1), cols = 2:(1 + ncol(vetor)), gridExpand = TRUE, stack = TRUE)
addStyle(wb, "3.1_vetor", amarelo, rows = L0:(L0 + nrow(vetor) - 1), cols = coluna("3.1_vetor", "esmagamento_por_oleo"), stack = TRUE)
addStyle(wb, "3.2_estaticos", verde, rows = L0:(L0 + nrow(estaticos) - 1), cols = 2:3, gridExpand = TRUE, stack = TRUE)

## grava em pasta temporária; o Excel calcula, colore as abas e salva com o nome final
tmp_final <- file.path(tempdir(), basename(arquivo_final))
saveWorkbook(wb, tmp_final, overwrite = TRUE)
pex_limpar_pacote(tmp_final)
saida_ps <- system2("powershell", c("-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
                                    shQuote(file.path(aqui, "recalcular_planilha.ps1"), type = "cmd"),
                                    "-Origem", shQuote(normalizePath(tmp_final), type = "cmd"),
                                    "-Destino", shQuote(normalizePath(arquivo_final, mustWork = FALSE), type = "cmd")),
                    stdout = TRUE, stderr = TRUE)
cat(saida_ps, sep = "\n")
if (!file.exists(arquivo_final)) stop("o Excel não gravou a planilha calculada")
cat("Planilha gravada:", arquivo_final, "| abas:", length(todas) + 2, "| entradas:",
    sum(sapply(todas[grep("^1\\.", names(todas))], function(a) nrow(a[[1]]))), "| cálculos:", nrow(calc), "\n")
