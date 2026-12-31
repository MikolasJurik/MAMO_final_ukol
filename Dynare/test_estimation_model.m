% test_estimation_model.m
%
% Staticke testy estimation-ready modelu (Krok 5 / M4) a vystupu M4.
% Staticka kontrola se pousti na finalni sablone CGG99_estimation.mod (M5)
% i na archivovane M4 variante CGG99_estimation_m4_priorvar.mod.
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/test_estimation_model.m')"
%   matlab -batch "run('Dynare/test_estimation_model.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
failures = 0;

fprintf('=== Testy estimation-ready modelu (M4 archiv + M5 final) ===\n');

% 1) Existence souboru
required = {
    'Dynare/CGG99_estimation.mod', ...
    'Dynare/CGG99_estimation_m4_priorvar.mod', ...
    'Dynare/run_estimation.m', ...
    'results/CZ/CGG99_estimation.mod', ...
    'results/CZ/CGG99_estimation_results.mat', ...
    'Dynare/CGG99_estimation_fix_sigma_e.mod', ...
    'results/robustness/fix_sigma_e/CGG99_estimation_fix_sigma_e.mod', ...
    'results/robustness/fix_sigma_e/CGG99_estimation_results.mat', ...
    'results/CZ/m4_test/CGG99_estimation_results.mat', ...
    'results/CZ/m4_test/CGG99_estimation_mode.mat', ...
    'results/CZ/m4_test/posterior_summary.csv', ...
    'results/CZ/m4_test/m4_summary.txt', ...
    'results/CZ/m4_test/run_estimation.log'
};
for k = 1:numel(required)
    if ~exist(fullfile(root, required{k}), 'file')
        fprintf('FAIL: chybi soubor %s\n', required{k});
        failures = failures + 1;
    end
end

% 2) Nacist .mod (finalni M5 i archivovany M4) a pripravit text bez komentaru
mod_targets = {
    'Dynare/CGG99_estimation.mod', 'M5 final'; ...
    'Dynare/CGG99_estimation_m4_priorvar.mod', 'M4 archive'
};
for mt = 1:size(mod_targets, 1)
    mod_rel = mod_targets{mt, 1};
    mod_label = mod_targets{mt, 2};
    mod_txt = fileread(fullfile(root, mod_rel));
lines = regexp(mod_txt, '\r?\n', 'split');
clean_lines = {};
for k = 1:numel(lines)
    code = regexprep(lines{k}, '//.*$', '');
    code = regexprep(code, '%.*$', '');
    code = strtrim(code);
    if ~isempty(code)
        clean_lines{end+1, 1} = code; %#ok<AGROW>
    end
end
code_all = strjoin(clean_lines, ' ');
code_norm = regexprep(code_all, '\s', '');
mod_lower = lower(code_norm);

% 3) Odstraneni starych nepouzitych parametru a zadny load policy_param
if ~isempty(strfind(mod_lower, 'cofint')) || ...
   ~isempty(strfind(mod_lower, 'std_r_')) || ...
   ~isempty(strfind(mod_lower, 'coffispol'))
    fprintf('FAIL: [%s] estimation mod obsahuje stare nepouzivane parametry (cofint*/std_r_*/coffispol)\n', mod_label);
    failures = failures + 1;
end
if ~isempty(strfind(mod_lower, 'load'))
    fprintf('FAIL: [%s] estimation mod obsahuje load (policy_param.mat)\n', mod_label);
    failures = failures + 1;
end
if ~isempty(strfind(mod_lower, 'policy_param'))
    % jen pokud by se objevil mimo komentar (komentare uz jsou odstranene)
    fprintf('FAIL: [%s] estimation mod obsahuje policy_param v kodu\n', mod_label);
    failures = failures + 1;
end

% 4) Fixni kalibrace a rovnice
fixed_tokens = {
    'theta=0.44;', ...
    'phi=0.48;', ...
    'beta=0.9913258984;'
};
for k = 1:numel(fixed_tokens)
    if isempty(strfind(code_norm, fixed_tokens{k}))
        fprintf('FAIL: chybi nebo je jina fixni kalibrace: %s\n', fixed_tokens{k});
        failures = failures + 1;
    end
