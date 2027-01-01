function test_latex_section()
% test_latex_section.m
%
% Overeni LaTeX sekce "Odhad CR a diagnostika" v results/CZ/latex/:
%   1) numericka shoda tabulek posterioru, priors a diagnostiky se zdroji;
%   2) synchronizace tabulek s generator make_cz_latex_tables.m;
%   3) textove hodnoty, nastaveni MCMC a interpretacni tvrzeni;
%   4) existence vsech vstupu/obrazku, unikatnost labelu a preklad wrapperu.
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "addpath('Dynare'); test_latex_section()"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
failures = 0;
fprintf('=== Testy LaTeX sekce odhadu CR ===\n');
if exist('OCTAVE_VERSION', 'builtin')
    warning('off', 'all');
    addpath('/usr/lib/dynare/matlab');
    dynare_config();
end
addpath(dynare_dir);

failures = failures + test_posterior_table(root);
failures = failures + test_prior_table(root);
failures = failures + test_diagnostics_table(root);
failures = failures + test_generator_sync(root, dynare_dir);
failures = failures + test_prose_values(root);
failures = failures + test_interpretation(root);
failures = failures + test_structure_assets(root);
failures = failures + test_replication_docs(root);
failures = failures + test_compile_wrapper(root);

if failures == 0
    fprintf('ALL TESTS PASSED (LaTeX section)\n');
else
    error('LaTeX section tests failed: %d failure(s)', failures);
end
end

% -------------------------------------------------------------------------
function nfail = test_posterior_table(root)
nfail = 0;
ps = read_summary_csv(fullfile(root, 'results', 'CZ', 'posterior_summary.csv'));
lines = read_lines(fullfile(root, 'results', 'CZ', 'latex', 'posterior_cr.tex'));
for k = 1:numel(ps.names)
    nm = ps.names{k};
    token = tex_token(nm);
    line = find_tex_row(lines, token);
    if isempty(line)
        fprintf('FAIL: posterior tabulka nema radek pro %s\n', nm);
        nfail = nfail + 1;
        continue;
    end
    cells = split_tex_row(line);
    exp = {fmt_cz(ps.vals(k,2),4), fmt_cz(ps.vals(k,3),4), ...
           fmt_cz(ps.vals(k,4),4), fmt_cz(ps.vals(k,5),4), ...
           fmt_cz(ps.vals(k,6),4)};
    if numel(cells) ~= 5
        fprintf('FAIL: posterior radek %s nema 5 sloupcu\n', nm);
        nfail = nfail + 1;
        continue;
    end
    if ~strcmp(strtrim(cells{2}), exp{1}) || ~strcmp(strtrim(cells{3}), exp{2}) || ...
            ~strcmp(strtrim(cells{4}), exp{3})
        fprintf('FAIL: posterior %s mean/median/SD nesedi\n', nm);
        nfail = nfail + 1;
    end
    hpd = strsplit(strtrim(cells{5}), ';');
    if numel(hpd) ~= 2 || ~strcmp(strtrim(hpd{1}), exp{4}) || ...
            ~strcmp(strtrim(hpd{2}), exp{5})
        fprintf('FAIL: posterior %s HPD nesedi\n', nm);
        nfail = nfail + 1;
    end
end
post_txt = fileread(fullfile(root, 'results', 'CZ', 'latex', 'posterior_cr.tex'));
for tok = {'\mathrm{stderr}(\texttt{demand\_})', ...
           '\mathrm{stderr}(\texttt{inflation\_})', ...
           '\mathrm{stderr}(\texttt{interest\_})'}
    if isempty(strfind(post_txt, tok{1}))
        fprintf('FAIL: posterior_cr.tex nema escapovany nazev %s\n', tok{1});
        nfail = nfail + 1;
    end
