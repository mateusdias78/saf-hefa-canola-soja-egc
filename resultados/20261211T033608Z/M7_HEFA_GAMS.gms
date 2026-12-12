$TITLE EGC brasileiro de economia aberta - 30 setores, base 2021, com atividade HEFA de canola e soja

* =====================================================================
* 0.A GUIA DE LEITURA
* =====================================================================

* Modelo brasileiro de equilibrio geral computavel (EGC), estatico, aberto e
* multissetorial, calibrado para 2021 com 30 setores. A extensao representa a
* producao e a exportacao de SAF por HEFA a partir de canola ou soja.
*
* Referencia da implementacao: M7_GAMS_v4_30setores.gms (exercicio M7).
*   ACRESCIMO DO HEFA: declaracao, bloco ou rotina introduzida pela extensao.
*   ALTERACAO DO HEFA: componente existente adaptado para a extensao.
*   Forma original: equacao ou procedimento anterior, quando pertinente.
* As secoes 11 a 13 documentam testes, choques, fechamentos e exportacao de resultados.
*
* Entradas:
*   IO_M7.xlsx                 matriz e parametros da calibracao de 2021.
*   Dados_HEFA_20261210.xlsx   vetor por litro e escalares, lidos das abas 3.1 e 3.2.
* O Teste 1 (11.1) verifica a reproducao da base com zero litro de SAF nas duas rotas.
*
* Arquivos auxiliares:
*   rodar_hefa.inc          resolve o cenario em passos e registra diagnosticos e resultados.
*   hefa_resultados.inc     define as tabelas R0-R8 e as verificacoes de consistencia.
*   hefa_relatorio.inc      gera o relatorio HTML, exportado em PDF por exportar_relatorio.ps1.
* executar.ps1 ou RODAR.cmd organiza cada execucao em Rodadas\<carimbo UTC>.
* As saidas incluem HTML, PDF, M7_HEFA_resultados.gdx e as tabelas tab_*.csv.
* O sistema de equacoes e resolvido como CNS com IPOPT.


* =====================================================================
* 0.B HISTORICO DOS MODELOS E HIPOTESES DA ATIVIDADE HEFA
* =====================================================================

* 0.B.1 EVOLUCAO DA ESTRUTURA DO MODELO DE REFERENCIA
*   Modelo    O que entra (+) ou muda
*   M1        Producao Cobb-Douglas em K e L; consumo Cobb-Douglas; sem intermediarios
*   M2        + insumos Leontief (A, q)
*   M3        producao CES em K e L (sigma)
*   M4        consumo LES (miH, Ecy, Frisch)
*   M5        + poupanca e investimento (M5.1); + desemprego e curva de salarios (M5.2)
*   M6        + governo: impostos indiretos, imposto de renda, transferencias, consumo publico
*   M7        + setor externo: Armington (M), CET (E), cambio ER e poupanca externa Sext
*   M7+HEFA   + atividade de exportacao de SAF, inativa no equilibrio-base
*
* 0.B.2 HIPOTESES DA ATIVIDADE HEFA
*   - Uma atividade por rota (canola ou soja), integrada: esmagamento + refino HEFA.
*   - Coeficientes fixos por litro (aba 3.1 da planilha), em R$ de 2021 por litro de SAF.
*     Positivo: compra de grao (S1), hidrogenio (S14), energia (S22), frete (S26), outros (S29)
*     e uso de capital e trabalho. Negativo: venda de farelo (S8) e de diesel, nafta e GLP (S12).
*   - SAF todo exportado; preco requerido pelo lucro zero (LUCROHEFA), pago pelo comprador externo.
*   - Sem tributos diretos na atividade nova; demais setores com os da base.
*   - Litros fixados como meta exogena (hAtivo); a expansao e resolvida em 4 passos.
*   - Fechamento principal: o do Teste 1 do M7 (cambio fixo, Sext endogena, pL numerario).
*   - Fechamento alternativo: Sext fixa em moeda externa e cambio ER endogeno.


* =====================================================================
* 1. CONJUNTOS
* =====================================================================

SETS
* [ALTERACAO DO HEFA] Rotulos setoriais para apresentacao dos resultados.
    i           Bens e setores /
                S1  'Agricultura'
                S2  'Pecuária'
                S3  'Produção florestal, pesca e aquicultura'
                S4  'Extração mineral'
                S5  'Petróleo e gás'
                S6  'Abate e produtos de carne'
                S7  'Açúcar'
                S8  'Outros produtos alimentares'
                S9  'Bebidas'
                S10 'Têxtil, vestuário e calçados'
                S11 'Madeira, celulose e papel'
                S12 'Refino de petróleo e coquerias'
                S13 'Biocombustíveis'
                S14 'Químicos'
                S15 'Borracha e plástico'
                S16 'Minerais não metálicos'
                S17 'Siderurgia e metalurgia'
                S18 'Informática, eletrônicos e elétricos'
                S19 'Máquinas e equipamentos mecânicos'
                S20 'Automóveis e outros equipamentos de transporte'
                S21 'Outras indústrias'
                S22 'Energia elétrica, gás e utilidades'
                S23 'Água, esgoto e resíduos'
                S24 'Construção'
                S25 'Comércio'
                S26 'Transporte terrestre e aquaviário'
                S27 'Transporte aéreo'
                S28 'Sistemas e serviços de informação'
                S29 'Outros serviços'
                S30 'Administração pública' /
    nonAdm(i)   Setores sem administracao publica /S1*S29/
    adm(i)      Setores de administracao publica /S30/;

