* =====================================================================
* RELATORIO HTML DO M7 COM HEFA (incluido na secao 13 do codigo principal)
* =====================================================================
* Escrito uma vez, depois de todos os cenarios, em M7_HEFA_relatorio.html (PDF pelo exportar_relatorio.ps1).
* Ordem: alerta -> como ler -> modelo -> 1 vetor por litro -> 2 parametros -> 3 diagnostico e testes
*        -> 4 escalas -> 5 preco requerido -> 6 agregados -> 7 PIB -> 8 governo -> 9 setores
*        -> 10 encadeamentos -> 11 escala -> 12 elasticidades -> 13 leitura -> 14 dicionario.
* Cuidados: sinal de porcentagem escrito como &#37; (dois sinais na mesma linha viram variavel de compilacao);
*   textos longos em partes curtas; numeros com ponto decimal (saida do GAMS).

SETS
    colC(cen)  Cenarios centrais da expansao /E_canola, E_soja, F_canola, F_soja/
    chave(i)   Setores-chave da leitura /S1, S4, S5, S7, S8, S12, S14, S17, S19, S24/
    rodou(cen) Cenarios resolvidos nesta execucao
    colEl      Colunas do teste de elasticidades /s1c, s1s, s1d, s8c, s8s, s8d, pibc, pibs, pibd, pc, ps/;

ALIAS (cen,cen2);

PARAMETERS
    resEl(*,colEl)   Resultados do teste de elasticidades por variante (central na linha cen)
    faixa(colEl,*)  Minimo e maximo nas seis variantes;

SCALARS
    tmp        Valor da celula ou do trecho de texto
    tmp2       Valor auxiliar
    limiar     Abaixo deste valor absoluto o numero vale zero no relatorio /1e-9/
    nCen       Cenarios resolvidos
    nInval     Cenarios invalidos
    nAtenc     Cenarios com atencao
    resMax     Maior residuo contabil entre os cenarios
    desvioMax  Maior desvio nos testes 1 a 3
    dDia       Dia da execucao
    dMes       Mes da execucao
    dAno       Ano da execucao
    okH1       Ordem soja maior que canola em S1 e S8 nos dois fechamentos - 1 sim;


* ---------------------------------------------------------------------
* 1. VARIACOES CONTRA A BASE E STATUS FINAL
* ---------------------------------------------------------------------

rodou(cen) = yes$R1_Diagnostico(cen,'passos');
R2_Var_macro(rodou,ind,'delta') = R2_Macro(rodou,ind) - R2_Macro('T1_base',ind);
R2_Var_macro(rodou,ind,'pct')$R2_Macro('T1_base',ind) = 100*(R2_Macro(rodou,ind)/R2_Macro('T1_base',ind) - 1);
R3_Var_setor(rodou,i,vs)$R3_Setor('T1_base',i,vs) = 100*(R3_Setor(rodou,i,vs)/R3_Setor('T1_base',i,vs) - 1);
nCen      = CARD(rodou);
nInval    = SUM(rodou$(R1_Diagnostico(rodou,'status') = 3), 1) + SUM(tst$(testeH(tst,'status') = 3), 1);
nAtenc    = SUM(rodou$(R1_Diagnostico(rodou,'status') = 2), 1);
resMax    = SMAX(rodou, R1_Diagnostico(rodou,'res_max'));
desvioMax = SMAX(tst, testeH(tst,'desvio'));

* Teste de elasticidades: uma linha por variante, mais a central (E_canola e E_soja).
loop((varEl,cen,cen2)$(mapEl(varEl,'canola',cen) AND mapEl(varEl,'soja',cen2)),
    resEl(varEl,'s1c')  = R3_Var_setor(cen,'S1','xd');
    resEl(varEl,'s1s')  = R3_Var_setor(cen2,'S1','xd');
    resEl(varEl,'s8c')  = R3_Var_setor(cen,'S8','xd');
    resEl(varEl,'s8s')  = R3_Var_setor(cen2,'S8','xd');
    resEl(varEl,'pibc') = R5_PIB_litro(cen,'total');
    resEl(varEl,'pibs') = R5_PIB_litro(cen2,'total');
    resEl(varEl,'pc')   = R4_Custo_litro(cen,'canola','preco_requerido');
    resEl(varEl,'ps')   = R4_Custo_litro(cen2,'soja','preco_requerido');
);
resEl('central','s1c')  = R3_Var_setor('E_canola','S1','xd');
resEl('central','s1s')  = R3_Var_setor('E_soja','S1','xd');
resEl('central','s8c')  = R3_Var_setor('E_canola','S8','xd');
resEl('central','s8s')  = R3_Var_setor('E_soja','S8','xd');
resEl('central','pibc') = R5_PIB_litro('E_canola','total');
resEl('central','pibs') = R5_PIB_litro('E_soja','total');
resEl('central','pc')   = R4_Custo_litro('E_canola','canola','preco_requerido');
resEl('central','ps')   = R4_Custo_litro('E_soja','soja','preco_requerido');
resEl(varEl,'s1d')     = resEl(varEl,'s1s') - resEl(varEl,'s1c');
resEl(varEl,'s8d')     = resEl(varEl,'s8s') - resEl(varEl,'s8c');
resEl(varEl,'pibd')    = resEl(varEl,'pibs') - resEl(varEl,'pibc');
resEl('central','s1d')  = resEl('central','s1s') - resEl('central','s1c');
resEl('central','s8d')  = resEl('central','s8s') - resEl('central','s8c');
resEl('central','pibd') = resEl('central','pibs') - resEl('central','pibc');
faixa(colEl,'min') = SMIN(varEl, resEl(varEl,colEl));
faixa(colEl,'max') = SMAX(varEl, resEl(varEl,colEl));

* H1: soja acima da canola em S1 e abaixo em S8, nos dois fechamentos.
okH1 = 1$(R3_Var_setor('E_soja','S1','xd') > R3_Var_setor('E_canola','S1','xd')
      AND R3_Var_setor('E_soja','S8','xd') < R3_Var_setor('E_canola','S8','xd')
      AND R3_Var_setor('F_soja','S1','xd') > R3_Var_setor('F_canola','S1','xd')
      AND R3_Var_setor('F_soja','S8','xd') < R3_Var_setor('F_canola','S8','xd'));


* ---------------------------------------------------------------------
* 2. MACROS DE ESCRITA
* ---------------------------------------------------------------------

* Celula com cor pelo sinal (valor em tmp; d = casas decimais).
$macro CEL(d) if(ABS(tmp) < limiar, tmp = 0;); if(tmp > 0, put '<td class="pos">+' tmp:0:d '</td>'; elseif tmp < 0, put '<td class="neg">' tmp:0:d '</td>'; else put '<td>0</td>';);
* Celula sem cor.
$macro CELN(d) put '<td>' tmp:0:d '</td>';
* Numero no texto, com sinal; sem sinal; em notacao cientifica.
$macro TXT(d) if(ABS(tmp) < limiar, tmp = 0;); if(tmp > 0, put '+';); put tmp:0:d;
$macro TXN(d) put tmp:0:d;
$macro SCI(d) rel.nr = 2; put tmp:0:d; rel.nr = 1;
* Celula de validacao (status em tmp).
$macro CELST if(tmp = 1, put '<td class="okc">✔ ok</td>'; elseif tmp = 2, put '<td class="atenc">⚠ atenção</td>'; else put '<td class="inval">✖ inválido</td>';);
* Cabecalho das tabelas com os quatro cenarios centrais e as diferencas entre rotas.
$macro CAB6(titulo) \
    put '<table><tr><th rowspan="2">' titulo '</th><th colspan="3">Câmbio fixo (principal)</th><th colspan="3">Poupança externa fixa</th></tr>' /; \
    put '<tr><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Soja − canola</th>'; \
    put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Soja − canola</th></tr>' /;
* Linha de agregado: variacao (tt = 'pct' ou 'delta') vezes f, nos quatro cenarios centrais.
$macro LINHA6(rot,ii,tt,f,d) \
    put '<tr><td class="txt">' rot '</td>'; \
    tmp = f*R2_Var_macro('E_canola',ii,tt); CEL(d); \
    tmp = f*R2_Var_macro('E_soja',ii,tt); CEL(d); \
    tmp = f*(R2_Var_macro('E_soja',ii,tt) - R2_Var_macro('E_canola',ii,tt)); CEL(d); \
    tmp = f*R2_Var_macro('F_canola',ii,tt); CEL(d); \
    tmp = f*R2_Var_macro('F_soja',ii,tt); CEL(d); \
    tmp = f*(R2_Var_macro('F_soja',ii,tt) - R2_Var_macro('F_canola',ii,tt)); CEL(d); \
    put '</tr>' /;
