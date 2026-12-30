//**************************************************************************
// CGG99_calibrated_nohybrid.mod
//
// M7 robustnost: kalibrovana kopie bez hybridnich clenu (theta=0, phi=0).
// Odvozeno z Dynare/CGG99_calibrated.mod beze zmeny rovnic; odpovida PLAN.md casti 11.3.
//
// Zmeny oproti originalu:
//   1. Odstraneno nacteni chybejiciho policy_param.mat; vsechny parametry
//      jsou explicitne zadany hodnotami extrahovanymi z NK_CGG99_results.mat
//      (viz Dynare/policy_params_extracted.m a extracted_params.csv).
//   2. Doplnen shock pro interest_ (v originalu chybel a M_.Sigma_e pro
//      interest_ byl 0); stderr interest_ = 1 (dohodnuto, unitarni anualizovany
//      monetarni sok 1 p.b. p.a., tj. 0.25 p.b. ve ctvrtletni sazbe i).
//   3. Aktivovan stoch_simul pro overeni eigenvalues/BK a ulozeni SD a IRF.
//   Rovnice modelu jsou beze zmeny.
//**************************************************************************

var x i pi

//**************************************************************************
// Modelbase Variables
    interest inflation inflationq outputgap;
//**************************************************************************

varexo inflation_ demand_

//**************************************************************************
// Modelbase Shocks
        interest_;
//**************************************************************************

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

//**************************************************************************
// Explicitni hodnoty z NK_CGG99_results.mat (extracted_params.csv)
//**************************************************************************
cofintintb1 =  0.8103;
cofintintb2 =  0;
cofintintb3 =  0;
cofintintb4 =  0;
cofintinf0  =  0.38780371;
cofintinfb1 =  0;
cofintinfb2 =  0;
cofintinfb3 =  0;
cofintinfb4 =  0;
cofintinff1 =  0;
cofintinff2 =  0;
cofintinff3 =  0;
cofintinff4 =  0;
cofintout   =  0.96572616;
cofintoutb1 = -0.8988;
cofintoutb2 =  0;
cofintoutb3 =  0;
cofintoutb4 =  0;
cofintoutf1 =  0;
cofintoutf2 =  0;
cofintoutf3 =  0;
cofintoutf4 =  0;
cofintoutp   = 0;
cofintoutpb1 = 0;
cofintoutpb2 = 0;
cofintoutpb3 = 0;
cofintoutpb4 = 0;
cofintoutpf1 = 0;
cofintoutpf2 = 0;
cofintoutpf3 = 0;
cofintoutpf4 = 0;
std_r_      = 1;
std_r_quart = 0.25;
coffispol   = 0;

theta  =  0;
lambda =  0.0244;
phi    =  0;
sigma  = -6.25;
beta   =  0.991325898389095;

model(linear);

//**************************************************************************
// Definition of Modelbase Variables in Terms of Original Model Variables
//**************************************************************************

interest   = i*4;
inflation  = pi+pi(-1)+pi(-2)+pi(-3);
inflationq = pi*4;
outputgap  = x;

//**************************************************************************
// Policy Rule
//**************************************************************************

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

//**************************************************************************
// Original model equations (unchanged)
//**************************************************************************
x  =  sigma *( i - pi(+1) ) + theta * x(-1)  + (1-theta) * x(+1) + demand_;
pi =  lambda*x + phi * pi(-1) + (1-phi) * beta *  pi(+1) + inflation_;

end;

shocks;
var demand_;
stderr 0.63;
var inflation_;
stderr 0.4;
var interest_;
stderr 1;
end;

stoch_simul(order=1, irf=40, nograph, noprint);
