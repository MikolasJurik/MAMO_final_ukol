% run_shock_decomposition.m
%
% M6: historicka sokova dekompozice CR pri posteriornich prumerech M5.
% Spousti se z korene repozitare:
%   octave --no-gui --eval "run('Dynare/run_shock_decomposition.m')"
%
% Postup: z finalni M5 vysledkoveho souboru se pouziji posteriorni prumery
% (results/CZ/CGG99_estimation_results.mat, oo_.posterior_mean). V docasnem
% pracovnim adresari se z kanonicke sablony CGG99_estimation.mod vygeneruje
% model s pevnymi posteriornimi prumery (bez MCMC), aby byly k dispozici
% vygenerovane funkce modelu pro Dynare shock_decomposition. Následně se
% zavola Dynare funkce shock_decomposition nad ulozenymi vysledky M5;
% odhad se znovu nespousti.
%
% Vystupy: results/CZ/historical_decomposition/
%   shock_decomposition_long.csv
%   shock_decomposition_outputgap.csv
%   shock_decomposition_inflationq.csv
%   shock_decomposition.mat
%   run_shock_decomposition.log

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
out_dir = fullfile(root, 'results', 'CZ', 'historical_decomposition');
work_dir = fullfile(out_dir, 'dynare_work');
res_path = fullfile(root, 'results', 'CZ', 'CGG99_estimation_results.mat');
pm_path = fullfile(root, 'results', 'CZ', 'posterior_mean.csv');
data_path = fullfile(root, 'data_transformed', 'cz_obs.csv');
mod_path = fullfile(dynare_dir, 'CGG99_estimation.mod');
log_path = fullfile(out_dir, 'run_shock_decomposition.log');

if ~exist(out_dir, 'dir'), mkdir(out_dir); end
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
mkdir(work_dir);

% Dynare path + headless nastaveni
if exist('OCTAVE_VERSION', 'builtin')
    addpath('/usr/lib/dynare/matlab');
    dynare_config();
    warning('off', 'all');
    try, graphics_toolkit('gnuplot'); catch, end
    set(0, 'defaultfigurevisible', 'off');
else
    if exist('/usr/lib/dynare/matlab', 'dir')
        addpath('/usr/lib/dynare/matlab');
    end
end

log_fid = fopen(log_path, 'w');
if log_fid < 0
    error('Nelze otevrit log: %s', log_path);
end
fprintf(log_fid, 'M6 historicka sokova dekompozice CR\n');
fprintf(log_fid, 'Spusteno: %s\n', datestr(now));
fprintf(log_fid, 'Dynare/Octave: 6.0 / %s\n', version);

