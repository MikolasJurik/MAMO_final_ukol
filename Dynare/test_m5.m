% test_m5.m
%
% Overeni finalnich vystupu M5 v results/CZ/.
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/test_m5.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
out_dir = fullfile(root, 'results', 'CZ');
failures = 0;
fprintf('=== Testy M5 ===\n');

required = {
    'CGG99_estimation_results.mat', ...
    'CGG99_estimation_mode.mat', ...
    'estimation.log', ...
    'posterior_summary.csv', ...
    'posterior_mean.csv', ...
    'm5_summary.txt', ...
    'run_estimation.log', ...
    'geweke_diagnostics.csv', ...
    'mcmc_convergence.csv', ...
    'm5_convergence_check.txt', ...
    'rejected_indeterminacy.txt', ...
    'metropolis/CGG99_estimation_mh_history_0.mat', ...
    'metropolis/CGG99_estimation_mh1_blck1.mat', ...
    'metropolis/CGG99_estimation_mh1_blck2.mat', ...
    'figures/prior_posterior.pdf', ...
    'figures/trace_plots.pdf', ...
    'figures/control_plots.pdf', ...
    'graphs/brooks_gelman_univariate_1.pdf', ...
    'graphs/brooks_gelman_univariate_2.pdf', ...
    'graphs/brooks_gelman_multivariate.pdf'
};
for k = 1:numel(required)
    if ~exist(fullfile(out_dir, required{k}), 'file')
        fprintf('FAIL: chybi %s\n', required{k});
        failures = failures + 1;
    end
end

res = load(fullfile(out_dir, 'CGG99_estimation_results.mat'));
if res.options_.mh_replic ~= 20000 || res.options_.mh_nblck ~= 2 || abs(res.options_.mh_drop - 0.2) > 1e-12
    fprintf('FAIL: nastaveni M5 (mh_replic/mh_nblocks/mh_drop) nesedi\n');
    failures = failures + 1;
end
if res.options_.mode_compute ~= 6
    fprintf('FAIL: mode_compute neni 6\n');
    failures = failures + 1;
end
if ~strcmp(res.options_.MCMC_jumping_covariance, 'hessian')
    fprintf('FAIL: MCMC_jumping_covariance neni hessian\n');
    failures = failures + 1;
end
if ~strcmp(fileread(fullfile(root, 'Dynare', 'CGG99_estimation.mod')), ...
           fileread(fullfile(out_dir, 'CGG99_estimation.mod')))
    fprintf('FAIL: kopie finalni sablony v results/CZ nesedi s Dynare/CGG99_estimation.mod\n');
    failures = failures + 1;
end
vo = cellfun(@strtrim, cellstr(res.options_.varobs), 'UniformOutput', false);
if ~isequal(vo, {'outputgap'; 'inflationq'; 'interest'})
    fprintf('FAIL: varobs nejsou outputgap inflationq interest\n');
    failures = failures + 1;
end

% pocet radku summary = pocet odhadovanych parametru (vcetne 3soku)
bnames = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
fid = fopen(fullfile(out_dir, 'posterior_summary.csv'), 'r');
header = strtrim(fgetl(fid));
if isempty(strfind(header, 'posterior_median'))
    fprintf('FAIL: posterior_summary.csv nema posterior_median\n');
    failures = failures + 1;
end
hdr = strsplit(header, ',');
snames = {}; sdata = [];
bad = 0;
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    snames{end+1,1} = parts{1}; %#ok<AGROW>
    vals_row = str2double(parts(2:end));
    if any(~isfinite(vals_row)), bad = bad + 1; end
    sdata(end+1,:) = vals_row; %#ok<AGROW>
end
fclose(fid);
if numel(snames) ~= numel(bnames)
    fprintf('FAIL: posterior_summary.csv ma %d radku, cekano %d\n', ...
        numel(snames), numel(bnames));
    failures = failures + 1;
end
if bad > 0
    fprintf('FAIL: posterior_summary.csv obsahuje nefinite hodnoty\n');
    failures = failures + 1;
end

% CSV posterior_summary.csv ciselne proti .mat
sum_cols = {'posterior_mean', 'posterior_median', 'posterior_std', ...
            'hpd90_low', 'hpd90_high'};
mat_cols = {'posterior_mean', 'posterior_median', 'posterior_std', ...
            'posterior_hpdinf', 'posterior_hpdsup'};
