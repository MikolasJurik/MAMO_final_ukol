function compare_fix_sigma_e()
% compare_fix_sigma_e.m
%
% M7 robustnost, varianta 2: srovnani finalniho M5 odhadu s citlivostnim
% odhadem pri fixnim sigma_e = 6.25 (results/robustness/fix_sigma_e/).
% Porovnava posteriorni statistiky (zejmena phi_pi, lambda) a vrcholy IRF
% pri jednotkovych socich (a doplnkove pri posteriornich SD socich).
% Vstupni irfs.csv jsou normalizovane na jednotkove soky (D18), proto
% tabulka *_peaks_sdshock.csv vznikne jako jednotkovy IRF * posteriorni
% prumer SD daneho soku.
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "addpath('Dynare'); compare_fix_sigma_e()"
%
% Vystupy v results/robustness/:
%   fix_sigma_e_vs_final_parameters.csv
%   fix_sigma_e_vs_final_irfs.csv
%   fix_sigma_e_vs_final_peaks.csv
%   fix_sigma_e_vs_final_peaks_sdshock.csv
%   compare_fix_sigma_e.log

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
final_dir = fullfile(root, 'results', 'CZ');
fix_dir = fullfile(root, 'results', 'robustness', 'fix_sigma_e');
out_dir = fullfile(root, 'results', 'robustness');

% --- Srovnani posteriornich statistik ---
fin_ps = read_summary(fullfile(final_dir, 'posterior_summary.csv'));
fix_ps = read_summary(fullfile(fix_dir, 'posterior_summary.csv'));
fin_pm = read_mean(fullfile(final_dir, 'posterior_mean.csv'));
fix_pm = read_mean(fullfile(fix_dir, 'posterior_mean.csv'));

% unikatni parametry v poradi finalni tabulky + pripadne dalsi z fix
params = fin_ps.parameter;
for k = 1:numel(fix_ps.parameter)
    if ~any(strcmp(params, fix_ps.parameter{k}))
        params{end+1,1} = fix_ps.parameter{k}; %#ok<AGROW>
    end
end
fid = fopen(fullfile(out_dir, 'fix_sigma_e_vs_final_parameters.csv'), 'w');
fprintf(fid, 'parameter,final_mean,final_median,final_sd,final_hpd90_low,final_hpd90_high,fix_sigma_e_mean,fix_sigma_e_median,fix_sigma_e_sd,fix_sigma_e_hpd90_low,fix_sigma_e_hpd90_high,note\n');
for k = 1:numel(params)
    pn = params{k};
    i1 = find(strcmp(fin_ps.parameter, pn), 1);
    i2 = find(strcmp(fix_ps.parameter, pn), 1);
    % hodnoty (NaN, pokud parametr v dane tabulce neni)
    if ~isempty(i1)
        fm = fin_ps.mean(i1); fmed = fin_ps.median(i1); fsd = fin_ps.sd(i1);
        flo = fin_ps.lo(i1); fhi = fin_ps.hi(i1);
    elseif isfield(fin_pm, pn)
        fm = fin_pm.(pn); fmed = NaN; fsd = NaN; flo = NaN; fhi = NaN;
    else
        fm = NaN; fmed = NaN; fsd = NaN; flo = NaN; fhi = NaN;
    end
    if ~isempty(i2)
        xm = fix_ps.mean(i2); xmed = fix_ps.median(i2); xsd = fix_ps.sd(i2);
        xlo = fix_ps.lo(i2); xhi = fix_ps.hi(i2);
    elseif isfield(fix_pm, pn)
        xm = fix_pm.(pn); xmed = NaN; xsd = NaN; xlo = NaN; xhi = NaN;
    else
        xm = NaN; xmed = NaN; xsd = NaN; xlo = NaN; xhi = NaN;
    end
    note = '';
    if strcmp(pn, 'sigma_e')
        note = 'fixed at 6.25 in sensitivity model';
    end
    fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%s\n', ...
        pn, fm, fmed, fsd, flo, fhi, xm, xmed, xsd, xlo, xhi, note);
end
fclose(fid);

% --- IRF srovnani (jednotkove soky) ---
fin_irf_path = fullfile(out_dir, 'final_m5', 'irfs.csv');
fix_irf_path = fullfile(fix_dir, 'irfs.csv');
if ~exist(fix_irf_path, 'file')
    error('Chybi IRF pro fixni sigma_e: %s', fix_irf_path);
end
fi = read_irfs(fin_irf_path);
fx = read_irfs(fix_irf_path);
fid = fopen(fullfile(out_dir, 'fix_sigma_e_vs_final_irfs.csv'), 'w');
fprintf(fid, 'shock,variable,period,final_m5,fix_sigma_e,diff_fix_minus_final\n');
for k = 1:numel(fi.value)
    idx = find(strcmp(fx.shock, fi.shock{k}) & ...
               strcmp(fx.variable, fi.variable{k}) & ...
               fx.period == fi.period(k), 1);
    if isempty(idx)
        error('Chybi odpovidajici IRF fix_sigma_e pro %s/%s/%d', ...
              fi.shock{k}, fi.variable{k}, fi.period(k));
    end
    fprintf(fid, '%s,%s,%d,%.17g,%.17g,%.17g\n', ...
        fi.shock{k}, fi.variable{k}, fi.period(k), fi.value(k), ...
        fx.value(idx), fx.value(idx) - fi.value(k));
end
fclose(fid);

