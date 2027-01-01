% test_m1.m
%
% Ověřovací testy implementace M1 (audit modelu, extrakce parametrů,
% kalibrovaná kopie, BK běh).
%
% Spuštění z korene repozitare:
%   octave --no-gui --eval "run('Dynare/test_m1.m')"
%   matlab -batch "run('Dynare/test_m1.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
failures = 0;

fprintf('=== Testy M1 ===\n');

% Pomocna anonymni funkce pro zaznam selhani (bez local functions kvuli MATLAB kompatibilite)
% Kazdy test volame pres if ~podminka ... end.

% 1) Existence souboru
required = {
    'Dynare/AUDIT.md', ...
    'Dynare/extracted_params.csv', ...
    'Dynare/policy_params_extracted.m', ...
    'Dynare/CGG99_calibrated.mod', ...
    'Dynare/run_calibrated.m', ...
    'results/calibrated/CGG99_calibrated_results.mat', ...
    'results/calibrated/bk_check.txt', ...
    'results/calibrated/eigenvalues.csv', ...
    'results/calibrated/moments.csv', ...
    'results/calibrated/irfs.csv'
};
for k = 1:numel(required)
    if ~exist(fullfile(root, required{k}), 'file')
        fprintf('FAIL: chybi soubor %s\n', required{k});
        failures = failures + 1;
    end
end

% 2) Nacteni originalniho results souboru
orig = load(fullfile(root, 'NK_CGG99', 'NK_CGG99_results.mat'));
orig_names = cellfun(@strtrim, cellstr(orig.M_.param_names), 'UniformOutput', false);
orig_params = orig.M_.params;

% 3) CSV: hlavicka, 39 radku, vsechny parametry a hodnoty shodne s .mat
csv_path = fullfile(root, 'Dynare', 'extracted_params.csv');
fid = fopen(csv_path, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit extracted_params.csv\n');
    failures = failures + 1;
else
    header = fgetl(fid);
    if ~strcmp(strtrim(header), 'parameter,value,category,note')
        fprintf('FAIL: neocekavana hlavicka CSV: %s\n', header);
        failures = failures + 1;
    end
    csv_names = {};
    csv_vals = [];
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        parts = strsplit(line, ',');
        csv_names{end+1} = strtrim(parts{1}); %#ok<AGROW>
        csv_vals(end+1) = str2double(parts{2}); %#ok<AGROW>
    end
    fclose(fid);
    if numel(csv_names) ~= 39 || numel(unique(csv_names)) ~= 39
        fprintf('FAIL: CSV ma %d radku / %d unikatnich jmen (ceka se 39/39)\n', ...
                numel(csv_names), numel(unique(csv_names)));
        failures = failures + 1;
    end
    for k = 1:numel(csv_names)
        j = find(strcmp(orig_names, csv_names{k}), 1);
        if isempty(j)
            fprintf('FAIL: CSV parametr %s neni v M_.param_names\n', csv_names{k});
            failures = failures + 1;
        elseif abs(csv_vals(k) - orig_params(j)) > 1e-12
            fprintf('FAIL: CSV hodnota %s = %.17g, mat = %.17g\n', ...
                    csv_names{k}, csv_vals(k), orig_params(j));
            failures = failures + 1;
        end
    end
    n_cofint = sum(strncmp(csv_names, 'cofint', 6));
    if n_cofint ~= 31
        fprintf('FAIL: CSV obsahuje %d cofint* parametru, original ma 31\n', n_cofint);
        failures = failures + 1;
    end
    nonzero = cellfun(@(n, v) ~isempty(strfind(n, 'cofint')) && v ~= 0, ...
                      csv_names, num2cell(csv_vals));
    if sum(nonzero) ~= 4
        fprintf('FAIL: ocekavaji se 4 nenulove cofint* parametry, nalezeno %d\n', sum(nonzero));
        failures = failures + 1;
    end
end

% 4) policy_params_extracted.m: spustit a porovnat vsechny hodnoty s .mat
run(fullfile(root, 'Dynare', 'policy_params_extracted.m'));
for k = 1:numel(orig_names)
    nm = orig_names{k};
    if ~exist(nm, 'var')
        fprintf('FAIL: policy_params_extracted.m nedefinuje %s\n', nm);
        failures = failures + 1;
    else
        val = eval(nm);
        if abs(val - orig_params(k)) > 1e-12
            fprintf('FAIL: .m hodnota %s = %.17g, mat = %.17g\n', nm, val, orig_params(k));
            failures = failures + 1;
        end
    end
end