end
if ~isempty(strfind(post_txt, '\mathrm{stderr}(demand_)')) || ...
        ~isempty(strfind(post_txt, '\mathrm{stderr}(inflation_)')) || ...
        ~isempty(strfind(post_txt, '\mathrm{stderr}(interest_)'))
    fprintf('FAIL: posterior_cr.tex obsahuje neescapovane podtrzitko v math mode\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: posterior_cr.tex odpovida posterior_summary.csv\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_prior_table(root)
nfail = 0;
mod_txt = fileread(fullfile(root, 'Dynare', 'CGG99_estimation.mod'));
priors = parse_priors_from_mod(mod_txt);
lines = read_lines(fullfile(root, 'results', 'CZ', 'latex', 'priors_cr.tex'));
if numel(fieldnames(priors)) ~= 8
    fprintf('FAIL: z .mod se nepodarilo nacist 8 priors\n');
    nfail = nfail + 1;
end
fns = fieldnames(priors);
for k = 1:numel(fns)
    nm = fns{k};
    token = tex_token(nm);
    line = find_tex_row(lines, token);
    if isempty(line)
        fprintf('FAIL: priors tabulka nema radek pro %s\n', nm);
        nfail = nfail + 1;
        continue;
    end
    cells = split_tex_row(line);
    if numel(cells) ~= 6
        fprintf('FAIL: priors radek %s nema 6 sloupcu\n', nm);
        nfail = nfail + 1;
        continue;
    end
    p = priors.(nm);
    bounds = strsplit(strtrim(cells{6}), ';');
    ok = strcmp(strtrim(cells{3}), p.dist) && ...
         strcmp(strtrim(cells{4}), fmt_cz(p.mean, 4)) && ...
         strcmp(strtrim(cells{5}), fmt_cz(p.sd, 4)) && ...
         numel(bounds) == 2 && ...
         strcmp(strtrim(bounds{1}), fmt_cz(p.lo, 3)) && ...
         strcmp(strtrim(bounds{2}), fmt_cz(p.hi, 2));
    if ~ok
        fprintf('FAIL: priors %s nesedi s .mod\n', nm);
        nfail = nfail + 1;
    end
end
priors_txt = fileread(fullfile(root, 'results', 'CZ', 'latex', 'priors_cr.tex'));
if ~isempty(strfind(priors_txt, 'Nominální meze')) || ...
        isempty(strfind(priors_txt, 'Dolní / horní ref.')) || ...
        isempty(strfind(priors_txt, 'Podle schválené specifikace D13')) || ...
        isempty(strfind(priors_txt, 'horní hodnota je pouze referenční'))
    fprintf('FAIL: priors_cr.tex nema schvalenou specifikaci D13\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: priors_cr.tex odpovida estimated_params v .mod\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_diagnostics_table(root)
nfail = 0;
conv_txt = fileread(fullfile(root, 'results', 'CZ', 'm5_convergence_check.txt'));
if isempty(strfind(conv_txt, 'OVERALL: PASS'))
    fprintf('FAIL: m5_convergence_check.txt neni PASS\n');
    nfail = nfail + 1;
end
lines = read_lines(fullfile(root, 'results', 'CZ', 'latex', 'diagnostika_cr.tex'));

acc = regexp(conv_txt, 'Acceptance ratios:\s*([0-9.]+)\s+([0-9.]+)', 'tokens', 'once');
gw = regexp(conv_txt, 'Geweke problematic pairs:\s*([0-9]+)/([0-9]+)\s*\(([0-9.]+)%\)', 'tokens', 'once');
rh = regexp(conv_txt, 'Split R-hat max:\s*([0-9.]+)', 'tokens', 'once');
es = regexp(conv_txt, 'ESS min \(total\):\s*([0-9.]+)', 'tokens', 'once');

checks = {
    'Acceptance ratio (blok 1; blok 2)', [str2double(acc{1}), str2double(acc{2})];
    'Gewekeho problematické páry', [str2double(gw{1}), str2double(gw{2}), str2double(gw{3})];
    'Maximum split', str2double(rh{1});
    'Minimum ESS', str2double(es{1})
};
for k = 1:size(checks, 1)
    cellv = get_table_value(lines, checks{k,1});
    if isempty(cellv)
        fprintf('FAIL: diagnosticka tabulka nema radek "%s"\n', checks{k,1});
        nfail = nfail + 1;
        continue;
    end
    got = parse_tex_numbers(cellv);
    exp = checks{k,2}(:);
    if numel(got) ~= numel(exp) || any(abs(got(:) - exp) > 1e-8)
        fprintf('FAIL: diagnostika "%s": dostal [%s], cekal [%s]\n', ...
            checks{k,1}, num2str(got(:)'), num2str(exp'));
        nfail = nfail + 1;
    end
end
diag_txt = fileread(fullfile(root, 'results', 'CZ', 'latex', 'diagnostika_cr.tex'));
if isempty(strfind(diag_txt, 'Podle schválené specifikace D13')) || ...
        isempty(strfind(diag_txt, 'horní hodnota je pouze referenční')) || ...
        isempty(strfind(diag_txt, 'Dynare 6.0 nativně neukládá')) || ...
        ~isempty(strfind(diag_txt, 'p4} se v hustotě neuplatní')) || ...
        ~isempty(strfind(diag_txt, 'rejected')) || ...
        ~isempty(strfind(diag_txt, '149'))
    fprintf('FAIL: diagnostika_cr.tex nema spravnou poznamku D13 nebo obsahuje odstranenou diagnostiku\n');
    nfail = nfail + 1;
end
if isempty(strfind(diag_txt, 'Gewekeho pár je parametr')) || ...
        isempty(strfind(diag_txt, '8 parametrů')) || ...
        isempty(strfind(diag_txt, '16 párů')) || ...
        isempty(strfind(diag_txt, '2 ze 4 variant')) || ...
        isempty(strfind(diag_txt, '$p < 0{,}05$')) || ...
        isempty(strfind(diag_txt, 'limit je 25'))
    fprintf('FAIL: diagnostika_cr.tex nema definici Gewekeho pravidla\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: diagnostika_cr.tex odpovida konvergencnim souborum\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_generator_sync(root, dynare_dir)
nfail = 0;
tmp_dir = tempname();
failed = false;
msg = '';
try
    make_cz_latex_tables(tmp_dir);
    files = {'priors_cr.tex', 'posterior_cr.tex', 'diagnostika_cr.tex'};
    for k = 1:numel(files)
        a = fileread(fullfile(tmp_dir, files{k}));
        b = fileread(fullfile(root, 'results', 'CZ', 'latex', files{k}));
        if ~strcmp(a, b)
            fprintf('FAIL: %s neni synchronizovany s generatorem\n', files{k});
            nfail = nfail + 1;
        end
    end
catch err
    failed = true;
    msg = err.message;
end
if exist(tmp_dir, 'dir'), rmdir(tmp_dir, 's'); end
if failed
    fprintf('FAIL: generovani tabulek do docasneho adresare selhalo: %s\n', msg);
    nfail = nfail + 1;
elseif nfail == 0
    fprintf('OK: tabulky jsou synchronizovane s make_cz_latex_tables.m\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_prose_values(root)
nfail = 0;
tex = fileread(fullfile(root, 'results', 'CZ', 'latex', 'odhad_cr_diagnostika.tex'));
mod_txt = fileread(fullfile(root, 'Dynare', 'CGG99_estimation.mod'));

% Data: 48 pozorovani a vzorek
fid = fopen(fullfile(root, 'data_transformed', 'cz_obs.csv'), 'r');
if fid < 0
    fprintf('FAIL: nelze otevrit cz_obs.csv\n');
    nfail = nfail + 1;
else
    fgetl(fid);
    n = 0;
    while ~feof(fid)
        if ~isempty(strtrim(fgetl(fid))), n = n + 1; end
    end
    fclose(fid);
    if n ~= 48
        fprintf('FAIL: cz_obs.csv nema 48 pozorovani (ma %d)\n', n);
        nfail = nfail + 1;
    end
end
if isempty(strfind(tex, '2001Q1--2012Q4')) || isempty(strfind(tex, '48 pozorováních'))
    fprintf('FAIL: text neobsahuje spravny vzorek/48 pozorovani\n');
    nfail = nfail + 1;
end

% Fixni kalibrace ze .mod
for nm = {'beta', 'theta', 'phi'}
    v = parse_mod_param(mod_txt, nm{1});
    if ~strcmp_tex_number(tex, v)
        fprintf('FAIL: text neobsahuje spravne fixni %s = %g\n', nm{1}, v);
        nfail = nfail + 1;
    end
end

% MCMC nastaveni proti .mat
res = load(fullfile(root, 'results', 'CZ', 'CGG99_estimation_results.mat'));
if res.options_.mh_replic ~= 20000 || res.options_.mh_nblck ~= 2 || ...
        abs(res.options_.mh_drop - 0.2) > 1e-12 || res.options_.mode_compute ~= 6 || ...
        ~strcmp(res.options_.MCMC_jumping_covariance, 'hessian')
    fprintf('FAIL: M5 .mat nema ocekavane D14 nastaveni\n');
    nfail = nfail + 1;
end
if res.options_.DynareRandomStreams.seed ~= 0 || ...
        ~strcmp(res.options_.DynareRandomStreams.algo, 'state')
    fprintf('FAIL: seed/algo v .mat neodpovida dokumentaci (0/state)\n');
    nfail = nfail + 1;
end
if isempty(regexp(tex, 'mode\\_compute\s*=\s*6', 'once')) || ...
        isempty(regexp(tex, 'MCMC\\_jumping\\_covariance', 'once')) || ...
        isempty(strfind(tex, '20\,000')) || isempty(strfind(tex, '16\,000')) || ...
        isempty(strfind(tex, 'mh\_nblocks=2')) || isempty(strfind(tex, 'mh\_drop=0{,}2'))
    fprintf('FAIL: text MCMC nastaveni neodpovida D14\n');
    nfail = nfail + 1;
end
if isempty(strfind(tex, 'DynareRandomStreams.seed=0')) || ...
        isempty(strfind(tex, 'seedům 1 a 3')) || ...
        isempty(strfind(tex, 'README\_REPLICATION.md'))
    fprintf('FAIL: text nema spravnou poznamku o seedu/D17\n');
    nfail = nfail + 1;
end
if ~isempty(strfind(tex, 'seedům 1 a 2'))
    fprintf('FAIL: text obsahuje opravene chybne tvrzeni o seedech 1 a 2\n');
    nfail = nfail + 1;
end
% F-02: bitove overeni seedu bloku 1 a 3 proti record.InitialSeeds (Octave state)
if exist('OCTAVE_VERSION', 'builtin')
    su0 = rand('state'); sn0 = randn('state');
    rand('state', 1); randn('state', 1); u1 = rand('state'); n1 = randn('state');
    rand('state', 3); randn('state', 3); u3 = rand('state'); n3 = randn('state');
    rand('state', su0); randn('state', sn0);
    hist_files = { ...
        fullfile(root, 'results', 'CZ', 'metropolis', ...
                 'CGG99_estimation_mh_history_0.mat'), ...
        fullfile(root, 'results', 'robustness', 'fix_sigma_e', 'metropolis', ...
                 'CGG99_estimation_mh_history_0.mat')};
    for k = 1:numel(hist_files)
        h = load(hist_files{k});
        if numel(h.record.InitialSeeds) ~= 2 || ...
                ~isequal(h.record.InitialSeeds(1).Unifor, u1) || ...
                ~isequal(h.record.InitialSeeds(1).Normal, n1) || ...
                ~isequal(h.record.InitialSeeds(2).Unifor, u3) || ...
                ~isequal(h.record.InitialSeeds(2).Normal, n3)
            fprintf('FAIL: InitialSeeds neodpovidaji seedum bloku 1 a 3 (%s)\n', ...
                hist_files{k});
            nfail = nfail + 1;
        end
    end
end
if isempty(strfind(tex, 'Finální odhad M5 nevyžadoval použití žádného fallbacku'))
    fprintf('FAIL: text nema poznamku o nepouziti fallbacku\n');
    nfail = nfail + 1;
end

% Hlavni posteriorni hodnoty v textu
ps = read_summary_csv(fullfile(root, 'results', 'CZ', 'posterior_summary.csv'));
post_checks = {'lambda', '0,0159'; 'sigma_e', '0,1610'; 'rho_r', '0{,}9014'; ...
               'phi_pi', '1{,}0278'; 'phi_y', '0{,}7214'; ...
               'sd_demand', '0,6212'; 'sd_supply', '0,3645'; 'sd_monetary', '0,3261'};
for k = 1:size(post_checks,1)
    idx = find(strcmp(ps.names, post_checks{k,1}), 1);
    if isempty(idx) || abs(ps.vals(idx, 2) - parse_cz(post_checks{k,2})) > 6e-5
        fprintf('FAIL: hodnota %s v CSV neodpovida ocakavane v texte\n', post_checks{k,1});
        nfail = nfail + 1;
    end
    if isempty(strfind(tex, post_checks{k,2}))
        fprintf('FAIL: text neobsahuje posteriorni hodnotu %s = %s\n', post_checks{k,1}, post_checks{k,2});
        nfail = nfail + 1;
    end
end

% Citlivostni odhad fixni sigma_e
fix = read_summary_csv(fullfile(root, 'results', 'robustness', 'fix_sigma_e', 'posterior_summary.csv'));
sens_checks = {'lambda', '0,0199'; 'phi_pi', '1,0694'; 'phi_y', '1,6798'; 'sd_demand', '5,6941'};
for k = 1:size(sens_checks,1)
    idx = find(strcmp(fix.names, sens_checks{k,1}), 1);
    if isempty(idx) || abs(fix.vals(idx,2) - parse_cz(sens_checks{k,2})) > 1e-4
        fprintf('FAIL: citlivostni hodnota %s neodpovida CSV\n', sens_checks{k,1});
        nfail = nfail + 1;
    end
    if isempty(strfind(tex, sens_checks{k,2}))
        fprintf('FAIL: text neobsahuje citlivostni hodnotu %s\n', sens_checks{k,1});
        nfail = nfail + 1;
    end
end
if isempty(strfind(tex, '278{,}65')) || ...
        isempty(strfind(tex, '200{,}79')) || ...
        isempty(strfind(tex, 'orientačně')) || ...
        isempty(strfind(tex, 'stress test')) || ...
        isempty(strfind(tex, '3,5750'))
    fprintf('FAIL: text nema srovnani log-posterioru pro fix_sigma_e\n');
    nfail = nfail + 1;
end
tex_flat = regexprep(tex, '\s+', ' ');
if isempty(strfind(tex_flat, 'silné napětí')) || ...
        isempty(strfind(tex_flat, 'selhání odhadu')) || ...
        isempty(strfind(tex_flat, 'hranice determinace')) || ...
        isempty(strfind(tex_flat, 'hraniční bod')) || ...
        isempty(strfind(tex_flat, '0{,}6986')) || ...
        isempty(strfind(tex_flat, '54,9')) || ...
        isempty(strfind(tex_flat, 'GTP')) || ...
        isempty(strfind(tex_flat, '99,997')) || ...
        isempty(strfind(tex_flat, '0,114'))
    fprintf('FAIL: text nema interpretaci sigma_e / BK hranice determinace\n');
    nfail = nfail + 1;
end
if ~isempty(strfind(tex_flat, 'chybou K1')) || ...
        ~isempty(strfind(tex_flat, '1,1971'))
    fprintf('FAIL: text obsahuje zakazane tvrzeni o K1 nebo neoverene 1,1971\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: textove hodnoty a nastaveni odpovidaji zdrojum\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_interpretation(root)
nfail = 0;
tex = fileread(fullfile(root, 'results', 'CZ', 'latex', 'odhad_cr_diagnostika.tex'));
ps = read_summary_csv(fullfile(root, 'results', 'CZ', 'posterior_summary.csv'));
ip = find(strcmp(ps.names, 'phi_pi'), 1);
if isempty(ip) || ps.vals(ip,5) > 1 || ps.vals(ip,6) < 1
    fprintf('FAIL: HPD phi_pi nema zahrnovat 1\n');
    nfail = nfail + 1;
end
if isempty(strfind(tex, 'zahrnuje hodnotu 1')) || ...
        isempty(strfind(tex, 'data nerozhodují')) || ...
        isempty(strfind(tex, 'GTP > 1 u 99,997'))
    fprintf('FAIL: text nespravne interpretuje Tayloruv princip\n');
    nfail = nfail + 1;
end
if isempty(strfind(tex, 'parametry IS a Phillipsovy křivky')) || ...
        isempty(strfind(tex, '($\sigma_e$, $\lambda$)')) || ...
        isempty(strfind(tex, '($\rho_r$, $\phi_\pi$, $\phi_y$)')) || ...
        isempty(strfind(tex, 'směrodatné odchylky'))
    fprintf('FAIL: text nema spravny vycet odhadovanych parametru\n');
    nfail = nfail + 1;
end
if ~isempty(strfind(tex, 'pouze parametry měnového pravidla a parametry strukturálních šoků'))
    fprintf('FAIL: text stale obsahuje starou chybnou vetu o odhadovanych parametrech\n');
    nfail = nfail + 1;
end
if isempty(strfind(tex, 'D13')) || isempty(strfind(tex, 'D16')) || ...
        isempty(strfind(tex, 'D17'))
    fprintf('FAIL: text nezminuje D13/D16/D17\n');
    nfail = nfail + 1;
end
if isempty(strfind(tex, 'volného pravého ocasu')) || ...
        isempty(strfind(tex, '5,6941')) || ...
        ~isempty(strfind(tex, 'nad nominální horní mez')) || ...
        ~isempty(strfind(tex, 'nominální dolní')) || ...
        ~isempty(strfind(tex, 'nominální horní'))
    fprintf('FAIL: text nema spravne upozorneni na sd_demand a schvaleny pravy ocas\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: interpretacni tvrzeni odpovidaji datum\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_structure_assets(root)
nfail = 0;
latex_dir = fullfile(root, 'results', 'CZ', 'latex');
tex = fileread(fullfile(latex_dir, 'odhad_cr_diagnostika.tex'));

% input targety
inputs = extract_brace_args(tex, '\input');
for k = 1:numel(inputs)
    nm = inputs{k};
    if isempty(strfind(nm, '.tex')), nm = [nm '.tex']; end
    if ~exist(fullfile(latex_dir, nm), 'file')
        fprintf('FAIL: chybi \\input cil %s\n', nm);
        nfail = nfail + 1;
    end
end

% obrazky
imgs = extract_graphic_args(tex);
for k = 1:numel(imgs)
    if ~exist(fullfile(latex_dir, imgs{k}), 'file')
        fprintf('FAIL: chybi obrazek %s\n', imgs{k});
        nfail = nfail + 1;
    end
end
if numel(imgs) ~= 6
    fprintf('FAIL: ocekava se 6 vlozenych grafu, nalezeno %d\n', numel(imgs));
    nfail = nfail + 1;
end

% unikatni labely ve vsech tex souborech (bez standalone wrapperu)
files = dir(fullfile(latex_dir, '*.tex'));
labels = {};
for k = 1:numel(files)
    if ~isempty(strfind(files(k).name, '_standalone.tex')), continue; end
    t = fileread(fullfile(latex_dir, files(k).name));
    ll = extract_brace_args(t, '\label');
    labels = [labels; ll(:)]; %#ok<AGROW>
end
for k = 1:numel(labels)
    if sum(strcmp(labels, labels{k})) > 1
        fprintf('FAIL: duplicitni label %s\n', labels{k});
        nfail = nfail + 1;
    end
end

wrapper = fileread(fullfile(latex_dir, 'odhad_cr_diagnostika_standalone.tex'));
if isempty(strfind(wrapper, '\documentclass')) || ...
        isempty(strfind(wrapper, '\begin{document}')) || ...
        isempty(strfind(wrapper, '\input{odhad_cr_diagnostika.tex}')) || ...
        ~exist(fullfile(latex_dir, 'garfield.sty'), 'file')
    fprintf('FAIL: standalone wrapper nebo garfield.sty neni v poradku\n');
    nfail = nfail + 1;
end
if nfail == 0
    fprintf('OK: vsechny vstupy, obrazky, labely a wrapper existuji\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_replication_docs(root)
nfail = 0;
readme = fileread(fullfile(root, 'README_REPLICATION.md'));
must_readme = { ...
    'Prostředí a verze', ...
    'Pořadí spouštění replikačních kroků', ...
    'Extrakce parametrů z `NK_CGG99_results.mat`', ...
    'Náhodné generátory a replikace', ...
    'Seznam souborů a výstupů pro finální ZIP', ...
    'run_calibrated.m', 'run_estimation.m', ...
    'run_shock_decomposition.m', 'run_robustness_nohybrid.m', ...
    'plot_brooks_gelman.m', 'compute_taylor_diagnostics.m', ...
    'NK_CGG99_results.mat', 'X13PATH', 'results/data/', ...
    'dynare_latex', 'dynare_graphs', 'metropolis/', ...
    'model_moments_cz.py', ...
    'DOPLNIT – Osoba 4', 'počet replikací', 'seed', ...
    'seedům 1 a 3'};
for k = 1:numel(must_readme)
    if isempty(strfind(readme, must_readme{k}))
        fprintf('FAIL: README_REPLICATION.md neobsahuje "%s"\n', must_readme{k});
        nfail = nfail + 1;
    end
end
if ~isempty(strfind(readme, 'nominální rozsah'))
    fprintf('FAIL: README_REPLICATION.md obsahuje starou formulaci nominální rozsah\n');
    nfail = nfail + 1;
end
manifest_required = { ...
    'NK_CGG99/NK_CGG99_results.mat', ...
    'Dynare/CGG99_calibrated_nohybrid.mod', ...
    'Dynare/CGG99_estimation_m4_priorvar.mod', ...
    'Dynare/CGG99_estimation_fix_lambda.mod'};
for k = 1:numel(manifest_required)
    mpath = manifest_required{k};
    mpat = ['\|\s*`' regexptranslate('escape', mpath) '`'];
    if isempty(regexp(readme, mpat, 'once')) || ...
            ~exist(fullfile(root, mpath), 'file')
        fprintf('FAIL: ZIP manifest neobsahuje %s\n', mpath);
        nfail = nfail + 1;
    end
end
seed_docs = { ...
    'DECISIONS.md', 'seedům 1 a 3'; ...
    'Dynare/AUDIT.md', 'seedům 1 a 3'; ...
    'README_REPLICATION.md', 'seedům 1 a 3'; ...
    'results/CZ/latex/README_HANDOVER.md', 'seedů 1 a 3'; ...
    'results/CZ/latex/replication_appendix.tex', 'seedům 1 a 3'};
for k = 1:size(seed_docs, 1)
    txt_doc = fileread(fullfile(root, seed_docs{k, 1}));
    if isempty(strfind(txt_doc, seed_docs{k, 2}))
        fprintf('FAIL: %s neobsahuje seed 1 a 3 (F-02)\n', seed_docs{k, 1});
        nfail = nfail + 1;
    end
    if ~isempty(strfind(txt_doc, 'seedům 1 a 2')) || ...
            ~isempty(strfind(txt_doc, 'seedů 1 a 2')) || ...
            ~isempty(strfind(txt_doc, '0+2=2'))
        fprintf('FAIL: %s obsahuje stare chybne tvrzeni o seedu (F-02)\n', ...
            seed_docs{k, 1});
        nfail = nfail + 1;
    end
    if ~isempty(strfind(txt_doc, 'Bitově to potvrzují'))
        fprintf('FAIL: %s obsahuje nadsazene tvrzeni Bitově to potvrzují\n', ...
            seed_docs{k, 1});
        nfail = nfail + 1;
    end
end
if ~isempty(strfind(readme, 'cd ../..')) || ...
        isempty(strfind(readme, '(cd results/CZ/latex &&'))
    fprintf('FAIL: README_REPLICATION.md nema spravne prekladove cd (podshell)\n');
    nfail = nfail + 1;
end
est_script = fileread(fullfile(root, 'Dynare', 'run_estimation.m'));
if isempty(strfind(est_script, 'dynare_latex')) || ...
        isempty(strfind(est_script, 'dynare_graphs')) || ...
        ~isempty(strfind(est_script, ...
            'copy_dirs = {''metropolis'', ''graphs''};')) || ...
        ~isempty(strfind(est_script, ...
            'copy_dirs = {''metropolis'', ''graphs'', ''latex''};'))
    fprintf('FAIL: run_estimation.m muze prepsat results/CZ/latex nebo graphs\n');
    nfail = nfail + 1;
end

latex_dir = fullfile(root, 'results', 'CZ', 'latex');
% V latex adresari nesmi zustavat build soubory (PDF je povolene).
bad_patterns = {'*.aux', '*.log', '*.out'};
for k = 1:numel(bad_patterns)
    d = dir(fullfile(latex_dir, bad_patterns{k}));
    if ~isempty(d)
        fprintf('FAIL: v results/CZ/latex zustal build soubor %s\n', ...
            bad_patterns{k});
        nfail = nfail + 1;
    end
end

app = fileread(fullfile(latex_dir, 'replication_appendix.tex'));
must_app = { ...
    'Technická replikace', 'Prostředí a software', ...
    'Extrakce parametrů pravidla', 'Pořadí replikačních kroků', ...
    'Náhodné generátory a replikace', ...
    'plot\_brooks\_gelman.m', ...
    'model\_moments\_cz.py', 'DOPLNIT – Osoba 4', ...
    '\label{app:replication}'};
for k = 1:numel(must_app)
    if isempty(strfind(app, must_app{k}))
        fprintf('FAIL: replication_appendix.tex neobsahuje "%s"\n', must_app{k});
        nfail = nfail + 1;
    end
end

wrapper = fileread(fullfile(latex_dir, 'replication_appendix_standalone.tex'));
if isempty(strfind(wrapper, '\documentclass')) || ...
        isempty(strfind(wrapper, '\begin{document}')) || ...
        isempty(strfind(wrapper, '\input{replication_appendix.tex}'))
    fprintf('FAIL: replication_appendix_standalone.tex neni v poradku\n');
    nfail = nfail + 1;
end

handover = fileread(fullfile(latex_dir, 'README_HANDOVER.md'));
if isempty(strfind(handover, 'replication_appendix.tex')) || ...
        isempty(strfind(handover, 'replication_appendix_standalone.tex'))
    fprintf('FAIL: README_HANDOVER.md neodkazuje na replikacni appendix\n');
    nfail = nfail + 1;
end
% Z-01: AUDIT/appendix/PLAN/README nesmi odkazovat na smazanou
% diagnostiku BK zamitnuti ani uvadet jeji cisla.
guard_docs = { ...
    fullfile(root, 'Dynare', 'AUDIT.md'); ...
    fullfile(latex_dir, 'replication_appendix.tex'); ...
    fullfile(root, 'PLAN.md'); ...
    fullfile(root, 'README_REPLICATION.md')};
forbidden = {'149/806', 'diagnose_bk_rejections', ...
             'diagnose\_bk\_rejections', 'rejected_indeterminacy', ...
             'seed 42'};
for gd = 1:numel(guard_docs)
    gtxt = fileread(guard_docs{gd});
    for gt = 1:numel(forbidden)
        if ~isempty(strfind(gtxt, forbidden{gt}))
            fprintf('FAIL: %s obsahuje zakazany odkaz "%s" (Z-01)\n', ...
                guard_docs{gd}, forbidden{gt});
            nfail = nfail + 1;
        end
    end
end
if nfail == 0
    fprintf('OK: README_REPLICATION.md a replikacni appendix obsahuji povinne casti\n');
end
end

% -------------------------------------------------------------------------
function nfail = test_compile_wrapper(root)
nfail = 0;
[st_which, ~] = system('which pdflatex >/dev/null 2>&1');
if st_which ~= 0
    fprintf('SKIP: pdflatex neni k dispozici\n');
    return;
end
latex_dir = fullfile(root, 'results', 'CZ', 'latex');
wrappers = {'odhad_cr_diagnostika_standalone.tex', ...
            'replication_appendix_standalone.tex'};
for w = 1:numel(wrappers)
    wfile = wrappers{w};
    base = strrep(wfile, '.tex', '');
    tmp_dir = tempname();
    failed = false;
    msg = '';
    try
        mkdir(tmp_dir);
        st = system(['cp -r "' latex_dir '"/* "' tmp_dir '"/']);
        if st ~= 0, error('kopirovani souboru selhalo'); end
        cd(tmp_dir);
        st = system(['pdflatex -interaction=nonstopmode -halt-on-error ' ...
                     wfile ' > /dev/null 2>&1']);
        if st ~= 0, error('prvni pdflatex selhal'); end
        st = system(['pdflatex -interaction=nonstopmode -halt-on-error ' ...
                     wfile ' > /dev/null 2>&1']);
        if st ~= 0, error('druhy pdflatex selhal'); end
        logf = fullfile(tmp_dir, [base '.log']);
        pdff = fullfile(tmp_dir, [base '.pdf']);
        if ~exist(logf, 'file') || ~exist(pdff, 'file')
            error('chybi log nebo PDF po prekladu');
        end
        logtxt = fileread(logf);
        if ~isempty(strfind(logtxt, 'Overfull')) || ...
                ~isempty(strfind(logtxt, 'Undefined control sequence'))
            error('preklad ma Overfull nebo Undefined control sequence');
        end
        d = dir(pdff);
        if isempty(d) || d.bytes < 1000
            error('PDF je prazdne nebo male');
        end
    catch err
        failed = true;
        msg = err.message;
    end
    cd(root);
    if exist(tmp_dir, 'dir'), rmdir(tmp_dir, 's'); end
    if failed
        fprintf('FAIL: preklad %s selhal: %s\n', wfile, msg);
        nfail = nfail + 1;
    else
        fprintf('OK: %s se prelozil bez chyb a Overfull boxu\n', wfile);
    end
end
end

% -------------------------------------------------------------------------
function ps = read_summary_csv(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
fgetl(fid);
names = {};
vals = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    names{end+1,1} = parts{1}; %#ok<AGROW>
    v = zeros(1, numel(parts)-1);
    for j = 2:numel(parts)
        v(j-1) = str2double(parts{j});
    end
    vals = [vals; v]; %#ok<AGROW>
end
fclose(fid);
ps.names = names;
ps.vals = vals;
end

function lines = read_lines(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
lines = {};
while ~feof(fid)
    lines{end+1,1} = fgetl(fid); %#ok<AGROW>
end
fclose(fid);
end

function line = find_tex_row(lines, token)
line = '';
for k = 1:numel(lines)
    s = strtrim(lines{k});
    if numel(s) >= numel(token) && strcmp(s(1:numel(token)), token)
        line = s;
        return;
    end
end
end

function cells = split_tex_row(line)
s = strtrim(line);
if numel(s) >= 2 && double(s(end)) == 92 && double(s(end-1)) == 92
    s = strtrim(s(1:end-2));
end
cells = strsplit(s, '&');
for k = 1:numel(cells)
    cells{k} = strtrim(cells{k});
end
end

function cellv = get_table_value(lines, label_prefix)
cellv = '';
for k = 1:numel(lines)
    s = strtrim(lines{k});
    if numel(s) >= numel(label_prefix) && strcmp(s(1:numel(label_prefix)), label_prefix)
        cells = split_tex_row(s);
        if numel(cells) >= 2
            cellv = strtrim(cells{2});
            return;
        end
    end
end
end

function v = parse_tex_numbers(s)
s = strrep(s, '\,', '');
s = strrep(s, '\%', '');
toks = regexp(s, '[-+]?[0-9]+(?:[.,][0-9]+)?', 'match');
v = zeros(numel(toks),1);
for k = 1:numel(toks)
    v(k) = str2double(strrep(toks{k}, ',', '.'));
end
end

function x = parse_cz(s)
s = strtrim(s);
s = strrep(s, '{,}', ',');
s = strrep(s, '\,', '');
s = strrep(s, ',', '.');
x = str2double(s);
end

function s = fmt_cz(x, nd)
s = sprintf(['%.' num2str(nd) 'f'], x);
s = strrep(s, '.', ',');
end

function token = tex_token(nm)
switch nm
    case 'lambda', token = '$\lambda$';
    case 'sigma_e', token = '$\sigma_e$';
    case 'rho_r', token = '$\rho_r$';
    case 'phi_pi', token = '$\phi_\pi$';
    case 'phi_y', token = '$\phi_y$';
    case 'sd_demand', token = '$\mathrm{sd}_{demand}$';
    case 'sd_supply', token = '$\mathrm{sd}_{supply}$';
    case 'sd_monetary', token = '$\mathrm{sd}_{monetary}$';
    otherwise, error('Neznamy parametr %s', nm);
end
end

function priors = parse_priors_from_mod(txt)
priors = struct();
lines = strsplit(txt, sprintf('\n'));
in_block = false;
for k = 1:numel(lines)
    s = strtrim(lines{k});
    if ~isempty(strfind(s, 'estimated_params;'))
        in_block = true;
        continue;
    end
    if in_block && strcmp(s, 'end;')
        break;
    end
    if ~in_block || isempty(strfind(s, '_pdf')) || isempty(strfind(s, ';'))
        continue;
    end
    parts = strsplit(s, ',');
    raw_name = strtrim(parts{1});
    switch raw_name
        case 'stderr demand_', nm = 'sd_demand';
        case 'stderr inflation_', nm = 'sd_supply';
        case 'stderr interest_', nm = 'sd_monetary';
        otherwise, nm = raw_name;
    end
    dist_raw = strtrim(parts{2});
    switch dist_raw
        case 'gamma_pdf', dist = 'gama';
        case 'beta_pdf', dist = 'beta';
        case 'inv_gamma_pdf', dist = 'inverzní gama';
        otherwise, dist = dist_raw;
    end
    p1 = str2double(strtrim(parts{3}));
    p2 = str2double(strtrim(parts{4}));
    p3 = str2double(strtrim(parts{5}));
    p4s = strrep(strtrim(parts{6}), ';', '');
    p4 = str2double(p4s);
    priors.(nm) = struct('dist', dist, 'mean', p1, 'sd', p2, 'lo', p3, 'hi', p4);
end
end

function v = parse_mod_param(txt, name)
lines = strsplit(txt, sprintf('\n'));
v = NaN;
pat = ['^' name '\s*=\s*([^;]+);'];
for k = 1:numel(lines)
    s = strtrim(lines{k});
    tok = regexp(s, pat, 'tokens', 'once');
    if ~isempty(tok)
        v = str2double(strtrim(tok{1}));
        return;
    end
end
end

function ok = strcmp_tex_number(tex, v)
s = sprintf('%.10g', v);
s = strrep(s, '.', '{,}');
ok = ~isempty(strfind(tex, s));
end

function args = extract_brace_args(txt, cmd)
args = {};
pos = 1;
while true
    p = strfind(txt(pos:end), cmd);
    if isempty(p), break; end
    p = pos + p(1) - 1;
    b = strfind(txt(p:end), '{');
    if isempty(b), break; end
    b = p + b(1) - 1;
    e = strfind(txt(b:end), '}');
    if isempty(e), break; end
    e = b + e(1) - 1;
    args{end+1,1} = txt(b+1:e-1); %#ok<AGROW>
    pos = e + 1;
end
end

function args = extract_graphic_args(txt)
args = {};
pos = 1;
cmd = '\includegraphics';
while true
    p = strfind(txt(pos:end), cmd);
    if isempty(p), break; end
    p = pos + p(1) - 1;
    b = strfind(txt(p:end), '{');
    if isempty(b), break; end
    b = p + b(1) - 1;
    e = strfind(txt(b:end), '}');
    if isempty(e), break; end
    e = b + e(1) - 1;
    args{end+1,1} = txt(b+1:e-1); %#ok<AGROW>
    pos = e + 1;
end
end
