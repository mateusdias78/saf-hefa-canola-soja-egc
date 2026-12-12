$TITLE Modelo 7 - Economia aberta, base de 30 setores (Armington e CET)

* ---------------------------------------------------------------------
* Conjuntos
* ---------------------------------------------------------------------

SETS
    i           Bens e setores /S1*S30/
    nonAdm(i)   Setores sem administracao publica /S1*S29/
    adm(i)      Setores de administracao publica /S30/;

ALIAS (i,j);

* i identifica o bem (linha); j identifica o setor comprador (coluna).
* S30 é administracao publica,  mas todos os 30 setores participam dos ninhos Armington/CET e da LES/CD.

* ---------------------------------------------------------------------
* Matrizes insumo-produto, impostos e parametros de entrada
* ---------------------------------------------------------------------

PARAMETERS
    IO(*,*)     Matriz insumo-produto e setor externo do equilibrio-base
    IIL(*,*)    Matriz de impostos do equilibrio-base
    ELAS(*,*)   Elasticidades setoriais
    PAR(*)      Parametros gerais e valores de referencia;

$call gdxxrw "IO_M7.xlsx" output="IO_M7.gdx" par=IO rng=IO!A1 par=IIL rng=IIL!A1 par=ELAS rng=Elasticidades!A1 par=PAR rng=Parametros!A2:B8 rdim=1 cdim=0
$gdxin IO_M7.gdx
$load IO IIL ELAS PAR
$gdxin

* ---------------------------------------------------------------------
* Parametros
* ---------------------------------------------------------------------