% 5) AUDIT.md obsahuje povinne pojmy/odkazy
audit_txt = fileread(fullfile(root, 'Dynare', 'AUDIT.md'));
audit_tokens = {
    'x', 'i', 'pi', 'interest', 'inflation', 'inflationq', 'outputgap', ...
    'demand_', 'inflation_', 'interest_', '(6.1)', '(6.2)', ...
    '(6.6)', '\frac{1}{\phi^{IS}_{CGG}}g_t', ...
    '2.0443', '0.3528', 'priors', 'sigma = -6.25', ...
    'D13', 'schválené specifikace', 'zobecněných', 'volný pravý ocas', ...
    'asi 4 p.b. v anualizované inflaci'
};
for k = 1:numel(audit_tokens)
    if isempty(strfind(audit_txt, audit_tokens{k}))
        fprintf('FAIL: AUDIT.md neobsahuje "%s"\n', audit_tokens{k});
        failures = failures + 1;
    end
end
if ~isempty(strfind(audit_txt, 'nominální horní mez')) || ...
        ~isempty(strfind(audit_txt, 'Dynare neumí vynutit'))
    fprintf('FAIL: AUDIT.md obsahuje starou nepravdivou formulaci D13\n');
    failures = failures + 1;
end
% Citace CGG (6.6): musi obsahovat faktor 1/phi^IS u g_t; stary prepis bez
% nej (prvni retezec) ani prosty 1/\phi (druhy, MacroMod phi = 0.48) nesmi byt.
if ~isempty(strfind(audit_txt, '\gamma_x x_{t-1}+g_t')) || ...
        ~isempty(strfind(audit_txt, '\frac{1}{\phi}g_t'))
    fprintf('FAIL: AUDIT.md obsahuje chybny prepis (6.6) bez 1/phi^{IS}\n');
    failures = failures + 1;
end

% 6) CGG99_calibrated.mod: rovnice beze zmeny, bez load policy_param.mat,
%    doplneny shock interest_ se stderr 1, aktivni stoch_simul
mod_orig = fileread(fullfile(root, 'NK_CGG99', 'NK_CGG99.mod'));
mod_cal  = fileread(fullfile(root, 'Dynare', 'CGG99_calibrated.mod'));

mod_files = {mod_orig, mod_cal};
eq_sets = cell(1, 2);
for f = 1:2
    lines_txt = regexp(mod_files{f}, '\r?\n', 'split');
    in_block = false;
    lines = {};
    for k = 1:numel(lines_txt)
        raw = strtrim(lines_txt{k});
        if ~in_block
            if ~isempty(regexpi(raw, '^model\(linear\);'))
                in_block = true;
            end
            continue;
        end
        if ~isempty(regexpi(raw, '^end;'))
            break;
        end
        raw = regexprep(raw, '//.*$', '');  % Dynare komentar
        raw = regexprep(raw, '%.*$', '');   % MATLAB komentar
        raw = strtrim(raw);
        if ~isempty(raw)
            lines{end+1, 1} = regexprep(raw, '\s', ''); %#ok<AGROW>
        end
    end
    eq_sets{f} = lines;
end
if ~isequal(eq_sets{1}, eq_sets{2})
    fprintf('FAIL: rovnice modelu v CGG99_calibrated.mod se lisi od originalu\n');
    failures = failures + 1;
end

% load policy_param.mat musi byt jen v komentari, ne jako prikaz
cal_lines = regexp(mod_cal, '\r?\n', 'split');
for k = 1:numel(cal_lines)
    code_part = strtrim(regexprep(cal_lines{k}, '//.*$', ''));
    if ~isempty(strfind(lower(code_part), 'load')) && ~isempty(strfind(code_part, 'policy_param'))
        fprintf('FAIL: CGG99_calibrated.mod stale obsahuje load policy_param.mat\n');
        failures = failures + 1;
    end
end
if isempty(strfind(mod_cal, 'var interest_;')) || ...
   isempty(regexp(mod_cal, 'var interest_;\s*stderr\s+1;', 'once'))
    fprintf('FAIL: chybi shock interest_ se stderr 1 v CGG99_calibrated.mod\n');
    failures = failures + 1;
end
if isempty(strfind(mod_cal, 'stoch_simul'))
    fprintf('FAIL: chybi stoch_simul v CGG99_calibrated.mod\n');
    failures = failures + 1;
end

% 7) Vysledky Dynare: parametry, Sigma_e, BK, momenty, IRF
res = load(fullfile(root, 'results', 'calibrated', 'CGG99_calibrated_results.mat'));
cal_names = cellfun(@strtrim, cellstr(res.M_.param_names), 'UniformOutput', false);
for k = 1:numel(orig_names)
    j = find(strcmp(cal_names, orig_names{k}), 1);
    if isempty(j) || abs(res.M_.params(j) - orig_params(k)) > 1e-12
        fprintf('FAIL: param v CGG99_calibrated_results.mat %s nesedi s originalem\n', orig_names{k});
        failures = failures + 1;
    end
