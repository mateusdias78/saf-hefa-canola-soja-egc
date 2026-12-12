* =====================================================================
* RODAR UM CENARIO  -  no codigo:  $batInclude rodar_hefa.inc <cenario> <configuracao do vetor>
* =====================================================================
* Antes da chamada, o bloco do cenario escreve o fechamento (.fx) e a meta(rota).
* Aqui: usa o vetor da configuracao (aba 3.1 da planilha), reinicia os niveis na base, chega a
* meta em passos (1 passo ate 100 milhoes de litros; 4 passos acima), confere a solucao e grava
* as tabelas R1-R7 do cenario.

* Vetor por litro da configuracao indicada (+ compra ou fator; - venda).
liqH(i,rota) = vetorH('%2',rota,i);
kH(rota)     = vetorH('%2',rota,'K');
lH(rota)     = vetorH('%2',rota,'L');

* Solucao em passos, a partir da base.
RESET_NIVEIS;
precoSAF.l(rota) = vetorH('%2',rota,'preco_base');
nPassos = 1 + (CARD(passo)-1)$(SUM(rota,meta(rota)) > 100);
loop(passo$(ORD(passo) <= nPassos),
    hAtivo(rota) = meta(rota)*ORD(passo)/nPassos;
    SOLVE MODELO7 USING CNS;
    R1_Passos('%1',passo,'solvestat') = MODELO7.solvestat;
    R1_Passos('%1',passo,'modelstat') = MODELO7.modelstat;
    R1_Passos('%1',passo,'litros')    = SUM(rota,hAtivo(rota));
);

* Contas do cenario (precos e quantidades do ultimo passo).
volumeSAF = SUM(rota, hAtivo(rota));
expSAF    = SUM(rota, hAtivo(rota)*precoSAF.l(rota));
expTotal  = ER.l*SUM(i, PWE.l(i)*E.l(i)) + expSAF;
impTotal  = ER.l*SUM(i, PWM.l(i)*M.l(i));
pibNom    = SUM(i, PC.l(i)*C.l(i)+PINV.l(i)*Inv.l(i)+P.l(i)*G.l(i)) + expTotal - impTotal;

* R1 - diagnostico: residuos das identidades (Walras, mercados, lucro zero, divisas, poupanca, PIB).
R1_Diagnostico('%1','solvestat')    = MODELO7.solvestat;
R1_Diagnostico('%1','modelstat')    = MODELO7.modelstat;
R1_Diagnostico('%1','passos')       = nPassos;
R1_Diagnostico('%1','passos_ok')    = SUM(passo$(ORD(passo) <= nPassos),
    1$(R1_Passos('%1',passo,'solvestat') = 1 AND (R1_Passos('%1',passo,'modelstat') = 15 OR R1_Passos('%1',passo,'modelstat') = 16)));
R1_Diagnostico('%1','res_bop')      = ABS(Sext.l + (expTotal-impTotal)/ER.l);
R1_Diagnostico('%1','res_walras')   = ABS(RF.l - pK.l*Kt.l - pL.l*Locup.l - TransfG.l);
R1_Diagnostico('%1','res_bens')     = SMAX(i, ABS(X.l(i)-C.l(i)-Inv.l(i)-G.l(i)-SUM(j,q.l(i,j))-SUM(rota,hAtivo(rota)*liqH(i,rota))));
R1_Diagnostico('%1','res_capital')  = ABS(Kt.l - SUM(j,K.l(j)) - SUM(rota,hAtivo(rota)*kH(rota)));
R1_Diagnostico('%1','res_trabalho') = ABS(Locup.l - SUM(j,L.l(j)) - SUM(rota,hAtivo(rota)*lH(rota)));
R1_Diagnostico('%1','res_lucro')    = SMAX(rota, ABS(precoSAF.l(rota) - SUM(i,P.l(i)*liqH(i,rota)) - pK.l*kH(rota) - pL.l*lH(rota)));
R1_Diagnostico('%1','res_poupanca') = MAX(ABS(SUM(i,PINV.l(i)*Inv.l(i)) - St.l), ABS(St.l - SFam.l - SGnom.l - ER.l*Sext.l));
R1_Diagnostico('%1','res_pib')      = ABS(pibNom - pK.l*Kt.l - pL.l*Locup.l - RG.l + ImpostoR.l);
R1_Diagnostico('%1','res_max')      = MAX(R1_Diagnostico('%1','res_bop'), R1_Diagnostico('%1','res_walras'),
                                          R1_Diagnostico('%1','res_bens'), R1_Diagnostico('%1','res_capital'),
                                          R1_Diagnostico('%1','res_trabalho'), R1_Diagnostico('%1','res_lucro'),
                                          R1_Diagnostico('%1','res_poupanca'), R1_Diagnostico('%1','res_pib'));
R1_Diagnostico('%1','min_fluxo')    = MIN(SMIN(i, MIN(Xd.l(i), X.l(i), Xdd.l(i), E.l(i), M.l(i), L.l(i), K.l(i), G.l(i), Inv.l(i))),
                                          SMIN((i,j), q.l(i,j)));