max_err_sum = 0;
for k = 1:numel(snames)
    nm = snames{k};
    exo_nm = '';
    switch nm
        case 'sd_demand', exo_nm = 'demand_';
        case 'sd_supply', exo_nm = 'inflation_';
        case 'sd_monetary', exo_nm = 'interest_';
    end
    for c = 1:numel(sum_cols)
        col = find(strcmp(hdr, sum_cols{c}), 1);
        if isempty(col), continue; end
        mat_fn = mat_cols{c};
        if ~isempty(exo_nm)
            if ~isfield(res.oo_.(mat_fn).shocks_std, exo_nm)
                fprintf('FAIL: v .mat chybi %s.shocks_std.%s\n', mat_fn, exo_nm);
                failures = failures + 1;
                continue;
            end
            expv = res.oo_.(mat_fn).shocks_std.(exo_nm);
        else
            if ~isfield(res.oo_.(mat_fn).parameters, nm)
                fprintf('FAIL: v .mat chybi %s.parameters.%s\n', mat_fn, nm);
                failures = failures + 1;
                continue;
            end
            expv = res.oo_.(mat_fn).parameters.(nm);
        end
        got = sdata(k, col - 1);
        max_err_sum = max(max_err_sum, abs(got - expv));
    end
end
if max_err_sum > 1e-10
    fprintf('FAIL: posterior_summary.csv neodpovida .mat (maxdiff=%.3g)\n', ...
        max_err_sum);
    failures = failures + 1;
end

% posterior_mean.csv pokryva vsechny odhadovane parametry a cisla od .mat
fid = fopen(fullfile(out_dir, 'posterior_mean.csv'), 'r'); fgetl(fid);
mnames = {}; mvals = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    mnames{end+1,1} = parts{1}; %#ok<AGROW>
    mvals(end+1,1) = str2double(parts{2}); %#ok<AGROW>
end
fclose(fid);
for k = 1:numel(bnames)
    nm = bnames{k};
    dnm = nm;
    switch nm
        case 'demand_', dnm = 'sd_demand';
        case 'inflation_', dnm = 'sd_supply';
        case 'interest_', dnm = 'sd_monetary';
    end
    idx = find(strcmp(mnames, dnm), 1);
    if isempty(idx)
        fprintf('FAIL: posterior_mean.csv neobsahuje %s\n', dnm);
        failures = failures + 1;
    end
end
max_err_mean = 0;
for k = 1:numel(mnames)
    nm = mnames{k};
    exo_nm = '';
    switch nm
        case 'sd_demand', exo_nm = 'demand_';
        case 'sd_supply', exo_nm = 'inflation_';
        case 'sd_monetary', exo_nm = 'interest_';
    end
    if ~isempty(exo_nm)
        if ~isfield(res.oo_.posterior_mean.shocks_std, exo_nm)
            fprintf('FAIL: v .mat chybi posterior_mean.shocks_std.%s\n', exo_nm);
            failures = failures + 1;
            continue;
        end
        expv = res.oo_.posterior_mean.shocks_std.(exo_nm);
    else
        if ~isfield(res.oo_.posterior_mean.parameters, nm)
            fprintf('FAIL: v .mat chybi posterior_mean.parameters.%s\n', nm);
            failures = failures + 1;
            continue;
        end
        expv = res.oo_.posterior_mean.parameters.(nm);
    end
    max_err_mean = max(max_err_mean, abs(mvals(k) - expv));
end
if max_err_mean > 1e-10
    fprintf('FAIL: posterior_mean.csv neodpovida .mat (maxdiff=%.3g)\n', ...
        max_err_mean);
    failures = failures + 1;
end

% MCMC acceptance a konvergence proti history .mat / konvergencnimu CSV
hist = load(fullfile(out_dir, 'metropolis', ...
                      'CGG99_estimation_mh_history_0.mat'));
acc_rec = hist.record.AcceptanceRatio;
if numel(acc_rec) ~= 2
    fprintf('FAIL: history .mat nema 2 acceptance ratios\n');
    failures = failures + 1;
end
if ~isfield(res.options_, 'DynareRandomStreams') || ...
        res.options_.DynareRandomStreams.seed ~= 0 || ...
        ~strcmp(res.options_.DynareRandomStreams.algo, 'state')
    fprintf('FAIL: M5 seed/algo v .mat neodpovida dokumentaci (0/state)\n');
    failures = failures + 1;
