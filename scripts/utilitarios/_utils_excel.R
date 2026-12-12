#
## Conteúdo: Exportação de dados para Excel no padrão institucional
## Objetivo: gravar data.frame em .xlsx com a moldura, os tipos e os formatos do padrão, mais aba de dicionário
## Autor: Aleff Lopes
## Data: 2026.08.08 (sáb)
#

## Carregar com source() no script de análise, ao lado de _config.R e _utils_plot.R.
## Dependências: openxlsx e zip (o segundo já vem como dependência do primeiro).

library(openxlsx)


# 1. Constantes do padrão -----------------------------------------------------------------

## cores do tema Office resolvidas em hexadecimal; ver references/especificacao-visual.md
PEX_COR <- list(
  meta_fundo = "#F2F2F2", ## fundo do bloco de metadados
  separador = "#D9D9D9", ## bordas das linhas de dados e fundo do cabeçalho
  meta_texto = "#7F7F7F", ## texto de projeto, fonte e script
  tipo_texto = "#767171", ## texto da linha de tipos
  cab_borda = "#808080", ## bordas do cabeçalho de variáveis
  sulco = "#FFFFFF", ## sulco vertical entre células do cabeçalho
  preto = "#000000"
)

PEX_LINHA <- list(titulo = 2, projeto = 3, fonte = 4, script = 5, tipos = 7, cabecalho = 8, dados = 9)

PEX_COL_INICIO <- 2 ## coluna B; a coluna A é calha lateral
PEX_FOLGA_OPENXLSX <- 0.71 ## folga que o openxlsx soma a toda largura informada
PEX_LARGURA_MIN <- 12
PEX_LARGURA_MAX <- 40
PEX_LARGURA_CALHA <- 3.28515625
PEX_LINHAS_AVISO <- 250000 ## acima disto o arquivo passa de 15 MB
PEX_LINHAS_EXCEL <- 1048576 ## limite de linhas da própria planilha
PEX_ABAS_RESERVADAS <- c("leia_me", "dicionario")
PEX_LEIA_ME_ESPERADOS <- c("Observação", "Universo") ## sem estes, o arquivo não diz o que é


# 2. Classificação semântica das colunas --------------------------------------------------

## A natureza da coluna decide alinhamento, formato e etiqueta. A classe do dado em R é apenas
## um dos sinais; o nome da variável é o outro. Onde a inferência não alcança, o argumento
## `colunas` sobrescreve.

pex_casa_nome <- function(nome, termos) {
  grepl(paste(termos, collapse = "|"), tolower(nome))
}

pex_e_codigo <- function(nome) {
  pex_casa_nome(nome, c("^cod", "_cod$", "_code$", "^code", "codigo", "cnpj", "cpf", "cnae",
                        "naics", "^cbo", "cep", "ibge", "^id_", "_id$", "ticker", "isin", "sigla"))
}

pex_e_contagem <- function(nome) {
  pex_casa_nome(nome, c("^n_", "_n$", "^num_", "^qtd", "^qte", "quantidade", "^count", "_count$",
                        "^freq", "_obs$"))
}

## Ano exige que o nome sugira e que os valores sejam plausíveis. Só o nome erraria em
## `anos_de_estudo`, que é contagem; só o intervalo erraria em qualquer contagem entre 1800 e 2200.
pex_e_ano <- function(nome, x) {
  sugere <- pex_casa_nome(nome, c("^ano$", "^ano_", "_ano$", "_ano_", "^year$", "^year_", "_year$",
                                  "exercicio", "safra", "^periodo$", "^competencia$"))
  if (!sugere || !is.numeric(x)) return(FALSE)
  v <- x[is.finite(x)]
  length(v) > 0 && all(v == round(v)) && all(v >= 1800 & v <= 2200)
}

pex_e_percentual <- function(nome) {
  pex_casa_nome(nome, c("pct", "perc", "taxa", "_rate", "share", "propor", "_pp$", "cresc"))
}

pex_e_monetario <- function(nome) {
  pex_casa_nome(nome, c("valor", "^vl_", "_vl_", "receita", "custo", "preco", "salario",
                        "faturamento", "_brl", "_usd", "_eur", "_bn$", "_mn$", "_bi$", "_mi$"))
}

