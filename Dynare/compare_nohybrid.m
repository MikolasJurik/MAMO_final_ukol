function compare_nohybrid()
% compare_nohybrid.m
%
% M7 robustnost, varianta 1: srovnani hybridni kalibrovane simulace
% (results/calibrated/) s bezhybridni variantou theta=0, phi=0
% (results/robustness/nohybrid/).
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/compare_nohybrid.m')"
%
% Vystupy v results/robustness/:
%   hybrid_vs_nohybrid_moments.csv
%   hybrid_vs_nohybrid_irfs.csv
%   hybrid_vs_nohybrid_peaks.csv
%   compare_nohybrid.log

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
hyb_dir = fullfile(root, 'results', 'calibrated');
no_dir = fullfile(root, 'results', 'robustness', 'nohybrid');
out_dir = fullfile(root, 'results', 'robustness');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

% --- Momenty ---
% hybridni soubor: variable,variance,sd,mean
% bezhybridni soubor: variable,variance,sd,mean
mh = read_moments_csv(fullfile(hyb_dir, 'moments.csv'));
mn = read_moments_csv(fullfile(no_dir, 'moments.csv'));

fid = fopen(fullfile(out_dir, 'hybrid_vs_nohybrid_moments.csv'), 'w');
fprintf(fid, 'variable,hybrid_variance,hybrid_sd,nohybrid_variance,nohybrid_sd,var_diff_nohybrid_minus_hybrid,sd_diff_nohybrid_minus_hybrid,sd_pct_change\n');
for k = 1:numel(mh.variable)
    vn = mh.variable{k};
    j = find(strcmp(mn.variable, vn), 1);
    if isempty(j), continue; end
    vdiff = mn.variance(j) - mh.variance(k);
    sdiff = mn.sd(j) - mh.sd(k);
    if mh.sd(k) ~= 0
        pct = 100 * sdiff / mh.sd(k);
    else
        pct = NaN;
    end
    fprintf(fid, '%s,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g\n', ...
        vn, mh.variance(k), mh.sd(k), mn.variance(j), mn.sd(j), ...
        vdiff, sdiff, pct);
end
fclose(fid);

% --- IRF ---
ih = read_irfs_csv(fullfile(hyb_dir, 'irfs.csv'));
in = read_irfs_csv(fullfile(no_dir, 'irfs.csv'));
if numel(ih.value) ~= numel(in.value)
    error('Pocet radku IRF se lisi: hybrid=%d, nohybrid=%d', ...
          numel(ih.value), numel(in.value));
end
fid = fopen(fullfile(out_dir, 'hybrid_vs_nohybrid_irfs.csv'), 'w');
fprintf(fid, 'shock,variable,period,hybrid,nohybrid,diff_nohybrid_minus_hybrid\n');
for k = 1:numel(ih.value)
    idx = find(strcmp(in.shock, ih.shock{k}) & ...
               strcmp(in.variable, ih.variable{k}) & ...
               in.period == ih.period(k), 1);
    if isempty(idx)
        error('Chybi odpovidajici IRF pro %s/%s/%d', ...
              ih.shock{k}, ih.variable{k}, ih.period(k));
    end
    fprintf(fid, '%s,%s,%d,%.17g,%.17g,%.17g\n', ...
        ih.shock{k}, ih.variable{k}, ih.period(k), ih.value(k), ...
        in.value(idx), in.value(idx) - ih.value(k));
end
fclose(fid);

% --- Vrcholy IRF (max abs hodnota a jeji obdobi) ---
ushocks = unique(ih.shock);
uvars = unique(ih.variable);
fid = fopen(fullfile(out_dir, 'hybrid_vs_nohybrid_peaks.csv'), 'w');
fprintf(fid, 'shock,variable,hybrid_peak_value,hybrid_peak_period,hybrid_peak_abs,nohybrid_peak_value,nohybrid_peak_period,nohybrid_peak_abs,ratio_nohybrid_over_hybrid_peak_abs\n');
for a = 1:numel(ushocks)
    for b = 1:numel(uvars)
        sh = ushocks{a};
        vn = uvars{b};
        sel = strcmp(ih.shock, sh) & strcmp(ih.variable, vn);
        vals_h = ih.value(sel);
        pers_h = ih.period(sel);
        vals_n = in.value(strcmp(in.shock, sh) & strcmp(in.variable, vn));
        pers_n = in.period(strcmp(in.shock, sh) & strcmp(in.variable, vn));
        if isempty(vals_h) || isempty(vals_n), continue; end
        [ah, ihmax] = max(abs(vals_h));
        [an, inmax] = max(abs(vals_n));
        if ah ~= 0, ratio = an / ah; else, ratio = NaN; end
        fprintf(fid, '%s,%s,%.17g,%d,%.17g,%.17g,%d,%.17g,%.17g\n', ...
            sh, vn, vals_h(ihmax), pers_h(ihmax), ah, ...
            vals_n(inmax), pers_n(inmax), an, ratio);
    end
end
fclose(fid);

% --- Log ---
fid = fopen(fullfile(out_dir, 'compare_nohybrid.log'), 'w');
fprintf(fid, 'M7 robustnost: hybrid vs bezhybridni kalibrovana simulace\n');
fprintf(fid, 'Spusteno: %s\n', datestr(now));
fprintf(fid, 'Hybrid: results/calibrated/\n');
fprintf(fid, 'Nohybrid (theta=0, phi=0): results/robustness/nohybrid/\n');
fprintf(fid, 'Vystupy: hybrid_vs_nohybrid_moments.csv, hybrid_vs_nohybrid_irfs.csv, hybrid_vs_nohybrid_peaks.csv\n');
fprintf(fid, 'IRF jsou normalizovane na jednotkove soky (D18).\n');
fprintf(fid, 'Momenty: %d promennych, IRF radku: %d\n', numel(mh.variable), numel(ih.value));
fprintf(fid, 'Stav: OK\n');
fclose(fid);

fprintf('Hotovo: srovnani hybrid vs nohybrid v %s\n', out_dir);
end

function m = read_moments_csv(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
fgetl(fid);
var = {}; variance = []; sd = []; meanv = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    var{end+1,1} = parts{1}; %#ok<AGROW>
    variance(end+1,1) = str2double(parts{2}); %#ok<AGROW>
    sd(end+1,1) = str2double(parts{3}); %#ok<AGROW>
    meanv(end+1,1) = str2double(parts{4}); %#ok<AGROW>
end
fclose(fid);
m.variable = var; m.variance = variance; m.sd = sd; m.mean = meanv;
end

function r = read_irfs_csv(path)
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