ALIAS (i,j);

* i identifica o bem (linha); j identifica o setor comprador (coluna).

* ---------------------------------------------------------------------
* 1.1 ACRESCIMO DO HEFA: ROTAS, CONFIGURACOES, PASSOS E CENARIOS
* ---------------------------------------------------------------------

SETS
    rota        Rotas da atividade HEFA /canola 'Canola', soja 'Soja'/
    cfg         Configuracoes do vetor na aba 3.1 da planilha /
                central   'Farelo de canola a 75 por cento; esmagamento por t de grão'
                farelo60  'Farelo de canola a 60 por cento'
                esmOleo75 'Esmagamento da canola por t de óleo'
                esmOleo60 'Farelo a 60 por cento e esmagamento por t de óleo' /
    passo       Passos de continuacao ate a meta de SAF /p1*p4/
    setElas(i)  Setores do teste de elasticidades de comercio /S1, S8/
    cen         Cenarios resolvidos (secoes 11 e 12) /
                T1_base      'Teste 1: equilíbrio-base com SAF zero'
                T2_numerario 'Teste 2: numerário pL e câmbio +10 por cento'
                T3_escala    'Teste 3: dotações e fluxos reais exógenos +10 por cento'
                P_canola     'Projeto, canola, câmbio fixo'
                P_soja       'Projeto, soja, câmbio fixo'
                E_canola     'Expansão, canola, câmbio fixo (central)'
                E_soja       'Expansão, soja, câmbio fixo (central)'
                F_canola     'Expansão, canola, poupança externa fixa'
                F_soja       'Expansão, soja, poupança externa fixa'
                S60_canola   'Expansão, canola, farelo a 60 por cento da soja'
                SE75_canola  'Expansão, canola, esmagamento por t de óleo'
                SE60_canola  'Expansão, canola, farelo a 60 por cento e esmagamento por t de óleo'
                A06_canola   'Expansão, canola, sigmaA x 0,6 em S1 e S8'
                A06_soja     'Expansão, soja, sigmaA x 0,6 em S1 e S8'
                A14_canola   'Expansão, canola, sigmaA x 1,4 em S1 e S8'
                A14_soja     'Expansão, soja, sigmaA x 1,4 em S1 e S8'
                T06_canola   'Expansão, canola, sigmaT x 0,6 em S1 e S8'
                T06_soja     'Expansão, soja, sigmaT x 0,6 em S1 e S8'
                T14_canola   'Expansão, canola, sigmaT x 1,4 em S1 e S8'
                T14_soja     'Expansão, soja, sigmaT x 1,4 em S1 e S8'
                AT06_canola  'Expansão, canola, sigmaA e sigmaT x 0,6 em S1 e S8'
                AT06_soja    'Expansão, soja, sigmaA e sigmaT x 0,6 em S1 e S8'
                AT14_canola  'Expansão, canola, sigmaA e sigmaT x 1,4 em S1 e S8'
                AT14_soja    'Expansão, soja, sigmaA e sigmaT x 1,4 em S1 e S8' /
    varEl       Variantes do teste de elasticidades (relatorio) /
                A06 'sigmaA x 0,6', A14 'sigmaA x 1,4', T06 'sigmaT x 0,6',
                T14 'sigmaT x 1,4', AT06 'ambas x 0,6', AT14 'ambas x 1,4' /
    mapEl(varEl,rota,cen) Cenario de cada variante e rota /
                A06.canola.A06_canola,   A06.soja.A06_soja,   A14.canola.A14_canola,   A14.soja.A14_soja,
                T06.canola.T06_canola,   T06.soja.T06_soja,   T14.canola.T14_canola,   T14.soja.T14_soja,
                AT06.canola.AT06_canola, AT06.soja.AT06_soja, AT14.canola.AT14_canola, AT14.soja.AT14_soja /;


* =====================================================================
* 2. MATRIZES E DADOS
* =====================================================================

PARAMETERS
    IO(*,*)     Matriz insumo-produto e setor externo do equilibrio-base
    IIL(*,*)    Matriz de impostos do equilibrio-base
    ELAS(*,*)   Elasticidades setoriais
    PAR(*)      Parametros gerais e valores de referencia;

* Matriz e parametros de referencia de 2021, lidos no formato do exercicio original.
$call gdxxrw "IO_M7.xlsx" output="IO_M7.gdx" par=IO rng=IO!A1 par=IIL rng=IIL!A1 par=ELAS rng=Elasticidades!A1 par=PAR rng=Parametros!A2:B8 rdim=1 cdim=0
$gdxin IO_M7.gdx
$load IO IIL ELAS PAR
$gdxin

* ---------------------------------------------------------------------
* 2.1 ACRESCIMO DO HEFA: PLANILHA DOS DADOS ADICIONAIS
* ---------------------------------------------------------------------