PARAMETERS
    C0(i)           Consumo das familias no equilibrio-base
    G0(i)           Consumo do governo no equilibrio-base
    Inv0(i)         Investimento no bem i no equilibrio-base
    L0(j)           Trabalho empregado no setor j no equilibrio-base
    K0(j)           Capital utilizado no setor j no equilibrio-base
    q0(i,j)         Quantidade do insumo i utilizada pelo setor j
    Xd0(j)          Producao domestica (antigo x do M6)
    X0(i)           Bem composto domestico e importado
    Xdd0(i)         Producao domestica vendida internamente
    E0(i)           Exportacao inicial
    M0(i)           Importacao inicial
    Kt0             Dotacao total de capital
    Locup0          Trabalho efetivamente ocupado
    Lt0             Forca de trabalho
    desemp0         Quantidade de desempregados calculada a partir da taxa
    tdesemp0        Taxa de desemprego inicial exogena
    phill           Parametro da curva de salarios
    A(i,j)          Coeficientes tecnicos de Leontief
    sigma(j)        Elasticidade CES capital trabalho
    ro(j)           Parametro de curvatura da CES de producao
    gamaK(j)        Parametro distributivo CES capital
    gamaL(j)        Parametro distributivo CES trabalho
    t(j)            Parametro de eficiencia CES de producao
    sigmaA(i)       Elasticidade de substituicao Armington
    roA(i)          Parametro de curvatura Armington
    quadA(i)        Auxiliar de calibracao Armington
    gamaA(i)        Participacao CES das importacoes
    aA(i)           Parametro de eficiencia Armington
    sigmaT(i)       Elasticidade de transformacao CET (negativa)
    roT(i)          Parametro de curvatura CET
    quadT(i)        Auxiliar de calibracao CET
    gamaT(i)        Participacao CET das exportacoes
    aT(i)           Parametro de eficiencia CET
    frisch          Parametro de Frisch (reservado para LES)
    Ecy(i)          Elasticidade-renda (reservada para LES)
    Sh(i)           Participacao do bem no orcamento das familias
    aFpre(i)        Participacao marginal preliminar da LES
    aF(i)           Participacao de consumo das familias
    miH0(i)         Consumo minimo da familia
    U0              Utilidade no equilibrio-base
    aInv(i)         Participacao do bem no investimento total
    aG(i)           Participacao do bem no consumo do governo
    ImpostoC0(i)    Imposto inicial sobre consumo das familias
    ImpostoINV0(i)  Imposto inicial sobre investimento
    ImpostoCI0(i,j) Imposto inicial sobre insumos intermediarios
    ImpostoM0(i)    Imposto inicial sobre importacoes
    ImpostoK0(j)    Imposto inicial sobre uso de capital
    ImpostoL0(j)    Imposto inicial sobre uso de trabalho
    ImpostoR0       Imposto de renda inicial
    impC(i)         Aliquota sobre consumo das familias
    impINV(i)       Aliquota sobre investimento
    impCI(i,j)      Aliquota sobre consumo intermediario
    impM(i)         Aliquota do imposto de importacao
    impK0(j)        Aliquota inicial sobre uso de capital
    impL(j)         Aliquota sobre uso de trabalho
    impR0           Aliquota inicial de imposto de renda
    impR            Aliquota de imposto de renda usada nos cenarios
    PC0(i)          Preco de consumo com imposto no equilibrio-base
    PINV0(i)        Preco de investimento com imposto no equilibrio-base
    PCI0(i,j)       Preco de insumo intermediario com imposto no equilibrio-base
    PKs0(j)         Preco do capital pago pelo setor no equilibrio-base
    PLs0(j)         Preco do trabalho pago pelo setor no equilibrio-base
    PM0(i)          Preco da importacao com imposto no equilibrio-base
    PE0(i)          Preco das exportacoes no equilibrio-base
    Pd0(i)          Preco inicial da producao domestica
    Pdd0(i)         Preco inicial da venda domestica
    P0(i)           Preco inicial do bem composto Armington
    ER0             Taxa de cambio inicial
    TransfDesemp0   Transferencia aos desempregados no equilibrio-base
    OutTransf0      Outras transferencias reais iniciais
    FatorPL         Beneficio por desempregado relativo ao salario
    TransfG0        Transferencias totais iniciais
    RG0             Receita inicial do governo
    RGcons0         Gasto inicial do governo
    SG0             Poupanca real inicial do governo
    RF0             Renda bruta das familias
    RFcons0         Renda destinada ao consumo das familias
    SFam0           Poupanca das familias
    Sext0           Poupanca externa
    St0             Poupanca total
    mps             Propensao marginal a poupar
    PIB0            PIB
    ShBC0           Saldo comercial como parcela do PIB de referencia;

* ---------------------------------------------------------------------
* Calibracao do equilibrio-base
* ---------------------------------------------------------------------

C0(i)       = IO(i,'Fam');
G0(i)       = IO(i,'Gov');
Inv0(i)     = IO(i,'Inv');
E0(i)       = IO(i,'Exp');
M0(i)       = IO('Imp',i);
L0(j)       = IO('L0',j);
K0(j)       = IO('K0',j);
q0(i,j)     = IO(i,j);

sigma(j)    = ELAS(j,'sigma');
Ecy(i)      = ELAS(i,'Ecy');
sigmaA(i)   = ELAS(i,'sigmaA');
sigmaT(i)   = ELAS(i,'sigmaT');
frisch      = PAR('Frisch');
tdesemp0    = PAR('tdesemp0');
phill       = PAR('phill');
ImpostoR0   = PAR('ImpostoR0');
TransfDesemp0 = PAR('TransfDesemp0');
OutTransf0  = PAR('OutTransf0');

ImpostoC0(i)    = IIL(i,'Fam');
ImpostoINV0(i)  = IIL(i,'Inv');
ImpostoCI0(i,j) = IIL(i,j);
ImpostoM0(i)    = IIL('Imp',i);
ImpostoK0(j)    = IIL('impostoK0',j);
ImpostoL0(j)    = IIL('impostoL0',j);

