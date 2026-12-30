function compute_posterior_mean_irfs(template_mod, posterior_mean_csv, out_csv)
% compute_posterior_mean_irfs.m
%
% Spocte IRF (40 obdobi, jednotkove soky) pri posteriornich prumerech
% pro model dany sablonou .mod (bez MCMC; estimated_params/estimation se
% odstrani a parametry se nastavi na posteriorni prumery).
% Pozn.: Dynare stoch_simul vraci IRF na 1-SD sok (skalovany pres stderr);
% exportovane CSV proto deli kazdou serii posteriornim prumerem SD daneho
% soku, aby vystup odpovidal jednotkovym sokum (D18).
%
% Pouziti (z korene repozitare):
%   addpath('Dynare');
%   compute_posterior_mean_irfs('Dynare/CGG99_estimation.mod', ...
%       'results/CZ/posterior_mean.csv', 'results/robustness/final_m5/irfs.csv');

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
if ~exist('template_mod', 'var') || ~exist(template_mod, 'file') || ...
        isempty(regexp(template_mod, '^[/\\]', 'once'))
    template_mod = fullfile(root, template_mod);
end
if ~exist(posterior_mean_csv, 'file') || ...
        isempty(regexp(posterior_mean_csv, '^[/\\]', 'once'))
    posterior_mean_csv = fullfile(root, posterior_mean_csv);
end
if isempty(regexp(out_csv, '^[/\\]', 'once'))
    out_csv = fullfile(root, out_csv);
end
out_dir = fileparts(out_csv);
if ~exist(out_dir, 'dir'), mkdir(out_dir); end
work_dir = fullfile(out_dir, 'irf_work');
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
mkdir(work_dir);

if exist('OCTAVE_VERSION', 'builtin')
    warning('off', 'all');
    addpath('/usr/lib/dynare/matlab');
    dynare_config();
    try, graphics_toolkit('gnuplot'); catch, end
    set(0, 'defaultfigurevisible', 'off');
else
    if exist('/usr/lib/dynare/matlab', 'dir')
        addpath('/usr/lib/dynare/matlab');
    end
end

% --- Nacist posteriorni prumery ---
pm = struct();
fid = fopen(posterior_mean_csv, 'r');
if fid < 0, error('Nelze otevrit %s', posterior_mean_csv); end
fgetl(fid);
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    pm.(strtrim(parts{1})) = str2double(parts{2});
end
fclose(fid);

% --- Sestavit docasny .mod s pevnymi posteriornimi prumery ---
mod_txt = fileread(template_mod);
p_names = {'lambda','sigma_e','rho_r','phi_pi','phi_y'};
for k = 1:numel(p_names)
    pn = p_names{k};
    if isfield(pm, pn) && isfinite(pm.(pn))
        pat = ['(?m)^' pn '\s*=\s*[^;]*;'];
        m = regexp(mod_txt, pat, 'match');
        if numel(m) ~= 1
            error('Ocekavana prave 1 shoda pro parametr %s v %s, nalezeno %d', pn, template_mod, numel(m));
        end
        mod_txt = regexprep(mod_txt, pat, sprintf('%s = %.17g;', pn, pm.(pn)));
    end
end
sh_names = {'demand_','inflation_','interest_'};
sd_names = {'sd_demand','sd_supply','sd_monetary'};
for k = 1:numel(sh_names)
    if isfield(pm, sd_names{k}) && isfinite(pm.(sd_names{k}))
        pat = ['(?m)(var\s+' sh_names{k} ';\s*\n\s*stderr\s+)[^;]*;'];
        m = regexp(mod_txt, pat, 'match');
        if numel(m) ~= 1
            error('Ocekavana prave 1 shoda pro stderr %s v %s, nalezeno %d', sh_names{k}, template_mod, numel(m));
        end
        mod_txt = regexprep(mod_txt, pat, ...
            ['$1' sprintf('%.17g', pm.(sd_names{k})) ';']);
    end
end
idx_est = strfind(mod_txt, sprintf('\nestimated_params;'));
if isempty(idx_est)
    error('V sablone %s nenalezen blok estimated_params;', template_mod);
end
mod_txt = [mod_txt(1:idx_est(1)), ...
           sprintf('steady;\nstoch_simul(order=1, irf=40, nograph, noprint);\n')];
fid = fopen(fullfile(work_dir, 'CGG99_estimation.mod'), 'w');
fwrite(fid, mod_txt);
fclose(fid);

% --- Spustit Dynare a ulozit IRF ---
old_dir = pwd;
try
    cd(work_dir);
    dynare('CGG99_estimation.mod', 'nointeractive');
    res_path = fullfile(work_dir, 'CGG99_estimation', 'Output', ...
                        'CGG99_estimation_results.mat');
    res = load(res_path);
    oo_ = res.oo_;
    shocks = {'interest_','demand_','inflation_'};
    % Posteriorni prumer SD pro kazdy sok (slouzi k normalizaci z 1-SD
    % vystupu Dynare na jednotkovy sok).
    shock_sd_fields = {'sd_monetary','sd_demand','sd_supply'};
    var_names = {'x','i','pi','interest','inflation','inflationq','outputgap'};
    fid = fopen(out_csv, 'w');
    fprintf(fid, 'shock,variable,period,response\n');
    for s = 1:numel(shocks)
        sd_field = shock_sd_fields{s};
        if ~isfield(pm, sd_field) || ~isfinite(pm.(sd_field)) || pm.(sd_field) <= 0
            error('Chybi kladna posteriorni SD "%s" pro normalizaci IRF', sd_field);
        end
        shock_sd = pm.(sd_field);
        for j = 1:numel(var_names)
            fname = [var_names{j} '_' shocks{s}];
            if isfield(oo_.irfs, fname)
                y = oo_.irfs.(fname) / shock_sd;
                for t = 1:numel(y)
                    fprintf(fid, '%s,%s,%d,%.17g\n', ...
                            shocks{s}, var_names{j}, t, y(t));
                end
            end
        end
    end
    fclose(fid);
    copyfile(posterior_mean_csv, fullfile(out_dir, 'irfs_posterior_mean_used.csv'));
    cd(old_dir);
    if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
    fprintf('Hotovo: IRF pri posteriornich prumerech -> %s\n', out_csv);
catch err
    cd(old_dir);
    if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
    rethrow(err);
end
end
