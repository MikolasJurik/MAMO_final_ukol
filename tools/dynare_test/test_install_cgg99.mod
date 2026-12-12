// Test instalace Dynare (Osoba 2). NENI to oficialni kalibrovany model projektu
// (ten pripravuje Osoba 3 jako Dynare/CGG99_calibrated.mod).
//
// Kopie NK_CGG99.mod, ve ktere je nacitani chybejiciho policy_param.mat nahrazeno
// explicitnimi hodnotami koeficientu pravidla z PLAN.md (krok 1, tabulka parametru).
// Rovnice modelu ani blok shocks nejsou zmeneny.

var x i pi interest inflation inflationq outputgap;

varexo inflation_ demand_ interest_;

parameters
        cofintintb1 cofintintb2 cofintintb3 cofintintb4
        cofintinf0 cofintinfb1 cofintinfb2 cofintinfb3 cofintinfb4
        cofintinff1 cofintinff2 cofintinff3 cofintinff4
        cofintout cofintoutb1 cofintoutb2 cofintoutb3 cofintoutb4
        cofintoutf1 cofintoutf2 cofintoutf3 cofintoutf4
        cofintoutp cofintoutpb1 cofintoutpb2 cofintoutpb3 cofintoutpb4
        cofintoutpf1 cofintoutpf2 cofintoutpf3 cofintoutpf4
        std_r_ std_r_quart coffispol
        theta sigma phi lambda beta;

theta  =  0.44;
lambda =  0.0244;
phi    =  0.48;
sigma  = -6.25;
beta   =  1/(1+0.035/4);

// Koeficienty pravidla z NK_CGG99_results.mat (PLAN.md, krok 1)
cofintintb1 = 0.8103;
cofintinf0  = 0.38780371;
cofintout   = 0.96572616;
cofintoutb1 = -0.8988;
std_r_      = 1;
std_r_quart = 0.25;

// Ostatni koeficienty pravidla jsou nulove
cofintintb2 = 0; cofintintb3 = 0; cofintintb4 = 0;
cofintinfb1 = 0; cofintinfb2 = 0; cofintinfb3 = 0; cofintinfb4 = 0;
cofintinff1 = 0; cofintinff2 = 0; cofintinff3 = 0; cofintinff4 = 0;
cofintoutb2 = 0; cofintoutb3 = 0; cofintoutb4 = 0;
cofintoutf1 = 0; cofintoutf2 = 0; cofintoutf3 = 0; cofintoutf4 = 0;
cofintoutp = 0; cofintoutpb1 = 0; cofintoutpb2 = 0; cofintoutpb3 = 0; cofintoutpb4 = 0;
cofintoutpf1 = 0; cofintoutpf2 = 0; cofintoutpf3 = 0; cofintoutpf4 = 0;
coffispol = 0;

model(linear);

interest   = i*4;
inflation  = pi+pi(-1)+pi(-2)+pi(-3);
inflationq = pi*4;
outputgap  = x;

interest =   cofintintb1*interest(-1)
           + cofintintb2*interest(-2)
           + cofintintb3*interest(-3)
           + cofintintb4*interest(-4)
           + cofintinf0*inflationq
           + cofintinfb1*inflationq(-1)
           + cofintinfb2*inflationq(-2)
           + cofintinfb3*inflationq(-3)
           + cofintinfb4*inflationq(-4)
           + cofintinff1*inflationq(+1)
           + cofintinff2*inflationq(+2)
           + cofintinff3*inflationq(+3)
           + cofintinff4*inflationq(+4)
           + cofintout*outputgap
           + cofintoutb1*outputgap(-1)
           + cofintoutb2*outputgap(-2)
           + cofintoutb3*outputgap(-3)
           + cofintoutb4*outputgap(-4)
           + cofintoutf1*outputgap(+1)
           + cofintoutf2*outputgap(+2)
           + cofintoutf3*outputgap(+3)
           + cofintoutf4*outputgap(+4)
           + std_r_ *interest_;

x  =  sigma *( i - pi(+1) ) + theta * x(-1)  + (1-theta) * x(+1) + demand_;
pi =  lambda*x + phi * pi(-1) + (1-phi) * beta *  pi(+1) + inflation_;
end;

shocks;
var demand_;
stderr 0.63;
var inflation_;
stderr 0.4;
end;

steady;
check;

// Teoreticke momenty (bez simulace) pro tri pozorovane promenne.
// Poradi var_list odpovida poradi deklarace (interest, inflationq, outputgap),
// aby radky oo_.var a oo_.autocorr byly jednoznacne.
stoch_simul(order=1, irf=20, nograph) interest inflationq outputgap;