end
if exist('OCTAVE_VERSION', 'builtin')
    su0 = rand('state'); sn0 = randn('state');
    rand('state', 1); randn('state', 1); u1 = rand('state'); n1 = randn('state');
    rand('state', 3); randn('state', 3); u3 = rand('state'); n3 = randn('state');
    rand('state', su0); randn('state', sn0);
    if ~isfield(hist.record, 'InitialSeeds') || numel(hist.record.InitialSeeds) ~= 2 || ...
            ~isequal(hist.record.InitialSeeds(1).Unifor, u1) || ...
            ~isequal(hist.record.InitialSeeds(1).Normal, n1) || ...
            ~isequal(hist.record.InitialSeeds(2).Unifor, u3) || ...
            ~isequal(hist.record.InitialSeeds(2).Normal, n3)
        fprintf('FAIL: M5 InitialSeeds neodpovidaji seedum bloku 1 a 3\n');
        failures = failures + 1;
    end
end

% konvergencni kontrola musi byt PASS
chk = fileread(fullfile(out_dir, 'm5_convergence_check.txt'));
if isempty(strfind(chk, 'OVERALL: PASS'))
    fprintf('FAIL: m5_convergence_check.txt neni PASS\n');
    failures = failures + 1;
end

% acceptance ratio v m5_summary.txt
msum = fileread(fullfile(out_dir, 'm5_summary.txt'));
if isempty(strfind(msum, 'Acceptance ratio')) || ~isempty(strfind(msum, 'NaN'))
    fprintf('FAIL: chybi/NaN acceptance ratio\n');
    failures = failures + 1;
end
tok_sum = regexp(msum, ...
    'Acceptance ratio \(chain 1\.\.n\):\s*([0-9.eE+-]+)\s+([0-9.eE+-]+)', ...
    'tokens', 'once');
if isempty(tok_sum)
    fprintf('FAIL: m5_summary.txt nema parsovatelne acceptance ratio\n');
    failures = failures + 1;
elseif numel(acc_rec) == 2
    acc_sum = [str2double(tok_sum{1}), str2double(tok_sum{2})];
    if max(abs(acc_sum - acc_rec)) > 1e-4
        fprintf('FAIL: m5_summary.txt acceptance neodpovida history .mat\n');
        failures = failures + 1;
    end
end

% acceptance ratio v m5_convergence_check.txt
tok_chk = regexp(chk, ...
    'Acceptance ratios:\s*([0-9.eE+-]+)\s+([0-9.eE+-]+)', ...
    'tokens', 'once');
if isempty(tok_chk)
    fprintf('FAIL: m5_convergence_check.txt nema parsovatelne acceptance ratio\n');
    failures = failures + 1;
elseif numel(acc_rec) == 2
    acc_chk = [str2double(tok_chk{1}), str2double(tok_chk{2})];
    if max(abs(acc_chk - acc_rec)) > 1e-4
        fprintf('FAIL: m5_convergence_check.txt acceptance neodpovida history .mat\n');
        failures = failures + 1;
    end
end

% Split R-hat max a ESS min z mcmc_convergence.csv vs m5_convergence_check.txt
fid = fopen(fullfile(out_dir, 'mcmc_convergence.csv'), 'r');
mhdr = strsplit(strtrim(fgetl(fid)), ',');
r_idx = find(strcmp(mhdr, 'split_rhat'), 1);
e_idx = find(strcmp(mhdr, 'ess_total'), 1);
if isempty(r_idx) || isempty(e_idx)
    fclose(fid);
    fprintf('FAIL: mcmc_convergence.csv nema split_rhat/ess_total\n');
    failures = failures + 1;
else
    rhat_vals = []; ess_vals = []; ess1_vals = []; ess2_vals = [];
    e1_idx = find(strcmp(mhdr, 'ess_chain1'), 1);
    e2_idx = find(strcmp(mhdr, 'ess_chain2'), 1);
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(strtrim(line), ',');
        rhat_vals(end+1,1) = str2double(parts{r_idx}); %#ok<AGROW>
        ess_vals(end+1,1) = str2double(parts{e_idx}); %#ok<AGROW>
        if ~isempty(e1_idx), ess1_vals(end+1,1) = str2double(parts{e1_idx}); end %#ok<AGROW>
        if ~isempty(e2_idx), ess2_vals(end+1,1) = str2double(parts{e2_idx}); end %#ok<AGROW>
    end
    fclose(fid);
    if any(~isfinite(rhat_vals)) || any(~isfinite(ess_vals)) || ...
            any(~isfinite(ess1_vals)) || any(~isfinite(ess2_vals))
        fprintf('FAIL: mcmc_convergence.csv obsahuje nekonecne/NaN hodnoty R-hat nebo ESS\n');
        failures = failures + 1;
    end
    rhat_max = max(rhat_vals);
    ess_min = min(ess_vals);
    tok_r = regexp(chk, 'Split R-hat max:\s*([0-9.eE+-]+)', ...
                   'tokens', 'once');
    tok_e = regexp(chk, 'ESS min \(total\):\s*([0-9.eE+-]+)', ...
                   'tokens', 'once');
    if isempty(tok_r) || isempty(tok_e)
        fprintf('FAIL: m5_convergence_check.txt nema R-hat/ESS\n');
        failures = failures + 1;
    elseif abs(str2double(tok_r{1}) - rhat_max) > 1e-4 || ...
            abs(str2double(tok_e{1}) - ess_min) > 0.1
        fprintf('FAIL: m5_convergence_check.txt R-hat/ESS neodpovida CSV\n');
        failures = failures + 1;
    end
