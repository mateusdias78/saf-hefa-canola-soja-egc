#-------------------------------------------------------------------------------------------
# - SCRIPT: padrao_cientifico_graficos.R – script-pai do padrão gráfico científico
# - FONTE: não se aplica (biblioteca de funções; os dados entram nos scripts de análise)
# - OBJETIVO: concentrar em um único arquivo canônico a tipografia (Times New Roman),
#             os temas (theme_paper, theme_slide), as paletas (cor mestra #203864, NPG,
#             Okabe-Ito, viridis), os formatadores brasileiros, o caption científico e a
#             exportação SVG com dados reproduzíveis, para ser sourceado por todo script
#             de análise do mestrado (disciplinas, dissertação, artigos, apresentações)
# - PROJETO REFERÊNCIA: Mestrado PSE/UNICAMP – skill graficos-codigo-r-cientifico (Fase 5)
# - AUTOR: MC (mestrando), com Claude Code (Fable 5)
# - DATA: 07/08/2026
# - ÚLTIMA ATUALIZAÇÃO: 07/08/2026 (criação)
#-------------------------------------------------------------------------------------------

# 0. Preparativos ---------------------------------------------------------------------------

## Este script é uma BIBLIOTECA sourceável: por isso NÃO limpa a memória (rm(list = ls())
## apagaria os objetos do script de análise que o sourceia). A limpeza de memória e a
## definição de diretório relativo ficam no script de análise (ver templates em templates/).

## instala pacman se não estiver instalado
if (!require("pacman", quietly = TRUE)) install.packages("pacman")

## instala (se faltante) e carrega os pacotes obrigatórios do padrão
pacman::p_load(ggplot2, dplyr, tidyr, scales, systemfonts, svglite, showtext, sysfonts)
## openxlsx é carregado sob demanda em exportar_dados_figura() (não é obrigatório para plotar)

## desativa notação científica em números grandes (rótulos de eixo legíveis)
options(scipen = 999)


# 1. Tipografia – Times New Roman com fallback ----------------------------------------------

## Fonte única do padrão científico: Times New Roman (serifada, decisão de 07/08/2026).
## A Science recomenda explicitamente Times New Roman em figuras; para submissão à Nature
## (que prefere sans-serif), converter a tipografia apenas na versão final de submissão.
fonte_cientifica <- "Times New Roman"

## diretório de cache para o fallback Tinos (fonte Apache 2.0 metricamente compatível
## com Times New Roman), baixado uma única vez do espelho oficial google/fonts
.cache_fonte_dir <- file.path(
  tools::R_user_dir("graficos-codigo-r-cientifico", which = "cache"), "tinos"
)

.baixar_tinos <- function() {
  dir.create(.cache_fonte_dir, recursive = TRUE, showWarnings = FALSE)
  base_url <- "https://github.com/google/fonts/raw/main/apache/tinos/"
  faces <- c(regular = "Tinos-Regular.ttf", negrito = "Tinos-Bold.ttf",
             italico = "Tinos-Italic.ttf", negrito_italico = "Tinos-BoldItalic.ttf")
  caminhos <- character(0)
  for (nome in names(faces)) {
    destino <- file.path(.cache_fonte_dir, faces[[nome]])
    if (!file.exists(destino)) {
      utils::download.file(paste0(base_url, faces[[nome]]), destino, mode = "wb", quiet = TRUE)
    }
    caminhos[nome] <- destino
  }
  caminhos
}

## retorna o caminho do arquivo de fonte de um estilo na tabela de fontes do sistema
.caminho_estilo <- function(tabela, estilos) {
  linha <- tabela[tabela$style %in% estilos, , drop = FALSE]
  if (nrow(linha) >= 1) linha$path[[1]] else NULL
}

