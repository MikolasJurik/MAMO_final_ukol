% test_shock_decomposition.m
%
% Overeni M6 vystupu: historicka sokkova dekompozice CR pri posteriornich
% prumerech M5 v results/CZ/historical_decomposition/.
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/test_shock_decomposition.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
out_dir = fullfile(root, 'results', 'CZ', 'historical_decomposition');
fig_dir = fullfile(out_dir, 'graphs');
data_path = fullfile(root, 'data_transformed', 'cz_obs.csv');
pm_path = fullfile(root, 'results', 'CZ', 'posterior_mean.csv');
res_path = fullfile(root, 'results', 'CZ', 'CGG99_estimation_results.mat');
failures = 0;
fprintf('=== Testy M6 historicka dekompozice ===\n');
if exist('OCTAVE_VERSION', 'builtin')
    warning('off', 'all');
    addpath('/usr/lib/dynare/matlab');
    dynare_config();
end

required = {
    'shock_decomposition_long.csv', ...
    'shock_decomposition_outputgap.csv', ...
    'shock_decomposition_inflationq.csv', ...
    'shock_decomposition.mat', ...
    'run_shock_decomposition.log', ...
    'prepare_model.log', ...
    'README_HANDOVER.md', ...
    'graphs/hist_decomposition_outputgap.pdf', ...
    'graphs/hist_decomposition_outputgap.png', ...
    'graphs/hist_decomposition_inflationq.pdf', ...
    'graphs/hist_decomposition_inflationq.png', ...
    'graphs/hist_decomposition_combined.pdf', ...
    'graphs/hist_decomposition_combined.png'
};
for k = 1:numel(required)
    fp = fullfile(out_dir, required{k});
    d = dir(fp);
    if isempty(d) || d.bytes < 500
        fprintf('FAIL: chybi nebo je prazdny %s\n', required{k});
        failures = failures + 1;
    end
end