* Linha da decomposicao do PIB-volume (R$ por litro).
$macro LINHA6P(rot,cc,d) \
    put '<tr><td class="txt">' rot '</td>'; \
    tmp = R5_PIB_litro('E_canola',cc); CEL(d); \
    tmp = R5_PIB_litro('E_soja',cc); CEL(d); \
    tmp = R5_PIB_litro('E_soja',cc) - R5_PIB_litro('E_canola',cc); CEL(d); \
    tmp = R5_PIB_litro('F_canola',cc); CEL(d); \
    tmp = R5_PIB_litro('F_soja',cc); CEL(d); \
    tmp = R5_PIB_litro('F_soja',cc) - R5_PIB_litro('F_canola',cc); CEL(d); \
    put '</tr>' /;
* Linha da receita do governo (variacao em R$ bilhoes).
$macro LINHA6F(rot,rr) \
    put '<tr><td class="txt">' rot '</td>'; \
    tmp = (R7_Fiscal('E_canola',rr) - R7_Fiscal('T1_base',rr))/1000; CEL(3); \
    tmp = (R7_Fiscal('E_soja',rr) - R7_Fiscal('T1_base',rr))/1000; CEL(3); \
    tmp = (R7_Fiscal('E_soja',rr) - R7_Fiscal('E_canola',rr))/1000; CEL(3); \
    tmp = (R7_Fiscal('F_canola',rr) - R7_Fiscal('T1_base',rr))/1000; CEL(3); \
    tmp = (R7_Fiscal('F_soja',rr) - R7_Fiscal('T1_base',rr))/1000; CEL(3); \
    tmp = (R7_Fiscal('F_soja',rr) - R7_Fiscal('F_canola',rr))/1000; CEL(3); \
    put '</tr>' /;
* Linha do vetor por litro (canola, soja e diferenca).
$macro LVET(rot,dest,it,d) put '<tr><td class="txt">' rot '</td><td class="txt2">' dest '</td>'; tmp = R8_Vetor('canola',it); CELN(d); tmp = R8_Vetor('soja',it); CELN(d); tmp = R8_Vetor('soja',it) - R8_Vetor('canola',it); CEL(d); put '</tr>' /;
* Linha de preco estatico da canola contra a soja central.
$macro LEST(rot,it) put '<tr><td class="txt2">' rot '</td>'; tmp = estH(it); CELN(4); tmp = estH('preco_central_soja'); CELN(4); tmp = estH('preco_central_soja') - estH(it); CEL(4); put '</tr>' /;
* Linha de preco requerido no equilibrio (canola no cenario cc, soja no cenario cs).
$macro LPRE(rot,cc,cs,est) put '<td class="txt2">' rot '</td>'; tmp = R4_Custo_litro(cc,'canola','preco_requerido'); CELN(4); tmp = estH(est); CELN(4); tmp = R4_Custo_litro(cs,'soja','preco_requerido'); CELN(4); tmp = R4_Custo_litro(cs,'soja','preco_requerido') - R4_Custo_litro(cc,'canola','preco_requerido'); CEL(4); put '</tr>' /;
* Linha de parametro setorial (S1, S8, S12, S14) e de parametro escalar.
$macro LPAR(rot,pp,cond) put '<tr><td class="txt">' rot '</td>'; tmp = R0_Parametros(pp,'S1','valor'); CELN(2); tmp = R0_Parametros(pp,'S8','valor'); CELN(2); tmp = R0_Parametros(pp,'S12','valor'); CELN(2); tmp = R0_Parametros(pp,'S14','valor'); CELN(2); put '<td class="txt2">' cond '</td>'; tmp = SMAX(i, R0_Parametros(pp,i,'status')); CELST; put '</tr>' /;
$macro LESC(rot,pp,d,cond) put '<tr><td class="txt">' rot '</td>'; tmp = R0_Parametros(pp,'-','valor'); CELN(d); put '<td class="txt2">' cond '</td>'; tmp = R0_Parametros(pp,'-','status'); CELST; put '</tr>' /;
* Descricao do modelo (bloco, o que considera, onde no codigo, o que observar).
$macro DESC(b,f,o,v) put '<tr><td class="txt">' b '</td><td class="txt2">' f '</td><td class="txt2">' o '</td><td class="txt2">' v '</td></tr>' /;
* Celula de variacao setorial no cenario cc (dentro de loop em i).
$macro CSET(cc,vv) tmp = R3_Var_setor(cc,i,vv); CEL(3);


* ---------------------------------------------------------------------
* 3. CABECALHO, COMO LER E MODELO
* ---------------------------------------------------------------------

FILE rel /M7_HEFA_relatorio.html/;
rel.pw = 32767;
rel.lw = 0;
rel.nz = 0;
put rel '<html><head><meta charset="utf-8"><title>Relatório M7 com HEFA</title><style>' /;
put 'body{font-family:Calibri,Arial,sans-serif;font-size:10.5pt;color:#222;}' /;
put '*{-webkit-print-color-adjust:exact;print-color-adjust:exact;} @page{size:A4;margin:14mm 12mm;}' /;
put 'h1{font-size:18pt;color:#1F3864;margin-bottom:2px;}' /;
put 'h2{font-size:13pt;color:#FFFFFF;background:#1F3864;padding:4px 8px;margin-top:18px;} h2.nova{page-break-before:always;}' /;
put 'h3{font-size:11pt;color:#1F3864;border-bottom:1px solid #8EA9DB;margin:10px 0 4px 0;}' /;
put 'table{border-collapse:collapse;margin:4px 0 8px 0;font-size:9pt;} tr{page-break-inside:avoid;}' /;
put 'th{background:#1F3864;color:#FFFFFF;border:1px solid #1F3864;padding:3px 6px;text-align:center;}' /;
put 'th.sub{background:#D9E2F3;color:#1F3864;border:1px solid #8EA9DB;}' /;
put 'td{border:1px solid #BFBFBF;padding:2px 6px;text-align:right;font-family:Consolas,monospace;}' /;
put 'td.txt{text-align:left;font-family:Calibri,Arial,sans-serif;font-weight:bold;background:#F2F2F2;}' /;
put 'td.txt2{text-align:left;font-family:Calibri,Arial,sans-serif;}' /;
put 'tr.destaque td.txt, tr.destaque td.txt2{background:#DCE6F4;} tr.total td{font-weight:bold;border-top:2px solid #1F3864;}' /;
put 'tr.novo td.txt2{background:#FFF3CD;}' /;
put '.pos{color:#1B5E20;} .neg{color:#B71C1C;}' /;
put '.ok{background:#E8F5E9;color:#1B5E20;font-weight:bold;padding:3px 6px;}' /;
put '.erro{background:#FFEBEE;color:#B71C1C;font-weight:bold;padding:3px 6px;}' /;
put 'ul{margin:2px 0 6px 0;} li{margin-bottom:3px;} .nota{color:#666;font-size:9pt;}' /;
put '.inval{background:#FFCDD2;color:#B71C1C;font-weight:bold;} .atenc{background:#FFE0B2;color:#E65100;font-weight:bold;}' /;
put '.okc{color:#1B5E20;font-weight:bold;}' /;
put '.boxinv{background:#FFEBEE;border-left:6px solid #B71C1C;padding:4px 10px;margin:6px 0;}' /;
put '.boxatenc{background:#FFF3E0;border-left:6px solid #E65100;padding:4px 10px;margin:6px 0;}' /;
put '.modelo{background:#EEF3FA;border-left:6px solid #1F3864;padding:4px 10px;margin:6px 0;} ol li{margin-bottom:8px;}' /;
put '</style></head><body>' /;

dDia = gday(jnow); dMes = gmonth(jnow); dAno = gyear(jnow);
put '<h1>Relatório de resultados: M7 com atividade HEFA</h1>' /;
put '<p class="nota">Exportação de SAF de canola e de soja no modelo de 30 setores da disciplina (base 2021) · ';
put 'PE182-I Equilíbrio Geral, trabalho final · gerado em ' dDia:0:0 '/' dMes:0:0 '/' dAno:0:0 ' às ' system.time '</p>' /;

