function make_cz_latex_tables(out_dir_arg)
% make_cz_latex_tables.m
%
% Vygeneruje LaTeXove tabulky pro sekci "Odhad CR a diagnostika"
% z ulozenych vystupu M5 v results/CZ/. Nespousti zadny odhad.
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "addpath('Dynare'); make_cz_latex_tables()"
% Volitelne lze zadat vystupni adresar (pouziva se v testech):
%   make_cz_latex_tables('/tmp/nejaky_adresar')

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
cz_dir = fullfile(root, 'results', 'CZ');
if nargin >= 1 && ~isempty(out_dir_arg)
    out_dir = out_dir_arg;
else
    out_dir = fullfile(cz_dir, 'latex');
end
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

% --- Nacist posteriorni summary ---
ps = read_csv_simple(fullfile(cz_dir, 'posterior_summary.csv'));
pnames = ps.names;
vals = ps.num;

% Poria a popisy podle PLAN.md, cast 6 / tabulka priors
info = struct( ...
    'lambda',       struct('tex', '$\lambda$',        'desc', 'sklon Phillipsovy křivky',                 'dist', 'gama',          'pm', 0.0244, 'psd', 0.012, 'lo', 0.001, 'hi', 0.12), ...
    'sigma_e',      struct('tex', '$\sigma_e$',       'desc', 'citlivost IS na reálnou sazbu',           'dist', 'gama',          'pm', 6.25,   'psd', 3.00,  'lo', 0.10,  'hi', 20.0), ...
    'rho_r',        struct('tex', '$\rho_r$',         'desc', 'vyhlazování úrokové sazby',               'dist', 'beta',          'pm', 0.81,   'psd', 0.05,  'lo', 0.30,  'hi', 0.98), ...
    'phi_pi',       struct('tex', '$\phi_\pi$',       'desc', 'dlouhodobá reakce na inflaci',            'dist', 'gama',          'pm', 2.00,   'psd', 0.60,  'lo', 0.05,  'hi', 5.00), ...
    'phi_y',        struct('tex', '$\phi_y$',         'desc', 'dlouhodobá reakce na mezeru výstupu',     'dist', 'gama',          'pm', 0.50,   'psd', 0.35,  'lo', 0.00,  'hi', 3.00), ...
    'sd_demand',    struct('tex', '$\mathrm{sd}_{demand}$',    'desc', 'SD poptávkového šoku',            'dist', 'inverzní gama', 'pm', 0.63,   'psd', 0.30,  'lo', 0.01,  'hi', 3.00), ...
    'sd_supply',    struct('tex', '$\mathrm{sd}_{supply}$',    'desc', 'SD nabídkového šoku',             'dist', 'inverzní gama', 'pm', 0.40,   'psd', 0.20,  'lo', 0.01,  'hi', 2.00), ...
    'sd_monetary',  struct('tex', '$\mathrm{sd}_{monetary}$',  'desc', 'SD monetárního šoku (anualizovaný)','dist', 'inverzní gama', 'pm', 0.40,   'psd', 0.20,  'lo', 0.01,  'hi', 2.00));

% --- Tabulka priors ---
fid = fopen(fullfile(out_dir, 'priors_cr.tex'), 'w');
fprintf(fid, '%% Automaticky generovano: Dynare/make_cz_latex_tables.m\n');
fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Použitá prior rozdělení odhadovaných parametrů ČR.}\n');
fprintf(fid, '\\label{tab:priors-cr}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\begin{tabular}{l p{4.3cm} l c c c}\n');
fprintf(fid, '\\hline\n');
fprintf(fid, '\\textbf{Parametr} & \\textbf{Význam} & \\textbf{Rozdělení} & \\textbf{Průměr} & \\textbf{SD} & \\textbf{Nominální meze} \\\\\n');
fprintf(fid, '\\hline\n');
for k = 1:numel(pnames)
    nm = strtrim(pnames{k});
    if ~isfield(info, nm)
        error('Chybi definice priors pro parametr %s', nm);
    end
    s = info.(nm);
    fprintf(fid, '%s & %s & %s & %s & %s & %s \\\\\n', ...
        s.tex, s.desc, s.dist, fmt_cz(s.pm, 4), fmt_cz(s.psd, 4), ...
        [fmt_cz(s.lo, 3) '; ' fmt_cz(s.hi, 2)]);