pex_classificar <- function(nome, x) {
  if (inherits(x, c("Date", "POSIXct", "POSIXlt"))) return("data")
  if (is.logical(x)) return("logico")
  if (is.character(x) || is.factor(x)) {
    return(if (pex_e_codigo(nome)) "codigo" else "texto")
  }
  if (is.numeric(x)) {
    if (pex_e_codigo(nome)) return("codigo")
    if (pex_e_ano(nome, x)) return("ano")
    if (pex_e_percentual(nome)) return("percentual")
    if (pex_e_monetario(nome)) return("monetario")
    if (pex_e_contagem(nome)) return("contagem")
    if (is.integer(x)) return("contagem")
    return("numerico")
  }
  "texto"
}


# 3. Formato numérico ---------------------------------------------------------------------

## Casas decimais pela ordem de grandeza típica da coluna, medida pela mediana do valor
## absoluto. O critério é preservar cerca de três algarismos significativos no valor típico.

pex_casas_por_magnitude <- function(x) {
  validos <- abs(x[is.finite(x) & x != 0])
  if (length(validos) == 0) return(2)
  m <- stats::median(validos)
  if (m >= 1) 2 else if (m >= 0.01) 4 else 6
}

pex_formato_numerico <- function(casas) {
  if (casas == 0) "#,##0" else paste0("#,##0.", strrep("0", casas))
}

pex_atributos <- function(natureza, x) {
  switch(
    natureza,
    texto = list(alinhamento = "left", formato = "GENERAL", etiqueta = "<texto>"),
    codigo = list(alinhamento = "left", formato = "GENERAL", etiqueta = "<código>"),
    logico = list(alinhamento = "left", formato = "GENERAL", etiqueta = "<lógico>"),
    contagem = list(alinhamento = "right", formato = "#,##0", etiqueta = "<inteiro>"),
    ano = list(alinhamento = "right", formato = "0", etiqueta = "<ano>"),
    monetario = list(alinhamento = "right", formato = "#,##0.00", etiqueta = "<monetário>"),
    data = list(alinhamento = "right", formato = "dd/mm/yyyy", etiqueta = "<data>"),
    percentual = list(
      alinhamento = "right",
      ## fração de 0 a 1 recebe o símbolo de porcento; escala de 0 a 100 fica em número puro
      formato = if (is.numeric(x) && all(abs(x) <= 1, na.rm = TRUE)) "0.00%" else "#,##0.00",
      etiqueta = "<percentual>"
    ),
    numerico = list(
      alinhamento = "right",
      formato = pex_formato_numerico(pex_casas_por_magnitude(x)),
      etiqueta = "<numérico>"
    ),
    stop(sprintf("natureza desconhecida: '%s'", natureza))
  )
}


# 4. Especificação das colunas ------------------------------------------------------------

pex_largura_conteudo <- function(nome, x) {
  texto <- format(x, trim = TRUE, scientific = FALSE, justify = "none")
  larg <- suppressWarnings(max(nchar(texto[!is.na(texto)]), 0))
  min(max(max(nchar(nome), larg) + 6, PEX_LARGURA_MIN), PEX_LARGURA_MAX)
}

## acesso seguro à declaração manual: lista nomeada erra ao ser indexada por nome ausente
pex_manual <- function(colunas, nome) {
  if (is.null(colunas) || !nome %in% names(colunas)) NULL else colunas[[nome]]
}

pex_montar_spec <- function(dados, colunas = NULL) {
  spec <- lapply(names(dados), function(nome) {
    x <- dados[[nome]]
    manual <- pex_manual(colunas, nome)
    natureza <- if (!is.null(manual$natureza)) manual$natureza else pex_classificar(nome, x)
    atr <- pex_atributos(natureza, x)
    list(
      variavel = nome,
      natureza = natureza,
      alinhamento = if (!is.null(manual$alinhamento)) manual$alinhamento else atr$alinhamento,
      formato = if (!is.null(manual$formato)) manual$formato else atr$formato,
      etiqueta = if (!is.null(manual$etiqueta)) manual$etiqueta else atr$etiqueta,
      largura = if (!is.null(manual$largura)) manual$largura else pex_largura_conteudo(nome, x)
    )
  })
  names(spec) <- names(dados)

  ## o bloco de colunas numéricas recebe largura uniforme, calibrada pela mais exigente delas
  numericas <- vapply(spec, function(s) s$natureza %in% c("contagem", "ano", "monetario", "percentual", "numerico"), logical(1))
  sem_manual <- vapply(names(spec), function(n) is.null(pex_manual(colunas, n)$largura), logical(1))
  alvo <- numericas & sem_manual
  if (sum(alvo) > 1) {
    uniforme <- max(vapply(spec[alvo], function(s) s$largura, numeric(1)))
    for (n in names(spec)[alvo]) spec[[n]]$largura <- uniforme
  }
  spec
}