## Registra a Times New Roman nos dois mundos que o pipeline usa:
## - systemfonts: resolve a fonte para o device svglite (exportação SVG, texto vetorial real);
## - sysfonts/showtext: renderiza a pré-visualização em tela durante a construção do gráfico.
## Se a Times não existir no sistema (ex.: Linux sem msttcorefonts), baixa a Tinos e a
## registra SOB O NOME "Times New Roman", mantendo todos os scripts de análise inalterados.
registrar_fonte_cientifica <- function() {
  resultado <- tryCatch({
    fontes_sistema <- systemfonts::system_fonts()
    tabela_times <- fontes_sistema[fontes_sistema$family == fonte_cientifica, , drop = FALSE]
    tem_times_sistema <- nrow(tabela_times) > 0

    reg <- systemfonts::registry_fonts()
    ja_registrada <- !is.null(reg) && nrow(reg) > 0 && fonte_cientifica %in% reg$family

    if (!tem_times_sistema && !ja_registrada) {
      message(
        "Times New Roman não encontrada no sistema; registrando o fallback Tinos ",
        "(metricamente compatível, licença Apache 2.0) sob o nome '", fonte_cientifica, "'."
      )
      caminhos <- .baixar_tinos()
      systemfonts::register_font(
        name = fonte_cientifica,
        plain = caminhos[["regular"]],
        bold = caminhos[["negrito"]],
        italic = caminhos[["italico"]],
        bolditalic = caminhos[["negrito_italico"]]
      )
    }

    ## registro paralelo no sysfonts (pré-visualização em tela via showtext)
    if (!(fonte_cientifica %in% sysfonts::font_families())) {
      if (tem_times_sistema) {
        sysfonts::font_add(
          family = fonte_cientifica,
          regular = .caminho_estilo(tabela_times, c("Regular", "Normal")),
          bold = .caminho_estilo(tabela_times, "Bold"),
          italic = .caminho_estilo(tabela_times, "Italic"),
          bolditalic = .caminho_estilo(tabela_times, c("Bold Italic", "BoldItalic"))
        )
      } else {
        caminhos <- .baixar_tinos()
        sysfonts::font_add(family = fonte_cientifica, regular = caminhos[["regular"]],
                           bold = caminhos[["negrito"]], italic = caminhos[["italico"]],
                           bolditalic = caminhos[["negrito_italico"]])
      }
    }
    TRUE
  }, error = function(e) {
    message(
      "Falha ao registrar Times New Roman/Tinos (", conditionMessage(e), "). ",
      "Usando a família genérica 'serif' como último recurso."
    )
    FALSE
  })
  if (!isTRUE(resultado)) fonte_cientifica <<- "serif"
  invisible(resultado)
}

registrar_fonte_cientifica()
showtext::showtext_auto() ## ativa o renderizador showtext para a pré-visualização em tela
showtext::showtext_opts(dpi = 96) ## resolução-base do device interativo; a exportação desliga o showtext


# 2. Cores e paletas -------------------------------------------------------------------------

## 2.1. Cor mestra e cores funcionais --------------------------------------------------------
## Cor mestra da identidade visual do mestrado: azul #203864 (mesma da monografia).
## Usar em toda série única e como cor de destaque em séries múltiplas.
cor_mestra <- "#203864"

cores_funcionais <- list(
  mestra = "#203864", ## série única e destaque
  texto = "#000000", ## texto de eixos, títulos e rótulos (preto puro, padrão Nature)
  contexto = "#7F7F7F", ## séries de fundo/contexto em gráficos com destaque
  caption = "#404040", ## rodapé (fonte, leitura, notas)
  grade = "#D9D9D9" ## linha auxiliar eventual (o tema não usa grid por padrão)
)

## 2.2. Paleta categórica primária – NPG (Nature Publishing Group, pacote ggsci) -------------
## 10 cores da paleta "nrc" do ggsci, inspirada nos periódicos do grupo Nature.
## Usar para 2 a 6 categorias em figuras de artigo e dissertação.
paleta_npg <- c(
  vermelho_coral = "#E64B35", azul_claro = "#4DBBD5", verde_teal = "#00A087",
  azul_escuro = "#3C5488", salmao = "#F39B7F", azul_acinzentado = "#8491B4",
  verde_agua = "#91D1C2", vermelho = "#DC0000", marrom = "#7E6148", bege = "#B09C85"
)

## 2.3. Paleta categórica acessível – Okabe-Ito ----------------------------------------------
## 8 cores seguras para daltonismo (Okabe & Ito, 2008; recomendada por Wong, Nature Methods).
## Usar sempre que a acessibilidade for exigida pelo destino ou quando houver 4+ categorias.
paleta_okabe_ito <- c(
  laranja = "#E69F00", azul_ceu = "#56B4E9", verde_azulado = "#009E73",
  amarelo = "#F0E442", azul = "#0072B2", vermelhao = "#D55E00",
  rosa = "#CC79A7", preto = "#000000"
)

