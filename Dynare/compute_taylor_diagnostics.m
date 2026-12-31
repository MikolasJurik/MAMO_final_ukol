function compute_taylor_diagnostics()
% compute_taylor_diagnostics.m
%
% Odvozene diagnostiky pro interpretaci M5 a fix_sigma_e z existujicich dat
% a MCMC draws. Nespousti zadny novy odhad ani MCMC.
%
% Vystup: results/CZ/taylor_diagnostics.csv
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "addpath('Dynare'); compute_taylor_diagnostics()"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
cz_dir = fullfile(root, 'results', 'CZ');
fix_dir = fullfile(root, 'results', 'robustness', 'fix_sigma_e');

% --- Data a empiricke momenty ---
data = read_obs_csv(fullfile(root, 'data_transformed', 'cz_obs.csv'));
x = data(:, 1);
pi = data(:, 2);
interest = data(:, 3);

sd_x = std(x);
r = interest(1:end-1) / 4 - pi(2:end) / 4;
sd_r = std(r);
cc = corrcoef(x(1:end-1), r);
corr_xr = cc(1, 2);

% Ex-post reziduum hybridni IS rovnice (theta=0.44, beta/phi se v IS
% nevyskytuji): demand_t = x_t + sigma*(i_t - pi_{t+1})
% - theta*x_{t-1} - (1-theta)*x_{t+1}.
theta_fix = 0.44;
pm = read_table_csv(fullfile(cz_dir, 'posterior_mean.csv'));
sigma_post = get_table_value(pm, 'sigma_e');
idx = 2:(numel(x)-1);
is_resid = @(sig) x(idx) + sig * (interest(idx) / 4 - pi(idx+1) / 4) ...
                  - theta_fix * x(idx-1) - (1-theta_fix) * x(idx+1);
sd_resid_625 = std(is_resid(6.25));
sd_resid_post = std(is_resid(sigma_post));

% --- M5 a fix_sigma_e draws a posteriorni statistiky ---
ps_m5 = read_table_csv(fullfile(cz_dir, 'posterior_summary.csv'));
[draws_m5, names_m5] = load_kept_draws(cz_dir);
j_m5 = find(strcmp(names_m5, 'phi_pi'), 1);
phi_m5 = draws_m5(:, j_m5);
prob_m5 = 100 * mean(phi_m5 > 1);
median_m5 = median(phi_m5);
mode_m5 = mode_value(cz_dir, 'phi_pi');
hpd_low_m5 = get_table_value(ps_m5, 'phi_pi', 'hpd90_low');
hpd_high_m5 = get_table_value(ps_m5, 'phi_pi', 'hpd90_high');

ps_fix = read_table_csv(fullfile(fix_dir, 'posterior_summary.csv'));
[draws_fix, names_fix] = load_kept_draws(fix_dir);
j_fix = find(strcmp(names_fix, 'phi_pi'), 1);
phi_fix = draws_fix(:, j_fix);
prob_fix = 100 * mean(phi_fix > 1);
median_fix = median(phi_fix);
mode_fix = mode_value(fix_dir, 'phi_pi');

% --- BK hranice determinace na posteriornim prumeru M5 ---
lambda_post = get_table_value(pm, 'lambda');
rho_r_post = get_table_value(pm, 'rho_r');
phi_y_post = get_table_value(pm, 'phi_y');
beta_fix = 0.9913258984;
phi_fix = 0.48;
bk_boundary = bk_boundary_phi_pi(lambda_post, sigma_post, rho_r_post, ...
                                 phi_y_post, beta_fix, theta_fix, phi_fix);

% --- GTP (zobecneny Tayloruv princip) z M5 draws ---
j_lam = find(strcmp(names_m5, 'lambda'), 1);
j_py = find(strcmp(names_m5, 'phi_y'), 1);
if isempty(j_lam) || isempty(j_py)
    error('V M5 draws chybi lambda nebo phi_y pro vypocet GTP.');
end
gtp_m5 = phi_m5 + draws_m5(:, j_py) * (1 - phi_fix) * (1 - beta_fix) ...
         ./ (4 * draws_m5(:, j_lam));
