# =============================================================================
# SCRIPT: organizar-dados-figuras.R
# OBJETIVO: Organizar os dados das figuras 3 a 5 a partir dos CSVs do GAMS.
# FONTE: CSVs originais do GAMS, na última rodada concluída do código final.
# PROJETO: PE182-I, Equilíbrio Geral, Unicamp, 2026-2S.
# ATUALIZAÇÃO: 11/12/2026.
# USO (na raiz do repositório): Rscript scripts/figuras/organizar-dados-figuras.R . "<pasta dados>" ["<rodada UTC>"]
# =============================================================================

# 1. Seleção da rodada e organização das tabelas ------------------------------
organizar_dados_figuras <- function(projeto, pasta_dados, id = NULL) {
  pasta_rodadas <- file.path(projeto, "resultados")
  entradas <- c("tab_R8_Vetor.csv", "tab_R3_Var_setor.csv", "tab_R5_PIB_litro.csv",
                "tab_R1_Diagnostico.csv", "tab_estH.csv", "M7_HEFA.log")

  rodada_valida <- function(pasta) {
    arquivos <- file.path(pasta, entradas)
    if (!all(file.exists(arquivos))) return(FALSE)
    log <- readLines(file.path(pasta, "M7_HEFA.log"), warn = FALSE)
    if (!any(grepl("Status: Normal completion", log, fixed = TRUE, useBytes = TRUE))) return(FALSE)
    diagnostico <- read.csv(file.path(pasta, "tab_R1_Diagnostico.csv"),
                           fileEncoding = "UTF-8-BOM")
    estados <- subset(diagnostico, dg == "status")
    comparacoes <- c("E_canola", "E_soja", "F_canola", "F_soja")
    all(comparacoes %in% estados$cen) && all(!is.na(estados$Val) & estados$Val == 1)
  }

  # Os carimbos UTC completos podem ser ordenados diretamente por nome.
  pastas <- list.dirs(pasta_rodadas, full.names = TRUE, recursive = FALSE)
  pastas <- sort(pastas[grepl("^[0-9]{8}T[0-9]{6}Z$", basename(pastas))], decreasing = TRUE)
  if (!is.null(id)) pastas <- pastas[basename(pastas) == id]
  rodada <- NULL
  for (candidata in pastas) {
    if (rodada_valida(candidata)) {
      rodada <- candidata
      break
    }
  }
  if (is.null(rodada)) stop("Nenhuma rodada GAMS concluída e válida em ", pasta_rodadas)
  id_rodada <- basename(rodada)
  message("Rodada GAMS utilizada: ", id_rodada)

  ler <- function(nome) {
    read.csv(file.path(rodada, paste0("tab_", nome, ".csv")), fileEncoding = "UTF-8-BOM")
  }

  rotas <- c("Canola", "Soja")
  cenarios <- data.frame(cen = c("E_canola","E_soja","F_canola","F_soja"), rota = rep(rotas, 2),
                         fechamento = rep(c("Câmbio fixo","Poupança externa fixa"), each = 2))
  vetor <- ler("R8_Vetor")
  rotas <- c("Canola", "Soja")
  cascata <- do.call(rbind, lapply(rotas, function(rota) {
    lin <- vetor[vetor$rota == tolower(rota), ]
    stopifnot(nrow(lin) > 0L, !anyDuplicated(lin$Dim2))
    v <- setNames(lin$Val, lin$Dim2)
    parcelas <- unname(c(v["grao"], sum(v[c("esmagamento_sem_frete","frete_grao")]),
                         v["conversao_e_frete_oleo"], -v["farelo"], -sum(v[c("diesel","nafta","glp")])))
    preco <- sum(parcelas)
    stopifnot(abs(preco - v["preco_requerido"]) < 1e-9)
    data.frame(rota, etapa = c("Grão","Esmagamento","Conversão HEFA","Crédito do farelo",
                                 "Outros créditos","Preço requerido"),
               valor = c(parcelas, preco), inicio = c(0, head(cumsum(parcelas), -1), 0),
               fim = c(cumsum(parcelas), preco), classe = c(rep("Custo",3),rep("Crédito",2),"Total"),
               y = 6:1)
  }))
  stopifnot(length(unique(cascata$valor[cascata$classe == "Total"])) == 2L)
  setores <- c(S1 = "Agricultura", S8 = "Outros alimentos", S12 = "Refino", S14 = "Químicos",
               S4 = "Extração mineral", S5 = "Petróleo e gás", S7 = "Açúcar",
               S19 = "Máquinas", S24 = "Construção")
  producao <- merge(subset(ler("R3_Var_setor"), tolower(vs) == "xd" & i %in% names(setores)), cenarios)
  producao$chave <- producao$i
  stopifnot(nrow(producao) == length(setores)*nrow(cenarios))
  parcelas <- c(saf = "Exportação de SAF", investimento = "Investimento", governo = "Consumo do governo",
                familias = "Consumo das famílias", comercio = "Saldo dos 30 bens", total = "PIB em volume")
  pib <- merge(subset(ler("R5_PIB_litro"), cp %in% names(parcelas)), cenarios)
  pib$chave <- pib$cp
  stopifnot(nrow(pib) == length(parcelas)*nrow(cenarios))
  for (caso in cenarios$cen) {
    v <- subset(pib, cen == caso)
    stopifnot(abs(sum(v$Val[v$cp!="total"]) - v$Val[v$cp=="total"]) < 1e-8)
  }
  escalares <- ler("estH")
  meta <- escalares$Val[escalares$Dim1 == "meta_expansao_ml"]
  peso <- escalares$Val[escalares$Dim1 == "preco_comum"]
  stopifnot(length(meta) == 1L, length(peso) == 1L)
  stopifnot(all(is.finite(c(meta, peso))))
  producao$setor <- unname(setores[producao$chave])
  pib$componente <- unname(parcelas[pib$chave])
  colunas <- data.frame(
    figura = c(3, 4, 5),
    tabela_gams = c("tab_R8_Vetor.csv", "tab_R3_Var_setor.csv", "tab_R5_PIB_litro.csv"),
    arquivo = c("figura3_cascata-preco-saf.csv", "figura4_resposta-setorial.csv",
                "figura5_decomposicao-pib.csv"),
    unidade = c("R$ de 2021 por litro de SAF", "% da produção original ante 2021",
                "R$ de 2021 por litro adicional de SAF")
  )
  saida <- file.path(pasta_dados, id_rodada)
  tabelas <- list(cascata, producao, pib)
  names(tabelas) <- colunas$arquivo
  tabelas[["fontes.csv"]] <- colunas
  tabelas[["rodada.csv"]] <- data.frame(
    rodada = id_rodada, meta_expansao_milhoes_l = meta, peso_saf_brl_l = peso
  )

  # Usar uma pasta por rodada preserva as extrações anteriores em caso de reexecução.
  dir.create(saida, recursive = TRUE, showWarnings = FALSE)
  for (nome in names(tabelas)) {
    destino <- file.path(saida, nome)
    if (file.exists(destino)) {
      anterior <- read.csv2(destino, fileEncoding = "UTF-8", check.names = FALSE)
      if (!isTRUE(all.equal(anterior, tabelas[[nome]], tolerance = 1e-12))) {
        stop("A extração existente difere dos dados atuais: ", destino)
      }
    } else {
      write.csv2(tabelas[[nome]], destino, row.names = FALSE, fileEncoding = "UTF-8")
    }
  }
  saida
}

# 2. Execução direta pelo Rscript ----------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  stopifnot(length(args) %in% c(2L, 3L))
  id <- if (length(args) == 3L) args[3] else NULL
  message("Dados organizados em: ", organizar_dados_figuras(args[1], args[2], id))
}
