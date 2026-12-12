# =============================================================================
# SCRIPT: gerar-esquemas-artigo.py
# OBJETIVO: Desenhar os esquemas do EGC e da atividade HEFA no tamanho do artigo.
# FONTE: Código GAMS final e metas de exportação da calibração HEFA.
# PROJETO: PE182-I, Equilíbrio Geral, Unicamp, 2026-2S.
# ATUALIZAÇÃO: 11/12/2026.
# USO (na raiz do repositório): python scripts/figuras/gerar-esquemas-artigo.py "<saída>" [--sem-legenda] [--rodada "<UTC>"]
# =============================================================================

import argparse
from decimal import Decimal
from pathlib import Path
import csv
import html
import math
import os
import re

from PIL import ImageFont


# 0. Preparação e seleção da rodada -------------------------------------------
parser = argparse.ArgumentParser(description="Gera os esquemas do artigo em SVG.")
parser.add_argument("saida", type=Path, help="Pasta de saída.")
parser.add_argument("--sem-legenda", action="store_true", help="Retira título, nota e fonte.")
parser.add_argument("--projeto", type=Path, default=Path(__file__).resolve().parents[2])
parser.add_argument("--rodada", help="Carimbo UTC para reproduzir uma rodada específica.")
args = parser.parse_args()
sem_legenda = args.sem_legenda
out = args.saida / ("sem-legenda" if sem_legenda else "com-legenda")

pasta_rodadas = args.projeto / "resultados"
entradas = ("M7_HEFA.log", "tab_R1_Diagnostico.csv", "tab_estH.csv")
comparacoes = {"E_canola", "E_soja", "F_canola", "F_soja"}

def rodada_valida(pasta):
    if not all((pasta / arquivo).is_file() for arquivo in entradas):
        return False
    log = (pasta / "M7_HEFA.log").read_bytes()
    if b"Status: Normal completion" not in log:
        return False
    with (pasta / "tab_R1_Diagnostico.csv").open(encoding="utf-8-sig", newline="") as arquivo:
        estados = {r["cen"]: r["Val"] for r in csv.DictReader(arquivo) if r["dg"] == "status"}
    return comparacoes <= estados.keys() and all(Decimal(x) == 1 for x in estados.values())

candidatas = sorted(
    (pasta for pasta in pasta_rodadas.iterdir()
     if pasta.is_dir() and re.fullmatch(r"[0-9]{8}T[0-9]{6}Z", pasta.name)
     and (args.rodada is None or pasta.name == args.rodada)),
    reverse=True,
)
rodada = next((pasta for pasta in candidatas if rodada_valida(pasta)), None)
if rodada is None:
    parser.error(f"Nenhuma rodada GAMS concluída e válida em {pasta_rodadas}")
print(f"Rodada GAMS utilizada: {rodada.name}")
with (rodada / "tab_estH.csv").open(encoding="utf-8-sig", newline="") as arquivo:
    metas = {r["Dim1"]: Decimal(r["Val"]) for r in csv.DictReader(arquivo)
             if r["Dim1"] in ("meta_projeto_ml", "meta_expansao_ml")}

def litros_por_ano(meta_milhoes):
    litros = meta_milhoes * 1_000_000
    if litros >= 1_000_000_000:
        bilhoes = litros / 1_000_000_000
        numero = format(bilhoes.normalize(), "f").replace(".", ",")
        unidade = "bilhão" if bilhoes < 2 else "bilhões"
        return f"{numero} {unidade} de L/ano"
    return f"{litros:,.0f}".replace(",", ".") + " L/ano"

out.mkdir(parents=True, exist_ok=True)

# 1. Tipografia, geometria e exportação SVG ------------------------------------
w = 640
ink, light_gray = "#000000", "#E8E8E8"
fonts = Path(os.environ["WINDIR"]) / "Fonts"
svg, boxes = [], {}

def iniciar(altura, titulo, altura_sem_legenda):
    altura = altura_sem_legenda if sem_legenda else altura
    topo = 0 if sem_legenda else -34
    altura_total = altura - topo
    svg[:] = [f'<svg xmlns="http://www.w3.org/2000/svg" width="160mm" height="{altura_total/4}mm" viewBox="0 {topo} 640 {altura_total}" role="img">',
              f'<title>{html.escape(titulo)}</title>',
              f'<rect y="{topo}" width="640" height="{altura_total}" fill="white"/>',
              '<g font-family="Times New Roman, serif">']
    boxes.clear()
    if not sem_legenda:
        text(21, -9, titulo, 15, bold=True)

