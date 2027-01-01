function test_robustness()
% test_robustness.m
%
% Overeni M7 robustnostnich vystupu Osoby 3:
%   1) bezhybridni kalibrovana simulace theta=0, phi=0 + srovnani s hybrid;
%   2) citlivostni odhad s fixnim sigma_e=6.25 + srovnani s finalnim M5.
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "addpath('Dynare'); test_robustness()"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
rob_dir = fullfile(root, 'results', 'robustness');
no_dir = fullfile(rob_dir, 'nohybrid');
fix_dir = fullfile(rob_dir, 'fix_sigma_e');
cal_dir = fullfile(root, 'results', 'calibrated');
cz_dir = fullfile(root, 'results', 'CZ');
failures = 0;
fprintf('=== Testy M7 robustnost ===\n');
if exist('OCTAVE_VERSION', 'builtin')
    warning('off', 'all');
    addpath('/usr/lib/dynare/matlab');
    dynare_config();
end

failures = failures + test_nohybrid_mod(root);
failures = failures + test_nohybrid_results(root, rob_dir, no_dir, cal_dir);
failures = failures + test_fix_sigma_e(root, rob_dir, fix_dir, cz_dir);
failures = failures + test_comparisons(rob_dir, fix_dir, cz_dir);
failures = failures + test_graphs_docs(root, rob_dir);
failures = failures + test_cleanliness(root, rob_dir, no_dir, fix_dir);

if failures == 0
    fprintf('ALL TESTS PASSED (M7 robustness)\n');
else
    error('M7 robustness tests failed: %d failure(s)', failures);
end
end

% -------------------------------------------------------------------------
function nfail = test_nohybrid_mod(root)
nfail = 0;
no_mod = fullfile(root, 'Dynare', 'CGG99_calibrated_nohybrid.mod');
cal_mod = fullfile(root, 'Dynare', 'CGG99_calibrated.mod');
if ~exist(no_mod, 'file') || ~exist(cal_mod, 'file')
    fprintf('FAIL: chybi nohybrid nebo calibrated .mod\n');
    nfail = nfail + 1;
    return;
end
tn = fileread(no_mod);
tc = fileread(cal_mod);
% Normalizace: odstranit komentare a radky theta/phi; zbytek musi byt shodny
cn = strip_code_lines(tn);
cc = strip_code_lines(tc);
cn2 = remove_param_line(cn, 'theta');
cn2 = remove_param_line(cn2, 'phi');
cc2 = remove_param_line(cc, 'theta');
cc2 = remove_param_line(cc2, 'phi');
if ~strcmp(cn2, cc2)
    fprintf('FAIL: nohybrid .mod se od calibrated lisi i mimo theta/phi\n');
    nfail = nfail + 1;
else
    fprintf('OK: nohybrid .mod se lisi jen v theta/phi (a komentarich)\n');
end
if isempty(regexp(tn, '(?m)^theta\s*=\s*0\s*;', 'once')) || ...
        isempty(regexp(tn, '(?m)^phi\s*=\s*0\s*;', 'once'))
    fprintf('FAIL: nohybrid nema theta=0 a phi=0\n');
    nfail = nfail + 1;
else
    fprintf('OK: nohybrid theta=0, phi=0\n');
end
if isempty(regexp(tc, '(?m)^theta\s*=\s*0\.44\s*;', 'once')) || ...
        isempty(regexp(tc, '(?m)^phi\s*=\s*0\.48\s*;', 'once'))
    fprintf('FAIL: calibrated nema theta=0.44, phi=0.48\n');
    nfail = nfail + 1;
end
end

% -------------------------------------------------------------------------
function nfail = test_nohybrid_results(root, rob_dir, no_dir, cal_dir)
nfail = 0;
req = {
    fullfile(no_dir, 'CGG99_calibrated_nohybrid_results.mat'), ...
    fullfile(no_dir, 'bk_check.txt'), ...
    fullfile(no_dir, 'eigenvalues.csv'), ...
    fullfile(no_dir, 'moments.csv'), ...
    fullfile(no_dir, 'irfs.csv'), ...
    fullfile(no_dir, 'run_nohybrid.log'), ...
    fullfile(rob_dir, 'hybrid_vs_nohybrid_moments.csv'), ...
    fullfile(rob_dir, 'hybrid_vs_nohybrid_irfs.csv'), ...
    fullfile(rob_dir, 'hybrid_vs_nohybrid_peaks.csv'), ...
    fullfile(rob_dir, 'compare_nohybrid.log')
};
nfail = nfail + check_required(req);
if nfail > 0, return; end

res = load(fullfile(no_dir, 'CGG99_calibrated_nohybrid_results.mat'));
if res.oo_.dr.sdim ~= res.M_.nspred || res.oo_.dr.edim ~= res.M_.nsfwrd || ...
        res.oo_.dr.sdim ~= 16 || res.oo_.dr.edim ~= 10
    fprintf('FAIL: nohybrid BK podminka v .mat nesedi\n');
    nfail = nfail + 1;
else
    fprintf('OK: nohybrid BK v .mat (sdim=16, edim=10)\n');
end
txt = fileread(fullfile(no_dir, 'bk_check.txt'));
must = {'M_.nspred  = 16', 'M_.nsfwrd  = 10', ...
        'oo_.dr.sdim (pocet stabilnich korenu)   = 16', ...
        'oo_.dr.edim (pocet nestabilnich korenu) = 10', ...
        'BK podminka (sdim == nspred a edim == nsfwrd): 1'};
for k = 1:numel(must)
    if isempty(strfind(txt, must{k}))
        fprintf('FAIL: nohybrid bk_check.txt neobsahuje "%s"\n', must{k});
        nfail = nfail + 1;
    end
end
% theta/phi v M_.params modelu
pn = cellfun(@strtrim, cellstr(res.M_.param_names), 'UniformOutput', false);
ip = find(strcmp(pn, 'theta'), 1);
iq = find(strcmp(pn, 'phi'), 1);
if isempty(ip) || isempty(iq) || abs(res.M_.params(ip)) > 1e-12 || abs(res.M_.params(iq)) > 1e-12
    fprintf('FAIL: theta/phi v nohybrid M_.params nejsou 0\n');
    nfail = nfail + 1;
end
if isempty(strfind(fileread(fullfile(no_dir, 'run_nohybrid.log')), 'Stav: OK'))
    fprintf('FAIL: nohybrid run log nema Stav: OK\n');
    nfail = nfail + 1;
end

% Momenty vs .mat
tm = read_table_csv(fullfile(no_dir, 'moments.csv'));
mc = read_moments_local(fullfile(cal_dir, 'moments.csv'));
mn = read_moments_local(fullfile(no_dir, 'moments.csv'));
if ~isequal(mc.variable, mn.variable) || numel(mn.variable) ~= 7
    fprintf('FAIL: nohybrid moments.csv nema stejnou strukturu jako calibrated\n');
    nfail = nfail + 1;
