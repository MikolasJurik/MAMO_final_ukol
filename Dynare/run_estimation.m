% run_estimation.m
%
% Spusti odhad CZ podle PLAN.md, krok 5 (M4 kratky test nebo M5 finalni beh).
%
% Spusteni z korene repozitare:
%   M4 kratky test (mh_replic=1000):
%     octave --no-gui --eval "run('Dynare/run_estimation.m')"
%
%   M5 finalni beh (mh_replic=20000):
%     octave --no-gui --eval "estimation_mode='final'; run('Dynare/run_estimation.m')"
%
%   EA finalni beh podle D14 (Osoba 4; stejne technicke nastaveni jako
%   M5 CR, jina data a vystupni slozka):
%     octave --no-gui --eval "estimation_mode='final_ea'; run('Dynare/run_estimation.m')"
%
% Vystupy:
%   M4: results/CZ/m4_test/
%   M5: results/CZ/ (finalni vysledky; M4 zustava v results/CZ/m4_test/)
%   EA: results/EA/ (final_ea; sdilena sablona zustava s cz_obs.csv,
%        datafile se prepise jen v docasne pracovni kopii)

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
estimation_mode = lower(estimation_mode);
is_m4 = strcmp(estimation_mode, 'm4');
is_final = ~is_m4;
% Datovy soubor v data_transformed/ a v pracovni kopii .mod (datafile=...).
% Vychozi CZ; prepisuje jen case 'final_ea'. Sdilena sablona se nemeni.
data_file_name = 'cz_obs.csv';

switch estimation_mode
    case 'm4'
        out_dir = fullfile(root, 'results', 'CZ', 'm4_test');
        mh_replic_target = 1000;
        mod_file_name = 'CGG99_estimation_m4_priorvar.mod';
        summary_txt_name = 'm4_summary.txt';
    case 'final'
        out_dir = fullfile(root, 'results', 'CZ');
        mh_replic_target = 20000;
        mod_file_name = 'CGG99_estimation.mod';
        summary_txt_name = 'm5_summary.txt';
    case 'final_ea'
        % EA finalni odhad (Osoba 4): stejne D14 nastaveni jako 'final'
        % (mode_compute=6, hessian, mh_replic=20000, mh_nblocks=2,
        % mh_drop=0.2 v CGG99_estimation.mod), jen ea_obs.csv a results/EA.
        out_dir = fullfile(root, 'results', 'EA');
        mh_replic_target = 20000;
        mod_file_name = 'CGG99_estimation.mod';
        summary_txt_name = 'm5_ea_summary.txt';
        data_file_name = 'ea_obs.csv';
    case 'fix_sigma_e'
        out_dir = fullfile(root, 'results', 'robustness', 'fix_sigma_e');
        mh_replic_target = 20000;
        mod_file_name = 'CGG99_estimation_fix_sigma_e.mod';
        summary_txt_name = 'm7_summary.txt';
    case 'fix_lambda'
        out_dir = fullfile(root, 'results', 'CZ', 'attempts', 'attempt_fix_lambda');
        mh_replic_target = 20000;
        mod_file_name = 'CGG99_estimation_fix_lambda.mod';
        summary_txt_name = 'm5_summary.txt';
    case 'pilot_mode6_priorvar'
        out_dir = fullfile(root, 'results', 'CZ', 'attempts', 'attempt_pilot_mode6_priorvar');
        mh_replic_target = 2000;
        mod_file_name = 'CGG99_estimation_pilot_mode6_priorvar.mod';
        summary_txt_name = 'm5_summary.txt';
    case 'pilot_mode6_hessian'
        out_dir = fullfile(root, 'results', 'CZ', 'attempts', 'attempt_pilot_mode6_hessian');
        mh_replic_target = 2000;
        mod_file_name = 'CGG99_estimation_pilot_mode6_hessian.mod';
        summary_txt_name = 'm5_summary.txt';
    case 'final_mode6_hessian'
        out_dir = fullfile(root, 'results', 'CZ');
        mh_replic_target = 20000;
        mod_file_name = 'CGG99_estimation.mod';
        summary_txt_name = 'm5_summary.txt';
    otherwise
        error('Neznamy estimation_mode: %s', estimation_mode);
end
work_dir = fullfile(out_dir, 'dynare_work');