## 2.4. Paleta sequencial – viridis -----------------------------------------------------------
## Para variáveis ordinais ou contínuas (heatmaps, gradientes). Perceptualmente uniforme e
## segura para daltonismo. Implementada via grDevices::hcl.colors (base R, sem dependência).
paleta_sequencial <- function(n = 7) {
  grDevices::hcl.colors(n, palette = "Viridis")
}

## 2.5. Seletor unificado e wrappers para ggplot ---------------------------------------------
get_paleta_cientifica <- function(tipo = c("categorica", "acessivel", "sequencial"), n = NULL) {
  tipo <- match.arg(tipo)
  base <- switch(tipo,
    categorica = unname(paleta_npg),
    acessivel = unname(paleta_okabe_ito),
    sequencial = paleta_sequencial(if (is.null(n)) 7 else n)
  )
  if (is.null(n)) return(base)
  if (n <= length(base)) return(base[seq_len(n)])
  grDevices::colorRampPalette(base)(n) ## interpola apenas se n exceder a paleta-base
}

scale_color_cientifica <- function(tipo = "categorica", n = NULL, ...) {
  ggplot2::scale_color_manual(values = get_paleta_cientifica(tipo, n), ...)
}
scale_fill_cientifica <- function(tipo = "categorica", n = NULL, ...) {
  ggplot2::scale_fill_manual(values = get_paleta_cientifica(tipo, n), ...)
}


# 3. Formatadores brasileiros -----------------------------------------------------------------

## Padrão brasileiro: separador de milhar = ponto, separador decimal = vírgula.
## Usar exclusivamente estas funções para formatar números em rótulos e eixos.
fmt_num <- function(x, dec = 0) {
  ## valores que arredondam para zero saem como "0", nunca "-0" (correção de 21/11/2026)
  x <- ifelse(!is.na(x) & round(x, dec) == 0, 0, x)
  formatC(x, format = "f", digits = dec, big.mark = ".", decimal.mark = ",")
}
fmt_real <- function(x, dec = 2, prefixo = "R$ ") {
  paste0(prefixo, fmt_num(x, dec))
}
fmt_pct <- function(x, dec = 1, sufixo = "%") {
  paste0(fmt_num(x * 100, dec), sufixo)
}
## rótulo de mês em português (jan/25, fev/25, ...), independente do locale do sistema;
## usar em scale_x_date(labels = fmt_mes_br). No Windows o R usa locale inglês e %b
## produziria "Feb/25".
fmt_mes_br <- function(d) {
  meses <- c("jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez")
  paste0(meses[as.integer(format(as.Date(d), "%m"))], "/", format(as.Date(d), "%y"))
}


# 4. Temas ------------------------------------------------------------------------------------

## 4.1. theme_paper() – figura de dissertação e artigo ----------------------------------------
## Adaptação do theme_nature() da monografia: base theme_classic, fundo branco, sem grid,
## eixos e ticks pretos (0,5 pt), título em negrito alinhado à esquerda, legenda no topo
## sem título. Acrescenta o estilo de caption exigido por caption_cientifico().
## base_size recomendado por destino: 7–8 (coluna simples 89 mm), 8–10 (coluna dupla 183 mm),
## 11–12 (panorama 250 × 100 mm, padrão da dissertação).
theme_paper <- function(base_size = 12, base_family = fonte_cientifica) {
  theme_classic(base_size = base_size, base_family = base_family) +
    theme(
      text = element_text(color = cores_funcionais$texto, family = base_family),
      plot.title = element_text(face = "bold", size = base_size + 2, hjust = 0),
      plot.subtitle = element_text(size = base_size - 1, color = cores_funcionais$texto,
                                   margin = margin(b = 8)),
      plot.caption = element_text(size = max(base_size - 3, 5), color = cores_funcionais$caption,
                                  hjust = 0, margin = margin(t = 10)),
      plot.title.position = "plot", ## título no canto da figura, largura cheia
      plot.caption.position = "plot",
      axis.title = element_text(face = "bold", size = base_size),
      axis.text = element_text(color = cores_funcionais$texto, size = base_size),
      axis.line = element_line(color = cores_funcionais$texto, linewidth = 0.5),
      axis.ticks = element_line(color = cores_funcionais$texto, linewidth = 0.5),
      axis.ticks.length = unit(0.15, "cm"),
      panel.background = element_rect(fill = "white", color = NA),
      plot.background = element_rect(fill = "white", color = NA),
      panel.grid.major = element_blank(),
      panel.grid.minor = element_blank(),
      legend.position = "top",
      legend.justification = "left",
      legend.title = element_blank(),
      legend.text = element_text(size = base_size),
      legend.background = element_rect(fill = "white", color = NA),
      legend.key = element_rect(fill = "white", color = NA),
      legend.margin = margin(0, 0, 0, 0),
      legend.box.margin = margin(-5, 0, 5, 0),
      strip.background = element_blank(), ## facetas sem caixa cinza (austeridade)
      strip.text = element_text(face = "bold", size = base_size),
      plot.margin = margin(5, 5, 5, 5, unit = "mm")
    )
}