* Aliquotas de impostos (precos-base iniciais iguais a 1)
impC(i)$(C0(i) > 0)          = ImpostoC0(i)/C0(i);
impINV(i)$(Inv0(i) > 0)      = ImpostoINV0(i)/Inv0(i);
impCI(i,j)$(q0(i,j) > 0)     = ImpostoCI0(i,j)/q0(i,j);
impM(i)$(M0(i) > 0)          = ImpostoM0(i)/M0(i);
impK0(j)$(K0(j) > 0)         = ImpostoK0(j)/K0(j);
impL(j)$(L0(j) > 0)          = ImpostoL0(j)/L0(j);

Pd0(i)  = 1;
Pdd0(i) = 1;
P0(i)   = 1;
ER0     = 1;
PM0(i)  = (1+impM(i))*ER0;
PE0(i)  = ER0;
PC0(i)  = (1+impC(i))*P0(i);
PINV0(i)= (1+impINV(i))*P0(i);
PCI0(i,j) = (1+impCI(i,j))*P0(i);
PKs0(j) = 1+impK0(j);
PLs0(j) = 1+impL(j);

* ENTRADA é a taxa de desemprego.
Kt0    = SUM(j,K0(j));
Locup0 = SUM(j,L0(j));
desemp0 = tdesemp0*Locup0/(1-tdesemp0);
Lt0     = Locup0+desemp0;

* X = absorcao composta; Xd = producao domestica; Xdd = venda interna.
X0(i)   = C0(i)+Inv0(i)+G0(i)+SUM(j,q0(i,j));
Xd0(i)  = X0(i)+E0(i)-M0(i)-ImpostoM0(i);
Xdd0(i) = Xd0(i)-E0(i);
A(i,j)  = q0(i,j)/Xd0(j);

* CES da producao domestica: mesmas convencoes gamaK/gamaL do M6.
ro(j) = (1-sigma(j))/sigma(j);
gamaK(j) = 1/(1+(K0(j)/L0(j))**(-1/sigma(j))*(PLs0(j)/PKs0(j)));
gamaL(j) = 1-gamaK(j);
t(j) = Xd0(j)/(gamaK(j)*K0(j)**(-ro(j))+gamaL(j)*L0(j)**(-ro(j)))**(-1/ro(j));

* Armington e CET aplicados aos 30 setores (inclusive S30).
* Nesta base, M0, E0 e Xdd0 sao positivos em todos os setores.
roA(i) = (sigmaA(i)-1)/sigmaA(i);
quadA(i) = (Xdd0(i)/M0(i))**(roA(i)-1)*PM0(i)/Pdd0(i);
gamaA(i) = quadA(i)/(1+quadA(i));
aA(i) = X0(i)/(gamaA(i)*M0(i)**roA(i)
                   +(1-gamaA(i))*Xdd0(i)**roA(i))**(1/roA(i));

* CET: sigmaT negativa.
roT(i) = (sigmaT(i)-1)/sigmaT(i);
quadT(i) = (Xdd0(i)/E0(i))**(roT(i)-1)*PE0(i)/Pdd0(i);
gamaT(i) = quadT(i)/(1+quadT(i));
aT(i) = Xd0(i)/(gamaT(i)*E0(i)**roT(i)
                     +(1-gamaT(i))*Xdd0(i)**roT(i))**(1/roT(i));

* Governo, familias e poupanca (nominais, com ER0 = IPC0 = 1)
FatorPL = TransfDesemp0/desemp0;
TransfG0 = TransfDesemp0+OutTransf0;
RG0 = SUM(i,ImpostoM0(i)+ImpostoC0(i)+ImpostoINV0(i)+ImpostoK0(i)+ImpostoL0(i))
    + SUM((i,j),ImpostoCI0(i,j))+ImpostoR0;
RGcons0 = SUM(i,P0(i)*G0(i));
SG0 = RG0-RGcons0-TransfG0;
RF0 = SUM(j,L0(j)+K0(j))+TransfG0;
impR0 = ImpostoR0/RF0;
impR  = impR0;
RFcons0 = SUM(i,PC0(i)*C0(i));
SFam0 = RF0-ImpostoR0-RFcons0;
Sext0 = SUM(i,M0(i)-E0(i));
St0 = SFam0+SG0+Sext0*ER0;
mps = SFam0/(RF0-ImpostoR0);