## Coluna sem casa decimal nenhuma nos dados, classificada como número genérico, é candidata
## a contagem mal identificada. A função não adivinha: aponta e deixa a decisão declarada.
pex_suspeita_contagem <- function(dados, spec) {
  eh_estatistica <- function(nome) {
    pex_casa_nome(nome, c("media", "mean", "avg", "mediana", "median", "desvio", "^sd_", "_sd$", "^p[0-9]+"))
  }
  suspeitas <- vapply(names(spec), function(nome) {
    x <- dados[[nome]]
    spec[[nome]]$natureza == "numerico" &&
      is.numeric(x) &&
      any(is.finite(x)) &&
      all(x[is.finite(x)] == round(x[is.finite(x)])) &&
      !eh_estatistica(nome)
  }, logical(1))
  names(spec)[suspeitas]
}

pex_preparar_dados <- function(dados, spec) {
  for (nome in names(dados)) {
    ## código vira texto para preservar zero à esquerda e nunca sofrer aritmética
    if (spec[[nome]]$natureza == "codigo") dados[[nome]] <- as.character(dados[[nome]])
    if (is.factor(dados[[nome]])) dados[[nome]] <- as.character(dados[[nome]])
    if (is.logical(dados[[nome]])) dados[[nome]] <- ifelse(is.na(dados[[nome]]), NA_character_, ifelse(dados[[nome]], "sim", "não"))
  }
  dados
}


# 5. Estilos ------------------------------------------------------------------------------

pex_estilo_titulo <- function() {
  createStyle(fontSize = 11, textDecoration = "bold", fontColour = PEX_COR$preto,
              fgFill = PEX_COR$meta_fundo, halign = "left", valign = "center", indent = 1,
              border = c("top", "bottom"),
              borderColour = c(PEX_COR$separador, PEX_COR$separador),
              borderStyle = c("thin", "thin"))
}

pex_estilo_meta <- function(com_borda) {
  createStyle(fontSize = 10, textDecoration = c("bold", "italic"), fontColour = PEX_COR$meta_texto,
              fgFill = PEX_COR$meta_fundo, halign = "left", valign = "center", indent = 1,
              border = if (com_borda) c("top", "bottom") else NULL,
              borderColour = if (com_borda) c(PEX_COR$separador, PEX_COR$separador) else NULL,
              borderStyle = if (com_borda) c("thin", "thin") else NULL)
}

## as células à direita da coluna B, no bloco de metadados, só continuam o fundo e as bordas:
## não têm texto, e por isso não herdam corpo 10, negrito nem recuo
pex_estilo_continuacao <- function(linha) {
  if (linha == "titulo") {
    return(createStyle(fontSize = 11, fontColour = PEX_COR$preto, fgFill = PEX_COR$meta_fundo,
                       halign = "left", valign = "center",
                       border = c("top", "bottom"),
                       borderColour = c(PEX_COR$separador, PEX_COR$separador),
                       borderStyle = c("thin", "thin")))
  }
  com_borda <- identical(linha, "fonte")
  createStyle(fontSize = 11, textDecoration = "italic", fontColour = PEX_COR$meta_texto,
              fgFill = PEX_COR$meta_fundo, halign = "left", valign = "center",
              border = if (com_borda) c("top", "bottom") else NULL,
              borderColour = if (com_borda) c(PEX_COR$separador, PEX_COR$separador) else NULL,
              borderStyle = if (com_borda) c("thin", "thin") else NULL)
}

