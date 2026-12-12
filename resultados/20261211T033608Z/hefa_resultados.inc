* =====================================================================
* [HEFA] TABELAS DE RESULTADOS DO M7 COM A ATIVIDADE HEFA
* =====================================================================
* Incluido uma vez na secao 10 do codigo principal (antes dos testes). O calculo de R1 a R7
* de cada cenario fica em rodar_hefa.inc.
*
* PERGUNTA                                           ONDE VER
* Solucao valida? Testes 1 a 3 passaram?             R1_Diagnostico e testeH (status 1 ok, 2 atencao, 3 invalido)
* Cada passo da continuacao convergiu?               R1_Passos (solvestat 1; modelstat 15 ou 16)
* Quanto custa e quanto rende cada litro (base)?     R8_Vetor (copia da aba vetor da planilha)
* Precos estaticos, limiares e escalas?              estH (aba estaticos da planilha)
* Preco requerido no equilibrio e sua composicao?    R4_Custo_litro
* Cambio, investimento, emprego, PIB, saldo?         R2_Macro (niveis) e R2_Var_macro (delta e pct)
* Producao, precos, comercio e fatores por setor?    R3_Setor (niveis) e R3_Var_setor (pct)
* Por que o PIB-volume variou?                       R5_PIB_litro (componentes por litro)
* Grao, oleo e farelo em toneladas?                  R6_Fisico
* Arrecadacao por tributo?                           R7_Fiscal
* Elasticidades, curva de salarios e aliquotas?      R0_Parametros (valor e status)

SETS
    dg   Itens do diagnostico /
         solvestat, modelstat, passos, passos_ok, res_bop, res_walras, res_bens, res_capital,
         res_trabalho, res_lucro, res_poupanca, res_pib, res_max, min_fluxo, min_preco,
         meta_dif, cambio_fixo, sext_fixa, status /
    dp   Itens de cada passo /solvestat, modelstat, litros/
    ind  Indicadores agregados /
         er, saf_ml, preco_saf, pib_m7, pib_volume, pib_nominal, sext, saldo_nominal, saldo_pib,
         x_total, m_total, x_saf, inv_volume, inv_nominal, inv_base, cons_volume, gov_volume,
         emprego, desemp, tdesemp, ipc, pk, pl, salario_real, rf, rg, rgcons, sg, sgnom, st,
         sfam, utilidade, massa_orig, capital_orig, k_hefa, l_hefa /
    vs   Variaveis setoriais /
         xd, x, xdd, p, pd, e, m, k, l, c, inv, g, oferta_total, compra_hefa, venda_hefa, imp_trab /
    itC  Itens do custo por litro no equilibrio /
         grao, hidrogenio, utilidades, transporte, outros, capital, trabalho, custo_bruto,
         farelo, diesel, nafta, glp, credito_total, preco_requerido /
    cp   Componentes da variacao do PIB-volume /
         saf, investimento, governo, familias, comercio, total, total_sem_governo, total_mi /
    fis  Fluxos fisicos /litros, grao_t, oleo_t, farelo_t/
    rub  Rubricas da receita do governo /impC, impINV, impCI, impM, impK, impL, impR, total/
    tv   Tipo de variacao contra a base /delta, pct/
    tst  Testes do M7 com SAF zero /T1_base, T2_numerario, T3_escala/;

PARAMETERS
    R0_Parametros(*,*,*)         Parametros do modelo - valor e status (1 ok 2 atencao 3 invalido)
    R1_Diagnostico(cen,dg)       Estado do solver residuos dominio meta fechamento e status
    R1_Passos(cen,passo,dp)      Estado de cada passo de continuacao
    R2_Macro(cen,ind)            Indicadores agregados em nivel
    R2_Var_macro(cen,ind,tv)     Variacao dos agregados contra a base - delta e pct
    R3_Setor(cen,i,vs)           Resultados por setor em nivel
    R3_Var_setor(cen,i,vs)       Variacao percentual por setor contra a base
    R4_Custo_litro(cen,rota,itC) Custos creditos e preco requerido por litro no equilibrio
    R5_PIB_litro(cen,cp)         Variacao do PIB-volume por componente em R$ por litro
    R6_Fisico(cen,rota,fis)      Fluxos fisicos da atividade HEFA
    R7_Fiscal(cen,rub)           Receita do governo por tributo em nivel
    R8_Vetor(rota,*)             Vetor por litro a precos-base na configuracao central
    testeH(tst,*)                Testes 1 a 3 do M7 - solver e desvio relativo maximo;

SCALARS
    volumeSAF   SAF exportado no cenario em milhoes de litros
    expSAF      Receita de exportacao do SAF
    expTotal    Exportacoes totais em moeda domestica
    impTotal    Importacoes totais em moeda domestica
    pibNom      PIB nominal pela despesa;