prob_gtp_m5 = 100 * mean(gtp_m5 > 1);
median_gtp_m5 = median(gtp_m5);
mean_gtp_m5 = mean(gtp_m5);
min_gtp_m5 = min(gtp_m5);
mode_lambda = mode_value(cz_dir, 'lambda');
mode_phi_y = mode_value(cz_dir, 'phi_y');
gtp_mode_m5 = mode_m5 + mode_phi_y * (1 - phi_fix) * (1 - beta_fix) ...
              / (4 * mode_lambda);

% --- Zapis CSV ---
fid = fopen(fullfile(cz_dir, 'taylor_diagnostics.csv'), 'w');
if fid < 0
    error('Nelze otevrit vystupni CSV v results/CZ.');
end
fprintf(fid, 'metric,value,note\n');
fprintf(fid, 'sd_outputgap,%.6f,sample SD of outputgap (N-1)\n', sd_x);
fprintf(fid, 'sd_real_rate_proxy,%.6f,sample SD of (interest_t-pi_{t+1})/4 (N-1)\n', sd_r);
fprintf(fid, 'corr_outputgap_real_rate_proxy,%.6f,correlation of outputgap and real rate proxy\n', corr_xr);
fprintf(fid, 'sd_is_residual_sigma_e_6_25,%.6f,ex-post IS residual SD at sigma_e=6.25 (theta=0.44)\n', sd_resid_625);
fprintf(fid, 'sd_is_residual_sigma_e_posterior_mean,%.6f,ex-post IS residual SD at posterior mean sigma_e\n', sd_resid_post);
fprintf(fid, 'prob_phi_pi_gt_1_m5,%.6f,percent of kept M5 draws with phi_pi>1\n', prob_m5);
fprintf(fid, 'median_phi_pi_m5,%.6f,median of kept M5 draws\n', median_m5);
fprintf(fid, 'mode_phi_pi_m5,%.6f,posterior mode from M5 mode file\n', mode_m5);
fprintf(fid, 'hpd90_low_phi_pi_m5,%.6f,90 percent HPD lower bound M5\n', hpd_low_m5);
fprintf(fid, 'hpd90_high_phi_pi_m5,%.6f,90 percent HPD upper bound M5\n', hpd_high_m5);
fprintf(fid, 'bk_boundary_phi_pi_at_posterior_mean,%.6f,minimum phi_pi for BK determinacy at M5 posterior means\n', bk_boundary);
fprintf(fid, 'prob_gtp_gt_1_m5,%.6f,percent of kept M5 draws with GTP>1\n', prob_gtp_m5);
fprintf(fid, 'median_gtp_m5,%.6f,median of GTP over kept M5 draws\n', median_gtp_m5);
fprintf(fid, 'mean_gtp_m5,%.6f,mean of GTP over kept M5 draws\n', mean_gtp_m5);
fprintf(fid, 'min_gtp_m5,%.6f,minimum of GTP over kept M5 draws\n', min_gtp_m5);
fprintf(fid, 'gtp_mode_m5,%.6f,GTP at M5 posterior mode\n', gtp_mode_m5);
fprintf(fid, 'prob_phi_pi_gt_1_fix_sigma_e,%.6f,percent of kept fix_sigma_e draws with phi_pi>1\n', prob_fix);
fprintf(fid, 'median_phi_pi_fix_sigma_e,%.6f,median of kept fix_sigma_e draws\n', median_fix);
fprintf(fid, 'mode_phi_pi_fix_sigma_e,%.6f,posterior mode from fix_sigma_e mode file\n', mode_fix);
fclose(fid);

fprintf('Hotovo: results/CZ/taylor_diagnostics.csv\n');
end

% -------------------------------------------------------------------------
function t = read_obs_csv(path)
fid = fopen(path, 'r');
if fid < 0
    error('Nelze otevrit %s', path);
end
fgetl(fid); % header
rows = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    if numel(parts) < 4
        error('Necekany format CSV: %s', path);
    end
    rows(end+1, :) = [str2double(parts{2}), str2double(parts{3}), str2double(parts{4})]; %#ok<AGROW>
end
fclose(fid);
t = rows;
end

% -------------------------------------------------------------------------
function t = read_table_csv(path)
fid = fopen(path, 'r');
if fid < 0
    error('Nelze otevrit %s', path);
end
header = strsplit(strtrim(fgetl(fid)), ',');
names = {};
rows = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    names{end+1, 1} = parts{1}; %#ok<AGROW>
    v = zeros(1, numel(parts)-1);
    for j = 2:numel(parts)
        v(j-1) = str2double(parts{j});
    end
    rows = [rows; v]; %#ok<AGROW>
