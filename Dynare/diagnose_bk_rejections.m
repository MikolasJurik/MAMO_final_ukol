% diagnose_bk_rejections.m
%
% Doplnek k M5: odhad podilu kandidatu, ktere splnuji priors, ale selzou
% BK podminku (info(1) ~= 0, typicky 4 = indeterminacy).
% Kandidati se generuji z proposal rozdeleni MCMC (stejna logika jako
% posterior sampler: d * diag(jscale) okolo nahodneho posteriorniho draw).
% Vysledek: results/CZ/rejected_indeterminacy.txt
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/diagnose_bk_rejections.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
if exist('m5_bk_dir', 'var')
    out_dir = m5_bk_dir;
else
    out_dir = fullfile(root, 'results', 'CZ');
end
metro = fullfile(out_dir, 'metropolis');

if exist('OCTAVE_VERSION', 'builtin')
    addpath('/usr/lib/dynare/matlab');
    dynare_config();
    warning('off', 'all');
else
    if exist('/usr/lib/dynare/matlab', 'dir')
        addpath('/usr/lib/dynare/matlab');
    end
end

res = load(fullfile(out_dir, 'CGG99_estimation_results.mat'));
hist = load(fullfile(metro, 'CGG99_estimation_mh_history_0.mat'));
rec = hist.record;
npar = numel(res.bayestopt_.name);

% Nacist vsechny kept posteriorni draws (obe chainy)
files = dir(fullfile(metro, 'CGG99_estimation_mh*_blck*.mat'));
nblck = size(rec.AcceptanceRatio, 2);
chains = cell(1, nblck);
for b = 1:nblck
    nums = [];
    for f = 1:numel(files)
        tok = regexp(files(f).name, '_mh(\d+)_blck(\d+)\.mat$', 'tokens', 'once');
        if ~isempty(tok) && str2double(tok{2}) == b
            nums(end+1) = str2double(tok{1}); %#ok<AGROW>
        end
    end
    nums = sort(nums);
    chain = [];
    for j = 1:numel(nums)
        d = load(fullfile(metro, sprintf('CGG99_estimation_mh%d_blck%d.mat', nums(j), b)));
        chain = [chain; d.x2]; %#ok<AGROW>
    end
    n0 = floor(res.options_.mh_drop * size(chain,1));
    chains{b} = chain(n0+1:end,:);
end
all_draws = vertcat(chains{:});

% Docasne vygenerovat modelove funkce (+CGG99_estimation) pro dynare_resolve
work_dir = fullfile(out_dir, 'bk_diag_work');
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
mkdir(work_dir);
mod_txt = fileread(fullfile(dynare_dir, 'CGG99_estimation.mod'));
i_varobs = strfind(mod_txt, 'varobs');
if isempty(i_varobs)
    error('V modelu chybi varobs');
end
mod_only = [mod_txt(1:i_varobs(1)-1) sprintf('\nstoch_simul(order=1, irf=1, nograph, noprint);\n')];
fid = fopen(fullfile(work_dir, 'CGG99_estimation.mod'), 'w');
fwrite(fid, mod_only);
fclose(fid);
old_dir = pwd;
cd(work_dir);
dynare('CGG99_estimation.mod', 'nointeractive');
cd(out_dir); % generated +CGG99_estimation is in work_dir, add it to path below
addpath(work_dir);

% Proposal covariance podle posterior_sampler_core: d * diag(jscale)
L = rec.ProposalCovariance * diag(res.bayestopt_.jscale);

if exist('bk_n_cand', 'var')
    n_cand = bk_n_cand;
else
    n_cand = 1000;
end
rand('state', 42);
randn('state', 42);
idx_base = randi(size(all_draws,1), n_cand, 1);
base = all_draws(idx_base, :);
proposals = base + randn(n_cand, npar) * L;
bounds = prior_bounds(res.bayestopt_, res.options_.prior_trunc);
lb = bounds.lb(:)';
ub = bounds.ub(:)';