Sh(i) = PC0(i)*C0(i)/RFcons0;
aFpre(i) = Ecy(i)*Sh(i);
aF(i) = aFpre(i)/SUM(j,aFpre(j));
miH0(i) = C0(i)+aF(i)*RFcons0/(PC0(i)*frisch);

U0 = PROD(i,(C0(i)-miH0(i))**aF(i));
aInv(i) = PINV0(i)*Inv0(i)/St0;
aG(i) = P0(i)*G0(i)/RGcons0;
PIB0 = SUM(i,(1+impC(i))*C0(i)+(1+impINV(i))*Inv0(i)+G0(i)+E0(i)-M0(i));
ShBC0 = -Sext0*ER0/PIB0;

* ---------------------------------------------------------------------
* Variaveis endogenas e exogenas
* ---------------------------------------------------------------------

VARIABLES
    C(i)           Consumo das familias (inclusive S30)
    G(i)           Consumo do governo (Cobb-Douglas)
    Inv(i)         Investimento por bem
    L(j)           Trabalho empregado no setor j
    K(j)           Capital utilizado no setor j
    q(i,j)         Insumo composto i utilizado no setor j
    Xd(j)          Producao domestica (x do M6)
    X(i)           Oferta composta Armington
    Xdd(i)         Producao domestica destinada ao mercado interno
    E(i)           Exportacao do bem i
    M(i)           Importacao do bem i
    Pd(i)          Preco da producao domestica (p do M6)
    Pdd(i)         Preco domestico para venda interna
    P(i)           Preco do bem composto Armington
    PC(i)          Preco de consumo incluindo imposto
    PINV(i)        Preco de investimento incluindo imposto
    PCI(i,j)       Preco intermediario incluindo imposto
    PKs(j)         Preco do capital pago pelo setor
    PLs(j)         Preco do trabalho pago pelo setor
    PM(i)          Preco da importacao incluindo imposto
    PE(i)          Preco das exportacoes em moeda local
    PWE(i)         Preco internacional das exportacoes
    PWM(i)         Preco internacional das importacoes
    pK             Preco domestico do capital
    pL             Preco domestico do trabalho (numerario)
    ER             Taxa de cambio
    RF             Renda total das familias
    RFcons         Renda disponivel para consumo
    Kt             Oferta total de capital
    Lt             Forca de trabalho
    Locup          Trabalho efetivamente ocupado
    desemp         Numero de desempregados
    tdesemp        Taxa de desemprego
    IPC            Indice de precos ao consumidor
    U              Utilidade das familias
    miH(i)         Consumo minimo: fixado em zero nos testes
    SFam           Poupanca das familias
    Sext           Poupanca externa
    St             Poupanca total
    SG             Poupanca real do governo
    SGnom          Poupanca nominal do governo
    RG             Receita do governo
    RGcons         Renda para consumo do governo
    ImpostoC(i)    Imposto sobre consumo final
    ImpostoINV(i)  Imposto sobre investimento
    ImpostoCI(i,j) Imposto sobre intermediarios
    ImpostoM(i)    Imposto sobre importacoes
    ImpostoK(j)    Imposto sobre capital
    ImpostoL(j)    Imposto sobre trabalho
    ImpostoR       Imposto de renda
    TransfDesemp   Transferencias aos desempregados
    OutTransf      Outras transferencias reais
    OutTransfNom   Outras transferencias nominais
    TransfG        Transferencias totais do governo
    PIB            PIB 
    ShBC_PIB       Saldo comercial como proporcao do PIB
    impK(j)        Aliquota sobre capital;

* ---------------------------------------------------------------------
* Equacoes
* ---------------------------------------------------------------------