pex_estilo_tipo <- function(alinhamento) {
  createStyle(fontSize = 10, textDecoration = "italic", fontColour = PEX_COR$tipo_texto,
              halign = alinhamento, valign = "center", indent = 1,
              border = c("top", "bottom"),
              borderColour = c(PEX_COR$separador, PEX_COR$cab_borda), ## topo claro, base escura fecha contra o cabeçalho
              borderStyle = c("thin", "thin"))
}

pex_estilo_cabecalho <- function(alinhamento) {
  createStyle(fontSize = 11, textDecoration = "bold", fontColour = PEX_COR$preto,
              fgFill = PEX_COR$separador, halign = alinhamento, valign = "center", indent = 1,
              border = c("top", "bottom", "right"),
              borderColour = c(PEX_COR$cab_borda, PEX_COR$cab_borda, PEX_COR$sulco),
              borderStyle = c("thin", "thin", "thin"))
}

pex_estilo_dado <- function(alinhamento, formato, ultima = FALSE) {
  createStyle(numFmt = formato, halign = alinhamento, valign = "center", indent = 1,
              border = c("top", "bottom"),
              borderColour = c(PEX_COR$separador, PEX_COR$separador),
              borderStyle = c("thin", if (ultima) "double" else "thin")) ## a última linha fecha a tabela
}


# 6. Montagem de uma aba ------------------------------------------------------------------

pex_montar_aba <- function(wb, aba, dados, spec, conteudo, projeto, fonte, script) {
  n_col <- ncol(dados)
  cols <- PEX_COL_INICIO:(PEX_COL_INICIO + n_col - 1)
  cols_cont <- cols[-1]
  lin_final <- PEX_LINHA$dados + nrow(dados) - 1

  addWorksheet(wb, aba, gridLines = FALSE, zoom = 85)

  writeData(wb, aba, paste0("Conteúdo: ", conteudo), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$titulo)
  writeData(wb, aba, paste0("Projeto: ", projeto), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$projeto)
  writeData(wb, aba, paste0("Fonte: ", fonte), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$fonte)
  writeData(wb, aba, paste0("Consolidado no script ", script), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$script)

  etiquetas <- vapply(spec, function(s) paste0(s$etiqueta, " "), character(1))
  writeData(wb, aba, as.data.frame(t(etiquetas)), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$tipos, colNames = FALSE)
  writeData(wb, aba, dados, startCol = PEX_COL_INICIO, startRow = PEX_LINHA$cabecalho, colNames = TRUE)

  addStyle(wb, aba, pex_estilo_titulo(), rows = PEX_LINHA$titulo, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_meta(FALSE), rows = PEX_LINHA$projeto, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_meta(TRUE), rows = PEX_LINHA$fonte, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_meta(FALSE), rows = PEX_LINHA$script, cols = PEX_COL_INICIO)
  if (length(cols_cont) > 0) {
    addStyle(wb, aba, pex_estilo_continuacao("titulo"), rows = PEX_LINHA$titulo, cols = cols_cont, gridExpand = TRUE)
    addStyle(wb, aba, pex_estilo_continuacao("projeto"), rows = PEX_LINHA$projeto, cols = cols_cont, gridExpand = TRUE)
    addStyle(wb, aba, pex_estilo_continuacao("fonte"), rows = PEX_LINHA$fonte, cols = cols_cont, gridExpand = TRUE)
    addStyle(wb, aba, pex_estilo_continuacao("script"), rows = PEX_LINHA$script, cols = cols_cont, gridExpand = TRUE)
  }

  for (j in seq_len(n_col)) {
    s <- spec[[j]]
    addStyle(wb, aba, pex_estilo_tipo(s$alinhamento), rows = PEX_LINHA$tipos, cols = cols[j])
    addStyle(wb, aba, pex_estilo_cabecalho(s$alinhamento), rows = PEX_LINHA$cabecalho, cols = cols[j])
    if (lin_final > PEX_LINHA$dados) {
      addStyle(wb, aba, pex_estilo_dado(s$alinhamento, s$formato),
               rows = PEX_LINHA$dados:(lin_final - 1), cols = cols[j], gridExpand = TRUE)
    }
    addStyle(wb, aba, pex_estilo_dado(s$alinhamento, s$formato, ultima = TRUE), rows = lin_final, cols = cols[j])
  }

  setColWidths(wb, aba, cols = 1, widths = PEX_LARGURA_CALHA - PEX_FOLGA_OPENXLSX)
  for (j in seq_len(n_col)) {
    setColWidths(wb, aba, cols = cols[j], widths = spec[[j]]$largura - PEX_FOLGA_OPENXLSX)
  }
  setRowHeights(wb, aba, rows = c(PEX_LINHA$titulo, PEX_LINHA$cabecalho), heights = 20.1)
  setRowHeights(wb, aba, rows = c(PEX_LINHA$projeto, PEX_LINHA$fonte, PEX_LINHA$script), heights = 15)
  setRowHeights(wb, aba, rows = lin_final, heights = 15.75)
  freezePane(wb, aba, firstActiveRow = PEX_LINHA$dados, firstActiveCol = 1)

  invisible(NULL)
}