% Dynare path (Octave package / dynare-matlab)
if exist('OCTAVE_VERSION', 'builtin')
    % Na tomto stroji je Dynare 6.0 dostupne v Octave pres site path.
    % Headless-safe nastaveni grafiky pro pripadne diagnosticke obrazky Dynare.
    try
        graphics_toolkit('gnuplot');
    catch
    end
    set(0, 'defaultfigurevisible', 'off');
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
fprintf(log_fid, 'Spusteno: %s\nModel: Dynare/%s\nRezim: %s (mh_replic=%d)\n', ...
        datestr(now), mod_file_name, estimation_mode, mh_replic_target);
fprintf(log_fid, 'Data: data_transformed/%s\n', data_file_name);

t_start = tic;
old_dir = pwd;
try
    % Nacist .mod a pro M4 zmenit jen mh_replic; pro EA ('final_ea')
    % zmenit jen datafile v docasne pracovni kopii. Ostatni nastaveni
    % (vcetne D14 mode_compute=6/hessian) zustava podle sablony.
    mod_txt = fileread(fullfile(dynare_dir, mod_file_name));
    if mh_replic_target ~= 20000
        mod_txt = strrep(mod_txt, 'mh_replic=20000', ...
                         sprintf('mh_replic=%d', mh_replic_target));
    end
    mod_txt = strrep(mod_txt, sprintf('datafile=''%s''', 'cz_obs.csv'), ...
                     sprintf('datafile=''%s''', data_file_name));
    fid = fopen(fullfile(work_dir, 'CGG99_estimation.mod'), 'w');
    fwrite(fid, mod_txt);
    fclose(fid);
    copyfile(fullfile(root, 'data_transformed', data_file_name), ...
             fullfile(work_dir, data_file_name));

    cd(work_dir);
    % Plny vystup Dynare ulozit do estimation.log (evalc funguje v Octave i MATLABu).
    if is_final
        est_log_txt = evalc("dynare('CGG99_estimation.mod', 'nointeractive')");
        fid = fopen(fullfile(out_dir, 'estimation.log'), 'w');
        fwrite(fid, est_log_txt);
        fclose(fid);
    else
        dynare('CGG99_estimation.mod', 'nointeractive');
    end

    out_work = fullfile(work_dir, 'CGG99_estimation');
    res_path = fullfile(out_work, 'Output', 'CGG99_estimation_results.mat');
    mode_path = fullfile(out_work, 'Output', 'CGG99_estimation_mode.mat');
    if ~exist(res_path, 'file')
        error('Chybi vystup Dynare: %s', res_path);
    end
    copyfile(res_path, fullfile(out_dir, 'CGG99_estimation_results.mat'));
    if exist(mode_path, 'file')
        copyfile(mode_path, fullfile(out_dir, 'CGG99_estimation_mode.mat'));
    end

    % Pro M5 zkopirovat MCMC soubory.
    % Dynare LaTeX a graficke vystupy ukladame do samostatnych adresaru
    % dynare_latex a dynare_graphs, aby neprepsaly rucne pripravene
    % podklady v results/CZ/latex a results/CZ/graphs. Metropolis se naopak
    % u noveho odhadu zamerne nahrazuje novymi MCMC soubory.
    if is_final
        copy_dirs = {'metropolis'};
        for k = 1:numel(copy_dirs)
            src = fullfile(out_work, copy_dirs{k});
            dst = fullfile(out_dir, copy_dirs{k});
            if exist(src, 'dir')
                if exist(dst, 'dir'), rmdir(dst, 's'); end
                copyfile(src, dst);
            end
        end
        src_latex = fullfile(out_work, 'latex');
        dst_latex = fullfile(out_dir, 'dynare_latex');
        if exist(src_latex, 'dir')
            if exist(dst_latex, 'dir'), rmdir(dst_latex, 's'); end
            copyfile(src_latex, dst_latex);
        end
        src_graphs = fullfile(out_work, 'graphs');
        dst_graphs = fullfile(out_dir, 'dynare_graphs');
        if exist(src_graphs, 'dir')
            if exist(dst_graphs, 'dir'), rmdir(dst_graphs, 's'); end
            copyfile(src_graphs, dst_graphs);
        end
        % Kopie pouzite estimation sablony pro handover: pracovni kopie
        % (u 'final_ea' obsahuje datafile='ea_obs.csv'; u 'final' je
        % obsahove totozna se sdilenou sablonou).
        copyfile(fullfile(work_dir, 'CGG99_estimation.mod'), ...
                 fullfile(out_dir, mod_file_name));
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
    pmed = [];
    if is_final && isfield(res.oo_, 'posterior_median')
        pmed = res.oo_.posterior_median;
    end
    prior_mean = res.bayestopt_.p1;
    prior_names = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
    fid = fopen(fullfile(out_dir, 'posterior_summary.csv'), 'w');
    if is_final && ~isempty(pmed)
        fprintf(fid, 'parameter,prior_mean,posterior_mean,posterior_median,posterior_std,hpd90_low,hpd90_high\n');
    else
        fprintf(fid, 'parameter,prior_mean,posterior_mean,posterior_std,hpd90_low,hpd90_high\n');
    end
    for k = 1:numel(pnames)
        pn = pnames{k};
        if ~isfield(pm.parameters, pn)
            continue; % fixovany parametr (fallback) neni odhadovany
        end
        kW = find(strcmp(prior_names, pn), 1);
        if is_final && ~isempty(pmed)
            fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g\n', pn, ...
                    prior_mean(kW), pm.parameters.(pn), pmed.parameters.(pn), ...
                    ps.parameters.(pn), lo.parameters.(pn), hi.parameters.(pn));
        else
            fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g\n', pn, ...
                    prior_mean(kW), pm.parameters.(pn), ps.parameters.(pn), ...
                    lo.parameters.(pn), hi.parameters.(pn));
        end
    end
    for k = 1:numel(snames)
        sn = snames{k};
        if ~isfield(pm.shocks_std, sn)
            continue;
        end
        kW = find(strcmp(prior_names, sn), 1);
        if is_final && ~isempty(pmed)
            fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g\n', sdisplay{k}, ...
                    prior_mean(kW), pm.shocks_std.(sn), pmed.shocks_std.(sn), ...
                    ps.shocks_std.(sn), lo.shocks_std.(sn), hi.shocks_std.(sn));
        else
            fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g\n', sdisplay{k}, ...
                    prior_mean(kW), pm.shocks_std.(sn), ps.shocks_std.(sn), ...
                    lo.shocks_std.(sn), hi.shocks_std.(sn));
        end
    end
    fclose(fid);

    % Handover posterior mean pro Osobu 2 a Osobu 4 (bezici M4 i M5)
    % Vcetne fixovaných parametru (fallback): jejich hodnota z M_.params.
    fidm = fopen(fullfile(out_dir, 'posterior_mean.csv'), 'w');
    fprintf(fidm, 'parameter,posterior_mean\n');
    mnames = cellfun(@strtrim, cellstr(res.M_.param_names), 'UniformOutput', false);
    for k = 1:numel(pnames)
        pn = pnames{k};
        if isfield(pm.parameters, pn)
            fprintf(fidm, '%s,%.17g\n', pn, pm.parameters.(pn));
        else
            jm = find(strcmp(mnames, pn), 1);
            if ~isempty(jm)
                fprintf(fidm, '%s,%.17g\n', pn, res.M_.params(jm));
            end
        end
    end
    for k = 1:numel(snames)
        sn = snames{k};
        if isfield(pm.shocks_std, sn)
            fprintf(fidm, '%s,%.17g\n', sdisplay{k}, pm.shocks_std.(sn));
        end
    end
    fclose(fidm);

    % --- MCMC info (acceptance, settings) ---
    hist_path = fullfile(out_work, 'metropolis', 'CGG99_estimation_mh_history_0.mat');
    acc = NaN;
    if exist(hist_path, 'file')
        h = load(hist_path);
        if isfield(h, 'record') && isfield(h.record, 'AcceptanceRatio')
            acc = h.record.AcceptanceRatio;
        end
    end
    fid = fopen(fullfile(out_dir, summary_txt_name), 'w');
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
    if is_final
        fprintf(fid, 'Prubeh: %.1f s\n', toc(t_start));
        fprintf(fid, 'Posterior summary: posterior_summary.csv\n');
        fprintf(fid, 'Posterior mean handover: posterior_mean.csv\n');
        fprintf(fid, 'Metropolis files: metropolis/\n');
        fprintf(fid, 'Geweke/Brooks-Gelman viz oo_.convergence a estimation.log\n');
    else
        fprintf(fid, 'Poznamka: M4 je kratky test (mh_replic=1000); MCMC konvergencni\n');
        fprintf(fid, 'diagnostika vyzaduje >2000 iteraci a patri do M5.\n');
    end
    fclose(fid);

    fprintf(log_fid, 'Stav: OK\nCas: %.1f s\n', toc(t_start));
    fprintf(log_fid, 'Vystupy: CGG99_estimation_results.mat, CGG99_estimation_mode.mat, posterior_summary.csv, posterior_mean.csv, %s\n', summary_txt_name);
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
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