end
vars = string_col(tm, 'variable');
variance = num_col(tm, 'variance');
sd = num_col(tm, 'sd');
endo = cellfun(@strtrim, cellstr(res.M_.endo_names), 'UniformOutput', false);
max_err_m = 0;
for k = 1:numel(vars)
    idx = find(strcmp(endo, vars{k}), 1);
    if isempty(idx)
        fprintf('FAIL: promenna %s neni v M_.endo_names\n', vars{k});
        nfail = nfail + 1;
        continue;
    end
    max_err_m = max(max_err_m, abs(variance(k) - res.oo_.var(idx,idx)));
    max_err_m = max(max_err_m, abs(sd(k) - sqrt(res.oo_.var(idx,idx))));
end
if max_err_m > 1e-10
    fprintf('FAIL: nohybrid moments.csv neodpovida .mat (%.3g)\n', max_err_m);
    nfail = nfail + 1;
else
    fprintf('OK: nohybrid moments.csv odpovida .mat (maxdiff=%.3g)\n', max_err_m);
end
if any(~isfinite(variance)) || any(variance < 0) || any(~isfinite(sd)) || any(sd < 0)
    fprintf('FAIL: nohybrid moments.csv obsahuje nevalidni hodnoty\n');
    nfail = nfail + 1;
end

% IRF vs .mat
rn = read_irfs_local(fullfile(no_dir, 'irfs.csv'));
rc = read_irfs_local(fullfile(cal_dir, 'irfs.csv'));
if numel(rn.value) ~= 3*7*40 || numel(rc.value) ~= numel(rn.value)
    fprintf('FAIL: nohybrid/calibrated irfs.csv nema 840 radku\n');
    nfail = nfail + 1;
end
% bk_check.txt musi uvadet maximum stejne jako exportovane jednotkove IRF.
bk_tok = regexp(txt, 'Max \|IRF\|[^:]*:\s*([0-9.eE+\-]+)', 'tokens', 'once');
if isempty(bk_tok)
    fprintf('FAIL: nohybrid bk_check.txt nema Max |IRF|\n');
    nfail = nfail + 1;
else
    no_irf_max = max(abs(rn.value));
    if ~isfinite(no_irf_max) || abs(str2double(bk_tok{1}) - no_irf_max) > 1e-8
        fprintf('FAIL: nohybrid bk_check.txt max |IRF| (%.10g) nesedi s irfs.csv (%.10g)\n', ...
            str2double(bk_tok{1}), no_irf_max);
        nfail = nfail + 1;
    end
end
max_err_irf = 0;
for k = 1:numel(rn.value)
    fname = [rn.variable{k} '_' rn.shock{k}];
    if ~isfield(res.oo_.irfs, fname)
        fprintf('FAIL: chybi IRF %s v .mat\n', fname);
        nfail = nfail + 1;
        continue;
    end
    y = res.oo_.irfs.(fname);
    sd_sh = shock_sd_from_mat(res, rn.shock{k});
    if ~isfinite(sd_sh) || sd_sh <= 0
        fprintf('FAIL: chybi stderr pro sok %s v .mat\n', rn.shock{k});
        nfail = nfail + 1;
        continue;
    end
    per = rn.period(k);
    if per < 1 || per > numel(y)
        fprintf('FAIL: neplatne obdobi IRF %s\n', fname);
        nfail = nfail + 1;
        continue;
    end
    % Export je normalizovany na jednotkove soky (D18): raw oo_.irfs je 1-SD.
    max_err_irf = max(max_err_irf, abs(rn.value(k) - y(per)/sd_sh));
end
if max_err_irf > 1e-10
    fprintf('FAIL: nohybrid irfs.csv neodpovida .mat (normalizace na jednotkove soky) (%.3g)\n', max_err_irf);
    nfail = nfail + 1;
else
    fprintf('OK: nohybrid irfs.csv odpovida .mat / stderr (maxdiff=%.3g)\n', max_err_irf);
end
if any(~isfinite(rn.value)) || any(~isfinite(rc.value))
    fprintf('FAIL: nohybrid/calibrated irfs obsahuje nefinite hodnoty\n');
    nfail = nfail + 1;
end
% Regresni kontrola: kalibrovane a nohybrid IRF jsou jednotkove soky (D18).
% demand_ -> outputgap v t=1: raw 0.28823655354578515/0.63, resp. 0.25677708918633546/0.63.
cal_u = get_irf_value(rc, 'demand_', 'outputgap', 1);
noh_u = get_irf_value(rn, 'demand_', 'outputgap', 1);
if abs(cal_u - 0.45751833896156374) > 1e-8 || ...
        abs(noh_u - 0.4075826812481515) > 1e-8
    fprintf('FAIL: hybrid/nohybrid IRF nejsou spravne normalizovane na jednotkove soky (%.6g, %.6g)\n', ...
        cal_u, noh_u);
    nfail = nfail + 1;
else
    fprintf('OK: hybrid/nohybrid IRF jsou jednotkove soky (D18)\n');
end
% Znamkova kotva monetarniho soku (Z3): kalibrace/nohybrid maji v t=1 zapornou
% reakci sazby (endogenni reakce Taylorova pravidla prevazi primy sok), finalni
% M5 kladnou. Kotvy chrani znaminkovou konvenci exportu pred tichym prevracenim.
cal_i = get_irf_value(rc, 'interest_', 'interest', 1);
noh_i = get_irf_value(rn, 'interest_', 'interest', 1);
fin_r = read_irfs_local(fullfile(rob_dir, 'final_m5', 'irfs.csv'));
fin_i = get_irf_value(fin_r, 'interest_', 'interest', 1);
if abs(cal_i - (-0.43485235454892784)) > 1e-8 || ...
        abs(noh_i - (-0.2268882026985466)) > 1e-8 || ...
        abs(fin_i - 0.924000982461319) > 1e-8
    fprintf('FAIL: Z3 znaminkove kotvy monetarniho soku nesedi (cal=%.6g, nohybrid=%.6g, final=%.6g)\n', ...
        cal_i, noh_i, fin_i);
    nfail = nfail + 1;
else
    fprintf('OK: Z3 znaminkove kotvy monetarniho soku (calibrated/nohybrid zaporne, final kladne)\n');
end

% Srovnani momentu: odvozeni od zdrojovych tabulek
tcmp = read_table_csv(fullfile(rob_dir, 'hybrid_vs_nohybrid_moments.csv'));
if size(tcmp.rows,1) ~= 7
    fprintf('FAIL: hybrid_vs_nohybrid_moments.csv nema 7 radku\n');
    nfail = nfail + 1;