if(nInval > 0,
    put '<p class="boxinv"><b>✖ ' nInval:0:0 ' cenário(s) inválido(s).</b> Ver o diagnóstico (seção 3) antes de interpretar.</p>' /;
elseif nAtenc > 0,
    put '<p class="boxatenc"><b>⚠ ' nAtenc:0:0 ' cenário(s) com atenção</b> (resíduo acima de 1e-6). Ver a seção 3.</p>' /;
else
    put '<p class="ok">Diagnóstico OK: ' nCen:0:0 ' cenários resolvidos, todos com solução normal em todos os passos; ';
    put 'maior resíduo contábil '; tmp = resMax; SCI(2); put '; desvio máximo nos testes 1 a 3 '; tmp = desvioMax; SCI(2); put '.</p>' /;
);

put '<h3>Como ler</h3><ul>' /;
put '<li><b>Ordem:</b> vetor por litro → diagnóstico → preço requerido → agregados → PIB → governo → setores → ';
put 'sensibilidades → leitura.</li>' /;
put '<li><b>Base:</b> T1_base, o equilíbrio de 2021 com SAF igual a zero, que reproduz o M7 da disciplina.</li>' /;
put '<li><b>Var.</b> = 100 × (cenário ÷ base − 1), em &#37;; <b>p.p.</b> = pontos percentuais; <b>Δ</b> = cenário − base.</li>' /;
put '<li><b>Unidades:</b> valores em R$ milhões de 2021 (unidade da matriz); R$ bi = bilhões. ';
put 'Por litro = R$ milhões por milhão de litros = R$/L.</li>' /;
put '<li><b>Preços</b> relativos ao salário nominal pL (numerário). Câmbio em queda = apreciação do real.</li>' /;
put '<li><b>Soja − canola:</b> diferença entre as rotas para o mesmo volume e o mesmo fechamento.</li>' /;
put '<li><b>Cores:</b> <span class="pos">verde = aumento</span>; <span class="neg">vermelho = queda</span>. ';
put 'Validação: <span class="okc">✔ ok</span> · <span class="atenc">⚠ atenção</span> · <span class="inval">✖ inválido</span>.</li>' /;
put '<li><b>Separador decimal:</b> ponto (saída do GAMS).</li></ul>' /;

put '<h3>Modelo usado: M7 da disciplina com atividade HEFA</h3>' /;
put '<p class="modelo"><b>M7</b>: 30 setores, base 2021, economia aberta com Armington e CET, governo, poupança e investimento, ';
put 'consumo LES e desemprego com curva de salários. <b>HEFA</b>: atividade nova, nula na base, que transforma grão em SAF exportado, ';
put 'com coeficientes fixos por litro. A meta de litros é o choque, e o preço do SAF resulta do lucro zero. ';
put 'Vetor por litro e contas na planilha Dados_HEFA_20261210.xlsx.</p>' /;
put '<table><tr><th>Bloco</th><th>O que o modelo considera</th><th>Onde no código</th><th>O que observar nos resultados</th></tr>' /;
DESC('Atividade HEFA','Coeficientes fixos por litro (liqH): compra S1, S14, S22, S26 e S29 (+); usa K e L; vende farelo a S8 e diesel, nafta e GLP a S12 (−)','Planilha Dados_HEFA (aba 3.1); ESGOTC, ESGOTK, EQLocup','Compras e vendas por litro (seção 1); meta em hAtivo');
DESC('Preço do SAF','Lucro zero: pSAF = Σ P·liqH + pK·kH + pL·lH, sem tributos','LUCROHEFA','Sobe com P(S1), pK e pL; cai com P(S8) e P(S12)');
DESC('Divisas','SAF exportado ao preço requerido; a receita entra no balanço de pagamentos','EQBoP','Mesmo volume, receita externa diferente entre as rotas');
DESC('Tributos','Atividade nova sem impCI, impK e impL; demais setores com as alíquotas da base','LUCROHEFA; equações de impostos','Fatores que migram para a atividade deixam de pagar tributo');
DESC('Fechamento principal','ER fixo, Sext endógena, pL numerário; Kt, Lt, SG, OutTransf, miH, PWE, PWM e alíquotas fixos','Seções 11 e 12: fechamento escrito em cada bloco','Investimento acompanha a poupança total e cai quando Sext cai');
DESC('Fechamento alternativo','Sext fixa em moeda externa; ER endógeno (troca um por um)','Blocos 12.5 e 12.6','Ajuste pelo câmbio e pelas exportações líquidas dos demais bens');
DESC('Trabalho','Curva de salários: pL/IPC − 1 = phill·(u/u0 − 1)','EQphill, EQLocup','IPC maior → salário real menor → desemprego maior');
DESC('PIB em volume','PIB a preços-base + litros × peso comum do SAF','rodar_hefa.inc (R2 e R5)','O peso comum cancela na comparação entre as rotas');
put '</table>' /;


* ---------------------------------------------------------------------
* 4. VETOR POR LITRO E PARAMETROS
* ---------------------------------------------------------------------

put '<h2 class="nova">1. Vetor técnico por litro de SAF (preços-base de 2021)</h2>' /;
put '<table><tr><th>Item</th><th>Destino no modelo</th><th>Canola</th><th>Soja</th><th>Soja − canola</th></tr>' /;
put '<tr><th colspan="5" class="sub">Balanço físico</th></tr>' /;
LVET('Grão (kg/L)','Compra de S1','grao_kg_L',3);
LVET('Óleo na conversão (kg/L)','Interno à atividade','oleo_kg_L',3);
LVET('Farelo (kg/L)','Venda a S8','farelo_kg_L',3);
LVET('Litros por t de grão',' ','litros_t_grao',3);
put '<tr><th colspan="5" class="sub">Custos (R$/L)</th></tr>' /;
LVET('Grão','Compra de S1','grao',4);
LVET('Hidrogênio','Compra de S14','hidrogenio',4);
LVET('Eletricidade e gás','Compra de S22','utilidades',4);
LVET('Frete do grão e do óleo','Compra de S26','transporte',4);
LVET('Outros custos de operação','Compra de S29','outros',4);
LVET('Serviço do capital','Capital K','capital',4);
LVET('Trabalho','Trabalho L','trabalho',4);
LVET('Custo bruto',' ','custo_bruto',4);
put '<tr><th colspan="5" class="sub">Créditos dos coprodutos (R$/L)</th></tr>' /;
LVET('Farelo','Venda a S8','farelo',4);
LVET('Diesel verde','Venda a S12','diesel',4);
LVET('Nafta','Venda a S12','nafta',4);
LVET('Correntes leves (GLP)','Venda a S12','glp',4);
LVET('Créditos',' ','credito_total',4);
put '<tr><th colspan="5" class="sub">Resultado (R$/L)</th></tr>' /;
LVET('Preço requerido','Exportação','preco_requerido',4);
LVET('Memória: esmagamento sem frete','K, L e S29','esmagamento_sem_frete',4);
LVET('Memória: frete do grão','S26','frete_grao',4);
LVET('Memória: conversão e frete do óleo','S14, S22, S26, S29, K e L','conversao_e_frete_oleo',4);
put '</table>' /;
put '<p class="nota">R$/L = R$ milhões de 2021 por milhão de litros. Peso comum do SAF no PIB-volume: R$ ' estH('preco_comum'):0:4 '/L.</p>' /;

