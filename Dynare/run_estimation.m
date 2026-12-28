% run_estimation.m
%
% Spusti odhad CZ podle PLAN.md, krok 5 (M4 kratky test nebo M5 finalni beh).
%
% Spusteni z korene repozitare:
%   Octave/MATLAB (M4 kratky test, mh_replic=1000):
%     octave --no-gui --eval "run('Dynare/run_estimation.m')"
%     matlab -batch "run('Dynare/run_estimation.m')"
%
%   M5 finalni beh (mh_replic=20000):
%     octave --no-gui --eval "estimation_mode='final'; run('Dynare/run_estimation.m')"
%
% Vystupy:
%   M4: results/CZ/m4_test/  (log, results .mat, mode .mat, posterior_summary.csv)
%   M5: results/CZ/          (stejne soubory, pro plny odhad)

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);

if ~exist('estimation_mode', 'var')
    estimation_mode = 'm4';
end

if strcmpi(estimation_mode, 'final')
    out_dir = fullfile(root, 'results', 'CZ');
    mh_replic_target = 20000;
else
    out_dir = fullfile(root, 'results', 'CZ', 'm4_test');
    mh_replic_target = 1000;
end
work_dir = fullfile(out_dir, 'dynare_work');

% Dynare path (Octave package / dynare-matlab)
if exist('OCTAVE_VERSION', 'builtin')
    % Na tomto stroji je Dynare 6.0 dostupne v Octave pres site path.
else
    % MATLAB: cesta k Dynare (upravit podle instalace, napr. /usr/lib/dynare/matlab)
    if exist('/usr/lib/dynare/matlab', 'dir')
        addpath('/usr/lib/dynare/matlab');
    end
end

if ~exist(out_dir, 'dir'), mkdir(out_dir); end
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
mkdir(work_dir);

log_file = fullfile(out_dir, 'run_estimation.log');
if exist(log_file, 'file'), delete(log_file); end
log_fid = fopen(log_file, 'w');
fprintf(log_fid, 'Spusteno: %s\nModel: Dynare/CGG99_estimation.mod\nRezim: %s (mh_replic=%d)\n', ...
        datestr(now), estimation_mode, mh_replic_target);
fprintf(log_fid, 'Data: data_transformed/cz_obs.csv\n');

old_dir = pwd;
try
    % Nacist .mod a pro M4 zmenit jen mh_replic; ostatni nastaveni zustava.
    mod_txt = fileread(fullfile(dynare_dir, 'CGG99_estimation.mod'));
    if mh_replic_target ~= 20000
        mod_txt = strrep(mod_txt, 'mh_replic=20000', ...
                         sprintf('mh_replic=%d', mh_replic_target));
    end
    fid = fopen(fullfile(work_dir, 'CGG99_estimation.mod'), 'w');
    fwrite(fid, mod_txt);
    fclose(fid);
    copyfile(fullfile(root, 'data_transformed', 'cz_obs.csv'), ...
             fullfile(work_dir, 'cz_obs.csv'));

    cd(work_dir);
    dynare('CGG99_estimation.mod', 'nointeractive');

    res_path = fullfile(work_dir, 'CGG99_estimation', 'Output', ...
                        'CGG99_estimation_results.mat');
    mode_path = fullfile(work_dir, 'CGG99_estimation', 'Output', ...
                         'CGG99_estimation_mode.mat');
    if ~exist(res_path, 'file')
        error('Chybi vystup Dynare: %s', res_path);
    end
    copyfile(res_path, fullfile(out_dir, 'CGG99_estimation_results.mat'));
    if exist(mode_path, 'file')
        copyfile(mode_path, fullfile(out_dir, 'CGG99_estimation_mode.mat'));
    end

    res = load(res_path);

    % --- Posterior summary (CSV) ---
    % Mapovani jmen na PLAN.md: stderr demand_ = sd_demand, atd.
    pnames = {'lambda','sigma_e','rho_r','phi_pi','phi_y'};
    snames = {'demand_','inflation_','interest_'};
    sdisplay = {'sd_demand','sd_supply','sd_monetary'};
    pm = res.oo_.posterior_mean;
    ps = res.oo_.posterior_std;
    lo = res.oo_.posterior_hpdinf;
    hi = res.oo_.posterior_hpdsup;
    prior_mean = res.bayestopt_.p1;
    prior_names = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
    fid = fopen(fullfile(out_dir, 'posterior_summary.csv'), 'w');
    fprintf(fid, 'parameter,prior_mean,posterior_mean,posterior_std,hpd90_low,hpd90_high\n');
    for k = 1:numel(pnames)
        pn = pnames{k};
        kW = find(strcmp(prior_names, pn), 1);
        fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g\n', pn, ...
                prior_mean(kW), pm.parameters.(pn), ps.parameters.(pn), ...
                lo.parameters.(pn), hi.parameters.(pn));
    end
    for k = 1:numel(snames)
        sn = snames{k};
        kW = find(strcmp(prior_names, sn), 1);
        fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g\n', sdisplay{k}, ...
                prior_mean(kW), pm.shocks_std.(sn), ps.shocks_std.(sn), ...
                lo.shocks_std.(sn), hi.shocks_std.(sn));
    end
    fclose(fid);

    % --- MCMC info (acceptance, seed, settings) ---
    hist_path = fullfile(work_dir, 'CGG99_estimation', 'metropolis', ...
                         'CGG99_estimation_mh_history_0.mat');
    acc = NaN;
    if exist(hist_path, 'file')
        h = load(hist_path);
        if isfield(h, 'record') && isfield(h.record, 'AcceptanceRatio')
            acc = h.record.AcceptanceRatio;
        end
    end
    fid = fopen(fullfile(out_dir, 'm4_summary.txt'), 'w');
    fprintf(fid, 'Rezim: %s, mh_replic=%d, mh_nblocks=2, mh_drop=0.2\n', ...
            estimation_mode, mh_replic_target);
    fprintf(fid, 'Dynare/Octave: %s / %s\n', res.oo_.dynare_version, version);
    if all(isfinite(acc))
        fprintf(fid, 'Acceptance ratio (chain 1..n):');
        fprintf(fid, ' %.4f', acc);
        fprintf(fid, '\n');
    else
        fprintf(fid, 'Acceptance ratio: NaN\n');
    end
    fprintf(fid, 'Posterior summary: posterior_summary.csv\n');
    fprintf(fid, 'Poznamka: M4 je kratky test (mh_replic=1000); MCMC konvergencni\n');
    fprintf(fid, 'diagnostika vyzaduje >2000 iteraci a patri do M5.\n');
    fclose(fid);

    fprintf(log_fid, 'Stav: OK\nVystupy: CGG99_estimation_results.mat, CGG99_estimation_mode.mat, posterior_summary.csv, m4_summary.txt\n');
    fclose(log_fid);
    fprintf('\nHotovo: %s\n', out_dir);
catch err
    fprintf(2, 'CHYBA: %s\n', err.message);
    fprintf(log_fid, 'Stav: CHYBA - %s\n', err.message);
    fclose(log_fid);
    cd(old_dir);
    rethrow(err);
end
cd(old_dir);
rmdir(work_dir, 's');