end
exo_names = cellfun(@strtrim, cellstr(res.M_.exo_names), 'UniformOutput', false);
expected_sigma = struct('inflation_', 0.16, 'demand_', 0.3969, 'interest_', 1);
for k = 1:numel(exo_names)
    nm = exo_names{k};
    if ~isfield(expected_sigma, nm)
        fprintf('FAIL: necekany exo nazev %s\n', nm);
        failures = failures + 1;
    else
        sig = res.M_.Sigma_e(k, k);
        if abs(sig - expected_sigma.(nm)) > 1e-12
            fprintf('FAIL: Sigma_e(%s) = %.17g, cekano %.17g\n', ...
                    nm, sig, expected_sigma.(nm));
            failures = failures + 1;
        end
    end
end

if res.oo_.dr.sdim ~= res.M_.nspred || res.oo_.dr.edim ~= res.M_.nsfwrd
    fprintf('FAIL: BK podminka nesplnena: sdim=%d nspred=%d edim=%d nsfwrd=%d\n', ...
            res.oo_.dr.sdim, res.M_.nspred, res.oo_.dr.edim, res.M_.nsfwrd);
    failures = failures + 1;
end
if sum(abs(res.oo_.dr.eigval) < 1) ~= res.oo_.dr.sdim
    fprintf('FAIL: pocet stabilnich eigenvalues nesedi s oo_.dr.sdim\n');
    failures = failures + 1;
end

endo_names = cellfun(@strtrim, cellstr(res.M_.endo_names), 'UniformOutput', false);
ix = @(nm) find(strcmp(endo_names, nm), 1);
v_x = res.oo_.var(ix('x'), ix('x'));
v_pi = res.oo_.var(ix('pi'), ix('pi'));
v_inflationq = res.oo_.var(ix('inflationq'), ix('inflationq'));
v_i = res.oo_.var(ix('i'), ix('i'));
v_interest = res.oo_.var(ix('interest'), ix('interest'));
v_outputgap = res.oo_.var(ix('outputgap'), ix('outputgap'));
if abs(v_x - v_outputgap) > 1e-10
    fprintf('FAIL: rozptyl outputgap != rozptyl x\n');
    failures = failures + 1;
end
if abs(v_inflationq - 16*v_pi) > 1e-9
    fprintf('FAIL: SD(inflationq) != 4*SD(pi)\n');
    failures = failures + 1;
end
if abs(v_interest - 16*v_i) > 1e-9
    fprintf('FAIL: SD(interest) != 4*SD(i)\n');
    failures = failures + 1;
end
if ~all(isfinite([v_x; v_pi; v_inflationq; v_i; v_interest; v_outputgap])) || any([v_x; v_pi; v_inflationq; v_i; v_interest; v_outputgap] <= 0)
    fprintf('FAIL: neplatne rozptyly v oo_.var\n');
    failures = failures + 1;
end