## 4.2. theme_slide() – apresentação 16:9 -----------------------------------------------------
## Mesma austeridade do theme_paper com fontes maiores para leitura projetada à distância.
## base_size recomendado: 16–18. Exportar com export_svg_cientifico(largura_mm = 338,
## altura_mm = 190) para slide 16:9 completo, ou meia largura (169 mm) para gráfico lateral.
theme_slide <- function(base_size = 18, base_family = fonte_cientifica) {
  theme_paper(base_size = base_size, base_family = base_family) +
    theme(
      plot.title = element_text(face = "bold", size = base_size + 4, hjust = 0),
      plot.caption = element_text(size = max(base_size - 6, 10),
                                  color = cores_funcionais$caption, hjust = 0,
                                  margin = margin(t = 12)),
      axis.line = element_line(color = cores_funcionais$texto, linewidth = 0.7),
      axis.ticks = element_line(color = cores_funcionais$texto, linewidth = 0.7),
      plot.margin = margin(8, 10, 8, 8, unit = "mm")
    )
}


# 5. Caption científico -----------------------------------------------------------------------

## Monta o rodapé padronizado da figura: leitura (como interpretar a medida), notas
## metodológicas numeradas e fonte dos dados. Toda figura final DEVE usar esta função –
## nunca escrever "Fonte: ..." manualmente. A leitura deve permitir que o leitor entenda
## a medida e sua implicação sem consultar o código, sem extrapolar o que os dados mostram.
## Quebra de linha (correção de 21/11/2026): a largura NÃO é mais um número fixo de caracteres.
## O caption guarda os parágrafos sem quebra (atributo "paragrafos_caption") e a exportação
## (export_svg_cientifico) quebra cada parágrafo pela largura física da figura e pelo tamanho
## da fonte do caption, de modo a ocupar a largura inteira. 'largura' (caracteres) só define a
## quebra provisória para visualização fora do export; um valor informado é ignorado no SVG.
caption_cientifico <- function(fonte,
                               leitura = NULL,
                               nota = NULL,
                               elaboracao = "Elaboração própria.",
                               largura = 110L) {
  if (!is.character(fonte) || length(fonte) != 1L || !nzchar(fonte)) {
    stop("'fonte' é obrigatória e deve ser um texto não vazio.")
  }
  if (!is.numeric(largura) || length(largura) != 1L || largura < 40) {
    stop("'largura' deve ser um número igual ou superior a 40.")
  }
  notas <- c(leitura, nota)
  if (length(notas) > 0 && (!is.character(notas) || any(!nzchar(notas)))) {
    stop("'leitura' e 'nota' devem ser NULL ou textos não vazios.")
  }
  paragrafos <- character(0)
  if (length(notas) == 1L) {
    paragrafos <- paste0("Nota: ", notas)
  } else if (length(notas) > 1L) {
    paragrafos <- vapply(seq_along(notas), function(indice) {
      paste0(if (indice == 1L) "Notas: 1) " else paste0(indice, ") "), notas[[indice]])
    }, character(1))
  }
  paragrafos <- c(paragrafos, paste("Fonte:", fonte, elaboracao))
  quebrar_caption(paragrafos, largura)
}