end
expected_eq = {
    'interest=i*4;', ...
    'inflationq=pi*4;', ...
    'outputgap=x;', ...
    'interest=rho_r*interest(-1)+(1-rho_r)*(phi_pi*inflationq+phi_y*outputgap)+interest_;', ...
    'x=-sigma_e*(i-pi(+1))+theta*x(-1)+(1-theta)*x(+1)+demand_;', ...
    'pi=lambda*x+phi*pi(-1)+(1-phi)*beta*pi(+1)+inflation_;', ...
    'varobsoutputgapinflationqinterest;'
};
for k = 1:numel(expected_eq)
    if isempty(strfind(code_norm, expected_eq{k}))
        fprintf('FAIL: chybi ocekavana rovnice/deklarace: %s\n', expected_eq{k});
        failures = failures + 1;
    end
end
if isempty(strfind(code_norm, 'inflation=pi+pi(-1)+pi(-2)+pi(-3);'))
    fprintf('FAIL: chybi puvodni pomocna promenna inflation\n');
    failures = failures + 1;
end

% 5) Shocks block a priors presne podle PLAN.md
shock_tokens = {
    'vardemand_;stderr0.63;', ...
    'varinflation_;stderr0.4;', ...
    'varinterest_;stderr0.4;'
};
for k = 1:numel(shock_tokens)
    if isempty(strfind(code_norm, shock_tokens{k}))
        fprintf('FAIL: chybi/nesedi shock block: %s\n', shock_tokens{k});
        failures = failures + 1;
    end
end
prior_tokens = {
    'lambda,gamma_pdf,0.0244,0.012,0.001,0.12;', ...
    'sigma_e,gamma_pdf,6.25,3.00,0.1,20;', ...
    'rho_r,beta_pdf,0.81,0.05,0.30,0.98;', ...
    'phi_pi,gamma_pdf,2.00,0.60,0.05,5.00;', ...
    'phi_y,gamma_pdf,0.50,0.35,0,3.00;', ...
    'stderrdemand_,inv_gamma_pdf,0.63,0.30,0.01,3.00;', ...
    'stderrinflation_,inv_gamma_pdf,0.40,0.20,0.01,2.00;', ...
    'stderrinterest_,inv_gamma_pdf,0.40,0.20,0.01,2.00;'
};
for k = 1:numel(prior_tokens)
    if isempty(strfind(code_norm, prior_tokens{k}))
        fprintf('FAIL: chybi/nesedi prior: %s\n', prior_tokens{k});
        failures = failures + 1;
    end
end

% 6) Estimation options v sablone
if mt == 1
    % Finalni M5 (D14)
    opt_tokens = {
        "datafile='cz_obs.csv'", ...
        'mode_compute=6', ...
        'mh_replic=20000', ...
        'mh_nblocks=2', ...
        'mh_drop=0.2', ...
        "MCMC_jumping_covariance='hessian'", ...
        'mh_init_scale_factor=0.1', ...
        'mh_jscale=0.05', ...
        'nograph'
    };
    if ~isempty(strfind(code_norm, 'mode_compute=4')) || ...
            ~isempty(strfind(code_norm, "MCMC_jumping_covariance='prior_variance'"))
        fprintf('FAIL: [%s] finalni mod obsahuje M4 nastaveni\n', mod_label);
        failures = failures + 1;
    end
    if ~strcmp(mod_txt, fileread(fullfile(root, 'results', 'CZ', ...
                                          'CGG99_estimation.mod')))
        fprintf('FAIL: [%s] kopie v results/CZ nesedi s finalni sablonou\n', mod_label);
        failures = failures + 1;
    end
else
    % Archivovany M4 (D12)
    opt_tokens = {
        "datafile='cz_obs.csv'", ...
        'mode_compute=4', ...
        'mh_replic=20000', ...
        'mh_nblocks=2', ...
        'mh_drop=0.2', ...
        "MCMC_jumping_covariance='prior_variance'", ...
        'mh_init_scale_factor=0.1', ...
        'mh_jscale=0.05', ...
        'nograph'
    };
end
for k = 1:numel(opt_tokens)
    if isempty(strfind(code_norm, opt_tokens{k}))
        fprintf('FAIL: [%s] chybi estimation option: %s\n', mod_label, opt_tokens{k});
        failures = failures + 1;
    end