EQUATIONS
    DEMC(i)         Demanda das familias
    DEMInv(i)       Demanda de investimento
    DEMG(i)         Demanda do governo Cobb-Douglas
    DEMK(j)         Demanda de capital CES
    DEML(j)         Demanda de trabalho CES
    COEFT(i,j)      Consumo intermediario Leontief
    EQ_PC(i)        Preco de consumo com imposto
    EQ_PINV(i)      Preco de investimento com imposto
    EQ_PCI(i,j)     Preco intermediario com imposto
    EQ_PKs(j)       Preco do capital com imposto
    EQ_PLs(j)       Preco do trabalho com imposto
    EQ_PM(i)        Preco da importacao
    EQ_PE(i)        Preco da exportacao
    DEMXddCET(i)   Venda domestica pelo ninho CET
    DEMECET(i)     Exportacao pelo ninho CET
    DEMXddARM(i)   Venda domestica pelo ninho Armington
    DEMMARM(i)     Importacao pelo ninho Armington
    LUCROZ(j)      Lucro zero da producao domestica
    LUCROZT(i)     Lucro zero da transformacao CET
    LUCROZA(i)     Lucro zero da agregacao Armington
    ESGOTC(i)      Equilibrio dos mercados de bens compostos
    ESGOTK         Equilibrio do mercado de capital
    ESGOTL         Identidade da oferta total de trabalho
    EQLocup        Soma do trabalho ocupado
    EQdesemp       Taxa de desemprego
    EQIPC          Indice de precos Laspeyres
    EQphill        Curva salarial
    UTILIDADE      Utilidade das familias
    EQSTotal       Poupanca total incluindo poupanca externa
    EQSFam         Poupanca das familias
    yFAM           Recursos para consumo das familias
    EQBoP          Balanco de pagamentos
    EQPIB          PIB pela otica da despesa
    EQShBC         Participacao do saldo comercial no PIB
    EQImpostoC(i)   Imposto sobre consumo
    EQImpostoINV(i) Imposto sobre investimento
    EQImpostoCI(i,j) Imposto sobre insumos intermediarios
    EQImpostoM(i)   Imposto sobre importacoes
    EQImpostoK(j)   Imposto sobre uso de capital
    EQImpostoL(j)   Imposto sobre uso de trabalho
    EQImpostoR      Imposto sobre renda
    EQRG            Receita do governo
    EQRGcons        Orcamento de consumo do governo
    EQSGnom         Poupanca nominal do governo
    EQTransfDesemp  Transferencia aos desempregados
    EQOutTransfNom  Outras transferencias nominais
    EQTransfG       Transferencias totais;

* Demanda das familias nos 30 setores (C0(S30) e positivo).
DEMC(i).. C(i) =E= miH(i)+aF(i)/PC(i)*
                 (RFcons-SUM(j,miH(j)*PC(j)));
                          
DEMInv(i).. Inv(i) =E= aInv(i)*St/PINV(i);
DEMG(i)..   G(i) =E= aG(i)*RGcons/P(i);

* Precos pagos por consumidores, investidores e setores.
EQ_PC(i)..   PC(i)    =E= (1+impC(i))*P(i);
EQ_PINV(i).. PINV(i)  =E= (1+impINV(i))*P(i);
EQ_PCI(i,j)..PCI(i,j) =E= (1+impCI(i,j))*P(i);
EQ_PKs(j)..  PKs(j)   =E= (1+impK(j))*pK;
EQ_PLs(j)..  PLs(j)   =E= (1+impL(j))*pL;

* Precificacao do comercio internacional (ER como quantidade de moeda local).
EQ_PM(i).. PM(i) =E= (1+impM(i))*ER*PWM(i);
EQ_PE(i).. PE(i) =E= ER*PWE(i);