## Quebra os parágrafos do caption em 'largura' caracteres e guarda os parágrafos originais
## no atributo "paragrafos_caption" (usado pela exportação para recalcular a quebra).
quebrar_caption <- function(paragrafos, largura) {
  texto <- paste(vapply(paragrafos, function(p) paste(strwrap(p, width = largura), collapse = "\n"),
                        character(1)), collapse = "\n")
  attr(texto, "paragrafos_caption") <- paragrafos
  texto
}

## Caracteres por linha que cabem na largura útil da figura. Largura média de caractere em
## Times New Roman ≈ 0,46 em (folga para texto em português com maiúsculas e números).
caracteres_por_linha <- function(largura_mm, tamanho_pt, margens_mm = 10) {
  max(40L, floor((largura_mm - margens_mm) / (tamanho_pt * 0.3528 * 0.46)))
}

## Recalcula a quebra do caption para a largura física de exportação (chamada pelo export).
ajustar_caption_largura <- function(grafico, largura_mm) {
  cap <- grafico$labels$caption
  paragrafos <- attr(cap, "paragrafos_caption")
  if (is.null(cap) || is.null(paragrafos)) return(grafico)
  if (grDevices::dev.cur() == 1L) { ## sem dispositivo aberto (Rscript): medir sem criar Rplots.pdf
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off(), add = TRUE)
  }
  tamanho <- tryCatch(ggplot2::calc_element("plot.caption", ggplot2:::plot_theme(grafico))$size,
                      error = function(e) 8)
  margem <- tryCatch({
    m <- ggplot2:::plot_theme(grafico)$plot.margin
    as.numeric(grid::convertUnit(m[2], "mm")) + as.numeric(grid::convertUnit(m[4], "mm"))
  }, error = function(e) 10)
  grafico + ggplot2::labs(caption = quebrar_caption(paragrafos, caracteres_por_linha(largura_mm, tamanho, margem)))
}


# 6. Exportação SVG ---------------------------------------------------------------------------

## 6.1. corrigir_svg_office() – compatibilidade com Word/PowerPoint ---------------------------
## svglite escreve geom_line/geom_path como <polyline> sem declarar fill; o default SVG é
## fill:black e o renderizador do Microsoft Office preenche a área sob a linha de preto.
## A correção insere fill='none' como ATRIBUTO (o Office respeita o atributo, mas ignora
## fill:none dentro de style CSS). Idempotente; chamada automaticamente na exportação.
corrigir_svg_office <- function(arquivo) {
  con <- file(arquivo, open = "r", encoding = "UTF-8")
  svg <- paste(readLines(con, warn = FALSE), collapse = "\n")
  close(con)
  svg <- gsub("<polyline (?![^>]*\\bfill\\b)", "<polyline fill='none' ", svg, perl = TRUE)
  con <- file(arquivo, open = "w", encoding = "UTF-8")
  writeLines(svg, con)
  close(con)
  invisible(arquivo)
}

## 6.2. export_svg_cientifico() – função-base -------------------------------------------------
## Único device admitido: svglite (via ggsave), com fundo branco e texto vetorial real
## (showtext é desligado durante a exportação para o SVG conter <text> com font-family,
## não curvas). Extensão diferente de .svg é recusada. dpi = 300 fica registrado no ggsave
## como referência para eventual conversão raster feita fora deste fluxo.
export_svg_cientifico <- function(grafico, arquivo, largura_mm, altura_mm, dpi = 300) {
  if (tolower(tools::file_ext(arquivo)) != "svg") {
    stop("Formato não admitido: o padrão científico exporta exclusivamente SVG vetorial.")
  }
  pasta <- dirname(arquivo)
  if (!dir.exists(pasta)) dir.create(pasta, recursive = TRUE)
  grafico <- ajustar_caption_largura(grafico, largura_mm) ## caption ocupa a largura inteira da figura
  showtext::showtext_auto(enable = FALSE) ## texto real no SVG, não paths
  on.exit(showtext::showtext_auto(enable = TRUE), add = TRUE)
  ggplot2::ggsave(
    filename = arquivo,
    plot = grafico,
    device = svglite::svglite,
    width = largura_mm,
    height = altura_mm,
    units = "mm",
    dpi = dpi,
    bg = "white"
  )
  corrigir_svg_office(arquivo)
  invisible(arquivo)
}

