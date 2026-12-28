% policy_params_extracted.m
%
% Explicitni hodnoty parametru extrahovane z NK_CGG99/NK_CGG99_results.mat.
% Nahrazuji chybejici policy_param.mat (PLAN.md, krok 1).
% Hodnoty jsou ulozeny s plnou presnosti z results souboru.
% Odpovida Dynare/extracted_params.csv.

% --- Obecne pravidlo menove politiky (MacroMod Modelbase) ---
cofintintb1 = 0.8103;
cofintintb2 = 0;
cofintintb3 = 0;
cofintintb4 = 0;

cofintinf0  = 0.38780371;
cofintinfb1 = 0;
cofintinfb2 = 0;
cofintinfb3 = 0;
cofintinfb4 = 0;
cofintinff1 = 0;
cofintinff2 = 0;
cofintinff3 = 0;
cofintinff4 = 0;

cofintout   = 0.96572616;
cofintoutb1 = -0.8988;
cofintoutb2 = 0;
cofintoutb3 = 0;
cofintoutb4 = 0;
cofintoutf1 = 0;
cofintoutf2 = 0;
cofintoutf3 = 0;
cofintoutf4 = 0;

cofintoutp   = 0;
cofintoutpb1 = 0;
cofintoutpb2 = 0;
cofintoutpb3 = 0;
cofintoutpb4 = 0;
cofintoutpf1 = 0;
cofintoutpf2 = 0;
cofintoutpf3 = 0;
cofintoutpf4 = 0;

% --- Skalovani a fiskalni parametr Modelbase ---
std_r_      = 1;
std_r_quart = 0.25;
coffispol   = 0;

% --- Strukturalni kalibrace (hybridni CGG99) ---
theta  = 0.44;
sigma  = -6.25;
phi    = 0.48;
lambda = 0.0244;
beta   = 0.991325898389095;

% Odvozene dlouhodobe reakce originalniho pravidla (jen pro priors):
% phi_pi_LR = cofintinf0 / (1 - cofintintb1)                 = 2.0443
% phi_y_LR  = (cofintout + cofintoutb1) / (1 - cofintintb1)   = 0.3528