* CET: Xd se divide entre E e Xdd nos 30 setores.
DEMXddCET(i).. Xdd(i)*aT(i)/Xd(i) =E=
    ((1-gamaT(i))/Pdd(i))**sigmaT(i)*
    (gamaT(i)**sigmaT(i)*PE(i)**(1-sigmaT(i))
     +(1-gamaT(i))**sigmaT(i)*Pdd(i)**(1-sigmaT(i)))**
     (sigmaT(i)/(1-sigmaT(i)));

DEMECET(i).. E(i)*aT(i)/Xd(i) =E=
    (gamaT(i)/PE(i))**sigmaT(i)*
    (gamaT(i)**sigmaT(i)*PE(i)**(1-sigmaT(i))
     +(1-gamaT(i))**sigmaT(i)*Pdd(i)**(1-sigmaT(i)))**
     (sigmaT(i)/(1-sigmaT(i)));

* Armington: X agrega importacoes M e vendas domesticas Xdd.
DEMXddARM(i).. Xdd(i)*aA(i)/X(i) =E=
    ((1-gamaA(i))/Pdd(i))**sigmaA(i)*
    (gamaA(i)**sigmaA(i)*PM(i)**(1-sigmaA(i))
     +(1-gamaA(i))**sigmaA(i)*Pdd(i)**(1-sigmaA(i)))**
     (sigmaA(i)/(1-sigmaA(i)));

DEMMARM(i).. M(i)*aA(i)/X(i) =E=
    (gamaA(i)/PM(i))**sigmaA(i)*
    (gamaA(i)**sigmaA(i)*PM(i)**(1-sigmaA(i))
     +(1-gamaA(i))**sigmaA(i)*Pdd(i)**(1-sigmaA(i)))**
     (sigmaA(i)/(1-sigmaA(i)));

* Lucro zero dos dois ninhos comerciais.
LUCROZT(i).. Pd(i)*Xd(i) =E= PE(i)*E(i)+Pdd(i)*Xdd(i);
LUCROZA(i).. P(i)*X(i)   =E= PM(i)*M(i)+Pdd(i)*Xdd(i);

* Tecnologia domestica: o antigo x do M6 passa a ser Xd.
DEMK(j).. K(j) =E= Xd(j)/t(j)*(gamaK(j)/PKs(j))**sigma(j)*
                (gamaK(j)**sigma(j)*PKs(j)**(1-sigma(j))
                +gamaL(j)**sigma(j)*PLs(j)**(1-sigma(j)))**
                 (sigma(j)/(1-sigma(j)));
DEML(j).. L(j) =E= Xd(j)/t(j)*(gamaL(j)/PLs(j))**sigma(j)*
                (gamaK(j)**sigma(j)*PKs(j)**(1-sigma(j))
                +gamaL(j)**sigma(j)*PLs(j)**(1-sigma(j)))**
                 (sigma(j)/(1-sigma(j)));
COEFT(i,j).. q(i,j) =E= A(i,j)*Xd(j);
LUCROZ(j).. Pd(j)*Xd(j) =E= PKs(j)*K(j)+PLs(j)*L(j)
                                  +SUM(i,PCI(i,j)*q(i,j));

* Mercados de bens e fatores.
ESGOTC(i).. X(i) =E= C(i)+Inv(i)+G(i)+SUM(j,q(i,j));
ESGOTK..    Kt =E= SUM(j,K(j));
ESGOTL..    Lt =E= Locup+desemp;
EQLocup..   Locup =E= SUM(j,L(j));
EQdesemp..  tdesemp =E= desemp/Lt;
EQIPC..     IPC =E= SUM(i,C0(i)*PC(i))/SUM(i,C0(i)*PC0(i));
EQphill..   (pL/IPC)-1 =E= phill*(tdesemp/tdesemp0-1);

* Familias, poupancas e transferencias externas.
EQSFam..   SFam =E= mps*(RF-ImpostoR);
yFAM..     RFcons =E= RF-SFam-ImpostoR;
EQSTotal.. St =E= SFam+SGnom+Sext*ER;
EQBoP..    Sext+SUM(i,PWE(i)*E(i)) =E= SUM(i,PWM(i)*M(i));
UTILIDADE.. U =E= PROD(i,(C(i)-miH(i))**aF(i));
* Identidade da renda das familias: redundante pela Lei de Walras.
* DEFINRENDA.. RF =E= pK*Kt+pL*Locup+TransfG;