put '<h3>Contas estáticas a preços-base (sem resolver o modelo)</h3>' /;
put '<table><tr><th>Configuração da canola</th><th>Canola (R$/L)</th><th>Soja (R$/L)</th><th>Soja − canola</th></tr>' /;
LEST('Central: farelo a 75% do farelo de soja; esmagamento por t de grão','preco_central_canola');
LEST('Farelo a 60%','preco_far60_canola');
LEST('Esmagamento por t de óleo, farelo a 75%','preco_esm75_canola');
LEST('Esmagamento por t de óleo, farelo a 60%','preco_esm60_canola');
put '</table>' /;
put '<table><tr><th>Limiar do valor do farelo de canola (em &#37; do farelo de soja)</th><th>Valor</th></tr>' /;
put '<tr><td class="txt2">Empate do grão líquido do farelo (conta parcial)</td>'; tmp = estH('lim_parcial'); CELN(2); put '</tr>' /;
put '<tr><td class="txt2">Empate do preço requerido, esmagamento por t de grão</td>'; tmp = estH('lim_grao'); CELN(2); put '</tr>' /;
put '<tr><td class="txt2">Empate do preço requerido, esmagamento por t de óleo</td>'; tmp = estH('lim_oleo'); CELN(2); put '</tr>' /;
put '<tr><td class="txt2">Acréscimo no preço da canola por 1 p.p. a menos no farelo (R$/L)</td>'; tmp = estH('dpreco_dfrac')/100; CELN(4); put '</tr>' /;
put '<tr><td class="txt2">Acréscimo do esmagamento por t de óleo na canola (R$/L)</td>'; tmp = estH('acrescimo_esm_oleo'); CELN(4); put '</tr>' /;
put '</table>' /;

put '<h2>2. Parâmetros do modelo</h2>' /;
put '<table><tr><th>Elasticidade</th><th>S1</th><th>S8</th><th>S12</th><th>S14</th><th>Condição</th><th>Validação (30 setores)</th></tr>' /;
LPAR('σ: substituição entre K e L (CES)','sigma','> 0 e ≠ 1');
LPAR('σA: Armington (importado e doméstico)','sigmaA','> 0 e ≠ 1');
LPAR('σT: CET (exportação e mercado interno)','sigmaT','< 0');
put '</table>' /;
put '<table><tr><th>Parâmetro</th><th>Valor</th><th>Condição</th><th>Validação</th></tr>' /;
LESC('phill: inclinação da curva de salários','phill',2,'< 0');
LESC('tdesemp0: taxa de desemprego na base','tdesemp0',3,'0 a 1');
LESC('mps: propensão a poupar','mps',4,'0 a 1');
LESC('Frisch','frisch',2,'< −1');
put '</table>' /;
put '<table><tr><th>Dado da base usado na leitura</th><th>Valor</th></tr>' /;
put '<tr><td class="txt2">Alíquota sobre o trabalho em S1 (&#37;)</td>'; tmp = 100*R0_Parametros('impL','S1','valor'); CELN(2); put '</tr>' /;
put '<tr><td class="txt2">Alíquota média sobre o trabalho (&#37;)</td>'; tmp = 100*R0_Parametros('impL_media','-','valor'); CELN(2); put '</tr>' /;
put '<tr><td class="txt2">A(S1,S8): agricultura por real produzido em outros alimentos</td>'; tmp = R0_Parametros('A_S1_S8','-','valor'); CELN(3); put '</tr>' /;
put '<tr><td class="txt2">A(S14,S1): químicos por real produzido na agricultura</td>'; tmp = R0_Parametros('A_S14_S1','-','valor'); CELN(3); put '</tr>' /;
put '<tr><td class="txt2">Parcela importada do composto de químicos S14 (&#37;)</td>'; tmp = 100*R0_Parametros('partM_S14','-','valor'); CELN(1); put '</tr>' /;
put '<tr><td class="txt2">Parcela exportada da produção agrícola S1 (&#37;)</td>'; tmp = 100*R0_Parametros('partE_S1','-','valor'); CELN(2); put '</tr>' /;
put '<tr><td class="txt2">Parcela do composto mineral S4 comprada por S17 (&#37;)</td>'; tmp = 100*R0_Parametros('partS17_S4','-','valor'); CELN(1); put '</tr>' /;
put '</table>' /;


* ---------------------------------------------------------------------
* 5. DIAGNOSTICO E TESTES
* ---------------------------------------------------------------------

put '<h2>3. Diagnóstico das rodadas</h2>' /;
put '<table><tr><th>Cenário</th><th>Descrição</th><th>Fechamento</th><th>Litros (milhões)</th><th>Passos ok</th>';
put '<th>Solver / modelo</th><th>Maior resíduo</th><th>Validação</th></tr>' /;
loop(cen$rodou(cen),
    put '<tr><td class="txt">' cen.tl:0 '</td><td class="txt2">' cen.te(cen):0 '</td><td class="txt2">';
    if(R1_Diagnostico(cen,'sext_fixa') = 1, put 'Sext fixa, ER livre'; else put 'ER fixo, Sext livre';);
    put '</td>'; tmp = R2_Macro(cen,'saf_ml'); CELN(3);
    put '<td>' R1_Diagnostico(cen,'passos_ok'):0:0 ' de ' R1_Diagnostico(cen,'passos'):0:0 '</td>';
    put '<td>' R1_Diagnostico(cen,'solvestat'):0:0 ' / ' R1_Diagnostico(cen,'modelstat'):0:0 '</td>';
    tmp = R1_Diagnostico(cen,'res_max'); put '<td>'; SCI(2); put '</td>';
    tmp = R1_Diagnostico(cen,'status'); CELST;
    put '</tr>' /;
);
put '</table>' /;
put '<p class="nota">Solver 1 = execução normal; modelo 16 = resolvido (CNS). Resíduo: maior violação entre Walras, mercados de bens e fatores, ';
put 'lucro zero da atividade, balanço de pagamentos, poupança e PIB pela renda, em R$ milhões. Status inválido também para quantidade negativa, ';
put 'preço não positivo, desemprego fora de 0 a 1 ou meta não cumprida.</p>' /;

put '<h3>Testes de consistência (seção 11 do código, com SAF zero)</h3>' /;
put '<table><tr><th>Teste</th><th>Resultado esperado</th><th>Desvio máximo</th><th>Validação</th></tr>' /;
put '<tr><td class="txt">T1_base</td><td class="txt2">Todas as variáveis no nível da base de 2021 (reproduz o Teste 1 do M7)</td>';
tmp = testeH('T1_base','desvio'); put '<td>'; SCI(2); put '</td>'; tmp = testeH('T1_base','status'); CELST; put '</tr>' /;
put '<tr><td class="txt">T2_numerario</td><td class="txt2">Preços +10&#37;, inclusive o do SAF; quantidades iguais às da base</td>';
tmp = testeH('T2_numerario','desvio'); put '<td>'; SCI(2); put '</td>'; tmp = testeH('T2_numerario','status'); CELST; put '</tr>' /;
put '<tr><td class="txt">T3_escala</td><td class="txt2">Quantidades +10&#37;; preços iguais aos da base</td>';
tmp = testeH('T3_escala','desvio'); put '<td>'; SCI(2); put '</td>'; tmp = testeH('T3_escala','status'); CELST; put '</tr>' /;
put '</table><p class="nota">Desvio relativo máximo entre o resultado e o esperado (produção, oferta, comércio, consumo e preços).</p>' /;


* ---------------------------------------------------------------------
* 6. RESULTADOS
* ---------------------------------------------------------------------

put '<h2>4. Escalas e exigências físicas</h2>' /;
put '<table><tr><th>Escala</th><th>SAF (L/ano)</th><th>Grão de canola (t)</th><th>Grão de soja (t)</th>';
put '<th>Farelo de canola (t)</th><th>Farelo de soja (t)</th><th>Óleo (t)</th></tr>' /;
put '<tr><td class="txt">Por litro (kg/L)</td><td>1</td>';
tmp = R8_Vetor('canola','grao_kg_L'); CELN(3); tmp = R8_Vetor('soja','grao_kg_L'); CELN(3);
tmp = R8_Vetor('canola','farelo_kg_L'); CELN(3); tmp = R8_Vetor('soja','farelo_kg_L'); CELN(3);
tmp = R8_Vetor('canola','oleo_kg_L'); CELN(3); put '</tr>' /;
put '<tr><td class="txt">Projeto</td>';
tmp = R6_Fisico('P_canola','canola','litros'); CELN(0); tmp = R6_Fisico('P_canola','canola','grao_t'); CELN(0);
tmp = R6_Fisico('P_soja','soja','grao_t'); CELN(0); tmp = R6_Fisico('P_canola','canola','farelo_t'); CELN(0);
tmp = R6_Fisico('P_soja','soja','farelo_t'); CELN(0); tmp = R6_Fisico('P_canola','canola','oleo_t'); CELN(0); put '</tr>' /;
put '<tr><td class="txt">Expansão</td>';
tmp = R6_Fisico('E_canola','canola','litros'); CELN(0); tmp = R6_Fisico('E_canola','canola','grao_t'); CELN(0);
tmp = R6_Fisico('E_soja','soja','grao_t'); CELN(0); tmp = R6_Fisico('E_canola','canola','farelo_t'); CELN(0);
tmp = R6_Fisico('E_soja','soja','farelo_t'); CELN(0); tmp = R6_Fisico('E_canola','canola','oleo_t'); CELN(0); put '</tr>' /;
put '</table>' /;
put '<p class="nota">Projeto: um quarto do acréscimo da produção de canola de 2024 para 2025 (Conab). Expansão: 1,5 bilhão de litros ';
put '(excedente de oferta estimado pela EPE). A expansão com canola exige '; tmp = estH('safras_canola_expansao'); TXN(2);
put ' safras brasileiras de canola de 2025.</p>' /;