* Todas as contas da atividade (balanco fisico, precos, custos, creditos) estao na planilha.
* O GAMS le duas tabelas prontas, por intervalos nomeados:
*   vetor_hefa     (aba 3.1) vetor por litro de cada configuracao e rota, mais a memoria de calculo;
*   escalares_hefa (aba 3.2) peso comum do SAF no PIB-volume, metas, limiares e toneladas.
PARAMETERS
    vetorH(cfg,rota,*)  Vetor por litro de SAF e memoria de calculo (aba 3.1)
    estH(*)             Escalares a precos-base (aba 3.2);

$call gdxxrw "Dados_HEFA_20261210.xlsx" output="dados_hefa.gdx" par=vetorH rng=vetor_hefa rdim=2 cdim=1 par=estH rng=escalares_hefa rdim=1 cdim=0
$if errorlevel 1 $abort "gdxxrw nao conseguiu ler Dados_HEFA_20261210.xlsx"
$gdxin dados_hefa.gdx
$load vetorH estH
$gdxin


* =====================================================================
* 3. PARAMETROS
* =====================================================================

PARAMETERS
    C0(i)           Consumo das familias no equilibrio-base
    G0(i)           Consumo do governo no equilibrio-base
    Inv0(i)         Investimento no bem i no equilibrio-base
    L0(j)           Trabalho empregado no setor j no equilibrio-base
    K0(j)           Capital utilizado no setor j no equilibrio-base
    q0(i,j)         Quantidade do insumo i utilizada pelo setor j
    Xd0(j)          Producao domestica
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
    frisch          Parametro de Frisch
    Ecy(i)          Elasticidade-renda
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
    ShBC0           Saldo comercial como parcela do PIB de referencia
*   [ACRESCIMO DO HEFA]
    liqH(i,rota)    Compra (+) ou venda (-) do composto i por litro de SAF
    kH(rota)        Capital por litro de SAF
    lH(rota)        Trabalho por litro de SAF
    hAtivo(rota)    SAF exportado no passo resolvido em milhoes de litros
    meta(rota)      Meta de SAF do cenario em milhoes de litros
    sigmaA_cal(i)   Elasticidade Armington da calibracao de referencia
    sigmaT_cal(i)   Elasticidade CET da calibracao de referencia
    fatorEl(varEl,*) Fatores sobre sigmaA e sigmaT no teste de elasticidades /
                     A06.sigmaA 0.6, A06.sigmaT 1,   A14.sigmaA 1.4, A14.sigmaT 1,
                     T06.sigmaA 1,   T06.sigmaT 0.6, T14.sigmaA 1,   T14.sigmaT 1.4,
                     AT06.sigmaA 0.6, AT06.sigmaT 0.6, AT14.sigmaA 1.4, AT14.sigmaT 1.4 /;

SCALAR nPassos      Passos de continuacao do cenario atual;


* =====================================================================
* 4. CALIBRACAO
* =====================================================================

* 4.1 DADOS DA MATRIZ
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

* 4.2 ALIQUOTAS E PRECOS DA BASE (precos-base iguais a 1)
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

* 4.3 FATORES, DESEMPREGO E FLUXOS DE BENS
* Entrada: taxa de desemprego.
Kt0    = SUM(j,K0(j));
Locup0 = SUM(j,L0(j));
desemp0 = tdesemp0*Locup0/(1-tdesemp0);
Lt0     = Locup0+desemp0;

* X = absorcao composta; Xd = producao domestica; Xdd = venda interna.
X0(i)   = C0(i)+Inv0(i)+G0(i)+SUM(j,q0(i,j));
Xd0(i)  = X0(i)+E0(i)-M0(i)-ImpostoM0(i);
Xdd0(i) = Xd0(i)-E0(i);
A(i,j)  = q0(i,j)/Xd0(j);

* 4.4 CES DA PRODUCAO DOMESTICA
ro(j) = (1-sigma(j))/sigma(j);
gamaK(j) = 1/(1+(K0(j)/L0(j))**(-1/sigma(j))*(PLs0(j)/PKs0(j)));
gamaL(j) = 1-gamaK(j);
t(j) = Xd0(j)/(gamaK(j)*K0(j)**(-ro(j))+gamaL(j)*L0(j)**(-ro(j)))**(-1/ro(j));

* ---------------------------------------------------------------------
* 4.5 ALTERACAO DO HEFA: CALIBRACAO DE ARMINGTON E CET EM MACRO
* ---------------------------------------------------------------------