* Impostos, inclusive o novo imposto sobre importacao.
EQImpostoC(i)..   ImpostoC(i) =E= impC(i)*P(i)*C(i);
EQImpostoINV(i).. ImpostoINV(i) =E= impINV(i)*P(i)*Inv(i);
EQImpostoCI(i,j)..ImpostoCI(i,j) =E= impCI(i,j)*P(i)*q(i,j);
EQImpostoM(i)..   ImpostoM(i) =E= impM(i)*ER*PWM(i)*M(i);
EQImpostoK(j)..   ImpostoK(j) =E= impK(j)*pK*K(j);
EQImpostoL(j)..   ImpostoL(j) =E= impL(j)*pL*L(j);
EQImpostoR..      ImpostoR =E= impR*RF;

* Governo: receita, transferencias e consumo Cobb-Douglas.
EQRG.. RG =E= SUM(i,ImpostoM(i)+ImpostoC(i)+ImpostoINV(i)
                       +ImpostoK(i)+ImpostoL(i))
                +SUM((i,j),ImpostoCI(i,j))+ImpostoR;
                
EQTransfDesemp.. TransfDesemp =E= FatorPL*pL*desemp;
EQOutTransfNom.. OutTransfNom =E= OutTransf*IPC;
EQTransfG..      TransfG =E= TransfDesemp+OutTransfNom;
EQSGnom..        SGnom =E= SG*IPC;
EQRGcons..       RGcons =E= RG-SGnom-TransfG;

* PIB pela otica da despesa.
EQPIB..  PIB =E= SUM(i,(1+impC(i))*C(i)+(1+impINV(i))*Inv(i)
                               +G(i)+E(i)-M(i));
EQShBC.. ShBC_PIB =E= -Sext*ER/PIB;

* ---------------------------------------------------------------------
* Definicao do modelo
* ---------------------------------------------------------------------

MODEL MODELO7 /ALL/;
OPTION MCP = PATH;
*OPTION CNS = IPOPT

* ---------------------------------------------------------------------
* Inicializacao
* ---------------------------------------------------------------------

$macro RESET_NIVEIS \
    C.l(i)           = C0(i); \
    G.l(i)           = G0(i); \
    Inv.l(i)         = Inv0(i); \
    L.l(j)           = L0(j); \
    K.l(j)           = K0(j); \
    q.l(i,j)         = q0(i,j); \
    Xd.l(i)          = Xd0(i); \
    X.l(i)           = X0(i); \
    Xdd.l(i)         = Xdd0(i); \
    E.l(i)           = E0(i); \
    M.l(i)           = M0(i); \
    Pd.l(i)          = Pd0(i); \
    Pdd.l(i)         = Pdd0(i); \
    P.l(i)           = P0(i); \
    PC.l(i)          = PC0(i); \
    PINV.l(i)        = PINV0(i); \
    PCI.l(i,j)       = PCI0(i,j); \
    PKs.l(j)         = PKs0(j); \
    PLs.l(j)         = PLs0(j); \
    PM.l(i)          = PM0(i); \
    PE.l(i)          = PE0(i); \
    pK.l             = 1; \
    RF.l             = RF0; \
    RFcons.l         = RFcons0; \
    Locup.l          = Locup0; \
    desemp.l         = desemp0; \
    tdesemp.l        = tdesemp0; \
    IPC.l            = 1; \
    U.l              = U0; \
    SFam.l           = SFam0; \
    Sext.l           = Sext0; \
    St.l             = St0; \
    SGnom.l          = SG0; \
    RG.l             = RG0; \
    RGcons.l         = RGcons0; \
    ImpostoC.l(i)    = ImpostoC0(i); \
    ImpostoINV.l(i)  = ImpostoINV0(i); \
    ImpostoCI.l(i,j) = ImpostoCI0(i,j); \
    ImpostoM.l(i)    = ImpostoM0(i); \
    ImpostoK.l(j)    = ImpostoK0(j); \
    ImpostoL.l(j)    = ImpostoL0(j); \
    ImpostoR.l       = ImpostoR0; \
    TransfDesemp.l   = TransfDesemp0; \
    OutTransfNom.l   = OutTransf0; \
    TransfG.l        = TransfG0; \
    PIB.l            = PIB0; \
    ShBC_PIB.l       = ShBC0; \
    ER.l             = ER0;