* R0: parametros do modelo com condicao (elasticidades de todos os setores; o relatorio mostra os chave).
R0_Parametros('sigma',i,'valor')   = sigma(i);
R0_Parametros('sigma',i,'status')  = 1 + 2$(sigma(i) <= 0) + 1$(sigma(i) > 0 AND ABS(sigma(i)-1) < 1e-3);
R0_Parametros('sigmaA',i,'valor')  = sigmaA(i);
R0_Parametros('sigmaA',i,'status') = 1 + 2$(sigmaA(i) <= 0) + 1$(sigmaA(i) > 0 AND ABS(sigmaA(i)-1) < 1e-3);
R0_Parametros('sigmaT',i,'valor')  = sigmaT(i);
R0_Parametros('sigmaT',i,'status') = 1 + 2$(sigmaT(i) >= 0);
R0_Parametros('phill','-','valor')     = phill;
R0_Parametros('phill','-','status')    = 1 + 2$(phill >= 0);
R0_Parametros('tdesemp0','-','valor')  = tdesemp0;
R0_Parametros('tdesemp0','-','status') = 1 + 2$(tdesemp0 <= 0 OR tdesemp0 >= 1);
R0_Parametros('mps','-','valor')       = mps;
R0_Parametros('mps','-','status')      = 1 + 2$(mps <= 0 OR mps >= 1);
R0_Parametros('frisch','-','valor')    = frisch;
R0_Parametros('frisch','-','status')   = 1 + 2$(frisch >= -1);
* Dados da base citados na leitura.
R0_Parametros('impL',i,'valor')         = impL(i);
R0_Parametros('impL_media','-','valor') = SUM(j,ImpostoL0(j))/SUM(j,L0(j));
R0_Parametros('A_S1_S8','-','valor')    = A('S1','S8');
R0_Parametros('A_S14_S1','-','valor')   = A('S14','S1');
R0_Parametros('partM_S14','-','valor')  = PM0('S14')*M0('S14')/X0('S14');
R0_Parametros('partE_S1','-','valor')   = E0('S1')/Xd0('S1');
R0_Parametros('partS17_S4','-','valor') = q0('S4','S17')/X0('S4');

* R8: vetor central da planilha com os nomes usados no relatorio (venda com sinal positivo).
R8_Vetor(rota,'grao')       = vetorH('central',rota,'S1');
R8_Vetor(rota,'hidrogenio') = vetorH('central',rota,'S14');
R8_Vetor(rota,'utilidades') = vetorH('central',rota,'S22');
R8_Vetor(rota,'transporte') = vetorH('central',rota,'S26');
R8_Vetor(rota,'outros')     = vetorH('central',rota,'S29');
R8_Vetor(rota,'capital')    = vetorH('central',rota,'K');
R8_Vetor(rota,'trabalho')   = vetorH('central',rota,'L');
R8_Vetor(rota,'farelo')     = -vetorH('central',rota,'S8');
R8_Vetor(rota,'preco_requerido') = vetorH('central',rota,'preco_base');
R8_Vetor(rota,'diesel')        = vetorH('central',rota,'diesel');
R8_Vetor(rota,'nafta')         = vetorH('central',rota,'nafta');
R8_Vetor(rota,'glp')           = vetorH('central',rota,'glp');
R8_Vetor(rota,'custo_bruto')   = SUM(i$(vetorH('central',rota,i) > 0), vetorH('central',rota,i))
                                 + vetorH('central',rota,'K') + vetorH('central',rota,'L');
R8_Vetor(rota,'credito_total') = -vetorH('central',rota,'S8') - vetorH('central',rota,'S12');
R8_Vetor(rota,'grao_kg_L')     = vetorH('central',rota,'grao_kg_L');
R8_Vetor(rota,'oleo_kg_L')     = vetorH('central',rota,'oleo_kg_L');
R8_Vetor(rota,'farelo_kg_L')   = vetorH('central',rota,'farelo_kg_L');
R8_Vetor(rota,'litros_t_grao') = vetorH('central',rota,'litros_t_grao');
R8_Vetor(rota,'esmagamento_sem_frete')  = vetorH('central',rota,'esmagamento_sem_frete');
R8_Vetor(rota,'frete_grao')             = vetorH('central',rota,'frete_grao');
R8_Vetor(rota,'conversao_e_frete_oleo') = vetorH('central',rota,'conversao_e_frete_oleo');

* Conferencia de um teste do M7 (logo apos o RUN): desvio relativo maximo contra o esperado,
* com quantidades multiplicadas por fq e precos por fp.
$macro CONFERIR_TESTE(nome,fq,fp) \
    testeH(nome,'solvestat') = MODELO7.solvestat; \
    testeH(nome,'modelstat') = MODELO7.modelstat; \
    testeH(nome,'desvio') = MAX(SMAX(i, ABS(Xd.l(i)/(fq*Xd0(i))-1)), SMAX(i, ABS(X.l(i)/(fq*X0(i))-1)), \
                                SMAX(i, ABS(E.l(i)/(fq*E0(i))-1)), SMAX(i, ABS(M.l(i)/(fq*M0(i))-1)), \
                                SMAX(i, ABS(C.l(i)/(fq*C0(i))-1)), SMAX(i, ABS(P.l(i)/fp-1)), ABS(pK.l/fp-1), \
                                SMAX(rota, ABS(precoSAF.l(rota)/(fp*vetorH('central',rota,'preco_base'))-1))); \
    testeH(nome,'status') = 1 + 2$(testeH(nome,'desvio') > 1e-6 OR MODELO7.solvestat <> 1);