end
fclose(fid);
t.header = header;
t.names = names;
t.rows = rows;
end

% -------------------------------------------------------------------------
function v = get_table_value(t, name, colname)
if nargin < 3
    colname = t.header{2};
end
j = find(strcmp(t.header, colname), 1);
if isempty(j)
    error('Chybi sloupec %s v CSV', colname);
end
i = find(strcmp(t.names, name), 1);
if isempty(i)
    error('Chybi radek %s v CSV', name);
end
v = t.rows(i, j-1);
end

% -------------------------------------------------------------------------
function [X, names] = load_kept_draws(out_dir)
res = load(fullfile(out_dir, 'CGG99_estimation_results.mat'));
names = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
metro = fullfile(out_dir, 'metropolis');
hist = load(fullfile(metro, 'CGG99_estimation_mh_history_0.mat'));
rec = hist.record;
if isfield(rec, 'Nblck')
    nblck = rec.Nblck;
else
    nblck = size(rec.AcceptanceRatio, 2);
end
files = dir(fullfile(metro, 'CGG99_estimation_mh*_blck*.mat'));
X = [];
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
    n0 = floor(res.options_.mh_drop * size(chain, 1));
    X = [X; chain(n0+1:end, :)]; %#ok<AGROW>
end
end

% -------------------------------------------------------------------------
function val = mode_value(out_dir, pname)
m = load(fullfile(out_dir, 'CGG99_estimation_mode.mat'));
names = cellfun(@strtrim, cellstr(m.parameter_names), 'UniformOutput', false);
j = find(strcmp(names, pname), 1);
if isempty(j)
    error('Parametr %s neni v mode souboru', pname);
end
val = m.xparam1(j);
end

% -------------------------------------------------------------------------
function phi_star = bk_boundary_phi_pi(lambda, sigma_e, rho_r, phi_y, beta, theta, phi)
% Hranice determinace pro model se tremi endogennimi promennymi (x, pi, i):
% hledame nejmensi phi_pi, pri kterem pocet nestabilnich korenu = 2
% (x a pi jsou forward-looking).
target = 2;
lo = 0.05;
hi = 5.0;
nlo = count_unstable(lo, lambda, sigma_e, rho_r, phi_y, beta, theta, phi);
nhi = count_unstable(hi, lambda, sigma_e, rho_r, phi_y, beta, theta, phi);
if nlo >= target || nhi < target
    error('Nepodarilo se ohranicit BK hranici determinace.');
end
for iter = 1:60
    mid = (lo + hi) / 2;
    if count_unstable(mid, lambda, sigma_e, rho_r, phi_y, beta, theta, phi) >= target
        hi = mid;
    else
        lo = mid;
    end
end
phi_star = hi;
end

% -------------------------------------------------------------------------
function n = count_unstable(phi_pi, lambda, sigma_e, rho_r, phi_y, beta, theta, phi)
% Matice pro A*y_{t-1} + B*y_t + C*y_{t+1} = 0, y = [x; pi; i].
A = zeros(3); B = zeros(3); C = zeros(3);
% IS: x_t = -sigma_e*(i_t - pi_{t+1}) + theta*x_{t-1}
%      + (1-theta)*x_{t+1}
B(1,1) = 1; B(1,3) = sigma_e;
A(1,1) = -theta;
C(1,1) = -(1-theta); C(1,2) = -sigma_e;
% PC: pi_t = lambda*x_t + phi*pi_{t-1} + (1-phi)*beta*pi_{t+1}
B(2,2) = 1; B(2,1) = -lambda;
A(2,2) = -phi;
C(2,2) = -(1-phi)*beta;
% TR: i_t = rho_r*i_{t-1} + (1-rho_r)*(phi_pi*pi_t + phi_y*x_t/4)
B(3,3) = 1; B(3,2) = -(1-rho_r)*phi_pi; B(3,1) = -(1-rho_r)*phi_y/4;
A(3,3) = -rho_r;
M = [zeros(3), eye(3); -A, -B];
N = [eye(3), zeros(3); zeros(3), C];
ev = eig(M, N);
ev = abs(ev(isfinite(ev)));
n = sum(ev > 1);
end