% --- Vrcholy IRF (jednotkove soky) ---
write_peaks(fullfile(out_dir, 'fix_sigma_e_vs_final_peaks.csv'), fi, fx);

% --- Vrcholy IRF pri posteriornich SD socich ---
fin_sd = shock_sd_map(fin_pm);
fix_sd = shock_sd_map(fix_pm);
fi_sd = scale_irfs(fi, fin_sd);
fx_sd = scale_irfs(fx, fix_sd);
write_peaks(fullfile(out_dir, 'fix_sigma_e_vs_final_peaks_sdshock.csv'), fi_sd, fx_sd);

fid = fopen(fullfile(out_dir, 'compare_fix_sigma_e.log'), 'w');
fprintf(fid, 'M7 robustnost: finalni M5 vs citlivostni odhad s fixnim sigma_e=6.25\n');
fprintf(fid, 'Spusteno: %s\n', datestr(now));
fprintf(fid, 'Finalni M5: results/CZ/\n');
fprintf(fid, 'Fixni sigma_e: results/robustness/fix_sigma_e/\n');
fprintf(fid, 'IRF pri posteriornich prumerech (40 obdobi, jednotkove soky; normalizovano podle D18) v results/robustness/final_m5/irfs.csv a fix_sigma_e/irfs.csv\n');
fprintf(fid, 'Tabulka *_peaks_sdshock.csv = jednotkove IRF * posteriorni prumer SD (1-SD sok)\n');
fprintf(fid, 'Stav: OK\n');
fclose(fid);
fprintf('Hotovo: srovnani final M5 vs fix sigma_e v %s\n', out_dir);
end

% -------------------------------------------------------------------------
function s = read_summary(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
hdr = strsplit(strtrim(fgetl(fid)), ',');
data = {};
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    data{end+1,1} = strsplit(strtrim(line), ','); %#ok<AGROW>
end
fclose(fid);
s = struct();
s.parameter = {}; s.mean = []; s.median = []; s.sd = []; s.lo = []; s.hi = [];
im = find(strcmp(hdr, 'posterior_mean'), 1);
imed = find(strcmp(hdr, 'posterior_median'), 1);
isd = find(strcmp(hdr, 'posterior_std'), 1);
ilo = find(strcmp(hdr, 'hpd90_low'), 1);
ihi = find(strcmp(hdr, 'hpd90_high'), 1);
for k = 1:numel(data)
    parts = data{k};
    s.parameter{end+1,1} = parts{1}; %#ok<AGROW>
    if ~isempty(im), s.mean(end+1,1) = str2double(parts{im}); else, s.mean(end+1,1) = NaN; end %#ok<AGROW>
    if ~isempty(imed), s.median(end+1,1) = str2double(parts{imed}); else, s.median(end+1,1) = NaN; end %#ok<AGROW>
    if ~isempty(isd), s.sd(end+1,1) = str2double(parts{isd}); else, s.sd(end+1,1) = NaN; end %#ok<AGROW>
    if ~isempty(ilo), s.lo(end+1,1) = str2double(parts{ilo}); else, s.lo(end+1,1) = NaN; end %#ok<AGROW>
    if ~isempty(ihi), s.hi(end+1,1) = str2double(parts{ihi}); else, s.hi(end+1,1) = NaN; end %#ok<AGROW>
end
end

function m = read_mean(path)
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

function r = read_irfs(path)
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

function sd = shock_sd_map(pm)
sd = struct();
if isfield(pm, 'sd_demand'), sd.demand_ = pm.sd_demand; else, sd.demand_ = NaN; end
if isfield(pm, 'sd_supply'), sd.inflation_ = pm.sd_supply; else, sd.inflation_ = NaN; end
if isfield(pm, 'sd_monetary'), sd.interest_ = pm.sd_monetary; else, sd.interest_ = NaN; end
end

function r = scale_irfs(rin, sd)
r = rin;
r.value = rin.value;
for k = 1:numel(r.value)
    sh = r.shock{k};
    if isfield(sd, sh) && isfinite(sd.(sh))
        r.value(k) = rin.value(k) * sd.(sh);
    end
end
end

function write_peaks(path, fi, fx)
ushocks = unique(fi.shock);
uvars = unique(fi.variable);
fid = fopen(path, 'w');
fprintf(fid, 'shock,variable,final_peak_value,final_peak_period,final_peak_abs,fix_sigma_e_peak_value,fix_sigma_e_peak_period,fix_sigma_e_peak_abs,ratio_fix_over_final_peak_abs\n');
for a = 1:numel(ushocks)
    for b = 1:numel(uvars)
        sh = ushocks{a}; vn = uvars{b};
        sel = strcmp(fi.shock, sh) & strcmp(fi.variable, vn);
        vh = fi.value(sel); ph = fi.period(sel);
        sel2 = strcmp(fx.shock, sh) & strcmp(fx.variable, vn);
        vx = fx.value(sel2); px = fx.period(sel2);
        if isempty(vh) || isempty(vx), continue; end
        [ah, ih] = max(abs(vh));
        [ax, ix] = max(abs(vx));
        if ah ~= 0, ratio = ax / ah; else, ratio = NaN; end
        fprintf(fid, '%s,%s,%.17g,%d,%.17g,%.17g,%d,%.17g,%.17g\n', ...
            sh, vn, vh(ih), ph(ih), ah, vx(ix), px(ix), ax, ratio);
    end
end
fclose(fid);
end