end
fprintf(fid, '\\hline\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\par\\smallskip\n');
fprintf(fid, '\\parbox{0.92\\textwidth}{\\footnotesize Pozn.: Stejná prior rozdělení se používají i pro eurozónu. Parametr $\\phi_\\pi$ se záměrně neomezuje zdola hodnotou 1, aby bylo možné testovat Taylorův princip, nikoli jej předem vynucovat. Horní meze u inverzních gama rozdělení nejsou v Dynare 6 tvrdou podporou (D13); jsou proto uvedeny jako nominální/informační.}\n');
fprintf(fid, '\\end{table}\n');
fclose(fid);

% --- Tabulka posterioru ---
fid = fopen(fullfile(out_dir, 'posterior_cr.tex'), 'w');
fprintf(fid, '%% Automaticky generovano: Dynare/make_cz_latex_tables.m\n');
fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Posteriorní rozdělení odhadovaných parametrů ČR (M5).}\n');
fprintf(fid, '\\label{tab:posterior-cr}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\begin{tabular}{l c c c c}\n');
fprintf(fid, '\\hline\n');
fprintf(fid, '\\textbf{Parametr} & \\textbf{Průměr} & \\textbf{Medián} & \\textbf{SD} & \\textbf{90\\,\\%% HPD} \\\\\n');
fprintf(fid, '\\hline\n');
for k = 1:numel(pnames)
    nm = strtrim(pnames{k});
    if ~isfield(info, nm)
        error('Chybi definice parametru %s', nm);
    end
    s = info.(nm);
    fprintf(fid, '%s & %s & %s & %s & %s; %s \\\\\n', ...
        s.tex, fmt_cz(vals(k, 2), 4), fmt_cz(vals(k, 3), 4), ...
        fmt_cz(vals(k, 4), 4), fmt_cz(vals(k, 5), 4), fmt_cz(vals(k, 6), 4));
end
fprintf(fid, '\\hline\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\par\\smallskip\n');
fprintf(fid, '\\parbox{0.92\\textwidth}{\\footnotesize Pozn.: Průměr, medián a SD jsou posteriorní statistiky ze dvou MCMC bloků po 20\\,000 iteracích s dropem 0,2 (16\\,000 zachovaných draws na řetězec). 90\\,\\%% HPD interval je uveden jako dolní; horní mez. Parametry šoků jsou mapovány jako $\\mathrm{sd}_{demand}=\\mathrm{stderr}(\\texttt{demand\\_})$, $\\mathrm{sd}_{supply}=\\mathrm{stderr}(\\texttt{inflation\\_})$ a $\\mathrm{sd}_{monetary}=\\mathrm{stderr}(\\texttt{interest\\_})$; monetární šok je anualizovaný.}\n');
fprintf(fid, '\\end{table}\n');
fclose(fid);

% --- Tabulka diagnostiky ---
conv_txt = fileread(fullfile(cz_dir, 'm5_convergence_check.txt'));
sum_txt = fileread(fullfile(cz_dir, 'm5_summary.txt'));
rej_txt = fileread(fullfile(cz_dir, 'rejected_indeterminacy.txt'));

acc = regexp(sum_txt, 'Acceptance ratio \(chain 1\.\.n\):\s*([0-9.]+)\s+([0-9.]+)', 'tokens', 'once');
geweke_tok = regexp(conv_txt, 'Geweke problematic pairs:\s*([0-9]+)/([0-9]+)\s*\(([0-9.]+)%\)', 'tokens', 'once');
rhat = regexp(conv_txt, 'Split R-hat max:\s*([0-9.]+)', 'tokens', 'once');
ess = regexp(conv_txt, 'ESS min \(total\):\s*([0-9.]+)', 'tokens', 'once');
rej_out = regexp(rej_txt, 'Mimo meze prior_bounds:\s*([0-9]+)\s*\(([0-9.]+)\s*%\)', 'tokens', 'once');
rej_in = regexp(rej_txt, 'Uvnitr mezi prior_bounds:\s*([0-9]+)', 'tokens', 'once');
rej_valid = regexp(rej_txt, 'Validni \(info\(1\)=0\):\s*([0-9]+)', 'tokens', 'once');
rej_bk = regexp(rej_txt, 'Zamitnuto kvuli BK / indeterminacy \(info\(1\)=4\):\s*([0-9]+)', 'tokens', 'once');
rej_other = regexp(rej_txt, 'Jine nenulove info / chyba:\s*([0-9]+)', 'tokens', 'once');