put '<h2>5. Preço requerido do SAF (R$/L)</h2>' /;
put '<table><tr><th>Configuração</th><th>Canola, equilíbrio</th><th>Canola, preços-base</th><th>Soja, equilíbrio</th><th>Soja − canola</th></tr>' /;
put '<tr>'; LPRE('Projeto, câmbio fixo','P_canola','P_soja','preco_central_canola');
put '<tr>'; LPRE('Expansão, câmbio fixo (central)','E_canola','E_soja','preco_central_canola');
put '<tr>'; LPRE('Expansão, poupança externa fixa','F_canola','F_soja','preco_central_canola');
put '<tr>'; LPRE('Expansão: farelo de canola a 60%','S60_canola','E_soja','preco_far60_canola');
put '<tr class="novo">'; LPRE('Expansão: esmagamento por t de óleo, farelo a 75%','SE75_canola','E_soja','preco_esm75_canola');
put '<tr>'; LPRE('Expansão: farelo a 60% e esmagamento por t de óleo','SE60_canola','E_soja','preco_esm60_canola');
put '<tr><td class="txt2">Expansão: elasticidades de S1 e S8 (mínimo a máximo em seis variantes)</td>';
put '<td>' faixa('pc','min'):0:4 ' a ' faixa('pc','max'):0:4 '</td><td></td>';
put '<td>' faixa('ps','min'):0:4 ' a ' faixa('ps','max'):0:4 '</td><td></td></tr>' /;
put '</table>' /;
put '<p class="nota">Nas sensibilidades, a soja mantém o vetor central (coluna da soja = expansão com câmbio fixo). ';
put 'Linha em amarelo: solução de equilíbrio nova em relação ao artigo v04, que trazia só a conta estática dessa configuração.</p>' /;

put '<h2>6. Agregados na expansão de 1,5 bilhão de litros</h2>' /;
CAB6('Indicador');
LINHA6('Câmbio ER (var. %)','er','pct',1,3);
LINHA6('Remuneração do capital pK (var. %)','pk','pct',1,3);
LINHA6('IPC (var. %)','ipc','pct',1,4);
LINHA6('Salário real pL/IPC (var. %)','salario_real','pct',1,4);
LINHA6('Investimento em volume, preços-base (var. %)','inv_base','pct',1,3);
LINHA6('Consumo das famílias, preços-base (var. %)','cons_volume','pct',1,4);
LINHA6('Consumo do governo em volume (var. %)','gov_volume','pct',1,3);
LINHA6('Emprego (var. %)','emprego','pct',1,4);
LINHA6('Taxa de desemprego (Δ p.p.)','tdesemp','delta',100,4);
LINHA6('PIB em volume (var. %)','pib_volume','pct',1,4);
LINHA6('PIB nominal (var. %)','pib_nominal','pct',1,4);
LINHA6('Exportação de SAF (R$ bi)','x_saf','delta',0.001,3);
LINHA6('Saldo comercial nominal (Δ R$ bi)','saldo_nominal','delta',0.001,3);
LINHA6('Poupança externa Sext (Δ bi, moeda externa)','sext','delta',0.001,3);
LINHA6('Receita do governo (Δ R$ bi)','rg','delta',0.001,3);
put '</table>' /;
put '<p class="nota">Preços relativos ao salário nominal. Câmbio negativo = apreciação do real.</p>' /;

put '<h2>7. Decomposição da variação do PIB em volume (R$/L)</h2>' /;
CAB6('Componente');
LINHA6P('SAF ao peso comum','saf',2);
LINHA6P('Investimento','investimento',2);
LINHA6P('Consumo do governo','governo',2);
LINHA6P('Consumo das famílias','familias',2);
LINHA6P('Exportações − importações dos 30 bens','comercio',2);
put '<tr class="total">'; put '<td class="txt">PIB em volume</td>';
tmp = R5_PIB_litro('E_canola','total'); CEL(3); tmp = R5_PIB_litro('E_soja','total'); CEL(3);
tmp = R5_PIB_litro('E_soja','total') - R5_PIB_litro('E_canola','total'); CEL(3);
tmp = R5_PIB_litro('F_canola','total'); CEL(3); tmp = R5_PIB_litro('F_soja','total'); CEL(3);
tmp = R5_PIB_litro('F_soja','total') - R5_PIB_litro('F_canola','total'); CEL(3); put '</tr>' /;
LINHA6P('Parcelas fora do governo','total_sem_governo',2);
put '</table>' /;
put '<p class="nota">R$ milhões de 2021 por milhão de litros. Peso comum do SAF: R$ ' estH('preco_comum'):0:4 '/L, média dos preços requeridos a preços-base. ';
put 'Peso que zeraria a variação do PIB-volume com câmbio fixo e as mesmas quantidades: canola R$ ';
tmp = estH('preco_comum') - R5_PIB_litro('E_canola','total'); TXN(2); put '/L; soja R$ '; tmp = estH('preco_comum') - R5_PIB_litro('E_soja','total'); TXN(2); put '/L.</p>' /;

put '<h2>8. Receita do governo (Δ R$ bilhões)</h2>' /;
CAB6('Tributo');
LINHA6F('Sobre o trabalho','impL');
LINHA6F('Sobre insumos intermediários','impCI');
LINHA6F('Sobre o capital','impK');
LINHA6F('Sobre o consumo das famílias','impC');
LINHA6F('Sobre o investimento','impINV');
LINHA6F('Sobre importações','impM');
LINHA6F('Imposto de renda','impR');
LINHA6F('Receita total','total');
put '</table>' /;

put '<h2 class="nova">9. Produção doméstica dos setores originais (Xd, var. &#37;)</h2>' /;
put '<table><tr><th rowspan="2">Setor</th><th rowspan="2">Nome</th><th colspan="3">Câmbio fixo (principal)</th><th colspan="3">Poupança externa fixa</th></tr>' /;
put '<tr><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Soja − canola</th>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Soja − canola</th></tr>' /;
loop(i,
    put '<tr'; if(chave(i), put ' class="destaque"';); put '><td class="txt">' i.tl:0 '</td><td class="txt2">' i.te(i):0 '</td>';
    tmp = R3_Var_setor('E_canola',i,'xd'); CEL(3); tmp = R3_Var_setor('E_soja',i,'xd'); CEL(3);
    tmp = R3_Var_setor('E_soja',i,'xd') - R3_Var_setor('E_canola',i,'xd'); CEL(3);
    tmp = R3_Var_setor('F_canola',i,'xd'); CEL(3); tmp = R3_Var_setor('F_soja',i,'xd'); CEL(3);
    tmp = R3_Var_setor('F_soja',i,'xd') - R3_Var_setor('F_canola',i,'xd'); CEL(3);
    put '</tr>' /;
);
put '</table>' /;
put '<p class="nota">Linhas destacadas: setores-chave da leitura. Xd mede a produção dos produtores originais; ';
put 'o farelo e os combustíveis da atividade nova entram à parte nos compostos S8 e S12.</p>' /;

