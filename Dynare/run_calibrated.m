% run_calibrated.m
%
% Overi kalibrovanou kopii modelu (M1): spusti Dynare pro
% Dynare/CGG99_calibrated.mod a ulozi eigenvalues, BK kontrolu, momenty
% a IRF do results/calibrated/.
%
% Spusteni z korene repozitare (Octave nebo MATLAB):
%   octave --no-gui --eval "run('Dynare/run_calibrated.m')"
%   matlab -batch "run('Dynare/run_calibrated.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
cal_dir = fullfile(root, 'results', 'calibrated');
work_dir = fullfile(cal_dir, 'dynare_work');

% Dynare path (Octave package / dynare-matlab)
if exist('OCTAVE_VERSION', 'builtin')
    % Na tomto stroji je Dynare 6.0 dostupne v Octave pres site path.
else
    % MATLAB: cesta k Dynare (upravit podle instalace, napr. /usr/lib/dynare/matlab)
    if exist('/usr/lib/dynare/matlab', 'dir')
        addpath('/usr/lib/dynare/matlab');
    end
end

if ~exist(cal_dir, 'dir'), mkdir(cal_dir); end
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
mkdir(work_dir);

log_file = fullfile(cal_dir, 'run_calibrated.log');
if exist(log_file, 'file'), delete(log_file); end

