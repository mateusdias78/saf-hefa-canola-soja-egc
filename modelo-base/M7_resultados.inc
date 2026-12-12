* ---------------------------------------------------------------------
* Resultados do M7: equilibrio-base, nivel final e variacao percentual.
* Nota: variacao em pct com denominador zero e NA.
* ---------------------------------------------------------------------

SETS
    etapa /Inicial, Final, Var_perc/
    var_setor /C,G,Inv,L,K,Xd,X,Xdd,E,M,Pd,Pdd,P,PC,PINV,PM,PE,PWE,PWM,PKs,PLs,miH,ImpostoM,ImpostoC,ImpostoINV,ImpostoK,ImpostoL,impM,impK/
    var_total /RF,RFcons,pK,pL,ER,Kt,Lt,Locup,desemp,tdesemp,IPC,U,SFam,Sext,SG,SGnom,St,RG,RGcons,ImpostoR,TransfDesemp,OutTransf,OutTransfNom,TransfG,PIB,ShBC_PIB,impR,mps/;

PARAMETERS
    Resultado_setor(i,var_setor,etapa)
    Resultado_total(var_total,etapa)
    Resultado_q(i,j,etapa)
    Resultado_PCI(i,j,etapa)
    Resultado_ImpostoCI(i,j,etapa);