end
end

% 7) Data CSV: header a 48 pozorovani bez chybejicich hodnot
fid = fopen(fullfile(root, 'data_transformed', 'cz_obs.csv'), 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit cz_obs.csv\n');
    failures = failures + 1;
else
    header = fgetl(fid);
    if ~strcmp(strtrim(header), 'date,outputgap,inflationq,interest')
        fprintf('FAIL: neocekavana hlavicka cz_obs.csv: %s\n', header);
        failures = failures + 1;
    end
    n = 0; bad = 0;
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(line, ',');
        if numel(parts) ~= 4
            bad = bad + 1;
        else
            vals = cellfun(@str2double, parts(2:4));
            if any(~isfinite(vals)), bad = bad + 1; end
        end
        n = n + 1;
    end
    fclose(fid);
    if n ~= 48
        fprintf('FAIL: cz_obs.csv ma %d radku, cekano 48\n', n);
        failures = failures + 1;
    end
    if bad > 0
        fprintf('FAIL: cz_obs.csv ma %d chybnych radku\n', bad);
        failures = failures + 1;
    end
end

% 8) Vystup M4: posterior_summary.csv a results .mat
csvp = fullfile(root, 'results', 'CZ', 'm4_test', 'posterior_summary.csv');
fid = fopen(csvp, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit posterior_summary.csv\n');
    failures = failures + 1;
else
    header = fgetl(fid);
    if ~strcmp(strtrim(header), 'parameter,prior_mean,posterior_mean,posterior_std,hpd90_low,hpd90_high')
        fprintf('FAIL: neocekavana hlavicka posterior_summary.csv\n');
        failures = failures + 1;
    end
    n = 0; bad = 0;
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(line, ',');
        if numel(parts) ~= 6 || any(~isfinite(str2double(parts(2:6))))
            bad = bad + 1;
        end
        n = n + 1;
    end
    fclose(fid);
    if n ~= 8
        fprintf('FAIL: posterior_summary.csv ma %d radku, cekano 8\n', n);
        failures = failures + 1;
    end
    if bad > 0
        fprintf('FAIL: posterior_summary.csv ma %d chybnych radku\n', bad);
        failures = failures + 1;
    end
end

res = load(fullfile(root, 'results', 'CZ', 'm4_test', ...
                    'CGG99_estimation_results.mat'));
if ~isfield(res.oo_, 'posterior_mean') || ~isfield(res.oo_, 'posterior_std')
    fprintf('FAIL: results .mat neobsahuje posterior_mean/posterior_std\n');
    failures = failures + 1;
end
if ~isfield(res, 'M_') || ~isfield(res.M_, 'Sigma_e') || any(diag(res.M_.Sigma_e) <= 0)
    fprintf('FAIL: M_.Sigma_e neni kladne definitni\n');
    failures = failures + 1;
end
sum_txt = fileread(fullfile(root, 'results', 'CZ', 'm4_test', 'm4_summary.txt'));
if isempty(strfind(sum_txt, 'Acceptance ratio')) || ~isempty(strfind(sum_txt, 'NaN'))
    fprintf('FAIL: m4_summary.txt nema platnou miru prijeti\n');
    failures = failures + 1;
end

% 9) Schvalena specifikace zobecnenych prioru v ulozenych MAT vystupech
%    (D13): kontrola skutecnych estim_params_ a bayestopt_, nikoli textu .mod.
expected_names = {'demand_', 'inflation_', 'interest_', 'lambda', ...
                  'sigma_e', 'rho_r', 'phi_pi', 'phi_y'};
