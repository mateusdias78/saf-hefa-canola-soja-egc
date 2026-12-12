# =============================================================================
# SCRIPT: gerar-figuras-artigo.R
# OBJETIVO: Gerar a cascata de preços e os gráficos de produção setorial e PIB.
# FONTE: CSVs originais do GAMS, na última rodada concluída do código final.
# PROJETO: PE182-I, Equilíbrio Geral, Unicamp, 2026-2S.
# ATUALIZAÇÃO: 11/12/2026.
# USO (na raiz do repositório): Rscript scripts/figuras/gerar-figuras-artigo.R . "<saída>" ["<rodada UTC>"]
# =============================================================================

# 0. Preparação --------------------------------------------------------------
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L))
projeto <- normalizePath(args[1], winslash = "/", mustWork = TRUE)
saida <- args[2]
source(file.path(projeto, "scripts", "utilitarios", "padrao_cientifico_graficos.R"), encoding = "UTF-8")
dir.create(saida, recursive = TRUE, showWarnings = FALSE)
# 1. Preparação e leitura dos dados organizados -------------------------------
arquivo_script <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
pasta_scripts <- dirname(normalizePath(sub("^--file=", "", arquivo_script[1]), mustWork = TRUE))
source(file.path(pasta_scripts, "organizar-dados-figuras.R"), encoding = "UTF-8")
id <- if (length(args) == 3L) args[3] else NULL
pasta_dados <- organizar_dados_figuras(projeto, file.path(saida, "dados"), id)
ler_dados <- function(arquivo) {
  read.csv2(file.path(pasta_dados, arquivo), fileEncoding = "UTF-8", check.names = FALSE)
}
rodada <- ler_dados("rodada.csv")
rotas <- c("Canola", "Soja")
# 2. Formato e exportação -------------------------------------------------------
fonte <- paste("Simulações do EGC brasileiro com base de 2021, rodada", rodada$rodada, ".")
volume <- paste0(fmt_num(rodada$meta_expansao_milhoes_l, 0), " milhões de litros")
largura <- 160
salvar <- function(grafico, nome, altura) {
  pasta_com <- file.path(saida, "com-legenda")
  pasta_sem <- file.path(saida, "sem-legenda")
  dir.create(pasta_com, showWarnings = FALSE)
  dir.create(pasta_sem, showWarnings = FALSE)
  completo <- file.path(pasta_com, paste0(nome, ".svg"))
  sem_legenda <- file.path(pasta_sem, paste0(nome, ".svg"))
  stopifnot(!file.exists(completo), !file.exists(sem_legenda))
  export_svg_cientifico(grafico, completo, largura_mm = largura, altura_mm = altura)
  export_svg_cientifico(grafico + labs(title = NULL, subtitle = NULL, caption = NULL),
                        sem_legenda, largura_mm = largura, altura_mm = altura)
}
formato <- function(x, nd = 2) sub("^-", "−", fmt_num(x, nd))

# 3. Figura 3. Cascata do preço requerido a preços-base.
cascata <- ler_dados("figura3_cascata-preco-saf.csv")
cascata$rota <- factor(cascata$rota, levels = rotas)
fig2 <- ggplot(cascata) +
  geom_segment(data = subset(cascata, y > 1), aes(x = fim, xend = fim, y = y-.29, yend = y-.71),
               linewidth = .28) +
  geom_rect(aes(xmin = pmin(inicio,fim), xmax = pmax(inicio,fim), ymin = y-.29, ymax = y+.29,
                fill = classe)) +
  geom_text(aes(x = pmax(inicio,fim)+.55, y = y, label = formato(valor)),
            family = fonte_cientifica, hjust = 0, size = 3.05) +
  facet_wrap(~rota, nrow = 1) +
  scale_fill_manual(values = c(Custo = paleta_okabe_ito[["azul"]], Crédito = paleta_okabe_ito[["laranja"]],
                                Total = "black"), guide = "none") +
  scale_y_continuous(breaks = 6:1, labels = unique(cascata$etapa)) +
  scale_x_continuous(limits = c(0, max(35, max(cascata$fim) + 6))) +
  labs(y = NULL, x = "R$ de 2021 por litro de SAF",
       caption = caption_cientifico(fonte = fonte,
         nota = "Os custos de esmagamento e conversão incluem os fretes do grão e do óleo, respectivamente. Os outros créditos correspondem a diesel verde, nafta e correntes leves.")) +
  theme_paper(10.5) + theme(panel.spacing = grid::unit(6, "mm"))