put '<h3>Setores-chave com câmbio fixo (var. &#37;)</h3>' /;
put '<table><tr><th rowspan="2">Setor</th><th colspan="2">Produção Xd</th><th colspan="2">Preço composto P</th><th colspan="2">Exportação E</th>';
put '<th colspan="2">Importação M</th><th colspan="2">Trabalho L</th><th colspan="2">Capital K</th></tr><tr>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th></tr>' /;
loop(i$chave(i),
    put '<tr><td class="txt">' i.tl:0 ' ' i.te(i):0 '</td>';
    CSET('E_canola','xd'); CSET('E_soja','xd'); CSET('E_canola','p'); CSET('E_soja','p');
    CSET('E_canola','e'); CSET('E_soja','e'); CSET('E_canola','m'); CSET('E_soja','m');
    CSET('E_canola','l'); CSET('E_soja','l'); CSET('E_canola','k'); CSET('E_soja','k');
    put '</tr>' /;
);
put '</table>' /;
put '<h3>Setores-chave com poupança externa fixa (var. &#37;)</h3>' /;
put '<table><tr><th rowspan="2">Setor</th><th colspan="2">Produção Xd</th><th colspan="2">Preço composto P</th><th colspan="2">Exportação E</th>';
put '<th colspan="2">Importação M</th><th colspan="2">Trabalho L</th><th colspan="2">Capital K</th></tr><tr>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">Canola</th><th class="sub">Soja</th></tr>' /;
loop(i$chave(i),
    put '<tr><td class="txt">' i.tl:0 ' ' i.te(i):0 '</td>';
    CSET('F_canola','xd'); CSET('F_soja','xd'); CSET('F_canola','p'); CSET('F_soja','p');
    CSET('F_canola','e'); CSET('F_soja','e'); CSET('F_canola','m'); CSET('F_soja','m');
    CSET('F_canola','l'); CSET('F_soja','l'); CSET('F_canola','k'); CSET('F_soja','k');
    put '</tr>' /;
);
put '</table>' /;

put '<h2>10. Encadeamentos na expansão</h2>' /;
put '<table><tr><th>Indicador</th><th>Câmbio fixo, canola</th><th>Câmbio fixo, soja</th><th>Sext fixa, canola</th><th>Sext fixa, soja</th></tr>' /;
put '<tr><td class="txt2">Compra de grão pela atividade (R$ bi, preços-base)</td>'; loop(colC, tmp = R3_Setor(colC,'S1','compra_hefa')/1000; CELN(2);); put '</tr>' /;
put '<tr><td class="txt2">Venda de farelo a S8 (R$ bi, preços-base)</td>'; loop(colC, tmp = R3_Setor(colC,'S8','venda_hefa')/1000; CELN(2);); put '</tr>' /;
put '<tr><td class="txt2">Venda de combustíveis a S12 (R$ bi, preços-base)</td>'; loop(colC, tmp = R3_Setor(colC,'S12','venda_hefa')/1000; CELN(2);); put '</tr>' /;
put '<tr><td class="txt2">Compra de hidrogênio de S14 (R$ milhões)</td>'; loop(colC, tmp = R3_Setor(colC,'S14','compra_hefa'); CELN(0);); put '</tr>' /;
put '<tr><td class="txt2">Capital usado pela atividade (R$ bi)</td>'; loop(colC, tmp = R2_Macro(colC,'k_hefa')/1000; CELN(2);); put '</tr>' /;
put '<tr><td class="txt2">Trabalho usado pela atividade (R$ bi)</td>'; loop(colC, tmp = R2_Macro(colC,'l_hefa')/1000; CELN(2);); put '</tr>' /;
put '<tr><td class="txt2">Capital absorvido pela agricultura S1 (Δ R$ bi)</td>';
loop(colC, tmp = (R3_Setor(colC,'S1','k') - R3_Setor('T1_base','S1','k'))/1000; CEL(2);); put '</tr>' /;
put '<tr><td class="txt2">Produção original de outros alimentos S8 (Δ R$ bi)</td>';
loop(colC, tmp = (R3_Setor(colC,'S8','xd') - R3_Setor('T1_base','S8','xd'))/1000; CEL(2);); put '</tr>' /;
put '<tr><td class="txt2">Demanda de S1 perdida via S8: A(S1,S8) × ΔXd(S8) (R$ bi)</td>';
loop(colC, tmp = R0_Parametros('A_S1_S8','-','valor')*(R3_Setor(colC,'S8','xd') - R3_Setor('T1_base','S8','xd'))/1000; CEL(2);); put '</tr>' /;
put '<tr><td class="txt2">Demanda de S14 criada via S1: A(S14,S1) × ΔXd(S1) (R$ bi)</td>';
loop(colC, tmp = R0_Parametros('A_S14_S1','-','valor')*(R3_Setor(colC,'S1','xd') - R3_Setor('T1_base','S1','xd'))/1000; CEL(2);); put '</tr>' /;
put '<tr><td class="txt2">Oferta total de S8 somada ao farelo (var. &#37;)</td>'; loop(colC, tmp = R3_Var_setor(colC,'S8','oferta_total'); CEL(3);); put '</tr>' /;
put '<tr><td class="txt2">Parcela exportada da produção de S1 (&#37;; base '; tmp = 100*R0_Parametros('partE_S1','-','valor'); TXN(2); put ')</td>';
loop(colC, tmp = 100*R3_Setor(colC,'S1','e')/R3_Setor(colC,'S1','xd'); CELN(2);); put '</tr>' /;
put '<tr><td class="txt2">Massa salarial dos setores originais (Δ R$ bi)</td>'; loop(colC, tmp = R2_Var_macro(colC,'massa_orig','delta')/1000; CEL(2);); put '</tr>' /;
put '<tr><td class="txt2">Tributo sobre o trabalho (Δ R$ bi)</td>'; loop(colC, tmp = (R7_Fiscal(colC,'impL') - R7_Fiscal('T1_base','impL'))/1000; CEL(2);); put '</tr>' /;
put '<tr><td class="txt2">Emprego total (var. &#37;)</td>'; loop(colC, tmp = R2_Var_macro(colC,'emprego','pct'); CEL(4);); put '</tr>' /;
put '</table>' /;

put '<h2>11. Escala: projeto e expansão com câmbio fixo</h2>' /;
put '<table><tr><th>Rota</th><th>PIB-volume por litro, projeto (R$/L)</th><th>PIB-volume por litro, expansão (R$/L)</th><th>Diferença (var. &#37;)</th>';
put '<th>Preço requerido, projeto</th><th>Preço requerido, expansão</th></tr>' /;
put '<tr><td class="txt">Canola</td>'; tmp = R5_PIB_litro('P_canola','total'); CEL(3); tmp = R5_PIB_litro('E_canola','total'); CEL(3);
tmp = 100*(R5_PIB_litro('E_canola','total')/R5_PIB_litro('P_canola','total') - 1); CEL(3);
tmp = R4_Custo_litro('P_canola','canola','preco_requerido'); CELN(4); tmp = R4_Custo_litro('E_canola','canola','preco_requerido'); CELN(4); put '</tr>' /;
put '<tr><td class="txt">Soja</td>'; tmp = R5_PIB_litro('P_soja','total'); CEL(3); tmp = R5_PIB_litro('E_soja','total'); CEL(3);
tmp = 100*(R5_PIB_litro('E_soja','total')/R5_PIB_litro('P_soja','total') - 1); CEL(3);
tmp = R4_Custo_litro('P_soja','soja','preco_requerido'); CELN(4); tmp = R4_Custo_litro('E_soja','soja','preco_requerido'); CELN(4); put '</tr>' /;
put '</table>' /;

put '<h2 class="nova">12. Sensibilidade às elasticidades de comércio de S1 e S8 (expansão, câmbio fixo)</h2>' /;
put '<table><tr><th rowspan="2">Variante</th><th rowspan="2">σA</th><th rowspan="2">σT</th><th colspan="3">Produção de S1 (var. &#37;)</th>';
put '<th colspan="3">Produção de S8 (var. &#37;)</th><th colspan="3">PIB-volume (R$/L)</th><th colspan="2">Preço requerido (R$/L)</th></tr><tr>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">S − C</th><th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">S − C</th>';
put '<th class="sub">Canola</th><th class="sub">Soja</th><th class="sub">S − C</th><th class="sub">Canola</th><th class="sub">Soja</th></tr>' /;
put '<tr class="destaque"><td class="txt">Central</td>'; tmp = sigmaA_cal('S1'); CELN(2); tmp = sigmaT_cal('S1'); CELN(2);
loop(colEl, tmp = resEl('central',colEl); if(sameas(colEl,'pc') OR sameas(colEl,'ps'), CELN(5); else CEL(3);););
put '</tr>' /;
loop(varEl,
    put '<tr><td class="txt">' varEl.te(varEl):0 '</td>';
    tmp = fatorEl(varEl,'sigmaA')*sigmaA_cal('S1'); CELN(2); tmp = fatorEl(varEl,'sigmaT')*sigmaT_cal('S1'); CELN(2);
    loop(colEl, tmp = resEl(varEl,colEl); if(sameas(colEl,'pc') OR sameas(colEl,'ps'), CELN(5); else CEL(3);););
    put '</tr>' /;
);
put '<tr class="total"><td class="txt">Mínimo nas seis variantes</td><td></td><td></td>';
loop(colEl, tmp = faixa(colEl,'min'); if(sameas(colEl,'pc') OR sameas(colEl,'ps'), CELN(5); else CEL(3);););
put '</tr>' /;
put '<tr class="total"><td class="txt">Máximo nas seis variantes</td><td></td><td></td>';
loop(colEl, tmp = faixa(colEl,'max'); if(sameas(colEl,'pc') OR sameas(colEl,'ps'), CELN(5); else CEL(3);););
put '</tr></table>' /;
put '<p class="nota">σA e σT de S1 e S8 multiplicadas por 0,6 e 1,4 (−50&#37; levaria σA a 1, valor em que a CES calibrada fica indefinida). ';
put 'A recalibração reproduz a mesma base; S − C = soja menos canola.</p>' /;