# 7. Limpeza do pacote --------------------------------------------------------------------

## O openxlsx declara relacionamentos para partes de desenho que não grava no arquivo. O Excel
## ignora, mas leitor estrito quebra ao abrir. A remoção devolve um pacote consistente.

pex_limpar_pacote <- function(caminho) {
  temp <- file.path(tempdir(), basename(tempfile("pex_")))
  dir.create(temp, recursive = TRUE)
  on.exit(unlink(temp, recursive = TRUE), add = TRUE)

  utils::unzip(caminho, exdir = temp)
  rels <- list.files(temp, pattern = "\\.rels$", recursive = TRUE, full.names = TRUE)
  for (arq in rels) {
    bruto <- readBin(arq, "raw", file.size(arq))
    txt <- rawToChar(bruto)
    Encoding(txt) <- "UTF-8"
    limpo <- gsub("<Relationship[^>]*drawings/[^>]*/>", "", txt, perl = TRUE)
    if (!identical(limpo, txt)) writeBin(charToRaw(limpo), arq)
  }

  ## modo "mirror" preserva a árvore de diretórios do pacote; "cherry-pick" achataria tudo na raiz
  ## zip::zip() exige caminho absoluto: com caminho relativo, falha com "Cannot open zip file ... zip.c:350"
  arquivos <- list.files(temp, recursive = TRUE, all.files = TRUE, no.. = TRUE)
  zip::zip(zipfile = normalizePath(caminho, winslash = "/", mustWork = FALSE), files = arquivos, root = temp, mode = "mirror")
  invisible(caminho)
}


# 8. Função principal ---------------------------------------------------------------------