n_outside = 0;
n_bk = 0;
n_other = 0;
n_valid = 0;
n_inside = 0;
info_codes = [];
error_msgs = {};
for k = 1:n_cand
    x = proposals(k,:);
    if any(x < lb) || any(x > ub)
        n_outside = n_outside + 1;
        continue;
    end
    n_inside = n_inside + 1;
    try
        M2 = set_all_parameters(x(:), res.estim_params_, res.M_);
        [T,R,SteadyState,info,dr,params] = dynare_resolve(M2, res.options_, ...
            res.oo_.dr, res.oo_.steady_state, res.oo_.exo_steady_state, ...
            res.oo_.exo_det_steady_state, 'restrict');
        if info(1) == 0
            n_valid = n_valid + 1;
        elseif info(1) == 4
            n_bk = n_bk + 1;
            info_codes(end+1) = info(1); %#ok<AGROW>
        else
            n_other = n_other + 1;
            info_codes(end+1) = info(1); %#ok<AGROW>
        end
    catch err
        n_other = n_other + 1;
        if numel(error_msgs) < 3
            error_msgs{end+1} = sprintf('%s @ %s:%d', err.message, err.stack(1).name, err.stack(1).line); %#ok<AGROW>
        end
    end
end

fid = fopen(fullfile(out_dir, 'rejected_indeterminacy.txt'), 'w');
fprintf(fid, 'M5: odhad zamitnutych kandidatu kvuli BK podmince (indeterminacy)\n');
fprintf(fid, 'Metoda: %d nahodnych kandidatu z MCMC proposal rozdeleni\n', n_cand);
fprintf(fid, '(L = ProposalCovariance * diag(jscale) okolo posteriornich draws), seed 42.\n');
fprintf(fid, 'Kontrola pres dynare_resolve (info(1) ~= 0; info(1)=4 = indeterminacy).\n');
fprintf(fid, 'Meze: Dynare prior_bounds(bayestopt_, options_.prior_trunc), prior_trunc = %g.\n', ...
        res.options_.prior_trunc);
fprintf(fid, '(Nikoli nominalni boxy p3/p4; pro gamma a inv_gamma nejsou p4 tvrdou mezi.)\n');
fprintf(fid, 'Celkem kandidatu: %d\n', n_cand);
fprintf(fid, 'Mimo meze prior_bounds: %d (%.1f %%)\n', n_outside, 100*n_outside/n_cand);
fprintf(fid, 'Uvnitr mezi prior_bounds: %d\n', n_inside);
fprintf(fid, 'Validni (info(1)=0): %d\n', n_valid);
fprintf(fid, 'Zamitnuto kvuli BK / indeterminacy (info(1)=4): %d\n', n_bk);
fprintf(fid, 'Jine nenulove info / chyba: %d\n', n_other);
if n_inside > 0
    fprintf(fid, 'Podil BK zamitnutych mezi kandidaty v mezich prior_bounds: %.2f %%\n', 100*n_bk/n_inside);
end
fprintf(fid, 'Podil BK zamitnutych mezi vsemi kandidaty: %.2f %%\n', 100*n_bk/n_cand);
if ~isempty(info_codes)
    fprintf(fid, 'Nalezene info kody (vsechny):');
    fprintf(fid, ' %d', unique(info_codes));
    fprintf(fid, '\n');
else
    fprintf(fid, 'Nalezene info kody: zadne (neuplne - chyby zachyceny jako vyjimky)\n');
end
if ~isempty(error_msgs)
    fprintf(fid, 'Ukazka chyb catch (max 3):\n');
    for k = 1:numel(error_msgs)
        fprintf(fid, '  %s\n', error_msgs{k});
    end
end
fprintf(fid, 'Poznamka: Dynare tuto statistiku nativne neuklada; jde o doplnkovy\n');
fprintf(fid, 'odhad ze stejneho proposal rozdeleni, ktery odpovida MH navrhum.\n');
fclose(fid);

cd(old_dir);
if exist(work_dir, 'dir'), rmdir(work_dir, 's'); end
fprintf('Hotovo: results/CZ/rejected_indeterminacy.txt\n');