* Forma original: a calibracao de Armington e CET era executada uma vez.
* A macro permite recalibrar as duas funcoes nos testes de elasticidade.
* Aqui: macro, para o teste de elasticidades recalibrar e reproduzir a mesma base.
* Se um cenario muda sigmaA ou sigmaT, chamar CALIBRAR_COMERCIO antes de resolver.
sigmaA_cal(i) = sigmaA(i);
sigmaT_cal(i) = sigmaT(i);
$macro CALIBRAR_COMERCIO \
    roA(i)   = (sigmaA(i)-1)/sigmaA(i); \
    quadA(i) = (Xdd0(i)/M0(i))**(roA(i)-1)*PM0(i)/Pdd0(i); \
    gamaA(i) = quadA(i)/(1+quadA(i)); \
    aA(i)    = X0(i)/(gamaA(i)*M0(i)**roA(i)+(1-gamaA(i))*Xdd0(i)**roA(i))**(1/roA(i)); \
    roT(i)   = (sigmaT(i)-1)/sigmaT(i); \
    quadT(i) = (Xdd0(i)/E0(i))**(roT(i)-1)*PE0(i)/Pdd0(i); \
    gamaT(i) = quadT(i)/(1+quadT(i)); \
    aT(i)    = Xd0(i)/(gamaT(i)*E0(i)**roT(i)+(1-gamaT(i))*Xdd0(i)**roT(i))**(1/roT(i));
CALIBRAR_COMERCIO;

* 4.6 GOVERNO, FAMILIAS E POUPANCA (nominais, com ER0 = IPC0 = 1)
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
* 4.7 ACRESCIMO DO HEFA: ESTADO INICIAL DA ATIVIDADE
* ---------------------------------------------------------------------

* Estado inicial: vetor central e volume zero de SAF nas duas rotas.
* Cada cenario troca o vetor pela configuracao indicada (rodar_hefa.inc, segundo argumento).
liqH(i,rota) = vetorH('central',rota,i);
kH(rota)     = vetorH('central',rota,'K');
lH(rota)     = vetorH('central',rota,'L');
hAtivo(rota) = 0;
meta(rota)   = 0;


* =====================================================================
* 5. DECLARACAO DAS VARIAVEIS
* =====================================================================

VARIABLES
    C(i)           Consumo das familias
    G(i)           Consumo do governo
    Inv(i)         Investimento por bem
    L(j)           Trabalho empregado no setor j
    K(j)           Capital utilizado no setor j
    q(i,j)         Insumo composto i utilizado no setor j
    Xd(j)          Producao domestica
    X(i)           Oferta composta Armington
    Xdd(i)         Producao domestica destinada ao mercado interno
    E(i)           Exportacao do bem i
    M(i)           Importacao do bem i
    Pd(i)          Preco da producao domestica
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
    miH(i)         Consumo minimo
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
    PIB            PIB pela otica da despesa a precos-base
    ShBC_PIB       Saldo comercial como proporcao do PIB
    impK(j)        Aliquota sobre capital
*   [ACRESCIMO DO HEFA]
    precoSAF(rota) Preco requerido do SAF em R$ por litro;


* =====================================================================
* 6. DECLARACAO DAS EQUACOES
* =====================================================================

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
    DEMXddCET(i)    Venda domestica pelo ninho CET
    DEMECET(i)      Exportacao pelo ninho CET
    DEMXddARM(i)    Venda domestica pelo ninho Armington
    DEMMARM(i)      Importacao pelo ninho Armington
    LUCROZ(j)       Lucro zero da producao domestica
    LUCROZT(i)      Lucro zero da transformacao CET
    LUCROZA(i)      Lucro zero da agregacao Armington
    ESGOTC(i)       Equilibrio dos mercados de bens compostos
    ESGOTK          Equilibrio do mercado de capital
    ESGOTL          Identidade da oferta total de trabalho
    EQLocup         Soma do trabalho ocupado
    EQdesemp        Taxa de desemprego
    EQIPC           Indice de precos Laspeyres
    EQphill         Curva salarial
    UTILIDADE       Utilidade das familias
    EQSTotal        Poupanca total incluindo poupanca externa
    EQSFam          Poupanca das familias
    yFAM            Recursos para consumo das familias
    EQBoP           Balanco de pagamentos
    EQPIB           PIB pela otica da despesa
    EQShBC          Participacao do saldo comercial no PIB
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
    EQTransfG       Transferencias totais
*   [ACRESCIMO DO HEFA]
    LUCROHEFA(rota) Lucro zero da atividade HEFA por litro;


* =====================================================================
* 7. DEFINICAO DAS EQUACOES
* =====================================================================

* 7.1 DEMANDA FINAL
DEMC(i).. C(i) =E= miH(i)+aF(i)/PC(i)*(RFcons-SUM(j,miH(j)*PC(j)));
DEMInv(i).. Inv(i) =E= aInv(i)*St/PINV(i);
DEMG(i)..   G(i) =E= aG(i)*RGcons/P(i);

* 7.2 PRECOS COM IMPOSTO E PRECOS DO COMERCIO EXTERIOR
EQ_PC(i)..   PC(i)    =E= (1+impC(i))*P(i);
EQ_PINV(i).. PINV(i)  =E= (1+impINV(i))*P(i);
EQ_PCI(i,j)..PCI(i,j) =E= (1+impCI(i,j))*P(i);
EQ_PKs(j)..  PKs(j)   =E= (1+impK(j))*pK;
EQ_PLs(j)..  PLs(j)   =E= (1+impL(j))*pL;
EQ_PM(i).. PM(i) =E= (1+impM(i))*ER*PWM(i);
EQ_PE(i).. PE(i) =E= ER*PWE(i);

