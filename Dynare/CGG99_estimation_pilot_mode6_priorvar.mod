//**************************************************************************
// CGG99_estimation_pilot_mode6_priorvar.mod
//
// PILOT M5: mode_compute=6, mh_replic=2000, MCMC_jumping_covariance=prior_variance
// Estimation-ready kopie modelu NK_CGG99 pro odhad na datech CR a EA
// (PLAN.md, krok 5). Vychazi z Dynare/CGG99_calibrated.mod.
//
// Zmeny oproti kalibrovane kopii:
//   1. Fixni kalibrace: beta = 0.9913258984, theta = 0.44, phi = 0.48.
//   2. Obecne MacroMod pravidlo nahrazeno odhadnutelnym Taylorovym pravidlem:
//        interest = rho_r*interest(-1)
//                 + (1-rho_r)*(phi_pi*inflationq + phi_y*outputgap)
//                 + interest_;
//      Exogenni sok interest_ zde vystupuje jako monetarni sok eps_m
//      (interest_ = eps_m); interest = 4*i je anualizovana sazba.
//   3. IS krivka pouziva sigma_e > 0 ve tvaru -sigma_e*(i - pi(+1)),
//      co odpovida puvodnimu sigma = -6.25 (tj. sigma_e = 6.25).
//   4. Odhadovane parametry a priors podle PLAN.md, cast 9 / krok 5;
//      stejne priors pro CR i EA.
//   5. Nepouzivane koeficienty puvodniho pravidla (cofint*, std_r_,
//      std_r_quart, coffispol) byly odstraneny.
//
// Data: datafile='cz_obs.csv' je relativni k pracovni slozce, ve ktere
// se Dynare spousti. Run_estimation.m tam kopiruje data_transformed/cz_obs.csv.
// Pro EA se zkopiruje tento soubor a zmeni se datafile na 'ea_obs.csv'
// (a vystupni slozka v run skriptu).
//**************************************************************************

var x i pi

//**************************************************************************
// Modelbase Variables
    interest inflation inflationq outputgap;
//**************************************************************************

varexo inflation_ demand_
        interest_;
//**************************************************************************

parameters
    theta sigma_e phi lambda beta
    rho_r phi_pi phi_y;

// Fixni kalibrace
theta   =  0.44;
phi     =  0.48;
beta    =  0.9913258984;

// Odhadovane parametry - pocatecni hodnoty (stredy priors)
sigma_e =  6.25;       // ekvivalent originalniho sigma = -6.25
lambda  =  0.0244;
rho_r   =  0.81;
phi_pi  =  2.00;
phi_y   =  0.50;

model(linear);

//**************************************************************************
// Definition of Modelbase Variables in Terms of Original Model Variables
//**************************************************************************

interest   = i*4;
inflation  = pi+pi(-1)+pi(-2)+pi(-3);
inflationq = pi*4;
outputgap  = x;

//**************************************************************************
// Policy Rule (Taylor rule, interest_ = eps_m monetary shock)
//**************************************************************************

interest = rho_r*interest(-1)
         + (1-rho_r)*(phi_pi*inflationq + phi_y*outputgap)
         + interest_;

//**************************************************************************
// IS and hybrid Phillips curve
//**************************************************************************

// Ekvivalent puvodni IS rovnice: sigma = -6.25 <=> -sigma_e = -6.25
x  = -sigma_e*( i - pi(+1) ) + theta * x(-1) + (1-theta) * x(+1) + demand_;
pi = lambda*x + phi * pi(-1) + (1-phi) * beta * pi(+1) + inflation_;

end;

shocks;
var demand_;
stderr 0.63;       // odhadovano jako stderr demand_ (sd_demand)
var inflation_;
stderr 0.4;        // odhadovano jako stderr inflation_ (sd_supply)
var interest_;
stderr 0.4;        // odhadovano jako stderr interest_ (sd_monetary)
end;

varobs outputgap inflationq interest;

// Pozn.: Dynare odhaduje variance exogennich soku jako pseudo-parametry
// stderr <sok>. V tabulkach a textu je mapujeme na jmena z PLAN.md:
// stderr demand_ = sd_demand, stderr inflation_ = sd_supply,
// stderr interest_ = sd_monetary (anualizovany monetarni sok).
estimated_params;
lambda,            gamma_pdf,      0.0244, 0.012, 0.001, 0.12;
sigma_e,           gamma_pdf,      6.25,   3.00,  0.1,   20;
rho_r,             beta_pdf,       0.81,   0.05,  0.30,  0.98;
phi_pi,            gamma_pdf,      2.00,   0.60,  0.05,  5.00;
phi_y,             gamma_pdf,      0.50,   0.35,  0,     3.00;
stderr demand_,    inv_gamma_pdf,  0.63,   0.30,  0.01,  3.00;
stderr inflation_, inv_gamma_pdf,  0.40,   0.20,  0.01,  2.00;
stderr interest_,  inv_gamma_pdf,  0.40,   0.20,  0.01,  2.00;
end;

// Full estimation settings according to PLAN.md (M5).
// For the short M4 smoke test run_estimation.m replaces mh_replic=20000
// by mh_replic=1000 in a temporary copy.
//
// Technicke nastaveni MCMC: posteriorni mod lezi velmi blizko hranice
// determinacy, takze numericky Hessian v modu neni pouzitelny
// (singular/ne PD). Proto je proposal covariance nastavena na prior_variance
// a mh_jscale je snizeno tak, aby kratky M4 test mel rozumnou miru prijeti
// (M4: cca 13-18 %). Pro plny M5 beh (mh_replic=20000) se pouzije stejne
// nastaveni; pripadna dalsi volba fallbacku je popsana v PLAN.md.
estimation(
    datafile='cz_obs.csv',
    mode_compute=6,
    mh_replic=2000,
    mh_nblocks=2,
    mh_drop=0.2,
    MCMC_jumping_covariance='prior_variance',
    mh_init_scale_factor=0.1,
    mh_jscale=0.05,
    nograph
);