#' Exporta dados para .xlsx no padrão institucional
#'
#' @param dados data.frame, ou lista nomeada de data.frames, uma aba por elemento.
#' @param caminho caminho do arquivo .xlsx de saída.
#' @param conteudo texto da linha 2 de toda aba que não tiver entrada em `conteudo_abas`, sem o
#'   prefixo "Conteúdo: "; também a descrição do arquivo como um todo, herdada pelos títulos de
#'   leia_me e dicionario quando `conteudo_leia_me`/`conteudo_dicionario` não são informados.
#' @param projeto texto da linha 3.
#' @param fonte texto da linha 4, a origem dos dados.
#' @param script texto da linha 5, tipicamente o nome do script chamador.
#' @param colunas lista nomeada por variável, com os campos natureza, alinhamento, formato,
#'   etiqueta e largura; cada campo informado sobrescreve só a si mesmo.
#' @param dicionario vetor nomeado, variável para descrição; ausente, a aba nasce com a coluna
#'   de descrição vazia e a função avisa quais variáveis ficaram sem definição.
#' @param leia_me vetor nomeado com a procedência do arquivo, um campo por linha da aba. Arquivo,
#'   data de geração e número de abas saem sozinhos; informar um campo de mesmo nome os
#'   sobrescreve. Esperados sempre: `Observação` (a unidade observacional) e `Universo` (o
#'   recorte). Quando os dados alimentam figura, acrescentar `Gráficos`.
#' @param conteudo_dicionario texto da linha 2 da aba de dicionário; ausente, deriva de `conteudo`.
#' @param conteudo_leia_me texto da linha 2 da aba leia_me; ausente, deriva de `conteudo`.
#' @param conteudo_abas vetor nomeado por aba, o texto específico da linha 2 de cada uma; aba sem
#'   entrada aqui usa `conteudo`. Com duas ou mais abas de dado, declarar sempre: repetir a mesma
#'   frase genérica em todo cabeçalho não diz o que distingue uma aba da outra.
#' @param silencioso suprime o resumo da inferência e os avisos de campo faltando.
#' @return o caminho gravado, invisivelmente.
exportar_padrao <- function(dados, caminho, conteudo, projeto, fonte, script,
                            colunas = NULL, dicionario = NULL, leia_me = NULL,
                            conteudo_dicionario = NULL, conteudo_leia_me = NULL,
                            conteudo_abas = NULL, silencioso = FALSE) {

  if (is.data.frame(dados)) dados <- list(sheet1 = dados)
  if (is.null(names(dados)) || any(names(dados) == "")) stop("a lista de abas precisa ser nomeada")
  reservadas <- intersect(tolower(names(dados)), PEX_ABAS_RESERVADAS)
  if (length(reservadas) > 0) {
    stop(sprintf("nome de aba reservado: %s", paste(reservadas, collapse = ", ")))
  }

  for (aba in names(dados)) {
    n <- nrow(dados[[aba]])
    if (n + PEX_LINHA$cabecalho > PEX_LINHAS_EXCEL) {
      stop(sprintf("a aba '%s' tem %s linhas e não cabe numa planilha (limite de %s)",
                   aba, format(n, big.mark = "."), format(PEX_LINHAS_EXCEL, big.mark = ".")))
    }
    if (n > PEX_LINHAS_AVISO && !silencioso) {
      warning(sprintf(paste("a aba '%s' tem %s linhas e o arquivo passará de 15 MB;",
                            "planilha é formato de entrega, não de armazenamento.",
                            "Considere .parquet ou .rds para a base e exportar só o recorte que o leitor precisa ver."),
                      aba, format(n, big.mark = ".")), call. = FALSE)
    }
  }

  specs <- lapply(names(dados), function(aba) pex_montar_spec(dados[[aba]], colunas))
  names(specs) <- names(dados)

  if (!silencioso && length(dados) > 1) {
    sem_conteudo <- setdiff(names(dados), names(conteudo_abas))
    if (length(sem_conteudo) > 0) {
      warning(sprintf(paste("sem descrição específica em `conteudo_abas` para %s;",
                            "essas abas repetem o texto genérico de `conteudo` no cabeçalho."),
                      paste(sem_conteudo, collapse = ", ")), call. = FALSE)
    }
  }

  if (!silencioso) {
    suspeitas <- unlist(lapply(names(dados), function(aba) pex_suspeita_contagem(dados[[aba]], specs[[aba]])))
    if (length(suspeitas) > 0) {
      warning(sprintf(paste("só há valores inteiros em %s, mas a coluna foi tratada como número genérico,",
                            "com casa decimal. Se for contagem, declarar natureza = 'contagem' em `colunas`."),
                      paste(unique(suspeitas), collapse = ", ")), call. = FALSE)
    }
  }

  wb <- createWorkbook()
  modifyBaseFont(wb, fontSize = 11, fontName = "Calibri")

  ## a ordem das abas é parte do padrão: procedência, depois definição, depois dado
  titulo_leia <- if (is.null(conteudo_leia_me)) paste0("Leia-me de ", conteudo) else conteudo_leia_me
  titulo_dic <- if (is.null(conteudo_dicionario)) paste0("Dicionário de variáveis de ", conteudo) else conteudo_dicionario
  pex_montar_leia_me(wb, dados, caminho, leia_me, titulo_leia, projeto, fonte, script, silencioso)
  pex_montar_dicionario(wb, specs, dicionario, titulo_dic, projeto, fonte, script, silencioso)

  for (aba in names(dados)) {
    preparados <- pex_preparar_dados(dados[[aba]], specs[[aba]])
    conteudo_aba <- if (!is.null(conteudo_abas) && aba %in% names(conteudo_abas)) conteudo_abas[[aba]] else conteudo
    pex_montar_aba(wb, aba, preparados, specs[[aba]], conteudo_aba, projeto, fonte, script)
  }

  dir.create(dirname(caminho), recursive = TRUE, showWarnings = FALSE)
  saveWorkbook(wb, caminho, overwrite = TRUE)
  pex_limpar_pacote(caminho)

  if (!silencioso) print(pex_resumo(specs))
  invisible(caminho)
}