end
max_err_mc = 0;
for k = 1:size(tcmp.rows,1)
    vn = tcmp.rows{k}{col_idx(tcmp, 'variable')};
    jc = find(strcmp(mc.variable, vn), 1);
    jn = find(strcmp(mn.variable, vn), 1);
    if isempty(jc) || isempty(jn)
        fprintf('FAIL: promenna %s chybi ve zdrojovych momentech\n', vn);
        nfail = nfail + 1;
        continue;
    end
    hv = str2double(tcmp.rows{k}{col_idx(tcmp, 'hybrid_variance')});
    hs = str2double(tcmp.rows{k}{col_idx(tcmp, 'hybrid_sd')});
    nv = str2double(tcmp.rows{k}{col_idx(tcmp, 'nohybrid_variance')});
    ns = str2double(tcmp.rows{k}{col_idx(tcmp, 'nohybrid_sd')});
    vd = str2double(tcmp.rows{k}{col_idx(tcmp, 'var_diff_nohybrid_minus_hybrid')});
    sdiff = str2double(tcmp.rows{k}{col_idx(tcmp, 'sd_diff_nohybrid_minus_hybrid')});
    pct = str2double(tcmp.rows{k}{col_idx(tcmp, 'sd_pct_change')});
    max_err_mc = max([max_err_mc, abs(hv-mc.variance(jc)), abs(hs-mc.sd(jc)), ...
        abs(nv-mn.variance(jn)), abs(ns-mn.sd(jn)), ...
        abs(vd-(mn.variance(jn)-mc.variance(jc))), ...
        abs(sdiff-(mn.sd(jn)-mc.sd(jc))), ...
        abs(pct-100*sdiff/mc.sd(jc))]);
end
if max_err_mc > 1e-10
    fprintf('FAIL: hybrid_vs_nohybrid_moments.csv nekonzistentni (%.3g)\n', max_err_mc);
    nfail = nfail + 1;
else
    fprintf('OK: hybrid_vs_nohybrid_moments.csv odvozeno ze zdroju\n');
end

% Srovnani IRF: odvozeni od zdrojovych IRF
tir = read_table_csv(fullfile(rob_dir, 'hybrid_vs_nohybrid_irfs.csv'));
if size(tir.rows,1) ~= 840
    fprintf('FAIL: hybrid_vs_nohybrid_irfs.csv nema 840 radku\n');
    nfail = nfail + 1;
end
max_err_ic = 0;
for k = 1:size(tir.rows,1)
    sh = tir.rows{k}{col_idx(tir, 'shock')};
    vn = tir.rows{k}{col_idx(tir, 'variable')};
    per = str2double(tir.rows{k}{col_idx(tir, 'period')});
    hv = str2double(tir.rows{k}{col_idx(tir, 'hybrid')});
    nv = str2double(tir.rows{k}{col_idx(tir, 'nohybrid')});
    dv = str2double(tir.rows{k}{col_idx(tir, 'diff_nohybrid_minus_hybrid')});
    htrue = get_irf_value(rc, sh, vn, per);
    ntrue = get_irf_value(rn, sh, vn, per);
    if ~isfinite(htrue) || ~isfinite(ntrue)
        fprintf('FAIL: chybi zdrojovy IRF %s/%s/%d\n', sh, vn, per);
        nfail = nfail + 1;
        continue;
    end
    max_err_ic = max([max_err_ic, abs(hv-htrue), abs(nv-ntrue), ...
        abs(dv-(ntrue-htrue))]);
end
if max_err_ic > 1e-10
    fprintf('FAIL: hybrid_vs_nohybrid_irfs.csv nekonzistentni (%.3g)\n', max_err_ic);
    nfail = nfail + 1;
else
    fprintf('OK: hybrid_vs_nohybrid_irfs.csv odvozeno ze zdroju\n');
end

% Vrcholy IRF: odvozeni od zdrojovych IRF
tpk = read_table_csv(fullfile(rob_dir, 'hybrid_vs_nohybrid_peaks.csv'));
if size(tpk.rows,1) ~= 21
    fprintf('FAIL: hybrid_vs_nohybrid_peaks.csv nema 21 radku\n');
    nfail = nfail + 1;
end
max_err_pk = 0;
for k = 1:size(tpk.rows,1)
    sh = tpk.rows{k}{col_idx(tpk, 'shock')};
    vn = tpk.rows{k}{col_idx(tpk, 'variable')};
    [vh, ph] = get_irf_series(rc, sh, vn);
    [vnv, pn] = get_irf_series(rn, sh, vn);
    if isempty(vh) || isempty(vnv)
        fprintf('FAIL: chybi IRF serie pro vrchol %s/%s\n', sh, vn);
        nfail = nfail + 1;
        continue;
    end
    [ah, ih] = max(abs(vh));
    [an, in] = max(abs(vnv));
    max_err_pk = max([max_err_pk, ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'hybrid_peak_value')}) - vh(ih)), ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'hybrid_peak_abs')}) - ah), ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'hybrid_peak_period')}) - ph(ih)), ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'nohybrid_peak_value')}) - vnv(in)), ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'nohybrid_peak_abs')}) - an), ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'nohybrid_peak_period')}) - pn(in)), ...
        abs(str2double(tpk.rows{k}{col_idx(tpk, 'ratio_nohybrid_over_hybrid_peak_abs')}) - an/ah)]);
end
if max_err_pk > 1e-10
    fprintf('FAIL: hybrid_vs_nohybrid_peaks.csv nekonzistentni (%.3g)\n', max_err_pk);
    nfail = nfail + 1;