if isempty(acc) || isempty(geweke_tok) || isempty(rhat) || isempty(ess) || ...
        isempty(rej_out) || isempty(rej_in) || isempty(rej_valid) || ...
        isempty(rej_bk) || isempty(rej_other)
    error('Nepodarilo se parsovat diagnosticke soubory v results/CZ.');
end

pct_tex = '\,\%';
fid = fopen(fullfile(out_dir, 'diagnostika_cr.tex'), 'w');
fprintf(fid, '%% Automaticky generovano: Dynare/make_cz_latex_tables.m\n');
fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Konvergenční diagnostika a zamítnutí kandidáti MCMC odhadu ČR.}\n');
fprintf(fid, '\\label{tab:diagnostika-cr}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\begin{tabular}{l r}\n');
fprintf(fid, '\\hline\n');
fprintf(fid, '\\textbf{Ukazatel} & \\textbf{Hodnota} \\\\\n');
fprintf(fid, '\\hline\n');
fprintf(fid, 'Acceptance ratio (blok 1; blok 2) & %s; %s \\\\\n', fmt_cz(str2double(acc{1}), 4), fmt_cz(str2double(acc{2}), 4));
fprintf(fid, 'Gewekeho problematické páry & %s/%s (%s%s) \\\\\n', geweke_tok{1}, geweke_tok{2}, fmt_cz(str2double(geweke_tok{3}), 2), pct_tex);
fprintf(fid, 'Maximum split $\\hat R$ & %s \\\\\n', fmt_cz(str2double(rhat{1}), 4));
fprintf(fid, 'Minimum ESS (celkem) & %s \\\\\n', fmt_cz(str2double(ess{1}), 1));
fprintf(fid, 'Kandidáti mimo meze priorů & %s/%s (%s%s) \\\\\n', rej_out{1}, num2str(str2double(rej_in{1}) + str2double(rej_out{1}), '%d'), fmt_cz(str2double(rej_out{2}), 1), pct_tex);
fprintf(fid, 'Kandidáti v mezích priorů & %s \\\\\n', rej_in{1});
fprintf(fid, 'Validní řešení ($\\texttt{info}(1)=0$) & %s \\\\\n', rej_valid{1});
fprintf(fid, 'Zamítnuto pro BK / indeterminacy ($\\texttt{info}(1)=4$) & %s \\\\\n', rej_bk{1});
fprintf(fid, 'Jiné nenulové $\\texttt{info}$ / chyba solveru & %s \\\\\n', rej_other{1});
fprintf(fid, '\\hline\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\par\\smallskip\n');
fprintf(fid, '\\parbox{0.92\\textwidth}{\\footnotesize Pozn.: Diagnostika odpovídá odhadu M5 s 20\\,000 iteracemi na blok a dropem 0,2. Zamítnutí pro BK/indeterminacy ($\\texttt{info}(1)=4$) jsou oddělena od ostatních nenulových $\\texttt{info}$ kódů; %s případů jsou interní chyby solveru, nikoli klasická indeterminacy. Meze priorů odpovídají Dynare \\texttt{prior\\_bounds(bayestopt\\_, options\\_.prior\\_trunc)}; nominální meze \\texttt{p3/p4} nejsou pro gamma a inv-gamma tvrdé. Podrobnosti jsou v \\texttt{results/CZ/rejected\\_indeterminacy.txt}.}\n', rej_other{1});
fprintf(fid, '\\end{table}\n');
fclose(fid);

fprintf('Hotovo: priors_cr.tex, posterior_cr.tex, diagnostika_cr.tex -> %s\n', out_dir);
end

function t = read_csv_simple(path)
fid = fopen(path, 'r');
if fid < 0
    error('Nelze otevrit %s', path);
end
header = strsplit(strtrim(fgetl(fid)), ',');
names = {};
rows = [];
first = true;
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    if first
        rows = zeros(0, numel(parts) - 1);
        first = false;
    end
    names{end+1,1} = parts{1}; %#ok<AGROW>
    v = zeros(1, numel(parts) - 1);
    for j = 2:numel(parts)
        v(j-1) = str2double(parts{j});
    end
    rows = [rows; v]; %#ok<AGROW>
end
fclose(fid);
t.header = header;
t.names = names;
t.num = rows;
end

function s = fmt_cz(x, nd)
s = sprintf(['%.' num2str(nd) 'f'], x);
s = strrep(s, '.', ',');
end