end

% Geweke diagnostics CSV proti oo_.convergence.geweke
if ~isfield(res.oo_, 'convergence') || ~isfield(res.oo_.convergence, 'geweke')
    fprintf('FAIL: .mat neobsahuje oo_.convergence.geweke\n');
    failures = failures + 1;
else
    g = res.oo_.convergence.geweke;
    nblck_g = numel(g);
    flds_g = fieldnames(g(1));
    fid = fopen(fullfile(out_dir, 'geweke_diagnostics.csv'), 'r');
    ghdr = strsplit(strtrim(fgetl(fid)), ',');
    need_g = {'parameter', 'chain', 'p_no_taper', 'p_taper4', ...
              'p_taper8', 'p_taper15', 'problematic'};
    cols_ok = true;
    for k = 1:numel(need_g)
        if isempty(find(strcmp(ghdr, need_g{k}), 1))
            cols_ok = false;
        end
    end
    if ~cols_ok
        fclose(fid);
        fprintf('FAIL: geweke_diagnostics.csv nema ocekavane sloupce\n');
        failures = failures + 1;
    else
        seen_g = false(numel(flds_g), nblck_g);
        nrows_g = 0;
        max_err_gp = 0;
        bad_prob_g = 0;
        while ~feof(fid)
            line = fgetl(fid);
            if isempty(strtrim(line)), continue; end
            parts = strsplit(strtrim(line), ',');
            nrows_g = nrows_g + 1;
            pname = parts{1};
            chain = str2double(parts{2});
            if ~isfinite(chain) || chain ~= round(chain) || ...
                    chain < 1 || chain > nblck_g
                fprintf('FAIL: geweke_diagnostics.csv neplatny chain (%s)\n', ...
                    parts{2});
                failures = failures + 1;
                continue;
            end
            ip = find(strcmp(flds_g, pname), 1);
            if isempty(ip) || ~isfield(g(chain), pname)
                fprintf('FAIL: geweke_diagnostics.csv neznamy parametr %s\n', ...
                    pname);
                failures = failures + 1;
                continue;
            end
            if seen_g(ip, chain)
                fprintf('FAIL: geweke_diagnostics.csv duplicitni %s/chain %d\n', ...
                    pname, chain);
                failures = failures + 1;
            end
            seen_g(ip, chain) = true;
            pv = g(chain).(pname).prob_chi2_test(:)';
            if numel(pv) < 4
                pv(end+1:4) = NaN;
            end
            csv_p = [str2double(parts{3}), str2double(parts{4}), ...
                     str2double(parts{5}), str2double(parts{6})];
            if any(~isfinite(csv_p)) || any(csv_p < 0) || any(csv_p > 1)
                fprintf('FAIL: geweke_diagnostics.csv nevalidni p-hodnota\n');
                failures = failures + 1;
            end
            max_err_gp = max(max_err_gp, max(abs(csv_p - pv(1:4))));
            exp_prob = double(sum(pv(1:4) < 0.05) >= 2);
            if abs(str2double(parts{7}) - exp_prob) > 1e-12
                bad_prob_g = bad_prob_g + 1;
            end
        end
        fclose(fid);
        if nrows_g ~= numel(flds_g) * nblck_g
            fprintf('FAIL: geweke_diagnostics.csv ma %d radku, cekano %d\n', ...
                nrows_g, numel(flds_g) * nblck_g);
            failures = failures + 1;
        end
        if ~all(seen_g(:))
            fprintf('FAIL: geweke_diagnostics.csv nepokryva vsechny parametry/chainy\n');
            failures = failures + 1;
        end
        if max_err_gp > 1e-9
            fprintf('FAIL: geweke_diagnostics.csv p-hodnoty neodpovidaji .mat (maxdiff=%.3g)\n', ...
                max_err_gp);
            failures = failures + 1;
        end
        if bad_prob_g > 0
            fprintf('FAIL: geweke_diagnostics.csv problematic neodpovida .mat\n');
            failures = failures + 1;
        end
    end
