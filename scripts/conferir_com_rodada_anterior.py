"""Compara as tabelas tab_*.csv de uma rodada v2 com uma rodada da v1 (T1_base da v1 = base da v2).

Uso: python conferir_v2_com_v1.py "<rodada v1>" "<rodada v2>" ["<csv de saida novo>"]
Rotulos comparados sem diferenciar maiusculas (o M7_resultados.inc do professor fixa a grafia ER, Xd...).
Ignora os testes T2 e T3 e os itens fisicos que a v2 nao grava (saf_t, diesel_t, nafta_t, glp_t).
"""
import csv, sys
from pathlib import Path

v1, v2 = Path(sys.argv[1]), Path(sys.argv[2])
saida = Path(sys.argv[3]) if len(sys.argv) > 3 else None

def ler(p):
    with open(p, encoding="utf-8-sig", newline="") as f:
        linhas = list(csv.reader(f))[1:]
    return {tuple("base" if k == "T1_base" else k.lower() for k in r[:-1]): float(r[-1]) for r in linhas if r}

total, pior = 0, (0.0, "")
registros = []
for tab in ["R2_Macro", "R2_Var_macro", "R3_Setor", "R3_Var_setor", "R4_Custo_litro", "R5_PIB_litro", "R6_Fisico", "R7_Fiscal", "R8_Vetor"]:
    a, b = ler(v1 / f"tab_{tab}.csv"), ler(v2 / f"tab_{tab}.csv")
    chaves = [k for k in a if k[0] not in ("t2_numerario", "t3_escala")] if tab != "R8_Vetor" else list(a)
    chaves = [k for k in chaves if k in b or (abs(a[k]) > 1e-12 and k[-1] not in ("saf_t", "diesel_t", "nafta_t", "glp_t"))]
    faltam = [k for k in chaves if k not in b]
    maxrel, maxk = 0.0, None
    for k in chaves:
        x, y = a[k], b.get(k, 0.0)
        rel = abs(x - y) / max(abs(x), 1e-9) if abs(x) > 1e-9 else abs(x - y)
        registros.append((tab, "|".join(k), x, y, rel))
        if rel > maxrel:
            maxrel, maxk = rel, k
    total += len(chaves)
    if maxrel > pior[0]:
        pior = (maxrel, f"{tab} {maxk}")
    print(f"{tab:16s} {len(chaves):6d} series  faltando {len(faltam):3d}  dif_rel max {maxrel:.3e}  {maxk}")
print("Total", total, "series; pior", f"{pior[0]:.3e}", pior[1])
if saida:
    with open(saida, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f); w.writerow(["tabela", "chave", "v1", "v2", "dif_rel"]); w.writerows(registros)