R1_Diagnostico('%1','min_preco')    = MIN(SMIN(i, MIN(P.l(i), Pdd.l(i), Pd.l(i), PE.l(i), PM.l(i), PKs.l(i), PLs.l(i), C.l(i)-miH.l(i))),
                                          SMIN(rota, precoSAF.l(rota)), pK.l, St.l, RGcons.l, pibNom);
R1_Diagnostico('%1','meta_dif')     = ABS(volumeSAF - SUM(rota, meta(rota)));
R1_Diagnostico('%1','cambio_fixo')  = 1$(ER.lo = ER.up);
R1_Diagnostico('%1','sext_fixa')    = 1$(Sext.lo = Sext.up);
* Status: 1 ok; 2 atencao (residuo acima de 1e-6); 3 invalido (falha, residuo acima de 1e-5,
*   quantidade negativa, preco nao positivo, desemprego fora de 0 a 1 ou meta nao cumprida).
R1_Diagnostico('%1','status') = 1;
R1_Diagnostico('%1','status')$(R1_Diagnostico('%1','res_max') > 1e-6) = 2;
R1_Diagnostico('%1','status')$(R1_Diagnostico('%1','passos_ok') < nPassos OR R1_Diagnostico('%1','res_max') > 1e-5
    OR R1_Diagnostico('%1','min_fluxo') < -1e-8 OR R1_Diagnostico('%1','min_preco') <= 0
    OR tdesemp.l <= 0 OR tdesemp.l >= 1 OR R1_Diagnostico('%1','meta_dif') > 1e-6) = 3;

* R2 - agregados. PIB-volume = PIB a precos-base + litros x peso comum do SAF (aba 3.2).
R2_Macro('%1','er')            = ER.l;
R2_Macro('%1','saf_ml')        = volumeSAF;
R2_Macro('%1','preco_saf')     = SUM(rota$meta(rota), precoSAF.l(rota));
R2_Macro('%1','pib_m7')        = PIB.l;
R2_Macro('%1','pib_volume')    = PIB.l + volumeSAF*estH('preco_comum');
R2_Macro('%1','pib_nominal')   = pibNom;
R2_Macro('%1','sext')          = Sext.l;
R2_Macro('%1','saldo_nominal') = expTotal - impTotal;
R2_Macro('%1','saldo_pib')     = (expTotal - impTotal)/pibNom;
R2_Macro('%1','x_total')       = expTotal;
R2_Macro('%1','m_total')       = impTotal;
R2_Macro('%1','x_saf')         = expSAF;
R2_Macro('%1','inv_volume')    = SUM(i, Inv.l(i));
R2_Macro('%1','inv_nominal')   = SUM(i, PINV.l(i)*Inv.l(i));
R2_Macro('%1','inv_base')      = SUM(i, PINV0(i)*Inv.l(i));
R2_Macro('%1','cons_volume')   = SUM(i, PC0(i)*C.l(i));
R2_Macro('%1','gov_volume')    = SUM(i, G.l(i));
R2_Macro('%1','emprego')       = Locup.l;
R2_Macro('%1','desemp')        = desemp.l;
R2_Macro('%1','tdesemp')       = tdesemp.l;
R2_Macro('%1','ipc')           = IPC.l;
R2_Macro('%1','pk')            = pK.l;
R2_Macro('%1','pl')            = pL.l;
R2_Macro('%1','salario_real')  = pL.l/IPC.l;
R2_Macro('%1','rf')            = RF.l;
R2_Macro('%1','rg')            = RG.l;
R2_Macro('%1','rgcons')        = RGcons.l;
R2_Macro('%1','sg')            = SG.l;
R2_Macro('%1','sgnom')         = SGnom.l;
R2_Macro('%1','st')            = St.l;
R2_Macro('%1','sfam')          = SFam.l;
R2_Macro('%1','utilidade')     = U.l;
R2_Macro('%1','massa_orig')    = pL.l*SUM(j, L.l(j));
R2_Macro('%1','capital_orig')  = SUM(j, K.l(j));
R2_Macro('%1','k_hefa')        = SUM(rota, hAtivo(rota)*kH(rota));
R2_Macro('%1','l_hefa')        = SUM(rota, hAtivo(rota)*lH(rota));