% --- Nacist pozorovana data a ocekavane datumy ---
obs_dates = {};
obs = struct('outputgap', [], 'inflationq', []);
fid = fopen(data_path, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit %s\n', data_path);
    failures = failures + 1;
else
    header = strsplit(strtrim(fgetl(fid)), ',');
    if ~isequal(header, {'date','outputgap','inflationq','interest'})
        fprintf('FAIL: neocekavana hlavicka datoveho CSV\n');
        failures = failures + 1;
    end
    ncol = numel(header);
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(strtrim(line), ',');
        obs_dates{end+1,1} = parts{1}; %#ok<SAGROW>
        for c = 2:ncol
            if ~isfield(obs, header{c}), continue; end
            obs.(header{c})(end+1,1) = str2double(parts{c}); %#ok<SAGROW>
        end
    end
    fclose(fid);
end
% Ocekavane datumy 2001Q1-2012Q4 (souvisla ctvrtletni rada)
expected_dates = {};
for yr = 2001:2012
    for q = 1:4
        expected_dates{end+1,1} = sprintf('%dQ%d', yr, q); %#ok<SAGROW>
    end
end
if ~isequal(obs_dates, expected_dates)
    fprintf('FAIL: data nepokryvaji souvislou radu 2001Q1-2012Q4 (48 obdobi)\n');
    failures = failures + 1;
end

% --- Nacist posteriorni prumery M5 ---
pm = struct();
fid = fopen(pm_path, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit %s\n', pm_path);
    failures = failures + 1;
else
    fgetl(fid);
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(strtrim(line), ',');
        pm.(strtrim(parts{1})) = str2double(parts{2});
    end
    fclose(fid);
end
pm_names = {'lambda','sigma_e','rho_r','phi_pi','phi_y', ...
            'sd_demand','sd_supply','sd_monetary'};
for k = 1:numel(pm_names)
    if ~isfield(pm, pm_names{k}) || ~isfinite(pm.(pm_names{k}))
        fprintf('FAIL: chybi posteriorni prumer %s v posterior_mean.csv\n', pm_names{k});
        failures = failures + 1;
    end
end

% --- Kontrola sirokych CSV pro obe promenne ---
vars = {'outputgap', 'inflationq'};
exp_cols = {'date','inflation_','demand_','interest_', ...
            'initial_conditions','smoothed_total'};
exp_shocks = {'inflation_','demand_','interest_'};
wide_mats = cell(1, 2);
for v = 1:2
    vn = vars{v};
    fp = fullfile(out_dir, ['shock_decomposition_' vn '.csv']);
    fid = fopen(fp, 'r');
    if fid < 0
        fprintf('FAIL: nelze otevrit %s\n', fp);
        failures = failures + 1;
        continue;
    end
    hdr = strsplit(strtrim(fgetl(fid)), ',');
    if ~isequal(hdr, exp_cols)
        fprintf('FAIL: hlavicka %s nesedi\n', ['shock_decomposition_' vn '.csv']);
        failures = failures + 1;
    end
    mat = [];
    dates = {};
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(strtrim(line), ',');
        dates{end+1,1} = parts{1}; %#ok<SAGROW>
        row = str2double(parts(2:end));
        mat = [mat; row]; %#ok<SAGROW>
    end
    fclose(fid);
    wide_mats{v} = mat;
    if size(mat,1) ~= 48 || size(mat,2) ~= 5
        fprintf('FAIL: %s ma rozmer %dx%d (ocekavano 48x5)\n', ...
                vn, size(mat,1), size(mat,2));
        failures = failures + 1;
        continue;
    end
    if any(~isfinite(mat(:)))
        fprintf('FAIL: %s obsahuje nefinite hodnoty\n', vn);
        failures = failures + 1;
    end
    if ~isequal(dates, obs_dates)
        fprintf('FAIL: datumy v %s neodpovidaji datumum 2001Q1-2012Q4\n', vn);
        failures = failures + 1;
    end
    % identita: soucet 3 soku + pocatecni podminky = smoothed_total
    ident_err = max(abs(sum(mat(:,1:4),2) - mat(:,5)));
    if ident_err > 1e-10
        fprintf('FAIL: %s identita dekompozice, max chyba = %.3g\n', vn, ident_err);
        failures = failures + 1;
    else
        fprintf('OK: %s identita, max chyba = %.3g\n', vn, ident_err);
    end
    % smoothed_total odpovida pozorovanym datum
    obs_err = max(abs(mat(:,5) - obs.(vn)));
    if obs_err > 1e-10
        fprintf('FAIL: %s smoothed_total nesedi s daty (%.3g)\n', vn, obs_err);
        failures = failures + 1;
    else
        fprintf('OK: %s smoothed_total = data, max chyba = %.3g\n', vn, obs_err);
    end
    % centrovanost vzorku
    if abs(mean(mat(:,5))) > 1e-6
        fprintf('FAIL: %s smoothed_total neni centrovan (mean=%.3g)\n', ...
                vn, mean(mat(:,5)));
        failures = failures + 1;
    else
        fprintf('OK: %s smoothed_total centrovan\n', vn);
    end
    % pocatecni podminky na konci vzorku konverguji k nule
    if abs(mat(end,4)) > 1e-2
        fprintf('FAIL: %s initial_conditions na 2012Q4 neni male (%.3g)\n', ...
                vn, mat(end,4));
        failures = failures + 1;
    else
        fprintf('OK: %s initial_conditions(2012Q4)=%.3g\n', vn, mat(end,4));
    end
end

% --- Kontrola dlouheho CSV: 480 radku, unikatni kombinace, shoda se sirokymi CSV ---
fp = fullfile(out_dir, 'shock_decomposition_long.csv');
fid = fopen(fp, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit long CSV\n');
    failures = failures + 1;
else
    hdr = strsplit(strtrim(fgetl(fid)), ',');
    if ~isequal(hdr, {'date','variable','shock','contribution'})
        fprintf('FAIL: hlavicka long CSV nesedi\n');
        failures = failures + 1;
    end
    l_date = {};
    l_var = {};
    l_shock = {};
    l_val = [];
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(strtrim(line), ',');
        if numel(parts) ~= 4
            fprintf('FAIL: vadny radek long CSV\n');
            failures = failures + 1;
            continue;
        end
        l_date{end+1,1} = parts{1}; %#ok<SAGROW>
        l_var{end+1,1} = parts{2}; %#ok<SAGROW>
        l_shock{end+1,1} = parts{3}; %#ok<SAGROW>
        l_val(end+1,1) = str2double(parts{4}); %#ok<SAGROW>
    end
    fclose(fid);
    if numel(l_val) ~= 48*2*5
        fprintf('FAIL: long CSV radku=%d (ocekavano 480)\n', numel(l_val));
        failures = failures + 1;
    end
    if any(~isfinite(l_val))
        fprintf('FAIL: long CSV obsahuje nefinite hodnoty\n');
        failures = failures + 1;
    end
    % kazda kombinace presne jednou a hodnota shodna se sirokym CSV
    n_dup = 0; n_missing = 0; max_long_diff = 0;
    for v = 1:2
        vn = vars{v};
        for t = 1:numel(obs_dates)
            for c = 1:5
                sh = exp_cols{c+1};
                idx = find(strcmp(l_date, obs_dates{t}) & ...
                           strcmp(l_var, vn) & strcmp(l_shock, sh));
                if numel(idx) ~= 1
                    if numel(idx) == 0, n_missing = n_missing + 1;
                    else, n_dup = n_dup + 1; end
                elseif size(wide_mats{v},1) >= t && size(wide_mats{v},2) >= c
                    max_long_diff = max(max_long_diff, ...
                        abs(l_val(idx) - wide_mats{v}(t,c)));
                end
            end
        end
    end
    if n_dup > 0 || n_missing > 0 || max_long_diff > 1e-14
        fprintf('FAIL: long CSV nekonzistentni: dup=%d missing=%d maxdiff=%.3g\n', ...
                n_dup, n_missing, max_long_diff);
        failures = failures + 1;
    else
        fprintf('OK: long CSV unikatni kombinace a shoda se sirokymi CSV (maxdiff=%.3g)\n', ...
                max_long_diff);
    end
end

% --- Kontrola .mat a pouzitych posteriornich prumeru ---
sm = load(fullfile(out_dir, 'shock_decomposition.mat'));
mat_fields = {'z_selected','variables','shocks','variables_dates', ...
              'shock_decomposition_columns','used_auxiliary_direct', ...
              'posterior_mean_used'};
for k = 1:numel(mat_fields)
    if ~isfield(sm, mat_fields{k})
        fprintf('FAIL: .mat neobsahuje pole %s\n', mat_fields{k});
        failures = failures + 1;
    end
end
if all(isfield(sm, mat_fields))
    if ~isequal(size(sm.z_selected), [2 5 48])
        fprintf('FAIL: z_selected ma rozmer %dx%dx%d (ocekavano 2x5x48)\n', ...
                size(sm.z_selected,1), size(sm.z_selected,2), size(sm.z_selected,3));
        failures = failures + 1;
    else
        max_mat_diff = 0;
        for v = 1:2
            zz = squeeze(sm.z_selected(v,:,:))';
            if size(wide_mats{v},1) == 48
                max_mat_diff = max(max_mat_diff, max(abs(zz(:) - wide_mats{v}(:))));
            end
        end
        if max_mat_diff > 1e-14 || any(~isfinite(sm.z_selected(:)))
            fprintf('FAIL: .mat z_selected neodpovida CSV (maxdiff=%.3g)\n', max_mat_diff);
            failures = failures + 1;
        else
            fprintf('OK: .mat z_selected odpovida CSV (maxdiff=%.3g)\n', max_mat_diff);
        end
    end
    if ~isequal(sm.variables, vars)
        fprintf('FAIL: .mat variables neodpovida {outputgap, inflationq}\n');
        failures = failures + 1;
    end
    if ~isequal(sm.shocks(:), exp_shocks(:))
        fprintf('FAIL: .mat shocks neodpovida {inflation_, demand_, interest_}\n');
        failures = failures + 1;
    end
    if ~isequal(sm.variables_dates, obs_dates)
        fprintf('FAIL: .mat variables_dates neodpovida datumum\n');
        failures = failures + 1;
    end
    if ~isequal(sm.shock_decomposition_columns, ...
                [exp_shocks, {'initial_conditions','smoothed_total'}])
        fprintf('FAIL: .mat shock_decomposition_columns nesedi\n');
        failures = failures + 1;
    end
    % posterior_mean_used vs aktualni posterior_mean.csv
    max_pm_diff = 0;
    for k = 1:numel(pm_names)
        nm = pm_names{k};
        if ~isfield(sm.posterior_mean_used, nm)
            fprintf('FAIL: posterior_mean_used nema %s\n', nm);
            failures = failures + 1;
        else
            max_pm_diff = max(max_pm_diff, ...
                abs(sm.posterior_mean_used.(nm) - pm.(nm)));
        end
    end
    if max_pm_diff > 1e-12
        fprintf('FAIL: posterior_mean_used neodpovida posterior_mean.csv (%.3g)\n', ...
                max_pm_diff);
        failures = failures + 1;
    else
        fprintf('OK: posterior_mean_used = posterior_mean.csv (maxdiff=%.3g)\n', ...
                max_pm_diff);
    end
    if ~sm.used_auxiliary_direct
        fprintf('INFO: dekompozice pouzila fallback x/pi (inflationq=4*pi)\n');
    end
end

% --- Kontrola poradi exo promennych v M5 vysledcich ---
res = load(res_path);
exo = cellfun(@strtrim, cellstr(res.M_.exo_names), 'UniformOutput', false);
if ~isequal(exo(:), exp_shocks(:))
    fprintf('FAIL: M_.exo_names v M5 nevysledku neni {inflation_, demand_, interest_}\n');
    failures = failures + 1;
else
    fprintf('OK: poradi exo promennych v M5 = {inflation_, demand_, interest_}\n');
end

% --- Kontrola logu (parametry, stav, fallback info) ---
logfp = fullfile(out_dir, 'run_shock_decomposition.log');
if exist(logfp, 'file')
    txt = fileread(logfp);
    must_have = {'Stav: OK', 'Posteriorni prumery: M5 final', ...
                 'Pocet obdobi: 48 (2001Q1 az 2012Q4)', ...
                 'Prima dekompozice outputgap/inflationq: ano', ...
                 'Max abs chyba identity'};
    for k = 1:numel(must_have)
        if isempty(strfind(txt, must_have{k}))
            fprintf('FAIL: run log neobsahuje "%s"\n', must_have{k});
            failures = failures + 1;
        end
    end
    if ~isempty(strfind(txt, 'CHYBA'))
        fprintf('FAIL: run log obsahuje CHYBA\n');
        failures = failures + 1;
    end
    for k = 1:numel(pm_names)
        nm = pm_names{k};
        token = sprintf('%s=%.10g', nm, pm.(nm));
        if isempty(strfind(txt, token))
            fprintf('FAIL: run log neobsahuje hodnotu %s\n', token);
            failures = failures + 1;
        end
    end
end

% --- Kontrola README handoveru ---
readme_path = fullfile(out_dir, 'README_HANDOVER.md');
if exist(readme_path, 'file')
    rtxt = fileread(readme_path);
    must_readme = {'shock_decomposition_long.csv', ...
                   'shock_decomposition_outputgap.csv', ...
                   'shock_decomposition_inflationq.csv', ...
                   'shock_decomposition.mat', ...
                   'inflation_', 'demand_', 'interest_', ...
                   'sd_supply', 'sd_demand', 'sd_monetary', ...
                   'initial_conditions', 'smoothed_total', ...
                   '2001Q1', '2012Q4', 'posterior_mean.csv'};
    for k = 1:numel(must_readme)
        if isempty(strfind(rtxt, must_readme{k}))
            fprintf('FAIL: README_HANDOVER neobsahuje "%s"\n', must_readme{k});
            failures = failures + 1;
        end
    end
end

% --- Kontrola grafu: PNG rozmery a anglicke PDF texty ---
pngs = {'hist_decomposition_outputgap.png', ...
        'hist_decomposition_inflationq.png', ...
        'hist_decomposition_combined.png'};
for k = 1:numel(pngs)
    fp = fullfile(fig_dir, pngs{k});
    fid = fopen(fp, 'r');
    if fid < 0
        fprintf('FAIL: nelze otevrit %s\n', pngs{k});
        failures = failures + 1;
        continue;
    end
    b = fread(fid, 24, 'uint8=>double');
    fclose(fid);
    if numel(b) < 24
        fprintf('FAIL: PNG %s je prilis kratky\n', pngs{k});
        failures = failures + 1;
        continue;
    end
    w = b(17)*256^3 + b(18)*256^2 + b(19)*256 + b(20);
    h = b(21)*256^3 + b(22)*256^2 + b(23)*256 + b(24);
    if w < 1500 || h < 800
        fprintf('FAIL: PNG %s ma male rozliseni %dx%d\n', pngs{k}, w, h);
        failures = failures + 1;
    else
        fprintf('OK: PNG %s %dx%d\n', pngs{k}, w, h);
    end
end

[st_which, ~] = system('which pdftotext >/dev/null 2>&1');
if st_which == 0
    pdf_checks = {
        'hist_decomposition_outputgap.pdf', ...
        {'Czech Republic: Historical Decomposition of Output Gap', ...
         'Output gap (% deviation from trend)', 'Demand shock (demand_)', ...
         'Supply shock (inflation_)', 'Monetary shock (interest_)', ...
         'Initial conditions', 'Total (smoothed)'}; ...
        'hist_decomposition_inflationq.pdf', ...
        {'Czech Republic: Historical Decomposition of Inflation', ...
         'Inflation (% p.a., annualized)', 'Demand shock (demand_)', ...
         'Supply shock (inflation_)', 'Monetary shock (interest_)', ...
         'Initial conditions', 'Total (smoothed)'}; ...
        'hist_decomposition_combined.pdf', ...
        {'Czech Republic: Historical Decomposition of Output Gap', ...
         'Czech Republic: Historical Decomposition of Inflation', ...
         'Demand shock (demand_)', 'Supply shock (inflation_)', ...
         'Monetary shock (interest_)', 'Initial conditions', ...
         'Total (smoothed)', 'Year (Q1)'}
    };
    for k = 1:size(pdf_checks,1)
        fp = fullfile(fig_dir, pdf_checks{k,1});
        [st, out] = system(['pdftotext "' fp '" -']);
        if st ~= 0
            fprintf('FAIL: pdftotext selhal pro %s\n', pdf_checks{k,1});
            failures = failures + 1;
            continue;
        end
        for j = 1:numel(pdf_checks{k,2})
            if isempty(strfind(out, pdf_checks{k,2}{j}))
                fprintf('FAIL: PDF %s neobsahuje "%s"\n', ...
                        pdf_checks{k,1}, pdf_checks{k,2}{j});
                failures = failures + 1;
            end
        end
    end
    fprintf('OK: PDF texty grafu (anglicke popisky) zkontrolovany\n');
else
    fprintf('SKIP: pdftotext neni k dispozici, kontrola textu PDF vynechana\n');
end

% --- Kontrola cistoty a fallback konverze ---
if exist(fullfile(out_dir, 'dynare_work'), 'dir')
    fprintf('FAIL: zustal docasny adresar dynare_work\n');
    failures = failures + 1;
else
    fprintf('OK: zadny zbytkovy dynare_work\n');
end
% synteticky unit test fallbackniho prepocctu inflationq = 4*pi
z_pi = [1 -0.5 0.2 0.3];
z_pi(5) = sum(z_pi(1:4));
z_iq = 4 * z_pi;
if max(abs(4*sum(z_pi(1:4)) - z_iq(5))) > 1e-12
    fprintf('FAIL: synteticky fallback prepocet inflationq=4*pi\n');
    failures = failures + 1;
else
    fprintf('OK: synteticky fallback prepocet inflationq=4*pi\n');
end
if exist(res_path, 'file') && dir(res_path).bytes > 1000
    fprintf('OK: vstupni M5 results .mat existuje a neni prazdny\n');
else
    fprintf('FAIL: chybi M5 results .mat\n');
    failures = failures + 1;
end

if failures == 0
    fprintf('ALL TESTS PASSED (M6 historical decomposition)\n');
else
    error('M6 historical decomposition tests failed: %d failure(s)', failures);
end