salvar(fig2 + labs(title = "Composição do preço requerido do SAF por rota"), "figura3_cascata-preco-saf", 94)

# 4. Figuras 4 e 5. Mesma escala nos dois fechamentos e rótulos numéricos por rota.
fechamentos <- c("Câmbio fixo", "Poupança externa fixa")
cores <- setNames(c(paleta_okabe_ito[["azul"]], paleta_okabe_ito[["vermelhao"]]), rotas)
barras <- function(dados, etiquetas, limites, marcas, folga, eixo, nota) {
  dados$item <- factor(etiquetas[dados$chave], levels = rev(unname(etiquetas)))
  dados$fechamento <- factor(dados$fechamento, levels = fechamentos)
  dados$rota <- factor(dados$rota, levels = rev(rotas))
  dados$x_rotulo <- dados$Val + ifelse(dados$Val < 0, -folga, folga)
  dados$alinha <- ifelse(dados$Val < 0, 1, 0)
  pos <- position_dodge(width = .82)
  ggplot(dados, aes(x = Val, y = item, fill = rota)) +
    geom_vline(xintercept = 0, linewidth = .33) +
    geom_col(position = pos, width = .63) +
    geom_text(aes(x = x_rotulo, hjust = alinha, label = formato(Val), group = rota),
              position = pos, family = fonte_cientifica, size = 3.04) +
    facet_wrap(~fechamento, nrow = 1) +
    scale_fill_manual(values = cores, breaks = rotas) +
    scale_x_continuous(limits = limites, breaks = marcas, labels = function(x) formato(x, 0)) +
    labs(x = eixo, y = NULL, caption = caption_cientifico(fonte = fonte, nota = nota)) +
    theme_paper(10.5) + theme(panel.spacing = grid::unit(6, "mm"))
}
setores <- c(S1 = "Agricultura", S8 = "Outros alimentos", S12 = "Refino", S14 = "Químicos",
             S4 = "Extração mineral", S5 = "Petróleo e gás", S7 = "Açúcar",
             S19 = "Máquinas", S24 = "Construção")
producao <- ler_dados("figura4_resposta-setorial.csv")
limites_setor <- c(min(-7.5, min(producao$Val) - 2), max(6.1, max(producao$Val) + 2))
fig3 <- barras(producao, setores, limites_setor, pretty(limites_setor, 6), .15,
               "Variação da produção original ante 2021 (%)",
               paste("Expansão de", volume, "de SAF por rota. A produção dos setores originais exclui os coprodutos da atividade HEFA."))
salvar(fig3 + labs(title = "Variação da produção original na expansão"), "figura4_resposta-setorial", 131)

parcelas <- c(saf = "Exportação de SAF", investimento = "Investimento", governo = "Consumo do governo",
              familias = "Consumo das famílias", comercio = "Saldo dos 30 bens", total = "PIB em volume")
pib <- ler_dados("figura5_decomposicao-pib.csv")
limites_pib <- c(min(-18, min(pib$Val) - 6), max(17, max(pib$Val) + 6))
fig4 <- barras(pib, parcelas, limites_pib, pretty(limites_pib, 5), .34, "R$ de 2021 por litro adicional de SAF",
   paste0("Expansão de ", volume, " por rota. Peso comum do SAF de R$ ", formato(rodada$peso_saf_brl_l), "/L. O saldo dos 30 bens corresponde a exportações menos importações. O PIB em volume soma as cinco contribuições."))
salvar(fig4 + labs(title = "Contribuições à variação do PIB em volume"), "figura5_decomposicao-pib", 105)