old_dir = pwd;
try
    % --- Nacist posteriorni prumery z M5 handover CSV ---
    pm = struct();
    fid = fopen(pm_path, 'r');
    if fid < 0, error('Chybi %s', pm_path); end
    fgetl(fid);
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(line, ',');
        pm.(strtrim(parts{1})) = str2double(parts{2});
    end
    fclose(fid);
    req = {'lambda','sigma_e','rho_r','phi_pi','phi_y', ...
           'sd_demand','sd_supply','sd_monetary'};
    for k = 1:numel(req)
        if ~isfield(pm, req{k}) || ~isfinite(pm.(req{k}))
            error('Chybi posteriorni prumer %s v %s', req{k}, pm_path);
        end
    end
    fprintf(log_fid, 'Posteriorni prumery: M5 final (results/CZ/posterior_mean.csv)\n');
    fprintf(log_fid, 'lambda=%.10g sigma_e=%.10g rho_r=%.10g\n', ...
            pm.lambda, pm.sigma_e, pm.rho_r);
    fprintf(log_fid, 'phi_pi=%.10g phi_y=%.10g\n', pm.phi_pi, pm.phi_y);
    fprintf(log_fid, 'sd_demand=%.10g sd_supply=%.10g sd_monetary=%.10g\n', ...
            pm.sd_demand, pm.sd_supply, pm.sd_monetary);

    % --- Vytvorit docasny .mod s pevnymi posteriornimi prumery ---
    % Zdroj: kanonicka finalni sablona. Odstranime estimated_params a
    % estimation blok; misto nich nechame jen rychle vygenerovani modelu.
    mod_txt = fileread(mod_path);
    p_names = {'lambda','sigma_e','rho_r','phi_pi','phi_y'};
    for k = 1:numel(p_names)
        pn = p_names{k};
        pat = ['(?m)^' pn '\s*=\s*[^;]*;'];
        m = regexp(mod_txt, pat, 'match');
        if numel(m) ~= 1
            error('Ocekavana prave 1 shoda pro parametr %s v %s, nalezeno %d', pn, mod_path, numel(m));
        end
        mod_txt = regexprep(mod_txt, pat, sprintf('%s = %.17g;', pn, pm.(pn)));
    end
    sh_names = {'demand_','inflation_','interest_'};
    sd_names = {'sd_demand','sd_supply','sd_monetary'};
    for k = 1:numel(sh_names)
        pat = ['(?m)(var\s+' sh_names{k} ';\s*\n\s*stderr\s+)[^;]*;'];
        m = regexp(mod_txt, pat, 'match');
        if numel(m) ~= 1
            error('Ocekavana prave 1 shoda pro stderr %s v %s, nalezeno %d', sh_names{k}, mod_path, numel(m));
        end
        mod_txt = regexprep(mod_txt, pat, ...
            ['$1' sprintf('%.17g', pm.(sd_names{k})) ';']);
    end
    idx_est = strfind(mod_txt, sprintf('\nestimated_params;'));
    if isempty(idx_est)
        error('V sablone %s nenalezen blok estimated_params;', mod_path);
    end
    mod_txt = [mod_txt(1:idx_est(1)), ...
               sprintf('steady;\nstoch_simul(order=1, irf=0, nograph);\n')];
    fid = fopen(fullfile(work_dir, 'CGG99_estimation.mod'), 'w');
    fwrite(fid, mod_txt);
    fclose(fid);
    copyfile(data_path, fullfile(work_dir, 'cz_obs.csv'));

    % --- Vygenerovat modelove funkce (bez odhadu/MCMC) ---
    cd(work_dir);
    tmp_log = evalc("dynare('CGG99_estimation.mod', 'nointeractive')");
    fid = fopen(fullfile(out_dir, 'prepare_model.log'), 'w');
    fwrite(fid, tmp_log);
    fclose(fid);

    % --- Nacist finalni M5 vysledky a spustit dekompozici ---
    res = load(res_path);
    M_ = res.M_;
    oo_ = res.oo_;
    options_ = res.options_;
    bayestopt_ = res.bayestopt_;
    estim_params_ = res.estim_params_;
    options_.parameter_set = 'posterior_mean';
    options_.no_graph.shock_decomposition = true;
    options_.no_graph.plot_shock_decomposition = true;
    options_.nograph = true;

    used_aux = true;
    sd_error = '';
    try
        [oo_sd, M_sd] = shock_decomposition(M_, oo_, options_, ...
            {'outputgap','inflationq'}, bayestopt_, estim_params_);
        z = oo_sd.shock_decomposition;
        enames = cellfun(@strtrim, cellstr(M_sd.endo_names), 'UniformOutput', false);
        exnames = cellfun(@strtrim, cellstr(M_sd.exo_names), 'UniformOutput', false);
        vlist_out = {'outputgap','inflationq'};
        var_idx = zeros(1, numel(vlist_out));
        for k = 1:numel(vlist_out)
            idx = find(strcmp(enames, vlist_out{k}), 1);
            if isempty(idx), error('Chybi endogenni promenna %s', vlist_out{k}); end
            var_idx(k) = idx;
        end
        z_out = zeros(numel(vlist_out), size(z,2), size(z,3));
        for k = 1:numel(vlist_out)
            z_out(k,:,:) = z(var_idx(k),:,:);
        end
    catch err1
        used_aux = false;
        sd_error = err1.message;
        fprintf(log_fid, 'Prima dekompozice outputgap/inflationq selhala: %s\n', sd_error);
        fprintf(log_fid, 'Zkousim fallback pres x a pi (inflationq = 4*pi).\n');
        % Znovu nacist, pokud predchozi volani zmenilo stav.
        res = load(res_path);
        M_ = res.M_;
        oo_ = res.oo_;
        options_ = res.options_;
        bayestopt_ = res.bayestopt_;
        estim_params_ = res.estim_params_;
        options_.parameter_set = 'posterior_mean';
        options_.no_graph.shock_decomposition = true;
        options_.no_graph.plot_shock_decomposition = true;
        options_.nograph = true;
        [oo_sd, M_sd] = shock_decomposition(M_, oo_, options_, ...
            {'x','pi'}, bayestopt_, estim_params_);
        z = oo_sd.shock_decomposition;
        enames = cellfun(@strtrim, cellstr(M_sd.endo_names), 'UniformOutput', false);
        exnames = cellfun(@strtrim, cellstr(M_sd.exo_names), 'UniformOutput', false);
        ix = find(strcmp(enames, 'x'), 1);
        ip = find(strcmp(enames, 'pi'), 1);
        if isempty(ix) || isempty(ip), error('Chybi x nebo pi v endo_names'); end
        z_out = zeros(2, size(z,2), size(z,3));
        z_out(1,:,:) = z(ix,:,:);
        z_out(2,:,:) = 4 * z(ip,:,:); % inflationq = 4*pi
        vlist_out = {'outputgap','inflationq'};
    end

    % --- Datumy z pozorovaneho CSV ---
    dates = {};
    fid = fopen(data_path, 'r');
    if fid < 0, error('Chybi data %s', data_path); end
    fgetl(fid); % header
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(line, ',');
        dates{end+1,1} = strtrim(parts{1}); %#ok<SAGROW>
    end
    fclose(fid);
    if numel(dates) ~= size(z_out, 3)
        error('Pocet datumu (%d) nesedi s poctem obdobi dekompozice (%d)', ...
              numel(dates), size(z_out,3));
    end

    % --- Identifikacni kontrola: soucet prispevku + pocatecni podminky = total ---
    nshocks = numel(exnames);
    ncols = nshocks + 2;
    if size(z_out,2) ~= ncols
        error('Necekany pocet sloupcu dekompozice: %d (ocekavano %d)', ...
              size(z_out,2), ncols);
    end
    identity_err = 0;
    for k = 1:numel(vlist_out)
        vals = squeeze(z_out(k,:,:)); % ncols x nobs
        err = max(abs(sum(vals(1:end-1,:),1) - vals(end,:)));
        identity_err = max(identity_err, err);
    end
    if identity_err > 1e-6
        error('Dekompozice nesedi: max abs chyba identity = %.3g', identity_err);
    end

    col_names = [exnames(:)', {'initial_conditions','smoothed_total'}];
    nvars = numel(vlist_out);
    ndates = numel(dates);

    % --- Ulozit dlouhy format ---
    long_path = fullfile(out_dir, 'shock_decomposition_long.csv');
    fid = fopen(long_path, 'w');
    fprintf(fid, 'date,variable,shock,contribution\n');
    for v = 1:nvars
        for t = 1:ndates
            for c = 1:ncols
                fprintf(fid, '%s,%s,%s,%.17g\n', ...
                    dates{t}, vlist_out{v}, col_names{c}, z_out(v,c,t));
            end
        end
    end
    fclose(fid);

    % --- Ulozit siroke formaty po promennych ---
    for v = 1:nvars
        wpath = fullfile(out_dir, ['shock_decomposition_' vlist_out{v} '.csv']);
        fid = fopen(wpath, 'w');
        fprintf(fid, 'date');
        for c = 1:ncols
            fprintf(fid, ',%s', col_names{c});
        end
        fprintf(fid, '\n');
        for t = 1:ndates
            fprintf(fid, '%s', dates{t});
            for c = 1:ncols
                fprintf(fid, ',%.17g', z_out(v,c,t));
            end
            fprintf(fid, '\n');
        end
        fclose(fid);
    end

    % --- Ulozit .mat s matici a metadaty ---
    z_selected = z_out; %#ok<NASGU>
    variables = vlist_out; %#ok<NASGU>
    shocks = exnames; %#ok<NASGU>
    variables_dates = dates; %#ok<NASGU>
    shock_decomposition_columns = col_names; %#ok<NASGU>
    used_auxiliary_direct = used_aux; %#ok<NASGU>
    posterior_mean_used = pm; %#ok<NASGU>
    save(fullfile(out_dir, 'shock_decomposition.mat'), ...
         'z_selected', 'variables', 'shocks', 'variables_dates', ...
         'shock_decomposition_columns', 'used_auxiliary_direct', ...
         'posterior_mean_used', '-v7');

    if used_aux
        used_aux_str = 'ano';
    else
        used_aux_str = 'ne (fallback x/pi, inflationq=4*pi)';
    end
    fprintf(log_fid, 'Prima dekompozice outputgap/inflationq: %s\n', used_aux_str);
    fprintf(log_fid, 'Pocet obdobi: %d (%s az %s)\n', ndates, dates{1}, dates{end});
    fprintf(log_fid, 'Promenne: %s\n', strjoin(vlist_out, ', '));
    fprintf(log_fid, 'Sloupce: %s\n', strjoin(col_names, ', '));
    fprintf(log_fid, 'Max abs chyba identity (soucet vs smoothed_total): %.3g\n', identity_err);
    fprintf(log_fid, 'Stav: OK\n');
    fclose(log_fid);

    fprintf('Hotovo: %s\n', out_dir);
    fprintf('Promenne: %s; obdobi: %s-%s; identita max err: %.3g\n', ...
            strjoin(vlist_out, ', '), dates{1}, dates{end}, identity_err);
catch err
    fprintf(2, 'CHYBA: %s\n', err.message);
    fprintf(log_fid, 'Stav: CHYBA - %s\n', err.message);
    fclose(log_fid);
    cd(old_dir);
    if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
    rethrow(err);
end

cd(old_dir);
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