$macro CALCULAR_RESULTADOS \
    Resultado_setor(i,'C','Inicial') = C0(i); \
    Resultado_setor(i,'C','Final') = C.l(i); \
    Resultado_setor(i,'G','Inicial') = G0(i); \
    Resultado_setor(i,'G','Final') = G.l(i); \
    Resultado_setor(i,'Inv','Inicial') = Inv0(i); \
    Resultado_setor(i,'Inv','Final') = Inv.l(i); \
    Resultado_setor(i,'L','Inicial') = L0(i); \
    Resultado_setor(i,'L','Final') = L.l(i); \
    Resultado_setor(i,'K','Inicial') = K0(i); \
    Resultado_setor(i,'K','Final') = K.l(i); \
    Resultado_setor(i,'Xd','Inicial') = Xd0(i); \
    Resultado_setor(i,'Xd','Final') = Xd.l(i); \
    Resultado_setor(i,'X','Inicial') = X0(i); \
    Resultado_setor(i,'X','Final') = X.l(i); \
    Resultado_setor(i,'Xdd','Inicial') = Xdd0(i); \
    Resultado_setor(i,'Xdd','Final') = Xdd.l(i); \
    Resultado_setor(i,'E','Inicial') = E0(i); \
    Resultado_setor(i,'E','Final') = E.l(i); \
    Resultado_setor(i,'M','Inicial') = M0(i); \
    Resultado_setor(i,'M','Final') = M.l(i); \
    Resultado_setor(i,'Pd','Inicial') = Pd0(i); \
    Resultado_setor(i,'Pd','Final') = Pd.l(i); \
    Resultado_setor(i,'Pdd','Inicial') = Pdd0(i); \
    Resultado_setor(i,'Pdd','Final') = Pdd.l(i); \
    Resultado_setor(i,'P','Inicial') = P0(i); \
    Resultado_setor(i,'P','Final') = P.l(i); \
    Resultado_setor(i,'PC','Inicial') = PC0(i); \
    Resultado_setor(i,'PC','Final') = PC.l(i); \
    Resultado_setor(i,'PINV','Inicial') = PINV0(i); \
    Resultado_setor(i,'PINV','Final') = PINV.l(i); \
    Resultado_setor(i,'PM','Inicial') = PM0(i); \
    Resultado_setor(i,'PM','Final') = PM.l(i); \
    Resultado_setor(i,'PE','Inicial') = PE0(i); \
    Resultado_setor(i,'PE','Final') = PE.l(i); \
    Resultado_setor(i,'PWE','Inicial') = 1; \
    Resultado_setor(i,'PWE','Final') = PWE.l(i); \
    Resultado_setor(i,'PWM','Inicial') = 1; \
    Resultado_setor(i,'PWM','Final') = PWM.l(i); \
    Resultado_setor(i,'PKs','Inicial') = PKs0(i); \
    Resultado_setor(i,'PKs','Final') = PKs.l(i); \
    Resultado_setor(i,'PLs','Inicial') = PLs0(i); \
    Resultado_setor(i,'PLs','Final') = PLs.l(i); \
    Resultado_setor(i,'miH','Inicial') = miH0(i); \
    Resultado_setor(i,'miH','Final') = miH.l(i); \
    Resultado_setor(i,'ImpostoM','Inicial') = ImpostoM0(i); \
    Resultado_setor(i,'ImpostoM','Final') = ImpostoM.l(i); \
    Resultado_setor(i,'ImpostoC','Inicial') = ImpostoC0(i); \
    Resultado_setor(i,'ImpostoC','Final') = ImpostoC.l(i); \
    Resultado_setor(i,'ImpostoINV','Inicial') = ImpostoINV0(i); \
    Resultado_setor(i,'ImpostoINV','Final') = ImpostoINV.l(i); \
    Resultado_setor(i,'ImpostoK','Inicial') = ImpostoK0(i); \
    Resultado_setor(i,'ImpostoK','Final') = ImpostoK.l(i); \
    Resultado_setor(i,'ImpostoL','Inicial') = ImpostoL0(i); \
    Resultado_setor(i,'ImpostoL','Final') = ImpostoL.l(i); \
    Resultado_setor(i,'impM','Inicial') = impM(i); \
    Resultado_setor(i,'impM','Final') = impM(i); \
    Resultado_setor(i,'impK','Inicial') = impK0(i); \
    Resultado_setor(i,'impK','Final') = impK.l(i); \
    Resultado_total('RF','Inicial') = RF0; \
    Resultado_total('RF','Final') = RF.l; \
    Resultado_total('RFcons','Inicial') = RFcons0; \
    Resultado_total('RFcons','Final') = RFcons.l; \
    Resultado_total('pK','Inicial') = 1; \
    Resultado_total('pK','Final') = pK.l; \
    Resultado_total('pL','Inicial') = 1; \
    Resultado_total('pL','Final') = pL.l; \
    Resultado_total('ER','Inicial') = ER0; \
    Resultado_total('ER','Final') = ER.l; \
    Resultado_total('Kt','Inicial') = Kt0; \
    Resultado_total('Kt','Final') = Kt.l; \
    Resultado_total('Lt','Inicial') = Lt0; \
    Resultado_total('Lt','Final') = Lt.l; \
    Resultado_total('Locup','Inicial') = Locup0; \
    Resultado_total('Locup','Final') = Locup.l; \
    Resultado_total('desemp','Inicial') = desemp0; \
    Resultado_total('desemp','Final') = desemp.l; \
    Resultado_total('tdesemp','Inicial') = tdesemp0; \
    Resultado_total('tdesemp','Final') = tdesemp.l; \
    Resultado_total('IPC','Inicial') = 1; \
    Resultado_total('IPC','Final') = IPC.l; \
    Resultado_total('U','Inicial') = U0; \
    Resultado_total('U','Final') = U.l; \
    Resultado_total('SFam','Inicial') = SFam0; \
    Resultado_total('SFam','Final') = SFam.l; \
    Resultado_total('Sext','Inicial') = Sext0; \
    Resultado_total('Sext','Final') = Sext.l; \
    Resultado_total('SG','Inicial') = SG0; \
    Resultado_total('SG','Final') = SG.l; \
    Resultado_total('SGnom','Inicial') = SG0; \
    Resultado_total('SGnom','Final') = SGnom.l; \
    Resultado_total('St','Inicial') = St0; \
    Resultado_total('St','Final') = St.l; \
    Resultado_total('RG','Inicial') = RG0; \
    Resultado_total('RG','Final') = RG.l; \
    Resultado_total('RGcons','Inicial') = RGcons0; \
    Resultado_total('RGcons','Final') = RGcons.l; \
    Resultado_total('ImpostoR','Inicial') = ImpostoR0; \
    Resultado_total('ImpostoR','Final') = ImpostoR.l; \
    Resultado_total('TransfDesemp','Inicial') = TransfDesemp0; \
    Resultado_total('TransfDesemp','Final') = TransfDesemp.l; \
    Resultado_total('OutTransf','Inicial') = OutTransf0; \
    Resultado_total('OutTransf','Final') = OutTransf.l; \
    Resultado_total('OutTransfNom','Inicial') = OutTransf0; \
    Resultado_total('OutTransfNom','Final') = OutTransfNom.l; \
    Resultado_total('TransfG','Inicial') = TransfG0; \
    Resultado_total('TransfG','Final') = TransfG.l; \
    Resultado_total('PIB','Inicial') = PIB0; \
    Resultado_total('PIB','Final') = PIB.l; \
    Resultado_total('ShBC_PIB','Inicial') = ShBC0; \
    Resultado_total('ShBC_PIB','Final') = ShBC_PIB.l; \
    Resultado_total('impR','Inicial') = impR0; \
    Resultado_total('impR','Final') = impR; \
    Resultado_total('mps','Inicial') = mps; \
    Resultado_total('mps','Final') = mps; \
    Resultado_q(i,j,'Inicial') = q0(i,j); \
    Resultado_q(i,j,'Final') = q.l(i,j); \
    Resultado_PCI(i,j,'Inicial') = PCI0(i,j); \
    Resultado_PCI(i,j,'Final') = PCI.l(i,j); \
    Resultado_ImpostoCI(i,j,'Inicial') = ImpostoCI0(i,j); \
    Resultado_ImpostoCI(i,j,'Final') = ImpostoCI.l(i,j); \
    Resultado_setor(i,var_setor,'Var_perc') = NA; \
    Resultado_setor(i,var_setor,'Var_perc')$(Resultado_setor(i,var_setor,'Inicial') <> 0) = 100*(Resultado_setor(i,var_setor,'Final')/Resultado_setor(i,var_setor,'Inicial')-1); \
    Resultado_total(var_total,'Var_perc') = NA; \
    Resultado_total(var_total,'Var_perc')$(Resultado_total(var_total,'Inicial') <> 0) = 100*(Resultado_total(var_total,'Final')/Resultado_total(var_total,'Inicial')-1); \
    Resultado_q(i,j,'Var_perc') = NA; \
    Resultado_q(i,j,'Var_perc')$(Resultado_q(i,j,'Inicial') <> 0) = 100*(Resultado_q(i,j,'Final')/Resultado_q(i,j,'Inicial')-1); \
    Resultado_PCI(i,j,'Var_perc') = NA; \
    Resultado_PCI(i,j,'Var_perc')$(Resultado_PCI(i,j,'Inicial') <> 0) = 100*(Resultado_PCI(i,j,'Final')/Resultado_PCI(i,j,'Inicial')-1); \
    Resultado_ImpostoCI(i,j,'Var_perc') = NA; \
    Resultado_ImpostoCI(i,j,'Var_perc')$(Resultado_ImpostoCI(i,j,'Inicial') <> 0) = 100*(Resultado_ImpostoCI(i,j,'Final')/Resultado_ImpostoCI(i,j,'Inicial')-1); \
    DISPLAY Resultado_setor,Resultado_total,Resultado_q,Resultado_PCI,Resultado_ImpostoCI;