* ---------------------------------------------------------------------
* Resultados e macro RUN (mesmo padrao utilizado no M6)
* ---------------------------------------------------------------------

$include M7_resultados.inc

$macro RUN(nome) \
    RESET_NIVEIS; \
    SOLVE MODELO7 USING MCP; \
*    SOLVE MODELO7 USING CNS; \
    CALCULAR_RESULTADOS; \
    EXECUTE_UNLOAD nome;

* ---------------------------------------------------------------------
* Teste 1 - Equilibrio-base
* ---------------------------------------------------------------------
Kt.fx         = Kt0;
Lt.fx         = Lt0;
miH.fx(i)     = miH0(i);
SG.fx         = SG0;
OutTransf.fx  = OutTransf0;
pL.fx         = 1;
PWE.fx(i)     = 1;
PWM.fx(i)     = 1;
impK.fx(j)    = impK0(j);
impR          = impR0;
ER.fx         = ER0;
RUN("M7_Teste1_Base.gdx");

* ---------------------------------------------------------------------
* Teste 2 - Numerario +10% (pL e ER na mesma proporcao)
* ---------------------------------------------------------------------
* Com precos internacionais fixos, escalar tambem ER evita um choque
* real no salario relativo ao preco dos bens importados.
Kt.fx         = Kt0;
Lt.fx         = Lt0;
miH.fx(i)     = miH0(i);
SG.fx         = SG0;
OutTransf.fx  = OutTransf0;
pL.fx         = 1.1;
PWE.fx(i)     = 1;
PWM.fx(i)     = 1;
impK.fx(j)    = impK0(j);
impR          = impR0;
ER.fx         = 1.1*ER0;
RUN("M7_Teste2_Numerario.gdx");

** ---------------------------------------------------------------------
** Teste 3 - Escala economica +10% (fatores e fluxos reais exogenos)
** ---------------------------------------------------------------------
* Para testar homogeneidade nas quantidades, SG, OutTransf e miH
* precisam crescer junto com as dotacoes (miH0=0 neste M7).
Kt.fx         = 1.1*Kt0;
Lt.fx         = 1.1*Lt0;
miH.fx(i)     = 1.1*miH0(i);
SG.fx         = 1.1*SG0;
OutTransf.fx  = 1.1*OutTransf0;
pL.fx         = 1;
PWE.fx(i)     = 1;
PWM.fx(i)     = 1;
impK.fx(j)    = impK0(j);
impR          = impR0;
ER.fx         = ER0;
RUN("M7_Teste3_Escala.gdx");
*
* ---------------------------------------------------------------------
* Exercicio 1 - Imposto de renda +20%, cambio fixo
* ---------------------------------------------------------------------
*Kt.fx         = Kt0;
*Lt.fx         = Lt0;
*miH.fx(i)     = miH0(i);
*SG.fx         = SG0;
*OutTransf.fx  = OutTransf0;
*pL.fx         = 1;
*PWE.fx(i)     = 1;
*PWM.fx(i)     = 1;
*impK.fx(j)    = impK0(j);
*impR          = 1.2*impR0;
*ShBC_PIB.fx   = ShBC0;
*RUN("M7_Ex1_impR_ERfixo.gdx");
*