## 6.3. Presets por destino -------------------------------------------------------------------
## Coluna simples de periódico (Nature: 89 mm; Elsevier: 90 mm). Usar theme_paper(base_size = 7 a 8).
export_col_simples <- function(grafico, arquivo, altura_mm = 60, dpi = 300) {
  export_svg_cientifico(grafico, arquivo, largura_mm = 89, altura_mm = altura_mm, dpi = dpi)
}
## Coluna dupla de periódico (Nature: 183 mm; Elsevier: 190 mm). Usar theme_paper(base_size = 8 a 10).
export_col_dupla <- function(grafico, arquivo, altura_mm = 90, dpi = 300) {
  export_svg_cientifico(grafico, arquivo, largura_mm = 183, altura_mm = altura_mm, dpi = dpi)
}
## Panorama da dissertação/monografia (250 × 100 mm, preset herdado da monografia).
## Usar theme_paper() com base_size padrão (11–12).
export_panorama <- function(grafico, arquivo, largura_mm = 250, altura_mm = 100, dpi = 300) {
  export_svg_cientifico(grafico, arquivo, largura_mm = largura_mm, altura_mm = altura_mm, dpi = dpi)
}


# 7. Dados reproduzíveis da figura ------------------------------------------------------------

## 7.1. Validações internas -------------------------------------------------------------------
.validar_dados_figura <- function(dados) {
  if (!is.list(dados) || length(dados) == 0L) {
    stop("'dados' deve ser um data frame ou uma lista nomeada e não vazia de data frames.")
  }
  nomes <- names(dados)
  if (is.null(nomes) || any(!nzchar(nomes))) {
    stop("Todos os elementos de 'dados' devem ter nomes de abas não vazios.")
  }
  if (anyDuplicated(tolower(nomes))) {
    stop("Os nomes das abas devem ser únicos, sem distinção entre maiúsculas e minúsculas.")
  }
  if (any(nchar(nomes, type = "chars") > 31L)) {
    stop("Nome de aba inválido: o Excel aceita no máximo 31 caracteres.")
  }
  invalidos <- c("[", "]", ":", "*", "?", "/", "\\")
  aba_invalida <- vapply(nomes, function(nome) {
    any(vapply(invalidos, grepl, logical(1), x = nome, fixed = TRUE))
  }, logical(1))
  if (any(aba_invalida)) stop("Nome de aba inválido: remova os caracteres [ ] : * ? / \\.")
  if (any(tolower(nomes) %in% c("leia_me", "dicionario"))) {
    stop("As abas 'leia_me' e 'dicionario' são reservadas.")
  }
  for (indice in seq_along(dados)) {
    base <- dados[[indice]]
    if (!is.data.frame(base)) stop("A aba '", nomes[[indice]], "' não é um data frame.")
    if (ncol(base) == 0L || is.null(names(base)) || any(!nzchar(names(base)))) {
      stop("A aba '", nomes[[indice]], "' deve ter colunas nomeadas.")
    }
    if (any(vapply(base, is.list, logical(1)))) {
      stop("A aba '", nomes[[indice]], "' contém colunas do tipo lista; achatar antes de exportar.")
    }
  }
  invisible(TRUE)
}

.dicionario_minimo <- function(dados) {
  do.call(rbind, lapply(names(dados), function(aba) {
    base <- dados[[aba]]
    data.frame(
      aba = aba, variavel = names(base),
      classe = vapply(base, function(col) paste(class(col), collapse = "/"), character(1)),
      descricao = "", unidade = "", stringsAsFactors = FALSE
    )
  }))
}