# 9. Abas de texto: leia_me e dicionário ---------------------------------------------------

## As duas repetem a moldura da aba de dados e diferem só no conteúdo: todas as colunas são
## texto, alinhadas à esquerda, com etiqueta `<texto>`. Um construtor só atende as duas.

pex_montar_aba_texto <- function(wb, aba, quadro, larguras, conteudo, projeto, fonte, script) {
  n_col <- ncol(quadro)
  cols <- PEX_COL_INICIO:(PEX_COL_INICIO + n_col - 1)
  lin_final <- PEX_LINHA$dados + nrow(quadro) - 1

  addWorksheet(wb, aba, gridLines = FALSE, zoom = 85)

  writeData(wb, aba, paste0("Conteúdo: ", conteudo), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$titulo)
  writeData(wb, aba, paste0("Projeto: ", projeto), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$projeto)
  writeData(wb, aba, paste0("Fonte: ", fonte), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$fonte)
  writeData(wb, aba, paste0("Consolidado no script ", script), startCol = PEX_COL_INICIO, startRow = PEX_LINHA$script)
  writeData(wb, aba, as.data.frame(t(rep("<texto> ", n_col))),
            startCol = PEX_COL_INICIO, startRow = PEX_LINHA$tipos, colNames = FALSE)
  writeData(wb, aba, quadro, startCol = PEX_COL_INICIO, startRow = PEX_LINHA$cabecalho, colNames = TRUE)

  addStyle(wb, aba, pex_estilo_titulo(), rows = PEX_LINHA$titulo, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_meta(FALSE), rows = PEX_LINHA$projeto, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_meta(TRUE), rows = PEX_LINHA$fonte, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_meta(FALSE), rows = PEX_LINHA$script, cols = PEX_COL_INICIO)
  addStyle(wb, aba, pex_estilo_continuacao("titulo"), rows = PEX_LINHA$titulo, cols = cols[-1], gridExpand = TRUE)
  addStyle(wb, aba, pex_estilo_continuacao("projeto"), rows = PEX_LINHA$projeto, cols = cols[-1], gridExpand = TRUE)
  addStyle(wb, aba, pex_estilo_continuacao("fonte"), rows = PEX_LINHA$fonte, cols = cols[-1], gridExpand = TRUE)
  addStyle(wb, aba, pex_estilo_continuacao("script"), rows = PEX_LINHA$script, cols = cols[-1], gridExpand = TRUE)
  addStyle(wb, aba, pex_estilo_tipo("left"), rows = PEX_LINHA$tipos, cols = cols, gridExpand = TRUE)
  addStyle(wb, aba, pex_estilo_cabecalho("left"), rows = PEX_LINHA$cabecalho, cols = cols, gridExpand = TRUE)
  if (lin_final > PEX_LINHA$dados) {
    addStyle(wb, aba, pex_estilo_dado("left", "GENERAL"),
             rows = PEX_LINHA$dados:(lin_final - 1), cols = cols, gridExpand = TRUE)
  }
  addStyle(wb, aba, pex_estilo_dado("left", "GENERAL", ultima = TRUE), rows = lin_final, cols = cols, gridExpand = TRUE)

  setColWidths(wb, aba, cols = 1, widths = PEX_LARGURA_CALHA - PEX_FOLGA_OPENXLSX)
  for (j in seq_len(n_col)) setColWidths(wb, aba, cols = cols[j], widths = larguras[j] - PEX_FOLGA_OPENXLSX)
  setRowHeights(wb, aba, rows = c(PEX_LINHA$titulo, PEX_LINHA$cabecalho), heights = 20.1)
  setRowHeights(wb, aba, rows = c(PEX_LINHA$projeto, PEX_LINHA$fonte, PEX_LINHA$script), heights = 15)
  setRowHeights(wb, aba, rows = lin_final, heights = 15.75)
  freezePane(wb, aba, firstActiveRow = PEX_LINHA$dados, firstActiveCol = 1)

  invisible(lin_final)
}