old_dir = pwd;
log_fid = fopen(log_file, 'w');
fprintf(log_fid, 'Spusteno: %s\nModel: Dynare/CGG99_calibrated.mod\nDynare: 6.0 (Octave)\n', datestr(now));
try
    copyfile(fullfile(dynare_dir, 'CGG99_calibrated.mod'), ...
             fullfile(work_dir, 'CGG99_calibrated.mod'));
    cd(work_dir);
    dynare CGG99_calibrated.mod;

    res_mat = fullfile(work_dir, 'CGG99_calibrated', 'Output', ...
                       'CGG99_calibrated_results.mat');
    copyfile(res_mat, fullfile(cal_dir, 'CGG99_calibrated_results.mat'));
    load(res_mat);

    % --- Kontrola determinacy / Blanchard-Kahn ---
    n_stable = sum(abs(oo_.dr.eigval) < 1);
    n_unstable = numel(oo_.dr.eigval) - n_stable;
    % Pozn.: oo_.dr.eigval obsahuje i generalizovana eigenvalues
    % pomocnych promennych (leady/lagy >= 2), proto nektere |eig| jsou
    % 0, velmi velke nebo Inf. Rozhodujici je pocet stabilnich/nestabilnich
    % korenu a to, ze Dynare nasel reseni (stoch_simul probehl bez chyby).
    bk_ok = (oo_.dr.sdim == M_.nspred) && (oo_.dr.edim == M_.nsfwrd);

    % Normalizace IRF na jednotkove soky (D18); stejne hodnoty jdou do irfs.csv.
    shocks = {'interest_','demand_','inflation_'};
    var_names = {'x','i','pi','interest','inflation','inflationq','outputgap'};
    exo_names = cellfun(@strtrim, cellstr(M_.exo_names), 'UniformOutput', false);
    shock_sd = struct();
    for k = 1:numel(exo_names)
        shock_sd.(exo_names{k}) = sqrt(M_.Sigma_e(k, k));
    end
    irf_max = 0;
    for s = 1:numel(shocks)
        if ~isfield(shock_sd, shocks{s}) || shock_sd.(shocks{s}) <= 0
            error('Chybi kladny stderr pro sok %s', shocks{s});
        end
        for j = 1:numel(var_names)
            fname = [var_names{j} '_' shocks{s}];
            if isfield(oo_.irfs, fname)
                y = oo_.irfs.(fname) / shock_sd.(shocks{s});
                irf_max = max(irf_max, max(abs(y)));
            end
        end
    end

    fid = fopen(fullfile(cal_dir, 'bk_check.txt'), 'w');
    fprintf(fid, 'CGG99_calibrated.mod - kontrola reseni (Dynare %s)\n', oo_.dynare_version);
    fprintf(fid, 'M_.nstatic = %d\n', M_.nstatic);
    fprintf(fid, 'M_.npred   = %d\n', M_.npred);
    fprintf(fid, 'M_.nboth   = %d\n', M_.nboth);
    fprintf(fid, 'M_.nfwrd   = %d\n', M_.nfwrd);
    fprintf(fid, 'M_.nspred  = %d\n', M_.nspred);
    fprintf(fid, 'M_.nsfwrd  = %d\n', M_.nsfwrd);
    fprintf(fid, 'oo_.dr.sdim (pocet stabilnich korenu)   = %d\n', oo_.dr.sdim);
    fprintf(fid, 'oo_.dr.edim (pocet nestabilnich korenu) = %d\n', oo_.dr.edim);
    fprintf(fid, 'Pocet |eig| < 1 = %d, |eig| >= 1 = %d\n', n_stable, n_unstable);
    fprintf(fid, 'BK podminka (sdim == nspred a edim == nsfwrd): %d\n', bk_ok);
    fprintf(fid, 'Poznamka: raw oo_.dr.eigval obsahuje i velke/Inf generalizovane\n');
    fprintf(fid, 'eigenvalues pomocnych promennych vzniklych substituci leadu/lagu >= 2;\n');
    fprintf(fid, 'pro jednoznacne stabilni reseni je smerodajny pocet korenu a BK podminka.\n');
    fprintf(fid, 'Max |IRF| v exportovanych IRF (jednotkove soky, 40 obdobi): %.10g\n', irf_max);
    fclose(fid);

    % --- Eigenvalues (serazene podle modulu) ---
    [~, idx] = sort(abs(oo_.dr.eigval));
    ev = oo_.dr.eigval(idx);
    fid = fopen(fullfile(cal_dir, 'eigenvalues.csv'), 'w');
    fprintf(fid, 'rank,real,imag,abs,stable\n');
    for k = 1:numel(ev)
        fprintf(fid, '%d,%.17g,%.17g,%.17g,%d\n', ...
                k, real(ev(k)), imag(ev(k)), abs(ev(k)), abs(ev(k)) < 1);
    end
    fclose(fid);

    % --- Nepodminene momenty (SD) ---
    endo = cellfun(@strtrim, cellstr(M_.endo_names), 'UniformOutput', false);
    fid = fopen(fullfile(cal_dir, 'moments.csv'), 'w');
    fprintf(fid, 'variable,variance,sd,mean\n');
    for j = 1:numel(var_names)
        k = find(strcmp(endo, var_names{j}), 1);
        if ~isempty(k)
            v = oo_.var(k, k);
            m = NaN;
            if isfield(oo_, 'mean') && numel(oo_.mean) >= k
                m = oo_.mean(k);
            end
            fprintf(fid, '%s,%.17g,%.17g,%.17g\n', var_names{j}, v, sqrt(v), m);
        end
    end
    fclose(fid);

    % --- IRF (dlouhy format: shock,variable,period,response) ---
    % Vystup je normalizovan na jednotkove soky (D18): Dynare vraci IRF na
    % 1-SD sok, proto kazdou serii delime stderr daneho soku z M_.Sigma_e.
    fid = fopen(fullfile(cal_dir, 'irfs.csv'), 'w');
    fprintf(fid, 'shock,variable,period,response\n');
    for s = 1:numel(shocks)
        if ~isfield(shock_sd, shocks{s}) || shock_sd.(shocks{s}) <= 0
            error('Chybi kladny stderr pro sok %s', shocks{s});
        end
        for j = 1:numel(var_names)
            fname = [var_names{j} '_' shocks{s}];
            if isfield(oo_.irfs, fname)
                y = oo_.irfs.(fname) / shock_sd.(shocks{s});
                for t = 1:numel(y)
                    fprintf(fid, '%s,%s,%d,%.17g\n', shocks{s}, var_names{j}, t, y(t));
                end
            end
        end
    end
    fclose(fid);

    fprintf('\nHotovo: results/calibrated/ (mat, bk_check.txt, eigenvalues.csv, moments.csv, irfs.csv)\n');
    fprintf(log_fid, 'Stav: OK\nVystupy: CGG99_calibrated_results.mat, bk_check.txt, eigenvalues.csv, moments.csv, irfs.csv\n');
    fclose(log_fid);
catch err
    fprintf(2, 'CHYBA: %s\n', err.message);
    fprintf(log_fid, 'Stav: CHYBA - %s\n', err.message);
    fclose(log_fid);
    cd(old_dir);
    rethrow(err);
end
cd(old_dir);
rmdir(work_dir, 's');