* ---------------------------------------------------------------------
* 7. LEITURA
* ---------------------------------------------------------------------

put '<h2>13. Leitura</h2><ul>' /;

put '<li><b>Validade:</b> ' nCen:0:0 ' cenários; ';
if(nInval = 0, put 'todos válidos'; else put nInval:0:0 ' inválido(s), conferir a seção 3';);
put '; maior resíduo contábil '; tmp = resMax; SCI(2); put '; desvio máximo nos testes 1 a 3 '; tmp = desvioMax; SCI(2); put '.</li>' /;

put '<li><b>Litro de SAF:</b> as duas rotas convertem '; tmp = R8_Vetor('canola','oleo_kg_L'); TXN(2);
put ' kg de óleo por litro. A canola usa '; tmp = R8_Vetor('canola','grao_kg_L'); TXN(2); put ' kg de grão e entrega ';
tmp = R8_Vetor('canola','farelo_kg_L'); TXN(2); put ' kg de farelo; a soja, '; tmp = R8_Vetor('soja','grao_kg_L'); TXN(2);
put ' e '; tmp = R8_Vetor('soja','farelo_kg_L'); TXN(2); put ' kg. A soja exige ';
tmp = R8_Vetor('soja','grao_kg_L')/R8_Vetor('canola','grao_kg_L'); TXN(2); put ' vezes mais grão e entrega ';
tmp = R8_Vetor('soja','farelo_kg_L')/R8_Vetor('canola','farelo_kg_L'); TXN(2); put ' vezes mais farelo por litro.</li>' /;

put '<li><b>Custo do litro (preços-base):</b> R$ '; tmp = R8_Vetor('canola','preco_requerido'); TXN(4); put '/L na canola e R$ ';
tmp = R8_Vetor('soja','preco_requerido'); TXN(4); put '/L na soja (diferença de R$ ';
tmp = R8_Vetor('soja','preco_requerido') - R8_Vetor('canola','preco_requerido'); TXN(2); put '/L). O grão líquido do farelo explica R$ ';
tmp = (R8_Vetor('soja','grao') - R8_Vetor('soja','farelo')) - (R8_Vetor('canola','grao') - R8_Vetor('canola','farelo')); TXN(2);
put '/L dessa diferença; esmagamento e frete do grão, R$ ';
tmp = (R8_Vetor('soja','esmagamento_sem_frete') + R8_Vetor('soja','frete_grao')) - (R8_Vetor('canola','esmagamento_sem_frete') + R8_Vetor('canola','frete_grao')); TXN(2);
put '/L. Conversão do óleo (R$ '; tmp = R8_Vetor('canola','conversao_e_frete_oleo'); TXN(2); put '/L) e créditos de combustíveis (R$ ';
tmp = R8_Vetor('canola','diesel') + R8_Vetor('canola','nafta') + R8_Vetor('canola','glp'); TXN(2); put '/L) são iguais nas duas rotas.</li>' /;

put '<li><b>Preço no equilíbrio:</b> na expansão com câmbio fixo, R$ '; tmp = R4_Custo_litro('E_canola','canola','preco_requerido'); TXN(4);
put '/L na canola e R$ '; tmp = R4_Custo_litro('E_soja','soja','preco_requerido'); TXN(4);
put '/L na soja. A distância para os preços-base não passa de R$ ';
tmp = MAX(ABS(R4_Custo_litro('E_canola','canola','preco_requerido') - R8_Vetor('canola','preco_requerido')),
          ABS(R4_Custo_litro('E_soja','soja','preco_requerido') - R8_Vetor('soja','preco_requerido'))); TXN(4);
put '/L, pois os preços de bens e fatores mudam pouco.</li>' /;

put '<li><b>Agricultura e alimentos:</b> com câmbio fixo, a produção de S1 varia '; tmp = R3_Var_setor('E_canola','S1','xd'); TXT(2);
put '&#37; (canola) e '; tmp = R3_Var_setor('E_soja','S1','xd'); TXT(2); put '&#37; (soja), e a de S8, ';
tmp = R3_Var_setor('E_canola','S8','xd'); TXT(2); put '&#37; e '; tmp = R3_Var_setor('E_soja','S8','xd'); TXT(2);
put '&#37;. Com poupança externa fixa: S1 '; tmp = R3_Var_setor('F_canola','S1','xd'); TXT(2); put '&#37; e ';
tmp = R3_Var_setor('F_soja','S1','xd'); TXT(2); put '&#37;; S8 '; tmp = R3_Var_setor('F_canola','S8','xd'); TXT(2);
put '&#37; e '; tmp = R3_Var_setor('F_soja','S8','xd'); TXT(2); put '&#37;. ';
if(okH1 = 1, put '→ A soja pressiona mais os dois mercados nos dois fechamentos, como antecipa o balanço físico.';
else put '→ A ordem entre as rotas não se mantém em algum mercado ou fechamento; conferir a seção 9.';);
put '</li>' /;

put '<li><b>Retorno de S8 para S1:</b> a queda da produção original de S8 (R$ ';
tmp = (R3_Setor('E_canola','S8','xd') - R3_Setor('T1_base','S8','xd'))/1000; TXN(2); put ' bi e R$ ';
tmp = (R3_Setor('E_soja','S8','xd') - R3_Setor('T1_base','S8','xd'))/1000; TXN(2); put ' bi) retira da demanda agrícola R$ ';
tmp = -R0_Parametros('A_S1_S8','-','valor')*(R3_Setor('E_canola','S8','xd') - R3_Setor('T1_base','S8','xd'))/1000; TXN(2); put ' bi e R$ ';
tmp = -R0_Parametros('A_S1_S8','-','valor')*(R3_Setor('E_soja','S8','xd') - R3_Setor('T1_base','S8','xd'))/1000; TXN(2);
put ' bi, ou '; tmp = -100*R0_Parametros('A_S1_S8','-','valor')*(R3_Setor('E_canola','S8','xd') - R3_Setor('T1_base','S8','xd'))/R3_Setor('E_canola','S1','compra_hefa'); TXN(0);
put '&#37; e '; tmp = -100*R0_Parametros('A_S1_S8','-','valor')*(R3_Setor('E_soja','S8','xd') - R3_Setor('T1_base','S8','xd'))/R3_Setor('E_soja','S1','compra_hefa'); TXN(0);
put '&#37; das compras de grão da atividade (câmbio fixo).</li>' /;

put '<li><b>Investimento e fechamento:</b> com câmbio fixo, o investimento em volume varia '; tmp = R2_Var_macro('E_canola','inv_base','pct'); TXT(3);
put '&#37; e '; tmp = R2_Var_macro('E_soja','inv_base','pct'); TXT(3);
put '&#37;, porque a receita do SAF reduz a poupança externa e o investimento segue a poupança total. Com poupança externa fixa, varia ';
tmp = R2_Var_macro('F_canola','inv_base','pct'); TXT(3); put '&#37; e '; tmp = R2_Var_macro('F_soja','inv_base','pct'); TXT(3);
put '&#37;, e o câmbio, '; tmp = R2_Var_macro('F_canola','er','pct'); TXT(3); put '&#37; e '; tmp = R2_Var_macro('F_soja','er','pct'); TXT(3); put '&#37;. ';
if(R2_Var_macro('E_canola','inv_base','pct')*R2_Var_macro('F_canola','inv_base','pct') < 0,
    put '→ O sinal do investimento depende do fechamento externo.';
else put '→ O investimento tem o mesmo sinal nos dois fechamentos.';);
put '</li>' /;