else
    fprintf('OK: hybrid_vs_nohybrid_peaks.csv odvozeno ze zdroju\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_fix_sigma_e(root, rob_dir, fix_dir, cz_dir)
nfail = 0;
req = {
    fullfile(fix_dir, 'CGG99_estimation_results.mat'), ...
    fullfile(fix_dir, 'CGG99_estimation_mode.mat'), ...
    fullfile(fix_dir, 'CGG99_estimation_fix_sigma_e.mod'), ...
    fullfile(fix_dir, 'estimation.log'), ...
    fullfile(fix_dir, 'posterior_summary.csv'), ...
    fullfile(fix_dir, 'posterior_mean.csv'), ...
    fullfile(fix_dir, 'm7_summary.txt'), ...
    fullfile(fix_dir, 'run_estimation.log'), ...
    fullfile(fix_dir, 'm5_convergence_check.txt'), ...
    fullfile(fix_dir, 'geweke_diagnostics.csv'), ...
    fullfile(fix_dir, 'mcmc_convergence.csv'), ...
    fullfile(fix_dir, 'irfs.csv'), ...
    fullfile(rob_dir, 'final_m5', 'irfs.csv'), ...
    fullfile(rob_dir, 'fix_sigma_e_vs_final_parameters.csv'), ...
    fullfile(rob_dir, 'fix_sigma_e_vs_final_irfs.csv'), ...
    fullfile(rob_dir, 'fix_sigma_e_vs_final_peaks.csv'), ...
    fullfile(rob_dir, 'fix_sigma_e_vs_final_peaks_sdshock.csv'), ...
    fullfile(rob_dir, 'compare_fix_sigma_e.log')
};
nfail = nfail + check_required(req);
if nfail > 0, return; end

% Sablona: shoda kopie a D14 / fixni sigma_e v .mod
m1 = fileread(fullfile(root, 'Dynare', 'CGG99_estimation_fix_sigma_e.mod'));
m2 = fileread(fullfile(fix_dir, 'CGG99_estimation_fix_sigma_e.mod'));
if ~strcmp(m1, m2)
    fprintf('FAIL: kopie fix_sigma_e .mod v results/robustness nesedi s Dynare/\n');
    nfail = nfail + 1;
end
must_mod = {'mode_compute=6', 'mh_replic=20000', 'mh_nblocks=2', ...
            'mh_drop=0.2', "MCMC_jumping_covariance='hessian'", ...
            'sigma_e =  6.25'};
for k = 1:numel(must_mod)
    if isempty(strfind(m1, must_mod{k}))
        fprintf('FAIL: fix_sigma_e .mod neobsahuje "%s"\n', must_mod{k});
        nfail = nfail + 1;
    end
end
idx_est = strfind(m1, sprintf('\nestimated_params;'));
idx_end = strfind(m1, sprintf('\nend;'));
if ~isempty(idx_est)
    blk = m1(idx_est(1):min([idx_end(idx_end>idx_est(1)), numel(m1)]));
    if ~isempty(strfind(blk, 'sigma_e'))
        fprintf('FAIL: sigma_e je v estimated_params blocku\n');
        nfail = nfail + 1;
    end
    n_est = numel(strfind(blk, ';')) - numel(strfind(blk, 'end;'));
    % pocet radku s priors v bloku (radky obsahujici _pdf)
    lines = strsplit(blk, sprintf('\n'));
    n_prior = 0;
    for k = 1:numel(lines)
        if ~isempty(strfind(lines{k}, '_pdf'))
            n_prior = n_prior + 1;
        end
    end
    if n_prior ~= 7
        fprintf('FAIL: fix_sigma_e .mod nema 7 estimated params (ma %d)\n', n_prior);
        nfail = nfail + 1;
    else
        fprintf('OK: fix_sigma_e .mod ma 7 estimated params bez sigma_e\n');
    end
else
    fprintf('FAIL: fix_sigma_e .mod nema estimated_params\n');
    nfail = nfail + 1;
end

% Vysledkovy .mat: options, parametry, fixni sigma_e
res = load(fullfile(fix_dir, 'CGG99_estimation_results.mat'));
if res.options_.mh_replic ~= 20000 || res.options_.mh_nblck ~= 2 || ...
        abs(res.options_.mh_drop - 0.2) > 1e-12 || ...
        res.options_.mode_compute ~= 6 || ...
        ~strcmp(res.options_.MCMC_jumping_covariance, 'hessian')
    fprintf('FAIL: fix_sigma_e nema D14 nastaveni MCMC\n');
    nfail = nfail + 1;
else
    fprintf('OK: fix_sigma_e ma D14 nastaveni MCMC\n');
end
bnames = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
if any(strcmp(bnames, 'sigma_e')) || numel(bnames) ~= 7
    fprintf('FAIL: sigma_e neni fixovany nebo pocet odhadovanych parametru neni 7\n');
    nfail = nfail + 1;
else
    fprintf('OK: fix_sigma_e odhaduje 7 parametru, sigma_e je fixni\n');
end
pm_names = cellfun(@strtrim, cellstr(res.M_.param_names), 'UniformOutput', false);
isig = find(strcmp(pm_names, 'sigma_e'), 1);
if isempty(isig) || abs(res.M_.params(isig) - 6.25) > 1e-12
    fprintf('FAIL: M_.params sigma_e neni 6.25\n');
    nfail = nfail + 1;
else
    fprintf('OK: M_.params sigma_e = 6.25\n');
end

% Posterior summary vs oo_
ts = read_table_csv(fullfile(fix_dir, 'posterior_summary.csv'));
if size(ts.rows,1) ~= 7
    fprintf('FAIL: fix_sigma_e posterior_summary.csv nema 7 radku\n');
    nfail = nfail + 1;
end
max_err_ps = 0;
for k = 1:size(ts.rows,1)
    nm = ts.rows{k}{col_idx(ts, 'parameter')};
    switch nm
        case 'sd_demand', oo_nm = 'demand_';
        case 'sd_supply', oo_nm = 'inflation_';
        case 'sd_monetary', oo_nm = 'interest_';
        otherwise, oo_nm = nm;
    end
    if isfield(res.oo_.posterior_mean, 'parameters') && isfield(res.oo_.posterior_mean.parameters, oo_nm)
        md = res.oo_.posterior_median.parameters.(oo_nm);
        lo = res.oo_.posterior_hpdinf.parameters.(oo_nm);
        hi = res.oo_.posterior_hpdsup.parameters.(oo_nm);
    else
        md = res.oo_.posterior_median.shocks_std.(oo_nm);
        lo = res.oo_.posterior_hpdinf.shocks_std.(oo_nm);
        hi = res.oo_.posterior_hpdsup.shocks_std.(oo_nm);
    end
    if isfield(res.oo_.posterior_mean, 'parameters') && isfield(res.oo_.posterior_mean.parameters, oo_nm)
        vals = [res.oo_.posterior_mean.parameters.(oo_nm), md, ...
                res.oo_.posterior_std.parameters.(oo_nm), lo, hi];
    else
        vals = [res.oo_.posterior_mean.shocks_std.(oo_nm), md, ...
                res.oo_.posterior_std.shocks_std.(oo_nm), lo, hi];
    end
    csvv = [str2double(ts.rows{k}{col_idx(ts, 'posterior_mean')}), ...
            str2double(ts.rows{k}{col_idx(ts, 'posterior_median')}), ...
            str2double(ts.rows{k}{col_idx(ts, 'posterior_std')}), ...
            str2double(ts.rows{k}{col_idx(ts, 'hpd90_low')}), ...
            str2double(ts.rows{k}{col_idx(ts, 'hpd90_high')})];
    max_err_ps = max(max_err_ps, max(abs(vals - csvv)));
end
if max_err_ps > 1e-10
    fprintf('FAIL: posterior_summary.csv neodpovida .mat (%.3g)\n', max_err_ps);
    nfail = nfail + 1;
else
    fprintf('OK: posterior_summary.csv odpovida .mat (maxdiff=%.3g)\n', max_err_ps);
end
% posterior_mean.csv
tpm = read_table_csv(fullfile(fix_dir, 'posterior_mean.csv'));
pm_names_csv = string_col(tpm, 'parameter');
pm_vals_csv = num_col(tpm, 'posterior_mean');
if numel(pm_names_csv) ~= 8 || ~any(strcmp(pm_names_csv, 'sigma_e'))
    fprintf('FAIL: posterior_mean.csv nema 8 radku vcetne sigma_e\n');
    nfail = nfail + 1;
end
isig = find(strcmp(pm_names_csv, 'sigma_e'), 1);
if isempty(isig) || abs(pm_vals_csv(isig) - 6.25) > 1e-12
    fprintf('FAIL: posterior_mean.csv sigma_e neni 6.25\n');
    nfail = nfail + 1;
end
for k = 1:size(ts.rows,1)
    nm = ts.rows{k}{col_idx(ts, 'parameter')};
    val = str2double(ts.rows{k}{col_idx(ts, 'posterior_mean')});
    j = find(strcmp(pm_names_csv, nm), 1);
    if isempty(j) || abs(pm_vals_csv(j) - val) > 1e-12
        fprintf('FAIL: posterior_mean.csv nesedi se summary pro %s\n', nm);
        nfail = nfail + 1;
    end
end

% Konvergencni soubory
chk = fileread(fullfile(fix_dir, 'm5_convergence_check.txt'));
if isempty(strfind(chk, 'OVERALL: PASS'))
    fprintf('FAIL: fix_sigma_e konvergencni kontrola neni PASS\n');
    nfail = nfail + 1;
else
    fprintf('OK: fix_sigma_e konvergencni kontrola PASS\n');
end
tmc = read_table_csv(fullfile(fix_dir, 'mcmc_convergence.csv'));
if size(tmc.rows,1) ~= 7
    fprintf('FAIL: mcmc_convergence.csv fix_sigma_e nema 7 radku\n');
    nfail = nfail + 1;
end
if any(num_col(tmc, 'split_rhat') >= 1.10) || any(num_col(tmc, 'ess_total') <= 50)
    fprintf('FAIL: mcmc_convergence.csv nesplnuje R-hat < 1.10 / ESS > 50\n');
    nfail = nfail + 1;
else
    fprintf('OK: mcmc_convergence.csv R-hat < 1.10 a ESS > 50\n');
end
if any(~isfinite(num_col(tmc, 'split_rhat'))) || any(~isfinite(num_col(tmc, 'ess_total')))
    fprintf('FAIL: mcmc_convergence.csv obsahuje nefinite hodnoty\n');
    nfail = nfail + 1;
end
tg = read_table_csv(fullfile(fix_dir, 'geweke_diagnostics.csv'));
if size(tg.rows,1) ~= 14
    fprintf('FAIL: geweke_diagnostics.csv fix_sigma_e nema 14 radku\n');
    nfail = nfail + 1;
end
prob = num_col(tg, 'problematic');
if sum(prob) > 0.25 * numel(prob)
    fprintf('FAIL: Geweke problematickych paru > 25%%\n');
    nfail = nfail + 1;
else
    fprintf('OK: Geweke problematickych paru %d/%d\n', sum(prob), numel(prob));
end
for k = 1:size(tg.rows,1)
    vals = [str2double(tg.rows{k}{col_idx(tg, 'p_no_taper')}), ...
            str2double(tg.rows{k}{col_idx(tg, 'p_taper4')}), ...
            str2double(tg.rows{k}{col_idx(tg, 'p_taper8')}), ...
            str2double(tg.rows{k}{col_idx(tg, 'p_taper15')})];
    if any(~isfinite(vals)) || any(vals < 0) || any(vals > 1)
        fprintf('FAIL: nevalidni Geweke p-hodnota\n');
        nfail = nfail + 1;
    end
end
% m7_summary acceptance vs record
hist = load(fullfile(fix_dir, 'metropolis', 'CGG99_estimation_mh_history_0.mat'));
acc_rec = hist.record.AcceptanceRatio;
ms = fileread(fullfile(fix_dir, 'm7_summary.txt'));
line = '';
tok = regexp(ms, 'Acceptance ratio \(chain 1\.\.n\):([^\n]+)', 'tokens', 'once');
if ~isempty(tok)
    acc_txt = str2double(strtrim(strsplit(strtrim(tok{1}), ' ')));
    if numel(acc_txt) ~= numel(acc_rec) || max(abs(acc_txt - acc_rec)) > 1e-4
        fprintf('FAIL: acceptance v m7_summary nesedi s MH history\n');
        nfail = nfail + 1;
    else
        fprintf('OK: acceptance v m7_summary odpovida MH history\n');
    end
else
    fprintf('FAIL: m7_summary nema Acceptance ratio\n');
    nfail = nfail + 1;
end
% finalni M5 nebylo prepsano
fps = read_table_csv(fullfile(cz_dir, 'posterior_summary.csv'));
if size(fps.rows,1) ~= 8
    fprintf('FAIL: finalni M5 posterior_summary.csv nema 8 radku\n');
    nfail = nfail + 1;
else
    fprintf('OK: finalni M5 posterior_summary.csv nedotcena (8 parametru)\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_comparisons(rob_dir, fix_dir, cz_dir)
nfail = 0;
% Metadata IRF vs posterior_mean.csv
for pair = { ...
    {'final_m5', fullfile(cz_dir, 'posterior_mean.csv')}, ...
    {'fix_sigma_e', fullfile(fix_dir, 'posterior_mean.csv')}}
    d = pair{1}{1};
    src = pair{1}{2};
    meta = fullfile(rob_dir, d, 'irfs_posterior_mean_used.csv');
    if ~exist(meta, 'file') || ~strcmp(fileread(meta), fileread(src))
        fprintf('FAIL: IRF metadata pro %s neodpovida posterior_mean.csv\n', d);
        nfail = nfail + 1;
    else
        fprintf('OK: IRF metadata pro %s odpovida posterior_mean.csv\n', d);
    end
end
fin = read_irfs_local(fullfile(rob_dir, 'final_m5', 'irfs.csv'));
fix = read_irfs_local(fullfile(fix_dir, 'irfs.csv'));
if numel(fin.value) ~= 840 || numel(fix.value) ~= 840
    fprintf('FAIL: IRF final/fix nema 840 radku\n');
    nfail = nfail + 1;
end
if any(~isfinite(fin.value)) || any(~isfinite(fix.value))
    fprintf('FAIL: IRF final/fix obsahuje nefinite hodnoty\n');
    nfail = nfail + 1;
end

% Srovnani parametru
tc = read_table_csv(fullfile(rob_dir, 'fix_sigma_e_vs_final_parameters.csv'));
tf = read_table_csv(fullfile(cz_dir, 'posterior_summary.csv'));
tx = read_table_csv(fullfile(fix_dir, 'posterior_summary.csv'));
if size(tc.rows,1) < 8
    fprintf('FAIL: fix_sigma_e_vs_final_parameters.csv nema alespon 8 radku\n');
    nfail = nfail + 1;
end
params = {};
for k = 1:size(tc.rows,1)
    params{k,1} = tc.rows{k}{col_idx(tc, 'parameter')}; %#ok<AGROW>
end
if ~any(strcmp(params, 'phi_pi')) || ~any(strcmp(params, 'lambda'))
    fprintf('FAIL: chybi phi_pi/lambda ve srovnani parametru\n');
    nfail = nfail + 1;
end
max_err_pc = 0;
for k = 1:size(tc.rows,1)
    pn = params{k};
    i1 = find(strcmp(strfld(tf, 'parameter'), pn), 1);
    i2 = find(strcmp(strfld(tx, 'parameter'), pn), 1);
    if strcmp(pn, 'sigma_e')
        if abs(str2double(tc.rows{k}{col_idx(tc, 'fix_sigma_e_mean')}) - 6.25) > 1e-12
            fprintf('FAIL: v srovnani parametru nema sigma_e fixni 6.25\n');
            nfail = nfail + 1;
        end
        if isempty(strfind(tc.rows{k}{col_idx(tc, 'note')}, 'fixed at 6.25'))
            fprintf('FAIL: v srovnani parametru chybi poznamka fixed at 6.25\n');
            nfail = nfail + 1;
        end
    elseif ~isempty(i2)
        xvals = [str2double(tx.rows{i2}{col_idx(tx, 'posterior_mean')}), ...
                 str2double(tx.rows{i2}{col_idx(tx, 'posterior_median')}), ...
                 str2double(tx.rows{i2}{col_idx(tx, 'posterior_std')}), ...
                 str2double(tx.rows{i2}{col_idx(tx, 'hpd90_low')}), ...
                 str2double(tx.rows{i2}{col_idx(tx, 'hpd90_high')})];
        cvals = [str2double(tc.rows{k}{col_idx(tc, 'fix_sigma_e_mean')}), ...
                 str2double(tc.rows{k}{col_idx(tc, 'fix_sigma_e_median')}), ...
                 str2double(tc.rows{k}{col_idx(tc, 'fix_sigma_e_sd')}), ...
                 str2double(tc.rows{k}{col_idx(tc, 'fix_sigma_e_hpd90_low')}), ...
                 str2double(tc.rows{k}{col_idx(tc, 'fix_sigma_e_hpd90_high')})];
        max_err_pc = max(max_err_pc, max(abs(xvals - cvals)));
    end
    if ~isempty(i1)
        fvals = [str2double(tf.rows{i1}{col_idx(tf, 'posterior_mean')}), ...
                 str2double(tf.rows{i1}{col_idx(tf, 'posterior_median')}), ...
                 str2double(tf.rows{i1}{col_idx(tf, 'posterior_std')}), ...
                 str2double(tf.rows{i1}{col_idx(tf, 'hpd90_low')}), ...
                 str2double(tf.rows{i1}{col_idx(tf, 'hpd90_high')})];
        cv = [str2double(tc.rows{k}{col_idx(tc, 'final_mean')}), ...
              str2double(tc.rows{k}{col_idx(tc, 'final_median')}), ...
              str2double(tc.rows{k}{col_idx(tc, 'final_sd')}), ...
              str2double(tc.rows{k}{col_idx(tc, 'final_hpd90_low')}), ...
              str2double(tc.rows{k}{col_idx(tc, 'final_hpd90_high')})];
        max_err_pc = max(max_err_pc, max(abs(fvals - cv)));
    end
end
if max_err_pc > 1e-10
    fprintf('FAIL: srovnani parametru neodpovida posterior_summary (%.3g)\n', max_err_pc);
    nfail = nfail + 1;
else
    fprintf('OK: srovnani parametru odpovida posterior_summary (maxdiff=%.3g)\n', max_err_pc);
end

% Srovnani IRF
ti = read_table_csv(fullfile(rob_dir, 'fix_sigma_e_vs_final_irfs.csv'));
if size(ti.rows,1) ~= 840
    fprintf('FAIL: fix_sigma_e_vs_final_irfs.csv nema 840 radku\n');
    nfail = nfail + 1;
end
max_err_ir = 0;
for k = 1:size(ti.rows,1)
    sh = ti.rows{k}{col_idx(ti, 'shock')};
    vn = ti.rows{k}{col_idx(ti, 'variable')};
    per = str2double(ti.rows{k}{col_idx(ti, 'period')});
    fv = str2double(ti.rows{k}{col_idx(ti, 'final_m5')});
    xv = str2double(ti.rows{k}{col_idx(ti, 'fix_sigma_e')});
    dv = str2double(ti.rows{k}{col_idx(ti, 'diff_fix_minus_final')});
    ftrue = get_irf_value(fin, sh, vn, per);
    xtrue = get_irf_value(fix, sh, vn, per);
    if ~isfinite(ftrue) || ~isfinite(xtrue)
        fprintf('FAIL: chybi zdrojovy IRF pro srovnani %s/%s/%d\n', sh, vn, per);
        nfail = nfail + 1;
        continue;
    end
    max_err_ir = max([max_err_ir, abs(fv-ftrue), abs(xv-xtrue), abs(dv-(xtrue-ftrue))]);
end
if max_err_ir > 1e-10
    fprintf('FAIL: fix_sigma_e_vs_final_irfs.csv nekonzistentni (%.3g)\n', max_err_ir);
    nfail = nfail + 1;
else
    fprintf('OK: fix_sigma_e_vs_final_irfs.csv odvozeno ze zdroju\n');
end

% Vrcholy IRF jednotkove soky
tp = read_table_csv(fullfile(rob_dir, 'fix_sigma_e_vs_final_peaks.csv'));
if size(tp.rows,1) ~= 21
    fprintf('FAIL: fix_sigma_e_vs_final_peaks.csv nema 21 radku\n');
    nfail = nfail + 1;
end
max_err = 0;
for k = 1:size(tp.rows,1)
    sh = tp.rows{k}{col_idx(tp, 'shock')};
    vn = tp.rows{k}{col_idx(tp, 'variable')};
    [vf, pf] = get_irf_series(fin, sh, vn);
    [vx, px] = get_irf_series(fix, sh, vn);
    if isempty(vf) || isempty(vx)
        fprintf('FAIL: chybi IRF pro vrchol %s/%s\n', sh, vn);
        nfail = nfail + 1;
        continue;
    end
    [af, ifm] = max(abs(vf));
    [ax, ixm] = max(abs(vx));
    max_err = max([max_err, ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'final_peak_value')}) - vf(ifm)), ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'final_peak_abs')}) - af), ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'final_peak_period')}) - pf(ifm)), ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'fix_sigma_e_peak_value')}) - vx(ixm)), ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'fix_sigma_e_peak_abs')}) - ax), ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'fix_sigma_e_peak_period')}) - px(ixm)), ...
        abs(str2double(tp.rows{k}{col_idx(tp, 'ratio_fix_over_final_peak_abs')}) - ax/af)]);