* 7.3 CET (Xd entre E e Xdd) E ARMINGTON (X a partir de M e Xdd)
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

LUCROZT(i).. Pd(i)*Xd(i) =E= PE(i)*E(i)+Pdd(i)*Xdd(i);
LUCROZA(i).. P(i)*X(i)   =E= PM(i)*M(i)+Pdd(i)*Xdd(i);

* 7.4 TECNOLOGIA DOMESTICA (CES em K e L; insumos Leontief)
DEMK(j).. K(j) =E= Xd(j)/t(j)*(gamaK(j)/PKs(j))**sigma(j)*
                (gamaK(j)**sigma(j)*PKs(j)**(1-sigma(j))
                +gamaL(j)**sigma(j)*PLs(j)**(1-sigma(j)))**
                 (sigma(j)/(1-sigma(j)));
DEML(j).. L(j) =E= Xd(j)/t(j)*(gamaL(j)/PLs(j))**sigma(j)*
                (gamaK(j)**sigma(j)*PKs(j)**(1-sigma(j))
                +gamaL(j)**sigma(j)*PLs(j)**(1-sigma(j)))**
                 (sigma(j)/(1-sigma(j)));
COEFT(i,j).. q(i,j) =E= A(i,j)*Xd(j);
LUCROZ(j).. Pd(j)*Xd(j) =E= PKs(j)*K(j)+PLs(j)*L(j)+SUM(i,PCI(i,j)*q(i,j));

* ---------------------------------------------------------------------
* 7.5 ALTERACAO DO HEFA: MERCADOS DE BENS E FATORES
* ---------------------------------------------------------------------

* Forma original: X(i) = C(i)+Inv(i)+G(i)+SUM(j,q(i,j)); Kt = SUM(j,K(j)); Locup = SUM(j,L(j)).
* Com HEFA: a atividade compra (liqH > 0) ou vende (liqH < 0) o composto i e usa K e L.
ESGOTC(i).. X(i) =E= C(i)+Inv(i)+G(i)+SUM(j,q(i,j))+SUM(rota,hAtivo(rota)*liqH(i,rota));
ESGOTK..    Kt =E= SUM(j,K(j))+SUM(rota,hAtivo(rota)*kH(rota));
ESGOTL..    Lt =E= Locup+desemp;
EQLocup..   Locup =E= SUM(j,L(j))+SUM(rota,hAtivo(rota)*lH(rota));
EQdesemp..  tdesemp =E= desemp/Lt;
EQIPC..     IPC =E= SUM(i,C0(i)*PC(i))/SUM(i,C0(i)*PC0(i));
EQphill..   (pL/IPC)-1 =E= phill*(tdesemp/tdesemp0-1);

* 7.6 FAMILIAS E POUPANCAS
EQSFam..   SFam =E= mps*(RF-ImpostoR);
yFAM..     RFcons =E= RF-SFam-ImpostoR;
EQSTotal.. St =E= SFam+SGnom+Sext*ER;
UTILIDADE.. U =E= PROD(i,(C(i)-miH(i))**aF(i));
* Identidade da renda das familias: redundante pela Lei de Walras (conferida em rodar_hefa.inc).
* DEFINRENDA.. RF =E= pK*Kt+pL*Locup+TransfG;

* ---------------------------------------------------------------------
* 7.7 ALTERACAO DO HEFA: BALANCO DE PAGAMENTOS
* ---------------------------------------------------------------------

* Forma original: Sext+SUM(i,PWE(i)*E(i)) = SUM(i,PWM(i)*M(i)).
* Com HEFA: a receita do SAF exportado, convertida pelo cambio, entra como divisa.
EQBoP..    Sext+SUM(i,PWE(i)*E(i))+SUM(rota,hAtivo(rota)*precoSAF(rota))/ER =E= SUM(i,PWM(i)*M(i));

* 7.8 IMPOSTOS E GOVERNO
EQImpostoC(i)..   ImpostoC(i) =E= impC(i)*P(i)*C(i);
EQImpostoINV(i).. ImpostoINV(i) =E= impINV(i)*P(i)*Inv(i);
EQImpostoCI(i,j)..ImpostoCI(i,j) =E= impCI(i,j)*P(i)*q(i,j);
EQImpostoM(i)..   ImpostoM(i) =E= impM(i)*ER*PWM(i)*M(i);
EQImpostoK(j)..   ImpostoK(j) =E= impK(j)*pK*K(j);
EQImpostoL(j)..   ImpostoL(j) =E= impL(j)*pL*L(j);
EQImpostoR..      ImpostoR =E= impR*RF;
EQRG.. RG =E= SUM(i,ImpostoM(i)+ImpostoC(i)+ImpostoINV(i)+ImpostoK(i)+ImpostoL(i))
              +SUM((i,j),ImpostoCI(i,j))+ImpostoR;
EQTransfDesemp.. TransfDesemp =E= FatorPL*pL*desemp;
EQOutTransfNom.. OutTransfNom =E= OutTransf*IPC;
EQTransfG..      TransfG =E= TransfDesemp+OutTransfNom;
EQSGnom..        SGnom =E= SG*IPC;
EQRGcons..       RGcons =E= RG-SGnom-TransfG;