expected_shape = [4 4 4 2 2 1 2 2];
expected_p1 = [0.63 0.40 0.40 0.0244 6.25 0.81 2.00 0.50];
expected_p2 = [0.30 0.20 0.20 0.012 3.00 0.05 0.60 0.35];
expected_p3 = [0.01 0.01 0.01 0.001 0.10 0.30 0.05 0];
expected_p4 = [3.00 2.00 2.00 0.12 20.0 0.98 5.00 3.00];
mat_targets = {
    'results/CZ/CGG99_estimation_results.mat', 'M5 final', expected_names, expected_shape, expected_p1, expected_p2, expected_p3, expected_p4; ...
    'results/robustness/fix_sigma_e/CGG99_estimation_results.mat', 'M7 fix sigma_e', ...
        {'demand_', 'inflation_', 'interest_', 'lambda', 'rho_r', 'phi_pi', 'phi_y'}, ...
        [4 4 4 2 1 2 2], ...
        [0.63 0.40 0.40 0.0244 0.81 2.00 0.50], ...
        [0.30 0.20 0.20 0.012 0.05 0.60 0.35], ...
        [0.01 0.01 0.01 0.001 0.30 0.05 0], ...
        [3.00 2.00 2.00 0.12 0.98 5.00 3.00]
};
for mt = 1:size(mat_targets, 1)
    mat_rel = mat_targets{mt, 1};
    mat_label = mat_targets{mt, 2};
    exp_names = mat_targets{mt, 3};
    exp_shape = mat_targets{mt, 4};
    exp_p1 = mat_targets{mt, 5};
    exp_p2 = mat_targets{mt, 6};
    exp_p3 = mat_targets{mt, 7};
    exp_p4 = mat_targets{mt, 8};
    rf = load(fullfile(root, mat_rel));
    if ~isfield(rf, 'bayestopt_') || ~isfield(rf, 'estim_params_')
        fprintf('FAIL: [%s] MAT neobsahuje bayestopt_/estim_params_\n', mat_label);
        failures = failures + 1;
        continue;
    end
    bp = rf.bayestopt_;
    ep = rf.estim_params_;
    names = cellfun(@strtrim, cellstr(bp.name), 'UniformOutput', false);
    if numel(names) ~= numel(exp_names)
        fprintf('FAIL: [%s] pocet odhadovanych parametru %d, cekano %d\n', ...
                mat_label, numel(names), numel(exp_names));
        failures = failures + 1;
        continue;
    end
    for k = 1:numel(names)
        idx = find(strcmp(names, exp_names{k}), 1);
        if isempty(idx)
            fprintf('FAIL: [%s] chybi odhadovany parametr %s\n', mat_label, exp_names{k});
            failures = failures + 1;
            continue;
        end
        ok = bp.pshape(idx) == exp_shape(k) && ...
             abs(bp.p1(idx) - exp_p1(k)) < 1e-12 && ...
             abs(bp.p2(idx) - exp_p2(k)) < 1e-12 && ...
             abs(bp.p3(idx) - exp_p3(k)) < 1e-12 && ...
             abs(bp.p4(idx) - exp_p4(k)) < 1e-12 && ...
             bp.p6(idx) > 0 && bp.p7(idx) > 0;
        if ~ok
            fprintf('FAIL: [%s] prior pro %s neodpovida schvalene specifikaci D13\n', ...
                    mat_label, exp_names{k});
            failures = failures + 1;
        end
    end
    % Vsechny radky estim_params_ musi mit init=NaN, lb=-Inf, ub=+Inf;
    % pripadne mezni hodnoty jsou distribuční parametry p3/p4 (D13).
    blocks = {};
    if isfield(ep, 'var_exo') && ~isempty(ep.var_exo), blocks{end+1} = ep.var_exo; end
    if isfield(ep, 'param_vals') && ~isempty(ep.param_vals), blocks{end+1} = ep.param_vals; end
    for b = 1:numel(blocks)
        blk = blocks{b};
        if any(~isnan(blk(:,2))) || any(~isinf(blk(:,3))) || any(blk(:,3) > 0) || ...
                any(~isinf(blk(:,4))) || any(blk(:,4) < 0)
            fprintf('FAIL: [%s] estim_params_ nema init=NaN, lb=-Inf, ub=+Inf\n', mat_label);
            failures = failures + 1;
        end
    end
    if mt == 2
        kse = find(strcmp(rf.M_.param_names, 'sigma_e'), 1);
        if isempty(kse) || abs(rf.M_.params(kse) - 6.25) > 1e-12
            fprintf('FAIL: [%s] sigma_e neni fixovane na 6.25\n', mat_label);
            failures = failures + 1;
        end
    end
end

if failures == 0
    fprintf('ALL TESTS PASSED (M4 estimation model)\n');
else
    error('M4 estimation model tests failed: %d failure(s)', failures);
end