## 7.2. exportar_dados_figura() ---------------------------------------------------------------
## Salva, ao lado do SVG, os dados finais que determinam a figura (após filtros, agregações
## e cálculos; antes apenas de ajustes estéticos) + dicionário de variáveis. É o lastro de
## rastreabilidade para submissão e auditoria. Não extrair dados do objeto ggplot: camadas
## e estatísticas internas podem omitir ou duplicar bases.
## - dados: data frame único ou lista nomeada (cada elemento vira uma aba/arquivo);
## - arquivo_figura: caminho do SVG exportado (define o nome dos arquivos de dados);
## - dicionario: data frame com colunas aba, variavel, descricao, unidade (NULL = gera
##   versão mínima com a classe das colunas; preencher descrições em material final);
## - formato: "xlsx" (uma pasta de trabalho com abas leia_me + dicionario + dados) ou
##   "csv" (um CSV por aba + dicionário; separador ";" e decimal ",", padrão BR).
exportar_dados_figura <- function(dados,
                                  arquivo_figura,
                                  dicionario = NULL,
                                  metadados = NULL,
                                  formato = c("xlsx", "csv")) {
  formato <- match.arg(formato)
  if (is.data.frame(dados)) dados <- list(dados = dados)
  .validar_dados_figura(dados)
  ## fatores viram texto (Excel/CSV não têm o conceito de factor)
  dados <- lapply(dados, function(base) {
    base[] <- lapply(base, function(col) if (is.factor(col)) as.character(col) else col)
    as.data.frame(base, stringsAsFactors = FALSE)
  })

  if (is.null(dicionario)) {
    dicionario <- .dicionario_minimo(dados)
  } else {
    obrigatorias <- c("aba", "variavel", "descricao", "unidade")
    faltantes <- setdiff(obrigatorias, names(dicionario))
    if (length(faltantes) > 0L) {
      stop("Faltam colunas no dicionário: ", paste(faltantes, collapse = ", "), ".")
    }
  }

  valores_meta <- character(0)
  if (!is.null(metadados)) {
    if (is.null(names(metadados)) || any(!nzchar(names(metadados)))) {
      stop("Todos os metadados devem ter nomes não vazios.")
    }
    valores_meta <- vapply(as.list(metadados),
                           function(v) paste(as.character(v), collapse = ", "), character(1))
  }
  leia_me <- data.frame(
    campo = c("figura", "gerado_em", "numero_abas_dados", "observacao", names(valores_meta)),
    valor = c(
      basename(arquivo_figura),
      format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
      as.character(length(dados)),
      "Cada aba reproduz um conjunto de dados usado na figura, antes apenas de ajustes estéticos.",
      unname(valores_meta)
    ),
    stringsAsFactors = FALSE
  )

  base_caminho <- sub("\\.svg$", "", arquivo_figura, ignore.case = TRUE)
  if (formato == "xlsx" && !requireNamespace("openxlsx", quietly = TRUE)) {
    message("Pacote 'openxlsx' ausente; exportando os dados da figura em CSV.")
    formato <- "csv"
  }

  if (formato == "xlsx") {
    arquivo_dados <- paste0(base_caminho, "_dados.xlsx")
    wb <- openxlsx::createWorkbook()
    abas <- c(list(leia_me = leia_me, dicionario = dicionario), dados)
    for (aba in names(abas)) {
      openxlsx::addWorksheet(wb, aba, gridLines = FALSE)
      openxlsx::writeData(wb, aba, abas[[aba]], withFilter = TRUE)
      openxlsx::freezePane(wb, aba, firstRow = TRUE)
    }
    openxlsx::saveWorkbook(wb, arquivo_dados, overwrite = TRUE)
    saidas <- arquivo_dados
  } else {
    saidas <- character(0)
    for (aba in names(dados)) {
      destino <- paste0(base_caminho, "_dados_", aba, ".csv")
      utils::write.csv2(dados[[aba]], destino, row.names = FALSE, fileEncoding = "UTF-8")
      saidas <- c(saidas, destino)
    }
    destino_dic <- paste0(base_caminho, "_dicionario.csv")
    utils::write.csv2(dicionario, destino_dic, row.names = FALSE, fileEncoding = "UTF-8")
    destino_leia <- paste0(base_caminho, "_leia_me.csv")
    utils::write.csv2(leia_me, destino_leia, row.names = FALSE, fileEncoding = "UTF-8")
    saidas <- c(saidas, destino_dic, destino_leia)
  }
  invisible(saidas)
}


# 8. Aviso de carga ---------------------------------------------------------------------------
message(
  "Padrão gráfico científico carregado: fonte '", fonte_cientifica,
  "', cor mestra ", cor_mestra,
  ", temas theme_paper()/theme_slide(), presets export_col_simples (89 mm), ",
  "export_col_dupla (183 mm) e export_panorama (250 x 100 mm)."
)