* 7.9 PIB PELA OTICA DA DESPESA (precos-base; o SAF entra no indice de volume em rodar_hefa.inc)
EQPIB..  PIB =E= SUM(i,(1+impC(i))*C(i)+(1+impINV(i))*Inv(i)+G(i)+E(i)-M(i));
EQShBC.. ShBC_PIB =E= -Sext*ER/PIB;

* ---------------------------------------------------------------------
* 7.10 ACRESCIMO DO HEFA: LUCRO ZERO DA ATIVIDADE (PRECO REQUERIDO)
* ---------------------------------------------------------------------

* Preco por litro = compras liquidas das vendas, aos precos compostos, mais capital e trabalho.
* Sem impostos (hipotese). Definida tambem com hAtivo = 0 (preco-sombra da rota).
LUCROHEFA(rota).. precoSAF(rota) =E= SUM(i,P(i)*liqH(i,rota))+pK*kH(rota)+pL*lH(rota);


* =====================================================================
* 8. DEFINICAO DO MODELO
* =====================================================================

MODEL MODELO7 /ALL/;
* [ALTERACAO DO HEFA] Configuracao de solucao e listagem.
* Forma original: MCP com PATH. A extensao usa a alternativa CNS/IPOPT.
OPTION CNS = IPOPT;
OPTION limrow = 0, limcol = 0, solprint = off, decimals = 8;


* =====================================================================
* 9. VALORES INICIAIS DAS VARIAVEIS
* =====================================================================

* [ALTERACAO DO HEFA] A inicializacao de referencia foi agrupada em RESET_NIVEIS.
* A rotina restaura o equilibrio-base como ponto de partida de cada cenario.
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


* =====================================================================
* 10. RELATORIO E ROTINA DE RESOLUCAO
* =====================================================================

* [ACRESCIMO DO HEFA] Tabelas R0-R8 e verificacoes de consistencia.
$include hefa_resultados.inc

* Cada cenario roda com:  $batInclude rodar_hefa.inc <cenario> <configuracao do vetor>
*   rodar_hefa.inc usa o vetor da configuracao (aba 3.1 da planilha), reinicia os niveis,
*   chega a meta em passos (1 passo ate 100 milhoes de litros; 4 passos acima), confere a
*   solucao (Walras, mercados, lucro zero, divisas, poupanca, PIB pela renda) e grava R1-R7.
* Cada bloco das secoes 11 e 12 escreve o fechamento completo antes do choque.


* =====================================================================
* 11. TESTES DE CONSISTENCIA E FECHAMENTO
* =====================================================================

* 11.0 CONTAGEM DO SISTEMA
* [ACRESCIMO DO HEFA] Contagem das variaveis e equacoes da extensao.
* O CNS exige um sistema com o mesmo numero de equacoes e variaveis livres.
* HEFA acrescenta 2 variaveis (precoSAF por rota) e 2 equacoes (LUCROHEFA por rota):
*   a diferenca entre equacoes e variaveis livres do M7 se mantem.
* hAtivo, liqH, kH e lH sao parametros (meta exogena e vetor da planilha).
* Fixas no fechamento principal: Kt, Lt, miH, SG, OutTransf, pL, PWE, PWM, impK e ER.
* Fechamento alternativo: ER passa a livre e Sext a fixa (contagem igual).

* 11.1 TESTE 1 - EQUILIBRIO-BASE COM SAF ZERO

* Choque:     resolver o modelo sem exportar SAF (litros iguais a zero nas duas rotas).
* Objetivo:   verificar a reproducao do equilibrio-base do exercicio original.
* Fechamento: Teste 1 do M7 - cambio fixo, Sext endogena, pL numerario.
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
* Choque: nenhum (SAF zero).
meta(rota)    = 0;
* [ALTERACAO DO HEFA] Rotina de solucao e verificacao do teste de referencia.
$batInclude rodar_hefa.inc T1_base central
* Resultado esperado: todas as variaveis no nivel de 2021 (desvio zero).
CONFERIR_TESTE('T1_base',1,1);

* 11.2 TESTE 2 - NUMERARIO (pL) E CAMBIO +10%

* Choque:     multiplicar o numerario pL e o cambio ER por 1,1, com SAF zero.
* Tipo:       teste de homogeneidade nos precos.
* Fechamento: Teste 1, com pL e ER 10 por cento maiores.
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
meta(rota)    = 0;
* [ALTERACAO DO HEFA] Rotina de solucao e verificacao do teste de referencia.
$batInclude rodar_hefa.inc T2_numerario central
* Resultado esperado: precos +10 por cento (inclusive precoSAF); quantidades iguais.
CONFERIR_TESTE('T2_numerario',1,1.1);

* 11.3 TESTE 3 - DOTACOES E FLUXOS REAIS EXOGENOS +10%

* Choque:     multiplicar Kt, Lt, miH, SG e OutTransf por 1,1, com SAF zero.
* Tipo:       teste de homogeneidade nas quantidades.
* Fechamento: Teste 1, com as dotacoes e os fluxos reais exogenos 10 por cento maiores.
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
meta(rota)    = 0;
* [ALTERACAO DO HEFA] Rotina de solucao e verificacao do teste de referencia.
$batInclude rodar_hefa.inc T3_escala central
* Resultado esperado: quantidades +10 por cento; precos iguais.
CONFERIR_TESTE('T3_escala',1.1,1);