end
if max_err > 1e-10
    fprintf('FAIL: fix_sigma_e_vs_final_peaks.csv nekonzistentni (%.3g)\n', max_err);
    nfail = nfail + 1;
else
    fprintf('OK: fix_sigma_e_vs_final_peaks.csv odvozeno ze zdroju\n');
end
% Regresni kontrola F-01: peaks.csv musi byt jednotkove soky (D18).
% demand_ -> outputgap: final 1.6248045010498988, fix 0.68759904881156653.
selp = find(strcmp(strfld(tp, 'shock'), 'demand_') & ...
    strcmp(strfld(tp, 'variable'), 'outputgap'), 1);
if isempty(selp)
    fprintf('FAIL: chybi demand_/outputgap v peaks.csv\n');
    nfail = nfail + 1;
else
    fu = str2double(tp.rows{selp}{col_idx(tp, 'final_peak_abs')});
    xu = str2double(tp.rows{selp}{col_idx(tp, 'fix_sigma_e_peak_abs')});
    if abs(fu - 1.6248045010498988) > 1e-6 || ...
            abs(xu - 0.68759904881156653) > 1e-6
        fprintf('FAIL: fix_sigma_e_vs_final_peaks.csv neni v jednotkovych socich (%.6g, %.6g)\n', ...
            fu, xu);
        nfail = nfail + 1;
    else
        fprintf('OK: fix_sigma_e_vs_final_peaks.csv je v jednotkovych socich (D18)\n');
    end