def width(label, size, bold=False):
    font = ImageFont.truetype(str(fonts / ("timesbd.ttf" if bold else "times.ttf")), round(size*4))
    return font.getlength(label)/4

def text(x, y, label, size=13.5, anchor="start", bold=False, color=ink):
    span = width(label, size, bold)
    left = x if anchor == "start" else x-span/2
    assert left >= 0 and left+span <= w, label
    weight = "bold" if bold else "normal"
    svg.append(f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-size="{size}" font-weight="{weight}" fill="{color}">{html.escape(label)}</text>')

def box(key, x, y, bw, bh, title, *lines, destaque=False):
    assert all(width(line, 14 if i == 0 else 13.5, i == 0) <= bw-22
               for i, line in enumerate((title,*lines))), key
    assert (len(lines)+1)*17 <= bh-10, key
    boxes[key] = (x,y,bw,bh," / ".join((title,*lines)))
    fill, color = (light_gray if destaque else "white"), ink
    svg.append(f'<rect x="{x}" y="{y}" width="{bw}" height="{bh}" fill="{fill}" stroke="{ink}" stroke-width="1.25"/>')
    y0 = y + bh/2 + 4 - len(lines)*8.5
    text(x+bw/2,y0,title,14,"middle",True,color)
    for i,line in enumerate(lines,1):
        text(x+bw/2,y0+i*17,line,13.5,"middle",False,color)

def arrow(de, para, pts, color=ink, dashed=False):
    for (xa,ya),(xb,yb) in zip(pts,pts[1:]):
        assert (xa==xb) != (ya==yb), (de,para,pts)
        for k,(x,y,bw,bh,_) in boxes.items():
            overlap=(min(xa,xb)<=x+bw+2 and max(xa,xb)>=x-2 and
                     min(ya,yb)<=y+bh+2 and max(ya,yb)>=y-2)
            assert not overlap,(de,para,k,(xa,ya),(xb,yb))
    dash = ' stroke-dasharray="4 3"' if dashed else ''
    s = " ".join(f"{x},{y}" for x,y in pts)
    svg.append(f'<polyline points="{s}" fill="none" stroke="{color}" stroke-width="1.3" stroke-linejoin="round"{dash}/>')
    (xa,ya),(x,y)=pts[-2:]
    length=math.hypot(x-xa,y-ya)
    dx,dy=(x-xa)/length,(y-ya)/length
    a=(x-7*dx+3.2*dy,y-7*dy-3.2*dx);b=(x-7*dx-3.2*dy,y-7*dy+3.2*dx)
    svg.append(f'<polygon points="{x},{y} {a[0]},{a[1]} {b[0]},{b[1]}" fill="{color}"/>')

def nota_corrida(x, y, conteudo, largura=598, tamanho=12):
    linha = ""
    for palavra in ("Nota: " + conteudo).split():
        candidato = f"{linha} {palavra}" if linha else palavra
        if linha and width(candidato, tamanho) > largura:
            if not sem_legenda:
                text(x, y, linha, tamanho)
            linha = palavra
            y += 17
        else:
            linha = candidato
    if not sem_legenda:
        text(x, y, linha, tamanho)
    return y

def salvar(name, y_fonte, *notas):
    if not sem_legenda:
        for i, linha in enumerate(notas):
            text(21, y_fonte - 17*(len(notas)-i), ("Nota: " if i == 0 else "")+linha, 11.5)
        text(21,y_fonte,"Fonte: elaboração própria.",11.5)
    svg.append("</g></svg>")
    if sem_legenda:
        clean_svg = out / (name + ".svg")
        with clean_svg.open("x", encoding="utf-8") as handle:
            handle.write("\n".join(svg))
        return
    with (out / (name + ".svg")).open("x", encoding="utf-8") as arquivo:
        arquivo.write("\n".join(svg))

# 2. Figura 1. Estrutura setorial do EGC ---------------------------------------
iniciar(533, "Figura 1. Estrutura de um setor do modelo", 466)
box("ci",58,49,231,48,"Insumos intermediários","Combinação Leontief · q(i,j)")
box("va",351,49,231,48,"Capital e trabalho","Valor adicionado (CES)")
box("prod",190,134,260,47,"Produção doméstica (Xd)","Insumos e valor adicionado (Leontief)",destaque=True)
box("e",54,234,150,32,"Exportações (E)")
box("xdd",243,234,154,32,"Venda interna (Xdd)")
box("m",449,234,155,32,"Importações (M)")
box("x",243,312,361,47,"Bem composto (X)","Vendas internas e importações (Armington)",destaque=True)
box("di",243,401,163,47,"Usos intermediários","Insumos dos setores")
box("df",435,401,169,47,"Demanda final","Consumo e investimento")
arrow("ci","prod",[(173,102),(173,116),(259,116),(259,129)])
arrow("va","prod",[(466,102),(466,116),(381,116),(381,129)])
arrow("prod","e",[(320,186),(320,207),(129,207),(129,229)])
arrow("prod","xdd",[(320,207),(320,229)])
text(335,202,"CET",12.8,bold=True)
arrow("xdd","x",[(320,271),(320,291),(390,291),(390,307)])
arrow("m","x",[(526,271),(526,291),(457,291),(457,307)])
arrow("x","di",[(373,364),(373,381),(324,381),(324,396)])
arrow("x","df",[(475,364),(475,381),(519,381),(519,396)])
arrow("di","ci",[(238,424),(31,424),(31,73),(53,73)],ink,True)
text(52,415,"Compras entre setores",12.7,color=ink)

salvar("figura1_arvore-egc",511,
       "A estrutura se repete nos 30 setores. A linha tracejada indica as compras entre setores.",
       "A demanda final reúne consumo das famílias, consumo do governo e investimento.")

# 3. Figura 2. Atividade HEFA e fechamento externo -----------------------------
iniciar(701, "Figura 2. Atividade HEFA, choques de exportação e fechamentos externos", 615)
text(23,23,"Base de comparação: economia de 2021 com zero litro de SAF (Teste 1).",13.5)
box("projeto",23,43,282,48,"Choque de projeto",litros_por_ano(metas["meta_projeto_ml"]))
box("expansao",335,43,282,48,"Choque de expansão",litros_por_ano(metas["meta_expansao_ml"]))
box("meta",120,124,400,48,"Meta de exportação fixada por rota",
    "Canola e soja recebem a mesma meta em rodadas separadas")
box("hefa",120,204,400,65,"Produção de SAF por HEFA",
    "A atividade compra grão, outros insumos, capital e trabalho",
    "O modelo calcula o preço necessário para cobrir os custos líquidos",destaque=True)
box("coprod",23,308,282,65,"Coprodutos no mercado doméstico",
    "Farelo em S8 · Combustíveis em S12",
    "Oferta adicional nos compostos")
box("saf",335,308,282,65,"SAF exportado",
    "A quantidade exportada segue a meta",
    "A receita entra no balanço de pagamentos")
text(23,405,"Fechamentos na expansão",15,bold=True)
box("fixo",23,436,282,65,"Câmbio fixo",
    "O câmbio fica no nível de 2021",
    "A poupança externa se ajusta")
box("flex",335,436,282,65,"Poupança externa fixa",
    "Fixa em moeda externa no nível de 2021",
    "O câmbio se ajusta")
box("inv",120,550,400,48,"Equilíbrio entre poupança e investimento",
    "O investimento se ajusta à poupança total nos dois fechamentos")
arrow("projeto","meta",[(164,96),(164,106),(255,106),(255,119)])
arrow("expansao","meta",[(476,96),(476,106),(385,106),(385,119)])
arrow("meta","hefa",[(320,177),(320,199)])
arrow("hefa","coprod",[(258,274),(258,289),(164,289),(164,303)])
arrow("hefa","saf",[(382,274),(382,289),(476,289),(476,303)])
arrow("saf","fixo",[(476,378),(476,416),(164,416),(164,431)])
arrow("saf","flex",[(476,416),(476,431)])
arrow("fixo","inv",[(164,506),(164,525),(255,525),(255,545)])
arrow("flex","inv",[(476,506),(476,525),(385,525),(385,545)])
fim_nota = nota_corrida(21, 630,
    "O projeto usa câmbio fixo. A expansão testa os dois fechamentos. "
    "O HEFA compra insumos e vende coprodutos nos mercados de bens compostos. "
    "S8 é outros alimentos e S12, refino de petróleo e coquerias.")
salvar("figura2_atividade-hefa", fim_nota + 23)