* =====================================================================
* 12. CENARIOS: CHOQUES NA EXPORTACAO DE SAF
* =====================================================================

* [ACRESCIMO DO HEFA] Simulacoes de exportacao com volume exogeno por rota.
* A outra rota permanece com meta zero. As metas, em milhoes de litros por ano,
* vem de estH (aba 3.2). O segundo argumento de rodar_hefa.inc seleciona o vetor (aba 3.1).
* Fechamento principal: ER = ER0. A poupanca externa (Sext) ajusta no balanco de pagamentos.
* Fechamento alternativo: Sext = Sext0 em moeda externa e ER endogeno.
* Nos dois fechamentos, pL = 1 e o investimento se ajusta a poupanca total.

* 12.1 PROJETO - CANOLA, CAMBIO FIXO

* Choque:     exportar 8.209.795 L/ano, vinculados a um quarto do acrescimo de canola de 2024 a 2025.
* Tipo:       choque direto na meta da atividade (hAtivo), em 1 passo.
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('canola') = estH('meta_projeto_ml');
$batInclude rodar_hefa.inc P_canola central
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.2 PROJETO - SOJA, CAMBIO FIXO

* Choque:     exportar 8.209.795 L/ano de SAF de soja, a mesma meta volumetrica de 12.1.
* Tipo:       choque direto na meta, em 1 passo.
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('soja')   = estH('meta_projeto_ml');
$batInclude rodar_hefa.inc P_soja central
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.3 EXPANSAO - CANOLA, CAMBIO FIXO (CENARIO CENTRAL)

* Choque:     exportar 1,5 bilhao de litros de SAF por ano pela rota de canola.
* Tipo:       choque direto na meta, em 4 passos (375, 750, 1.125 e 1.500 milhoes de litros).
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc E_canola central
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.4 EXPANSAO - SOJA, CAMBIO FIXO (CENARIO CENTRAL)

* Choque:     exportar 1,5 bilhao de litros pela rota de soja.
* Tipo:       choque direto na meta, em 4 passos.
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('soja')   = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc E_soja central
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.5 EXPANSAO - CANOLA, POUPANCA EXTERNA FIXA

* Choque:     repetir 12.3 com poupanca externa fixa em moeda externa.
* Tipo:       choque direto na meta, em 4 passos; troca de fechamento.
* Fechamento: alternativo - ER livre (entre 0,1 e 10 vezes ER0) e Sext fixa; demais como no Teste 1.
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
ER.lo         = 0.1*ER0;
ER.up         = 10*ER0;
Sext.fx       = Sext0;
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc F_canola central
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;
* Restabelecer o fechamento com cambio fixo e poupanca externa endogena.
Sext.lo        = -INF;
Sext.up        = INF;
ER.fx          = ER0;

* 12.6 EXPANSAO - SOJA, POUPANCA EXTERNA FIXA

* Choque:     repetir 12.4 com poupanca externa fixa em moeda externa.
* Tipo:       choque direto na meta, em 4 passos; troca de fechamento.
* Fechamento: alternativo - ER livre e Sext fixa; demais como no Teste 1.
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
ER.lo         = 0.1*ER0;
ER.up         = 10*ER0;
Sext.fx       = Sext0;
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('soja')   = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc F_soja central
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;
* Restabelecer o fechamento com cambio fixo e poupanca externa endogena.
Sext.lo        = -INF;
Sext.up        = INF;
ER.fx          = ER0;

* 12.7 SENSIBILIDADE - FARELO DE CANOLA A 60% DO FARELO DE SOJA

* Choque:     repetir 12.3 com o farelo de canola valendo 60 por cento do farelo de soja.
* Tipo:       choque na meta, com o vetor da configuracao farelo60 (mesma massa de farelo).
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc S60_canola farelo60
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.8 SENSIBILIDADE - ESMAGAMENTO DA CANOLA POR T DE OLEO (FARELO A 75%)

* Choque:     repetir 12.3 com o custo de esmagamento da canola por t de oleo, tomado da rota de soja.
* Tipo:       choque na meta, com o vetor da configuracao esmOleo75.
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc SE75_canola esmOleo75
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.9 SENSIBILIDADE - FARELO A 60% E ESMAGAMENTO POR T DE OLEO

* Choque:     combinar 12.7 e 12.8 na expansao com canola.
* Tipo:       choque na meta, com o vetor da configuracao esmOleo60.
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario.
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
* Meta exogena por rota (milhoes de litros de SAF por ano).
meta(rota)     = 0;
meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc SE60_canola esmOleo60
* Restabelecer a meta nula antes do bloco seguinte.
meta(rota)     = 0;

* 12.10 SENSIBILIDADE - ELASTICIDADES DE COMERCIO DE S1 E S8