end

% Vrcholy IRF pri posteriornich SD socich
tps = read_table_csv(fullfile(rob_dir, 'fix_sigma_e_vs_final_peaks_sdshock.csv'));
if size(tps.rows,1) ~= 21
    fprintf('FAIL: fix_sigma_e_vs_final_peaks_sdshock.csv nema 21 radku\n');
    nfail = nfail + 1;
end
pmf = read_mean_local(fullfile(cz_dir, 'posterior_mean.csv'));
pmx = read_mean_local(fullfile(fix_dir, 'posterior_mean.csv'));
max_err = 0;
for k = 1:size(tps.rows,1)
    sh = tps.rows{k}{col_idx(tps, 'shock')};
    vn = tps.rows{k}{col_idx(tps, 'variable')};
    [vf, pf] = get_irf_series(fin, sh, vn);
    [vx, px] = get_irf_series(fix, sh, vn);
    if isempty(vf) || isempty(vx)
        nfail = nfail + 1;
        continue;
    end
    sdf = shock_sd(pmf, sh);
    sdx = shock_sd(pmx, sh);
    if ~isfinite(sdf) || ~isfinite(sdx)
        fprintf('FAIL: chybi SD pro sok %s\n', sh);
        nfail = nfail + 1;
        continue;
    end
    vf2 = vf * sdf;
    vx2 = vx * sdx;
    [af, ifm] = max(abs(vf2));
    [ax, ixm] = max(abs(vx2));
    max_err = max([max_err, ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'final_peak_value')}) - vf2(ifm)), ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'final_peak_abs')}) - af), ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'final_peak_period')}) - pf(ifm)), ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'fix_sigma_e_peak_value')}) - vx2(ixm)), ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'fix_sigma_e_peak_abs')}) - ax), ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'fix_sigma_e_peak_period')}) - px(ixm)), ...
        abs(str2double(tps.rows{k}{col_idx(tps, 'ratio_fix_over_final_peak_abs')}) - ax/af)]);