% 6b) moments.csv ciselne proti oo_.var / oo_.mean
mom_path = fullfile(root, 'results', 'calibrated', 'moments.csv');
fid = fopen(mom_path, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit moments.csv\n');
    failures = failures + 1;
else
    mhdr = strsplit(strtrim(fgetl(fid)), ',');
    ivar = find(strcmp(mhdr, 'variable'), 1);
    ivar_v = find(strcmp(mhdr, 'variance'), 1);
    ivar_s = find(strcmp(mhdr, 'sd'), 1);
    ivar_m = find(strcmp(mhdr, 'mean'), 1);
    if isempty(ivar) || isempty(ivar_v) || isempty(ivar_s) || isempty(ivar_m)
        fclose(fid);
        fprintf('FAIL: moments.csv nema ocekavane sloupce\n');
        failures = failures + 1;
    else
        nmom = 0; max_err_mom = 0;
        while ~feof(fid)
            line = fgetl(fid);
            if isempty(strtrim(line)), continue; end
            parts = strsplit(strtrim(line), ',');
            nmom = nmom + 1;
            vn = parts{ivar};
            kk = ix(vn);
            if isempty(kk)
                fprintf('FAIL: moments.csv obsahuje neznamou promennou %s\n', vn);
                failures = failures + 1;
                continue;
            end
            max_err_mom = max([max_err_mom, ...
                abs(str2double(parts{ivar_v}) - res.oo_.var(kk, kk)), ...
                abs(str2double(parts{ivar_s}) - sqrt(res.oo_.var(kk, kk))), ...
                abs(str2double(parts{ivar_m}) - res.oo_.mean(kk))]);
        end
        fclose(fid);
        if nmom ~= 7
            fprintf('FAIL: moments.csv ma %d radku, cekano 7\n', nmom);
            failures = failures + 1;
        end
        if max_err_mom > 1e-10
            fprintf('FAIL: moments.csv neodpovida oo_.var/oo_.mean (maxdiff=%.3g)\n', ...
                max_err_mom);
            failures = failures + 1;
        end
    end
end

% IRF csv: 3 */ 7 promennych * 40 obdobi + hlavicka = 841 radku
irf_path = fullfile(root, 'results', 'calibrated', 'irfs.csv');
fid = fopen(irf_path, 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit irfs.csv\n');
    failures = failures + 1;
else
    nlines = 0; max_abs_irf = 0; bad_irf = 0; max_irf_diff = 0; cal_interest_t1 = NaN;
    header = fgetl(fid);
    if ~strcmp(strtrim(header), 'shock,variable,period,response')
        fprintf('FAIL: neocekavana hlavicka irfs.csv\n');
        failures = failures + 1;
    end
    while ~feof(fid)
        line = fgetl(fid);
        if isempty(strtrim(line)), continue; end
        nlines = nlines + 1;
        parts = strsplit(line, ',');
        sh = strtrim(parts{1});
        vn = strtrim(parts{2});
        per = str2double(parts{3});
        val = str2double(parts{4});
        if ~isfinite(val), bad_irf = bad_irf + 1; end
        max_abs_irf = max(max_abs_irf, abs(val));
        if strcmp(sh, 'interest_') && strcmp(vn, 'interest') && per == 1
            cal_interest_t1 = val;
        end
        % Plna kontrola shody s oo_.irfs / stderr (D18)
        idx_e = find(strcmp(exo_names, sh), 1);
        fname = [vn '_' sh];
        if isempty(idx_e) || ~isfield(res.oo_.irfs, fname) || ...
                per < 1 || per > numel(res.oo_.irfs.(fname))
            bad_irf = bad_irf + 1;
        else
            sd_sh = sqrt(res.M_.Sigma_e(idx_e, idx_e));
            ref_val = res.oo_.irfs.(fname)(per) / sd_sh;
            max_irf_diff = max(max_irf_diff, abs(val - ref_val));
        end
    end
    fclose(fid);
    if nlines ~= 3*7*40
        fprintf('FAIL: irfs.csv ma %d radku, cekano 840\n', nlines);
        failures = failures + 1;
    end
    if bad_irf > 0
        fprintf('FAIL: irfs.csv obsahuje %d nefinitnich/neznamy hodnot\n', bad_irf);
        failures = failures + 1;
    end
    if max_abs_irf > 10
        fprintf('FAIL: IRF neni stabilni, max |IRF| = %g\n', max_abs_irf);
        failures = failures + 1;
    end
    if max_irf_diff > 1e-12
        fprintf('FAIL: kalibrovane irfs.csv nesedi s oo_.irfs / stderr (maxdiff=%.3g)\n', max_irf_diff);
        failures = failures + 1;
    end
    % Znamkova kotva (Z3): ocekavana zaporna reakce sazby v t=1 na restriktivni
    % monetarni sok (endogenni reakce pravidla prevazi primy sok +1).
    if ~isfinite(cal_interest_t1) || abs(cal_interest_t1 - (-0.43485235454892784)) > 1e-8
        fprintf('FAIL: kalibrovana reakce interest v t=1 (%.10g) neodpovida ocekavane zaporne hodnote (Z3)\n', cal_interest_t1);
        failures = failures + 1;
    end
    % bk_check.txt musi uvadet maximum stejne jako exportovane jednotkove IRF.
    bk_txt = fileread(fullfile(root, 'results', 'calibrated', 'bk_check.txt'));
    bk_tok = regexp(bk_txt, 'Max \|IRF\|[^:]*:\s*([0-9.eE+\-]+)', 'tokens', 'once');
    if isempty(bk_tok)
        fprintf('FAIL: bk_check.txt neobsahuje Max |IRF|\n');
        failures = failures + 1;
    elseif abs(str2double(bk_tok{1}) - max_abs_irf) > 1e-8
        fprintf('FAIL: bk_check.txt max |IRF| (%.10g) nesedi s irfs.csv (%.10g)\n', ...
            str2double(bk_tok{1}), max_abs_irf);
        failures = failures + 1;
    end
end

% 8) Souhrn
if failures == 0
    fprintf('ALL TESTS PASSED (M1)\n');
else
    error('M1 tests failed: %d failure(s)', failures);
end