* Choque:     repetir 12.3 e 12.4 com sigmaA (Armington) e sigmaT (CET) de S1 e S8
*             multiplicadas por 0,6 e 1,4, uma familia por vez e depois as duas.
* Tipo:       choque na meta e nas elasticidades; a recalibracao reproduz a mesma base.
*             (Faixa de 40 por cento: com metade, sigmaA = 1 anula o expoente roA.)
* Fechamento: Teste 1 - cambio fixo, Sext endogena, pL numerario (igual nas seis variantes).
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

* 12.10.1 Variante A06: sigmaA x 0,6
sigmaA(setElas) = fatorEl('A06','sigmaA')*sigmaA_cal(setElas);
sigmaT(setElas) = fatorEl('A06','sigmaT')*sigmaT_cal(setElas);
CALIBRAR_COMERCIO;
meta(rota) = 0;  meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc A06_canola central
meta(rota) = 0;  meta('soja') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc A06_soja central

* 12.10.2 Variante A14: sigmaA x 1,4
sigmaA(setElas) = fatorEl('A14','sigmaA')*sigmaA_cal(setElas);
sigmaT(setElas) = fatorEl('A14','sigmaT')*sigmaT_cal(setElas);
CALIBRAR_COMERCIO;
meta(rota) = 0;  meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc A14_canola central
meta(rota) = 0;  meta('soja') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc A14_soja central

* 12.10.3 Variante T06: sigmaT x 0,6
sigmaA(setElas) = fatorEl('T06','sigmaA')*sigmaA_cal(setElas);
sigmaT(setElas) = fatorEl('T06','sigmaT')*sigmaT_cal(setElas);
CALIBRAR_COMERCIO;
meta(rota) = 0;  meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc T06_canola central
meta(rota) = 0;  meta('soja') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc T06_soja central

* 12.10.4 Variante T14: sigmaT x 1,4
sigmaA(setElas) = fatorEl('T14','sigmaA')*sigmaA_cal(setElas);
sigmaT(setElas) = fatorEl('T14','sigmaT')*sigmaT_cal(setElas);
CALIBRAR_COMERCIO;
meta(rota) = 0;  meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc T14_canola central
meta(rota) = 0;  meta('soja') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc T14_soja central

* 12.10.5 Variante AT06: sigmaA e sigmaT x 0,6
sigmaA(setElas) = fatorEl('AT06','sigmaA')*sigmaA_cal(setElas);
sigmaT(setElas) = fatorEl('AT06','sigmaT')*sigmaT_cal(setElas);
CALIBRAR_COMERCIO;
meta(rota) = 0;  meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc AT06_canola central
meta(rota) = 0;  meta('soja') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc AT06_soja central

* 12.10.6 Variante AT14: sigmaA e sigmaT x 1,4
sigmaA(setElas) = fatorEl('AT14','sigmaA')*sigmaA_cal(setElas);
sigmaT(setElas) = fatorEl('AT14','sigmaT')*sigmaT_cal(setElas);
CALIBRAR_COMERCIO;
meta(rota) = 0;  meta('canola') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc AT14_canola central
meta(rota) = 0;  meta('soja') = estH('meta_expansao_ml');
$batInclude rodar_hefa.inc AT14_soja central

* Restabelecer a meta nula antes do bloco seguinte.
meta(rota) = 0;
sigmaA(i)  = sigmaA_cal(i);
sigmaT(i)  = sigmaT_cal(i);
CALIBRAR_COMERCIO;


* =====================================================================
* 13. RELATORIO, GDX E TABELAS
* =====================================================================

* [ACRESCIMO DO HEFA] Relatorio comparativo para os cenarios e testes.
$include hefa_relatorio.inc

* GDX com todas as tabelas; CSV de cada tabela para figuras e conferencias.
EXECUTE_UNLOAD 'M7_HEFA_resultados.gdx', R0_Parametros, R1_Diagnostico, R1_Passos, R2_Macro, R2_Var_macro,
    R3_Setor, R3_Var_setor, R4_Custo_litro, R5_PIB_litro, R6_Fisico, R7_Fiscal, R8_Vetor, testeH, estH, vetorH;
$set gdxd "%gams.sysdir%gdxdump"
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R1_Diagnostico format=csv output=tab_R1_Diagnostico.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R2_Macro format=csv output=tab_R2_Macro.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R2_Var_macro format=csv output=tab_R2_Var_macro.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R3_Setor format=csv output=tab_R3_Setor.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R3_Var_setor format=csv output=tab_R3_Var_setor.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R4_Custo_litro format=csv output=tab_R4_Custo_litro.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R5_PIB_litro format=csv output=tab_R5_PIB_litro.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R6_Fisico format=csv output=tab_R6_Fisico.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R7_Fiscal format=csv output=tab_R7_Fiscal.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=R8_Vetor format=csv output=tab_R8_Vetor.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=estH format=csv output=tab_estH.csv';
EXECUTE '"%gdxd%" M7_HEFA_resultados.gdx symb=testeH format=csv output=tab_testeH.csv';

* PDF do relatorio (Edge invisivel; reserva: Word). Sem os dois, fica so o HTML.
EXECUTE 'powershell -NoProfile -ExecutionPolicy Bypass -File "exportar_relatorio.ps1" "M7_HEFA_relatorio.html"';