## A procedência do arquivo: o que ele é, quando saiu, o que contém e sobre que universo.
## Três campos a função preenche sozinha; o resto vem do chamador e pode sobrescrevê-los.
pex_montar_leia_me <- function(wb, dados, caminho, leia_me, conteudo, projeto, fonte, script, silencioso) {
  automaticos <- c(
    "Arquivo" = basename(caminho),
    "Gerado em" = format(Sys.time(), "%Y-%m-%d %H:%M"),
    "Número de abas com dados" = as.character(length(dados))
  )
  informados <- if (is.null(leia_me)) character(0) else vapply(as.list(leia_me), function(v) paste(as.character(v), collapse = ", "), character(1))
  if (length(informados) > 0 && (is.null(names(informados)) || any(!nzchar(names(informados))))) {
    stop("todo campo de `leia_me` precisa de nome")
  }

  sobrescritos <- intersect(names(informados), names(automaticos))
  automaticos[sobrescritos] <- informados[sobrescritos]
  extras <- informados[setdiff(names(informados), sobrescritos)]
  campos <- c(automaticos, extras)

  ausentes <- setdiff(PEX_LEIA_ME_ESPERADOS, names(campos))
  if (length(ausentes) > 0 && !silencioso) {
    warning(sprintf(paste("sem %s no leia_me. O arquivo sai sem dizer o que cada linha representa",
                          "nem sobre que universo; declarar em `leia_me`."),
                    paste(ausentes, collapse = " nem ")), call. = FALSE)
  }

  quadro <- data.frame(Campo = names(campos), Valor = unname(campos), stringsAsFactors = FALSE)
  pex_montar_aba_texto(wb, "leia_me", quadro, c(47.42578125, 206.42578125), conteudo, projeto, fonte, script)

  ## a contagem de abas é número, e não texto que por acaso tem dígitos
  linha_contagem <- PEX_LINHA$cabecalho + which(quadro$Campo == "Número de abas com dados")
  if (length(linha_contagem) == 1 && !"Número de abas com dados" %in% sobrescritos) {
    writeData(wb, "leia_me", length(dados), startCol = PEX_COL_INICIO + 1, startRow = linha_contagem)
  }
  invisible(NULL)
}

pex_montar_dicionario <- function(wb, specs, dicionario, conteudo, projeto, fonte, script, silencioso) {
  varias <- length(specs) > 1
  linhas <- do.call(rbind, lapply(names(specs), function(aba) {
    variaveis <- vapply(specs[[aba]], function(s) s$variavel, character(1))
    data.frame(Aba = aba, Variável = variaveis, Descrição = NA_character_, stringsAsFactors = FALSE)
  }))
  rownames(linhas) <- NULL
  if (!is.null(dicionario)) {
    achadas <- match(linhas$Variável, names(dicionario))
    linhas$Descrição <- unname(dicionario[achadas])
  }
  if (!varias) linhas$Aba <- NULL

  faltando <- linhas$Variável[is.na(linhas$Descrição)]
  if (length(faltando) > 0 && !silencioso) {
    warning(sprintf("sem descrição no dicionário: %s", paste(unique(faltando), collapse = ", ")), call. = FALSE)
  }

  larguras <- if (varias) c(20, 47.42578125, 206.42578125) else c(47.42578125, 206.42578125)
  pex_montar_aba_texto(wb, "dicionario", linhas, larguras, conteudo, projeto, fonte, script)
  invisible(NULL)
}


# 10. Resumo da inferência ----------------------------------------------------------------

## Devolvido ao console para que o chamador confira, coluna a coluna, o que foi inferido.
## Divergência se corrige pelo argumento `colunas`, não editando a planilha à mão.

pex_resumo <- function(specs) {
  do.call(rbind, lapply(names(specs), function(aba) {
    data.frame(
      aba = aba,
      variavel = vapply(specs[[aba]], function(s) s$variavel, character(1)),
      natureza = vapply(specs[[aba]], function(s) s$natureza, character(1)),
      etiqueta = vapply(specs[[aba]], function(s) s$etiqueta, character(1)),
      alinhamento = vapply(specs[[aba]], function(s) s$alinhamento, character(1)),
      formato = vapply(specs[[aba]], function(s) s$formato, character(1)),
      row.names = NULL,
      stringsAsFactors = FALSE
    )
  }))
}