put '<li><b>PIB em volume:</b> '; tmp = R2_Var_macro('E_canola','pib_volume','pct'); TXT(3); put '&#37; e ';
tmp = R2_Var_macro('E_soja','pib_volume','pct'); TXT(3); put '&#37; com câmbio fixo; '; tmp = R2_Var_macro('F_canola','pib_volume','pct'); TXT(3);
put '&#37; e '; tmp = R2_Var_macro('F_soja','pib_volume','pct'); TXT(3); put '&#37; com poupança externa fixa. Por litro, soja − canola = R$ ';
tmp = R5_PIB_litro('E_soja','total') - R5_PIB_litro('E_canola','total'); TXT(2); put '/L e R$ ';
tmp = R5_PIB_litro('F_soja','total') - R5_PIB_litro('F_canola','total'); TXT(2); put '/L; o peso comum do SAF cancela nessa diferença.</li>' /;

put '<li><b>Governo e emprego:</b> com câmbio fixo, a receita do governo varia R$ '; tmp = R2_Var_macro('E_canola','rg','delta')/1000; TXT(2);
put ' bi e R$ '; tmp = R2_Var_macro('E_soja','rg','delta')/1000; TXT(2); put ' bi; o tributo sobre o trabalho, R$ ';
tmp = (R7_Fiscal('E_canola','impL') - R7_Fiscal('T1_base','impL'))/1000; TXT(2); put ' bi e R$ ';
tmp = (R7_Fiscal('E_soja','impL') - R7_Fiscal('T1_base','impL'))/1000; TXT(2);
put ' bi, porque o trabalho migra para S1 (alíquota de '; tmp = 100*R0_Parametros('impL','S1','valor'); TXN(1);
put '&#37;, ante média de '; tmp = 100*R0_Parametros('impL_media','-','valor'); TXN(1); put '&#37;) e para a atividade nova, sem tributo. ';
put 'Emprego total: '; tmp = R2_Var_macro('E_canola','emprego','pct'); TXT(4); put '&#37; e '; tmp = R2_Var_macro('E_soja','emprego','pct'); TXT(4);
put '&#37; com câmbio fixo; '; tmp = R2_Var_macro('F_canola','emprego','pct'); TXT(4); put '&#37; e '; tmp = R2_Var_macro('F_soja','emprego','pct'); TXT(4);
put '&#37; com poupança externa fixa.</li>' /;

put '<li><b>Farelo e esmagamento:</b> com farelo de canola a 60&#37;, a canola exige R$ '; tmp = R4_Custo_litro('S60_canola','canola','preco_requerido'); TXN(4);
put '/L, ante R$ '; tmp = R4_Custo_litro('E_soja','soja','preco_requerido'); TXN(4); put '/L da soja. Com esmagamento por t de óleo, R$ ';
tmp = R4_Custo_litro('SE75_canola','canola','preco_requerido'); TXN(4); put '/L (farelo a 75&#37;) e R$ ';
tmp = R4_Custo_litro('SE60_canola','canola','preco_requerido'); TXN(4); put '/L (farelo a 60&#37;). ';
if(R4_Custo_litro('SE60_canola','canola','preco_requerido') > R4_Custo_litro('E_soja','soja','preco_requerido'),
    put '→ Com as duas hipóteses desfavoráveis à canola, a ordem de preço se inverte.';
else put '→ A canola mantém o menor preço mesmo com as duas hipóteses desfavoráveis.';);
put ' Limiares do farelo (preços-base): '; tmp = estH('lim_parcial'); TXN(2); put '&#37; (parcial), ';
tmp = estH('lim_grao'); TXN(2); put '&#37; (completo, por t de grão) e '; tmp = estH('lim_oleo'); TXN(2); put '&#37; (por t de óleo).</li>' /;

put '<li><b>Elasticidades:</b> nas seis variantes, S1 varia de '; tmp = faixa('s1c','min'); TXT(2); put ' a '; tmp = faixa('s1c','max'); TXT(2);
put '&#37; (canola) e de '; tmp = faixa('s1s','min'); TXT(2); put ' a '; tmp = faixa('s1s','max'); TXT(2); put '&#37; (soja); S8, de ';
tmp = faixa('s8c','min'); TXT(2); put ' a '; tmp = faixa('s8c','max'); TXT(2); put '&#37; e de '; tmp = faixa('s8s','min'); TXT(2); put ' a ';
tmp = faixa('s8s','max'); TXT(2); put '&#37;. A diferença soja − canola fica entre '; tmp = faixa('s1d','min'); TXT(3); put ' e ';
tmp = faixa('s1d','max'); TXT(3); put ' p.p. em S1 e entre '; tmp = faixa('s8d','min'); TXT(3); put ' e '; tmp = faixa('s8d','max'); TXT(3);
put ' p.p. em S8; o preço requerido varia menos de R$ '; tmp = MAX(faixa('pc','max') - faixa('pc','min'), faixa('ps','max') - faixa('ps','min')); TXN(5); put '/L.</li>' /;

put '<li><b>Escala:</b> o PIB-volume por litro passa de R$ '; tmp = R5_PIB_litro('P_canola','total'); TXT(3); put ' no projeto para R$ ';
tmp = R5_PIB_litro('E_canola','total'); TXT(3); put ' na expansão da canola e de R$ '; tmp = R5_PIB_litro('P_soja','total'); TXT(3);
put ' para R$ '; tmp = R5_PIB_litro('E_soja','total'); TXT(3); put ' na soja: o efeito por litro quase não depende da escala.</li>' /;
put '</ul>' /;


* ---------------------------------------------------------------------
* 8. DICIONARIO
* ---------------------------------------------------------------------

$macro DIC(a,b,c) put '<tr><td class="txt">' a '</td><td class="txt2">' b '</td><td class="txt2">' c '</td></tr>' /;
put '<h2>14. Dicionário</h2>' /;
put '<table><tr><th>Símbolo</th><th>Significado</th><th>Observação</th></tr>' /;
DIC('hAtivo(rota)','Litros de SAF exportados no passo (milhões)','Choque do cenário; meta fixa no último passo');
DIC('precoSAF(rota)','Preço requerido do SAF (R$/L)','Lucro zero; definido também para a rota inativa');
DIC('liqH(i,rota)','Compra (+) ou venda (−) do composto i por litro de SAF','Aba 3.1 da planilha Dados_HEFA');
DIC('kH, lH','Capital e trabalho por litro de SAF','Pagos a pK e pL, sem tributo');
DIC('Xd(i)','Produção doméstica dos produtores originais','Não inclui farelo e combustíveis da atividade');
DIC('X(i)','Oferta composta (doméstica e importada)','Mercado: X + oferta da atividade = demandas');
DIC('P(i), Pd(i)','Preço composto e preço ao produtor','Relativos ao salário nominal pL');
DIC('E(i), M(i)','Exportação e importação do bem i','CET e Armington');
DIC('ER, Sext','Câmbio e poupança externa','Um fixo e outro livre, conforme o fechamento');
DIC('pK, pL','Remuneração do capital e do trabalho','pL = numerário');
DIC('IPC','Índice de preços ao consumidor (Laspeyres)','Entra na curva de salários');
DIC('PIB-volume','PIB a preços-base + litros × peso comum do SAF','Peso comum: média dos preços requeridos centrais');
DIC('σ, σA, σT','Elasticidades CES, Armington e CET','Planilha da disciplina');
DIC('Var.','Variação percentual','100 × (cenário ÷ base − 1)');
DIC('Δ, p.p.','Diferença contra a base; pontos percentuais',' ');
put '</table>' /;
put '<p class="nota">Código: M7_HEFA_GAMS.gms (seções 0 a 13), rodar_hefa.inc, hefa_resultados.inc, hefa_relatorio.inc ';
put 'e a planilha Dados_HEFA_20261210.xlsx. ';
put 'Tabelas completas em M7_HEFA_resultados.gdx e nos arquivos tab_*.csv.</p>' /;
putclose rel '</body></html>' /;