end
if max_err > 1e-10
    fprintf('FAIL: fix_sigma_e_vs_final_peaks_sdshock.csv nekonzistentni (%.3g)\n', max_err);
    nfail = nfail + 1;
else
    fprintf('OK: fix_sigma_e_vs_final_peaks_sdshock.csv odvozeno ze zdroju\n');
end
% Regresni kontrola F-01: sdshock nesmi byt skalovany podruhe (sd^2).
% demand_ -> outputgap: fix 1-SD peak = 3.9152562509480839, ratio = 3.8787766304886757
% (chybne by bylo 22.293852 / 35.551292).
sels = find(strcmp(strfld(tps, 'shock'), 'demand_') & ...
    strcmp(strfld(tps, 'variable'), 'outputgap'), 1);
if isempty(sels)
    fprintf('FAIL: chybi demand_/outputgap v peaks_sdshock.csv\n');
    nfail = nfail + 1;
else
    xs = str2double(tps.rows{sels}{col_idx(tps, 'fix_sigma_e_peak_abs')});
    rs = str2double(tps.rows{sels}{col_idx(tps, 'ratio_fix_over_final_peak_abs')});
    if abs(xs - 3.9152562509480839) > 1e-6 || ...
            abs(rs - 3.8787766304886757) > 1e-6 || ...
            abs(xs - 22.293852117862588) < 1e-3
        fprintf('FAIL: fix_sigma_e_vs_final_peaks_sdshock.csv ma spatne skalu (%.6g, %.6g)\n', ...
            xs, rs);
        nfail = nfail + 1;
    else
        fprintf('OK: peaks_sdshock.csv neni skalovany podruhe (D18)\n');
    end
end
end

% -------------------------------------------------------------------------
function nfail = test_graphs_docs(root, rob_dir)
nfail = 0;
pngs = {'hybrid_vs_nohybrid_irfs.png', 'fix_sigma_e_vs_final_irfs.png'};
for k = 1:numel(pngs)
    fp = fullfile(rob_dir, 'graphs', pngs{k});
    [ok, w, h] = png_size(fp);
    if ~ok
        fprintf('FAIL: nelze precist PNG %s\n', pngs{k});
        nfail = nfail + 1;
    elseif w < 1500 || h < 800
        fprintf('FAIL: PNG %s ma male rozliseni %dx%d\n', pngs{k}, w, h);
        nfail = nfail + 1;
    else
        fprintf('OK: PNG %s %dx%d\n', pngs{k}, w, h);
    end
end
[st_which, ~] = system('which pdftotext >/dev/null 2>&1');
if st_which == 0
    pdf_checks = {
        'hybrid_vs_nohybrid_irfs.pdf', ...
        {'Monetary shock', 'Demand shock', 'Supply shock', ...
         'Output gap', 'Inflation', 'Interest rate', ...
         'No hybrid', 'Hybrid'}; ...
        'fix_sigma_e_vs_final_irfs.pdf', ...
        {'Monetary shock', 'Demand shock', 'Supply shock', ...
         'Output gap', 'Inflation', 'Interest rate', ...
         'Final M5', 'Fixed sigma_e'}};
    for k = 1:size(pdf_checks,1)
        fp = fullfile(rob_dir, 'graphs', pdf_checks{k,1});
        [st, out] = system(['pdftotext "' fp '" -']);
        if st ~= 0
            fprintf('FAIL: pdftotext selhal pro %s\n', pdf_checks{k,1});
            nfail = nfail + 1;
            continue;
        end
        for j = 1:numel(pdf_checks{k,2})
            if isempty(strfind(out, pdf_checks{k,2}{j}))
                fprintf('FAIL: PDF %s neobsahuje "%s"\n', ...
                        pdf_checks{k,1}, pdf_checks{k,2}{j});
                nfail = nfail + 1;
            end
        end
    end
    fprintf('OK: PDF texty robustnostnich grafu zkontrolovany\n');
else
    fprintf('SKIP: pdftotext neni k dispozici\n');
end

readme = fullfile(rob_dir, 'README_ROBUSTNESS.md');
if ~exist(readme, 'file')
    fprintf('FAIL: chybi README_ROBUSTNESS.md\n');
    nfail = nfail + 1;
else
    rt = fileread(readme);
    must = {'theta=0', 'phi=0', 'fix_sigma_e_vs_final_parameters.csv', ...
            'phi_pi', 'lambda', 'sd_demand', 'D13', '2019', ...
            'schváleného zobecněného inv-gamma prioru', ...
            'maximum `phi_y` = 3,5750', '91 z 32 000', '0,28 %', '79,90', ...
            'MHM', '71,81', '278,6547', 'orientačně', ...
            'stress test', 'taylor_diagnostics.csv', ...
            'compute_taylor_diagnostics.m', 'p3 = 0,1'};
    for k = 1:numel(must)
        if isempty(strfind(rt, must{k}))
            fprintf('FAIL: README_ROBUSTNESS neobsahuje "%s"\n', must{k});
            nfail = nfail + 1;
        end
    end
    if ~isempty(strfind(rt, 'nominální horní mez')) || ...
            ~isempty(strfind(rt, 'p4`, který'))
        fprintf('FAIL: README_ROBUSTNESS obsahuje starou formulaci D13\n');
        nfail = nfail + 1;
    end
end
dec = fileread(fullfile(root, 'DECISIONS.md'));
if isempty(strfind(dec, 'D16')) || isempty(strfind(dec, 'Robustnost M7'))
    fprintf('FAIL: DECISIONS.md neobsahuje D16 / Robustnost M7\n');
    nfail = nfail + 1;