* R3 - setores (Xd = produtores originais; farelo e combustiveis da atividade entram a parte).
R3_Setor('%1',i,'xd')           = Xd.l(i);
R3_Setor('%1',i,'x')            = X.l(i);
R3_Setor('%1',i,'xdd')          = Xdd.l(i);
R3_Setor('%1',i,'p')            = P.l(i);
R3_Setor('%1',i,'pd')           = Pd.l(i);
R3_Setor('%1',i,'e')            = E.l(i);
R3_Setor('%1',i,'m')            = M.l(i);
R3_Setor('%1',i,'k')            = K.l(i);
R3_Setor('%1',i,'l')            = L.l(i);
R3_Setor('%1',i,'c')            = C.l(i);
R3_Setor('%1',i,'inv')          = Inv.l(i);
R3_Setor('%1',i,'g')            = G.l(i);
R3_Setor('%1',i,'compra_hefa')  = SUM(rota, hAtivo(rota)*MAX(liqH(i,rota),0));
R3_Setor('%1',i,'venda_hefa')   = SUM(rota, hAtivo(rota)*MAX(-liqH(i,rota),0));
R3_Setor('%1',i,'oferta_total') = X.l(i) + R3_Setor('%1',i,'venda_hefa');
R3_Setor('%1',i,'imp_trab')     = ImpostoL.l(i);

* R4 - custo por litro aos precos do equilibrio (as duas rotas; a inativa e preco-sombra).
R4_Custo_litro('%1',rota,'grao')        = P.l('S1')*liqH('S1',rota);
R4_Custo_litro('%1',rota,'hidrogenio')  = P.l('S14')*liqH('S14',rota);
R4_Custo_litro('%1',rota,'utilidades')  = P.l('S22')*liqH('S22',rota);
R4_Custo_litro('%1',rota,'transporte')  = P.l('S26')*liqH('S26',rota);
R4_Custo_litro('%1',rota,'outros')      = P.l('S29')*liqH('S29',rota);
R4_Custo_litro('%1',rota,'capital')     = pK.l*kH(rota);
R4_Custo_litro('%1',rota,'trabalho')    = pL.l*lH(rota);
R4_Custo_litro('%1',rota,'custo_bruto') = SUM(i$(liqH(i,rota) > 0), P.l(i)*liqH(i,rota)) + pK.l*kH(rota) + pL.l*lH(rota);
R4_Custo_litro('%1',rota,'farelo')      = -P.l('S8')*liqH('S8',rota);
R4_Custo_litro('%1',rota,'diesel')      = P.l('S12')*vetorH('%2',rota,'diesel');
R4_Custo_litro('%1',rota,'nafta')       = P.l('S12')*vetorH('%2',rota,'nafta');
R4_Custo_litro('%1',rota,'glp')         = P.l('S12')*vetorH('%2',rota,'glp');
R4_Custo_litro('%1',rota,'credito_total')   = -SUM(i$(liqH(i,rota) < 0), P.l(i)*liqH(i,rota));
R4_Custo_litro('%1',rota,'preco_requerido') = precoSAF.l(rota);

* R5 - variacao do PIB-volume contra a base calibrada, por componente, em R$ por litro.
if(volumeSAF > 0,
    R5_PIB_litro('%1','saf')          = estH('preco_comum');
    R5_PIB_litro('%1','investimento') = SUM(i, (1+impINV(i))*(Inv.l(i)-Inv0(i)))/volumeSAF;
    R5_PIB_litro('%1','governo')      = SUM(i, G.l(i)-G0(i))/volumeSAF;
    R5_PIB_litro('%1','familias')     = SUM(i, (1+impC(i))*(C.l(i)-C0(i)))/volumeSAF;
    R5_PIB_litro('%1','comercio')     = SUM(i, (E.l(i)-E0(i)) - (M.l(i)-M0(i)))/volumeSAF;
    R5_PIB_litro('%1','total_mi')     = PIB.l + volumeSAF*estH('preco_comum') - PIB0;
    R5_PIB_litro('%1','total')        = R5_PIB_litro('%1','total_mi')/volumeSAF;
    R5_PIB_litro('%1','total_sem_governo') = R5_PIB_litro('%1','total') - R5_PIB_litro('%1','governo');
);

* R6 - fluxos fisicos (kg por litro da aba 3.1).
R6_Fisico('%1',rota,'litros')   = 1e6*hAtivo(rota);
R6_Fisico('%1',rota,'grao_t')   = 1e3*hAtivo(rota)*vetorH('%2',rota,'grao_kg_L');
R6_Fisico('%1',rota,'oleo_t')   = 1e3*hAtivo(rota)*vetorH('%2',rota,'oleo_kg_L');
R6_Fisico('%1',rota,'farelo_t') = 1e3*hAtivo(rota)*vetorH('%2',rota,'farelo_kg_L');

* R7 - receita do governo por tributo (niveis nominais).
R7_Fiscal('%1','impC')   = SUM(i, ImpostoC.l(i));
R7_Fiscal('%1','impINV') = SUM(i, ImpostoINV.l(i));
R7_Fiscal('%1','impCI')  = SUM((i,j), ImpostoCI.l(i,j));
R7_Fiscal('%1','impM')   = SUM(i, ImpostoM.l(i));
R7_Fiscal('%1','impK')   = SUM(j, ImpostoK.l(j));
R7_Fiscal('%1','impL')   = SUM(j, ImpostoL.l(j));
R7_Fiscal('%1','impR')   = ImpostoR.l;
R7_Fiscal('%1','total')  = RG.l;