end

% acceptance procenta v estimation.log vs history .mat
elog = fileread(fullfile(out_dir, 'estimation.log'));
tok_l1 = regexp(elog, 'Chain\s+1:\s*([0-9.]+)%', 'tokens', 'once');
tok_l2 = regexp(elog, 'Chain\s+2:\s*([0-9.]+)%', 'tokens', 'once');
if isempty(tok_l1) || isempty(tok_l2)
    fprintf('FAIL: estimation.log nema acceptance ratio chain 1/2\n');
    failures = failures + 1;
elseif numel(acc_rec) == 2
    acc_log = [str2double(tok_l1{1}), str2double(tok_l2{1})] / 100;
    if max(abs(acc_log - acc_rec)) > 1e-4
        fprintf('FAIL: estimation.log acceptance neodpovida history .mat\n');
        failures = failures + 1;
    end
end

% rejected indeterminacy soubor: format, konzistence a seed/metoda
rind = fileread(fullfile(out_dir, 'rejected_indeterminacy.txt'));
tok_tot = regexp(rind, 'Celkem kandidatu:\s*(\d+)', 'tokens', 'once');
tok_out = regexp(rind, 'Mimo meze prior_bounds:\s*(\d+)\s*\(([0-9.]+)\s*%\)', 'tokens', 'once');
tok_in = regexp(rind, 'Uvnitr mezi prior_bounds:\s*(\d+)', 'tokens', 'once');
tok_val = regexp(rind, 'Validni \(info\(1\)=0\):\s*(\d+)', 'tokens', 'once');
tok_bk = regexp(rind, 'Zamitnuto kvuli BK / indeterminacy \(info\(1\)=4\):\s*(\d+)', 'tokens', 'once');
tok_oth = regexp(rind, 'Jine nenulove info / chyba:\s*(\d+)', 'tokens', 'once');
if isempty(tok_tot) || isempty(tok_out) || isempty(tok_in) || ...
        isempty(tok_val) || isempty(tok_bk) || isempty(tok_oth)
    fprintf('FAIL: rejected_indeterminacy.txt nema parsovatelne pocty\n');
    failures = failures + 1;
else
    n_cand_r = str2double(tok_tot{1});
    n_out_r = str2double(tok_out{1});
    pct_out_r = str2double(tok_out{2});
    n_in_r = str2double(tok_in{1});
    n_val_r = str2double(tok_val{1});
    n_bk_r = str2double(tok_bk{1});
    n_oth_r = str2double(tok_oth{1});
    if n_cand_r ~= 1000 || n_out_r + n_in_r ~= n_cand_r || ...
            n_val_r + n_bk_r + n_oth_r ~= n_in_r
        fprintf('FAIL: rejected_indeterminacy.txt nekonzistentni pocty kandidatu\n');
        failures = failures + 1;
    end
    if abs(pct_out_r - 100*n_out_r/n_cand_r) > 0.06
        fprintf('FAIL: rejected_indeterminacy.txt nekonzistentni procento mimo meze\n');
        failures = failures + 1;
    end
end
if isempty(strfind(rind, 'Podil BK zamitnutych')) || ...
        isempty(strfind(rind, 'seed 42')) || ...
        isempty(strfind(rind, 'prior_bounds'))
    fprintf('FAIL: rejected_indeterminacy.txt neuvadi Podil BK, seed 42 nebo prior_bounds\n');
    failures = failures + 1;
end

% velikost grafu
figs = {'prior_posterior.pdf','trace_plots.pdf','control_plots.pdf'};
for k = 1:numel(figs)
    d = dir(fullfile(out_dir, 'figures', figs{k}));
    if isempty(d) || d.bytes < 1000
        fprintf('FAIL: graf %s chybi nebo je prazdny\n', figs{k});
        failures = failures + 1;
    end
end
logd = dir(fullfile(out_dir, 'estimation.log'));
if isempty(logd) || logd.bytes < 1000
    fprintf('FAIL: estimation.log chybi nebo je prazdny\n');
    failures = failures + 1;
end

if failures == 0
    fprintf('ALL TESTS PASSED (M5)\n');
else
    error('M5 tests failed: %d failure(s)', failures);
end