end
aud = fileread(fullfile(root, 'Dynare', 'AUDIT.md'));
if isempty(strfind(aud, '## 10. Robustnost')) || isempty(strfind(aud, 'M7'))
    fprintf('FAIL: AUDIT.md neobsahuje sekci 10 / M7\n');
    nfail = nfail + 1;
end
if isempty(strfind(aud, '71,81')) || isempty(strfind(aud, 'stress test')) || ...
        isempty(strfind(aud, 'maximum `phi_y` = 3,5750')) || ...
        isempty(strfind(aud, '91 z 32 000')) || ...
        isempty(strfind(aud, '0,28 %')) || isempty(strfind(aud, '79,90'))
    fprintf('FAIL: AUDIT.md nema srovnani log hustoty / interpretaci fix_sigma_e\n');
    nfail = nfail + 1;
end
pl = fileread(fullfile(root, 'PLAN.md'));
if ~isempty(strfind(pl, 'rozšíření vzorku do roku 2019')) || ...
        ~isempty(strfind(pl, 'Nepovinné, pouze pokud zbývá čas'))
    fprintf('FAIL: PLAN.md jeste obsahuje nepovinny rozsireny vzorek 2019\n');
    nfail = nfail + 1;
else
    fprintf('OK: PLAN.md neobsahuje zruseny krok 2019\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_cleanliness(root, rob_dir, no_dir, fix_dir)
nfail = 0;
bad_dirs = {fullfile(no_dir, 'dynare_work'), ...
            fullfile(fix_dir, 'dynare_work'), ...
            fullfile(rob_dir, 'final_m5', 'irf_work'), ...
            fullfile(fix_dir, 'irf_work'), ...
            fullfile(fix_dir, 'latex')};
for k = 1:numel(bad_dirs)
    if exist(bad_dirs{k}, 'dir')
        fprintf('FAIL: zustal docasny adresar %s\n', bad_dirs{k});
        nfail = nfail + 1;
    end
end
if exist(fullfile(root, 'Dynare', 'results'), 'dir')
    fprintf('FAIL: zustal adresar Dynare/results\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: zadne zbytkove pracovni adresare\n');
end
end

% -------------------------------------------------------------------------
function nfail = check_required(files)
nfail = 0;
for k = 1:numel(files)
    d = dir(files{k});
    if isempty(d) || d.bytes < 100
        fprintf('FAIL: chybi nebo je prazdny %s\n', files{k});
        nfail = nfail + 1;
    end
end
end

function t = read_table_csv(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
hdr = strsplit(strtrim(fgetl(fid)), ',');
rows = {};
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    % Doplň prázdné koncové sloupce (napr. prazdna poznamka za carkou)
    while numel(parts) < numel(hdr)
        parts{end+1} = ''; %#ok<AGROW>
    end
    if numel(parts) > numel(hdr)
        parts = parts(1:numel(hdr));
    end
    rows{end+1,1} = parts; %#ok<AGROW>
end
fclose(fid);
t.header = hdr;
t.rows = rows;
end

function c = col_idx(t, name)
c = find(strcmp(strtrim(t.header), name), 1);
if isempty(c)
    error('Chybi sloupec %s v CSV', name);
end
end

function v = num_col(t, name)
c = col_idx(t, name);
v = zeros(size(t.rows,1), 1);
for i = 1:size(t.rows,1)
    v(i) = str2double(t.rows{i}{c});
end
end

function v = string_col(t, name)
c = col_idx(t, name);
v = cell(size(t.rows,1), 1);
for i = 1:size(t.rows,1)
    v{i} = t.rows{i}{c};
end
end

function c = strfld(t, name)
c = string_col(t, name);
end

function m = read_moments_local(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
fgetl(fid);
var = {}; variance = []; sd = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    var{end+1,1} = parts{1}; %#ok<AGROW>
    variance(end+1,1) = str2double(parts{2}); %#ok<AGROW>
    sd(end+1,1) = str2double(parts{3}); %#ok<AGROW>
end
fclose(fid);
m.variable = var; m.variance = variance; m.sd = sd;
end

function r = read_irfs_local(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
fgetl(fid);
sh = {}; var = {}; per = []; val = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    sh{end+1,1} = parts{1}; %#ok<AGROW>
    var{end+1,1} = parts{2}; %#ok<AGROW>
    per(end+1,1) = str2double(parts{3}); %#ok<AGROW>
    val(end+1,1) = str2double(parts{4}); %#ok<AGROW>
end
fclose(fid);
r.shock = sh; r.variable = var; r.period = per; r.value = val;
end

function v = get_irf_value(r, sh, vn, per)
idx = find(strcmp(r.shock, sh) & strcmp(r.variable, vn) & r.period == per, 1);
if isempty(idx), v = NaN; else, v = r.value(idx); end
end

function [v, p] = get_irf_series(r, sh, vn)
sel = strcmp(r.shock, sh) & strcmp(r.variable, vn);
v = r.value(sel);
p = r.period(sel);
[~, idx] = sort(p);
v = v(idx);
p = p(idx);
end

function m = read_mean_local(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
fgetl(fid);
m = struct();
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    m.(strtrim(parts{1})) = str2double(parts{2});
end
fclose(fid);
end

function sd = shock_sd_from_mat(res, sh)
exo = cellfun(@strtrim, cellstr(res.M_.exo_names), 'UniformOutput', false);
idx = find(strcmp(exo, sh), 1);
if isempty(idx)
    sd = NaN;
else
    sd = sqrt(res.M_.Sigma_e(idx, idx));
end
end

function sd = shock_sd(pm, sh)
switch sh
    case 'demand_'
        if isfield(pm, 'sd_demand'), sd = pm.sd_demand; else, sd = NaN; end
    case 'inflation_'
        if isfield(pm, 'sd_supply'), sd = pm.sd_supply; else, sd = NaN; end
    case 'interest_'
        if isfield(pm, 'sd_monetary'), sd = pm.sd_monetary; else, sd = NaN; end
    otherwise
        sd = NaN;
end
end

function [ok, w, h] = png_size(path)
ok = false; w = 0; h = 0;
fid = fopen(path, 'r');
if fid < 0, return; end
b = fread(fid, 24, 'uint8=>double');
fclose(fid);
if numel(b) < 24, return; end
w = b(17)*256^3 + b(18)*256^2 + b(19)*256 + b(20);
h = b(21)*256^3 + b(22)*256^2 + b(23)*256 + b(24);
ok = true;
end

function lines = strip_code_lines(txt)
raw = strsplit(txt, sprintf('\n'));
lines = {};
for k = 1:numel(raw)
    line = raw{k};
    pos = strfind(line, '//');
    if ~isempty(pos)
        line = line(1:pos(1)-1);
    end
    line = strtrim(line);
    if isempty(line), continue; end
    lines{end+1,1} = line; %#ok<AGROW>
end
lines = strjoin(lines, sprintf('\n'));
end

function out = remove_param_line(txt, pname)
raw = strsplit(txt, sprintf('\n'));
keep = {};
for k = 1:numel(raw)
    if isempty(regexp(raw{k}, ['^' pname '\s*=\s*[^;]*;'], 'once'))
        keep{end+1,1} = raw{k}; %#ok<AGROW>
    end
end
out = strjoin(keep, sprintf('\n'));
end
