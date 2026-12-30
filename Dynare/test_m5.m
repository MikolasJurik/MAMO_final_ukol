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
    'figures/control_plots.pdf'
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
if res.options_.mh_replic ~= 20000
    fprintf('FAIL: mh_replic != 20000\n');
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
header = fgetl(fid);
if isempty(strfind(header, 'posterior_median'))
    fprintf('FAIL: posterior_summary.csv nema posterior_median\n');
    failures = failures + 1;
end
nrows = 0; bad = 0; vals = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(line, ',');
    nrows = nrows + 1;
    vals = [vals; str2double(parts(3:end))]; %#ok<AGROW>
end
fclose(fid);
if nrows ~= numel(bnames)
    fprintf('FAIL: posterior_summary.csv ma %d radku, cekano %d\n', nrows, numel(bnames));
    failures = failures + 1;
end
if any(~isfinite(vals(:)))
    fprintf('FAIL: posterior_summary.csv obsahuje nefinite hodnoty\n');
    failures = failures + 1;
end

% posterior_mean.csv pokryva vsechny odhadovane parametry
pm = res.oo_.posterior_mean;
fid = fopen(fullfile(out_dir, 'posterior_mean.csv'), 'r'); fgetl(fid);
mrows = 0; mvals = {};
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(line, ',');
    mrows = mrows + 1;
    mvals{end+1,1} = parts{1}; %#ok<AGROW>
    mvals{end,2} = str2double(parts{2});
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
    idx = find(strcmp(mvals(:,1), dnm), 1);
    if isempty(idx)
        fprintf('FAIL: posterior_mean.csv neobsahuje %s\n', dnm);
        failures = failures + 1;
    end
end

% konvergencni kontrola musi byt PASS
chk = fileread(fullfile(out_dir, 'm5_convergence_check.txt'));
if isempty(strfind(chk, 'OVERALL: PASS'))
    fprintf('FAIL: m5_convergence_check.txt neni PASS\n');
    failures = failures + 1;
end

% acceptance ratio
msum = fileread(fullfile(out_dir, 'm5_summary.txt'));
if isempty(strfind(msum, 'Acceptance ratio')) || ~isempty(strfind(msum, 'NaN'))
    fprintf('FAIL: chybi/NaN acceptance ratio\n');
    failures = failures + 1;
end

% rejected indeterminacy soubor
rind = fileread(fullfile(out_dir, 'rejected_indeterminacy.txt'));
if isempty(strfind(rind, 'Podil BK zamitnutych'))
    fprintf('FAIL: rejected_indeterminacy.txt nema ocekavany obsah\n');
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
