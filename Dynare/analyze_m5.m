% analyze_m5.m
%
% Postprocessing M5: Geweke, split R-hat, ESS, threshold check, plots
% (prior vs posterior, trace/control). Cte results/CZ/ a results/CZ/metropolis/.
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/analyze_m5.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
if ~exist('m5_analysis_dir', 'var')
    out_dir = fullfile(root, 'results', 'CZ');
else
    out_dir = m5_analysis_dir;
end
fig_dir = fullfile(out_dir, 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

% Dynare path + headless plotting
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

res = load(fullfile(out_dir, 'CGG99_estimation_results.mat'));
if ~isfield(res.oo_, 'posterior_mean') || ~isfield(res.oo_, 'posterior_std')
    error('Chybi posterior_mean/posterior_std v results.mat');
end

bnames = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
dispnames = bnames;
for k = 1:numel(bnames)
    switch bnames{k}
        case 'demand_',    dispnames{k} = 'sd_demand';
        case 'inflation_', dispnames{k} = 'sd_supply';
        case 'interest_',  dispnames{k} = 'sd_monetary';
    end
end
npar = numel(bnames);

% --- Nacist MH soubory ---
metro = fullfile(out_dir, 'metropolis');
hist_file = fullfile(metro, 'CGG99_estimation_mh_history_0.mat');
hist = load(hist_file);
rec = hist.record;
if isfield(rec, 'Nblck')
    nblck = rec.Nblck;
else
    nblck = size(rec.AcceptanceRatio, 2);
end
files = dir(fullfile(metro, 'CGG99_estimation_mh*_blck*.mat'));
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
    chains{b} = chain;
end
drop_frac = res.options_.mh_drop;
kept = cell(1, nblck);
for b = 1:nblck
    n0 = floor(drop_frac * size(chains{b}, 1));
    kept{b} = chains{b}(n0+1:end, :);
end

% --- Geweke ---
geweke_file = fullfile(out_dir, 'geweke_diagnostics.csv');
geweke_ok = isfield(res.oo_, 'convergence') && isfield(res.oo_.convergence, 'geweke');
prob_matrix = false(npar, nblck);
geweke_p = NaN(npar, nblck, 4);
if geweke_ok
    g = res.oo_.convergence.geweke;
    flds = fieldnames(g(1));
    fid = fopen(geweke_file, 'w');
    fprintf(fid, 'parameter,chain,p_no_taper,p_taper4,p_taper8,p_taper15,problematic\n');
    for b = 1:nblck
        for k = 1:numel(flds)
            fn = flds{k};
            s = g(b).(fn);
            pv = s.prob_chi2_test(:)';
            pv(end+1:4) = NaN;
            % map field name to parameter order by matching names (strip SE_)
            nm = fn;
            if strncmp(nm, 'SE_', 3), nm = nm(4:end); end
            idx = find(strcmp(bnames, nm), 1);
            if isempty(idx), idx = k; end
            geweke_p(idx, b, :) = pv;
            pr = sum(pv(1:min(4, numel(pv))) < 0.05) >= 2;
            prob_matrix(idx, b) = pr;
            fprintf(fid, '%s,%d,%.10g,%.10g,%.10g,%.10g,%d\n', ...
                    fn, b, pv(1), pv(2), pv(3), pv(4), pr);
        end
    end
    fclose(fid);
end
geweke_param_fail = prob_matrix(:,1) & (nblck == 1);
if nblck > 1
    geweke_param_fail = all(prob_matrix, 2);
end
geweke_pair_frac = mean(prob_matrix(:));
geweke_fail = any(geweke_param_fail) || geweke_pair_frac > 0.25;

% --- Split R-hat a ESS ---
rhat = NaN(npar,1);
ess_chain = NaN(npar,nblck);
ess_total = NaN(npar,1);
for p = 1:npar
    % split R-hat: 4 subchains from 2 chains
    subs = [];
    for b = 1:nblck
        x = kept{b}(:,p);
        nh = floor(numel(x)/2);
        subs = [subs, reshape(x(1:2*nh), nh, 2)]; %#ok<AGROW>
    end
    % subs has columns = subchains
    m = size(subs,2);
    if m >= 2 && size(subs,1) > 1
        n = size(subs,1);
        means = mean(subs,1);
        vars_sub = var(subs,0,1);
        W = mean(vars_sub);
        if W > 0
            B = n * var(means);
            varhat = ((n-1)/n)*W + B/n;
            rhat(p) = sqrt(varhat / W);
        end
    end
    % ESS per chain (Geyer initial positive sequence on autocorrelation)
    for b = 1:nblck
        x = kept{b}(:,p);
        n = numel(x);
        x = x - mean(x);
        nfft = 2^nextpow2(2*n);
        fx = fft(x, nfft);
        acf = real(ifft(fx .* conj(fx)));
        acf = acf(1:min(n-1, 5000)) / acf(1);
        ssum = 0;
        kk = 2; % acf index 2 corresponds to lag 1
        while kk+1 <= numel(acf)
            pair_sum = acf(kk) + acf(kk+1);
            if pair_sum < 0, break; end
            ssum = ssum + pair_sum;
            kk = kk + 2;
        end
        tau = max(1, 1 + 2*ssum);
        ess_chain(p,b) = n / tau;
    end
    ess_chain_finite = ess_chain(p, isfinite(ess_chain(p,:)));
    if isempty(ess_chain_finite)
        ess_total(p) = NaN;
    else
        ess_total(p) = sum(ess_chain_finite);
    end
end
rhat_fail = any(~isfinite(rhat)) || any(rhat > 1.10);
ess_fail = any(~isfinite(ess_chain(:))) || ...
           any(~isfinite(ess_total)) || ...
           any(ess_total < 50);

% --- Acceptance / ostatni tvrde kontroly ---
acc = rec.AcceptanceRatio;
acc_fail = any(~isfinite(acc)) || any(acc < 0.05) || any(acc > 0.60);
finite_fail = false;
post_stats = {'posterior_mean', 'posterior_median', 'posterior_std', ...
              'posterior_hpdinf', 'posterior_hpdsup'};
for sf = 1:numel(post_stats)
    s_post = res.oo_.(post_stats{sf});
    p_flds = fieldnames(s_post.parameters);
    for q = 1:numel(p_flds)
        if ~isfinite(s_post.parameters.(p_flds{q}))
            finite_fail = true;
        end
    end
    s_flds = fieldnames(s_post.shocks_std);
    for q = 1:numel(s_flds)
        if ~isfinite(s_post.shocks_std.(s_flds{q}))
            finite_fail = true;
        end
    end
end

% --- Ulozit konvergencni CSV a souhrn ---
fid = fopen(fullfile(out_dir, 'mcmc_convergence.csv'), 'w');
fprintf(fid, 'parameter,split_rhat,ess_chain1,ess_chain2,ess_total\n');
for p = 1:npar
    fprintf(fid, '%s,%.10g,%.10g,%.10g,%.10g\n', dispnames{p}, ...
            rhat(p), ess_chain(p,1), ess_chain(p,min(2,nblck)), ess_total(p));
end
fclose(fid);

fail_total = geweke_fail || rhat_fail || ess_fail || acc_fail || finite_fail;
if geweke_fail, geweke_str = 'FAIL'; else, geweke_str = 'PASS'; end
if rhat_fail, rhat_str = 'FAIL'; else, rhat_str = 'PASS'; end
if ess_fail, ess_str = 'FAIL'; else, ess_str = 'PASS'; end
if acc_fail, acc_str = 'FAIL'; else, acc_str = 'PASS'; end
if finite_fail, finite_str = 'FAIL'; else, finite_str = 'PASS'; end
if fail_total, overall_str = 'FAIL -> fallback required'; else, overall_str = 'PASS'; end
fid = fopen(fullfile(out_dir, 'm5_convergence_check.txt'), 'w');
if ~isempty(strfind(out_dir, [filesep 'fix_sigma_e']))
    conv_title = 'M7 fix_sigma_e konvergencni kontrola';
else
    conv_title = 'M5 konvergencni kontrola';
end
fprintf(fid, '%s\n', conv_title);
fprintf(fid, 'Geweke problematic pairs: %d/%d (%.2f%%), limit 25%% -> %s\n', ...
        sum(prob_matrix(:)), numel(prob_matrix), 100*geweke_pair_frac, geweke_str);
if any(geweke_param_fail)
    fprintf(fid, 'Geweke param problematic both chains: %s\n', ...
            strjoin(dispnames(geweke_param_fail)', ', '));
else
    fprintf(fid, 'Geweke param problematic both chains: none\n');
end
fprintf(fid, 'Split R-hat max: %.4f (limit 1.10) -> %s\n', max(rhat), rhat_str);
fprintf(fid, 'ESS min (total): %.1f (limit 50) -> %s\n', min(ess_total), ess_str);
fprintf(fid, 'Acceptance ratios:');
fprintf(fid, ' %.4f', acc);
fprintf(fid, ' ; limits [0.05,0.60] -> %s\n', acc_str);
fprintf(fid, 'Non-finite posterior stat: %d -> %s\n', finite_fail, finite_str);
fprintf(fid, 'OVERALL: %s\n', overall_str);
fclose(fid);

% --- Vylepsene grafy (headless-safe, PDF + PNG) ---
% Vetsi platna, jednotne fonty, barvy, legendy a osy; vykresluje se jen
% z ulozenych results/MH souboru (zadny novy odhad).
set(0, 'defaultaxesfontname', 'DejaVu Sans');
set(0, 'defaulttextfontname', 'DejaVu Sans');
set(0, 'defaultaxesfontsize', 9);
set(0, 'defaulttextfontsize', 9);

col_prior = [0.45 0.45 0.45];
col_post  = [0.00 0.25 0.65];
col_mean  = [0.10 0.10 0.10];
col_ch1   = [0.00 0.45 0.74];
col_ch2   = [0.85 0.33 0.10];
pm = res.oo_.posterior_mean;

% --- Prior vs posterior ---
if isfield(res.oo_, 'posterior_density')
    fig = figure('visible', 'off', 'position', [100 100 1400 1000]);
    set(fig, 'PaperUnits', 'inches', 'PaperSize', [14 10], ...
        'PaperPosition', [0 0 14 10]);
    for k = 1:npar
        subplot(4, 2, k);
        hold on;
        nm = bnames{k};
        % posterior density
        pd = [];
        if isfield(res.oo_.posterior_density, 'parameters') && isfield(res.oo_.posterior_density.parameters, nm)
            pd = res.oo_.posterior_density.parameters.(nm);
        elseif isfield(res.oo_.posterior_density, 'shocks_std') && isfield(res.oo_.posterior_density.shocks_std, nm)
            pd = res.oo_.posterior_density.shocks_std.(nm);
        end
        xlo = []; xhi = [];
        if ~isempty(pd)
            pd = pd(all(isfinite(pd), 2), :);
            [x1, i1] = sort(pd(:,1));
            f1 = pd(i1,2);
            f1max = max(f1);
            if f1max > 0, f1 = f1 / f1max; end
            keep1 = f1 >= 0.005;
            if any(keep1)
                h = plot(x1(keep1), f1(keep1), '-', 'color', col_post, ...
                         'linewidth', 2.0);
            else
                h = plot(x1, f1, '-', 'color', col_post, 'linewidth', 2.0);
            end
            xlo = min(x1(keep1)); xhi = max(x1(keep1));
        end
        % prior density (normalized na max=1 pro srovnani tvaru)
        try
            [x2, f2] = draw_prior_density(k, res.bayestopt_);
            f2 = f2(:)'; x2 = x2(:)';
            f2max = max(f2);
            if f2max > 0, f2 = f2 / f2max; end
            keep2 = f2 >= 0.005;
            if any(keep2)
                hp = plot(x2(keep2), f2(keep2), '--', 'color', col_prior, ...
                          'linewidth', 1.6);
                h = [hp h]; %#ok<AGROW>
                xlo = min([xlo x2(keep2)]); xhi = max([xhi x2(keep2)]);
            end
        catch
        end
        % posterior mean
        if isfield(pm, 'parameters') && isfield(pm.parameters, nm)
            mv = pm.parameters.(nm);
        elseif isfield(pm, 'shocks_std') && isfield(pm.shocks_std, nm)
            mv = pm.shocks_std.(nm);
        else
            mv = NaN;
        end
        if isfinite(mv)
            hm = plot([mv mv], [0 1.06], ':', 'color', col_mean, 'linewidth', 1.4);
            h = [h hm]; %#ok<AGROW>
        end
        if ~isempty(xlo) && isfinite(xlo) && ~isempty(xhi) && isfinite(xhi) && xhi > xlo
            pad = 0.06 * (xhi - xlo);
            xlim([xlo-pad, xhi+pad]);
        end
        ylim([0 1.08]);
        title(dispnames{k}, 'interpreter', 'none', 'fontweight', 'bold');
        grid on;
        set(gca, 'box', 'on', 'layer', 'top');
        if k == 1 && numel(h) >= 2
            legend(h, {'Prior', 'Posterior', 'Posterior mean'}, ...
                   'location', 'northeast');
            legend('boxoff');
        end
        if mod(k-1, 2) == 0
            ylabel('Normalized density');
        end
        if k > npar - 2
            xlabel('Parameter value');
        end
        hold off;
    end
    print(fig, fullfile(fig_dir, 'prior_posterior'), '-dpdf');
    print(fig, fullfile(fig_dir, 'prior_posterior'), '-dpng', '-r200');
    close(fig);
end

% --- Trace plots ---
fig_trace = figure('visible', 'off', 'position', [100 100 1400 1000]);
set(fig_trace, 'PaperUnits', 'inches', 'PaperSize', [14 10], ...
    'PaperPosition', [0 0 14 10]);
nchain = size(kept{1}, 1);
for p = 1:npar
    subplot(4, 2, p);
    hold on;
    y_all = [];
    for b = 1:nblck
        y = kept{b}(:,p);
        y_all = [y_all; y]; %#ok<AGROW>
        if b == 1
            col = col_ch1;
        else
            col = col_ch2;
        end
        plot(1:numel(y), y, '-', 'color', col, 'linewidth', 0.45);
    end
    ys = sort(y_all);
    nn = numel(ys);
    ylo = ys(max(1, round(0.005*nn)));
    yhi = ys(min(nn, round(0.995*nn)));
    if yhi > ylo
        yp = 0.08*(yhi-ylo);
        ylim([ylo-yp, yhi+yp]);
    end
    nm = bnames{p};
    if isfield(pm, 'parameters') && isfield(pm.parameters, nm)
        mv = pm.parameters.(nm);
    elseif isfield(pm, 'shocks_std') && isfield(pm.shocks_std, nm)
        mv = pm.shocks_std.(nm);
    else
        mv = NaN;
    end
    if isfinite(mv)
        plot([0 nchain], [mv mv], '--', 'color', col_mean, 'linewidth', 1.2);
    end
    xlim([0 nchain]);
    title(dispnames{p}, 'interpreter', 'none', 'fontweight', 'bold');
    grid on;
    set(gca, 'box', 'on', 'layer', 'top');
    if mod(p-1, 2) == 0
        ylabel('Parameter value');
    end
    if p > npar - 2
        xlabel('MCMC draw (after burn-in)');
    end
    hold off;
end
% Spolecna legenda mimo mrizku panelu (vyhrazeny horni pas)
ax_all = findall(fig_trace, 'type', 'axes');
for a = 1:numel(ax_all)
    pos = get(ax_all(a), 'Position');
    set(ax_all(a), 'Position', [pos(1), pos(2)*0.94 + 0.015, pos(3), pos(4)*0.94]);
end
ax_leg = axes('Position', [0 0.955 1 0.035], 'Visible', 'off');
hold(ax_leg, 'on');
plot(ax_leg, [0.30 0.34], [0.5 0.5], '-', 'color', col_ch1, 'linewidth', 1.5);
plot(ax_leg, [0.44 0.48], [0.5 0.5], '-', 'color', col_ch2, 'linewidth', 1.5);
plot(ax_leg, [0.58 0.62], [0.5 0.5], '--', 'color', col_mean, 'linewidth', 1.2);
text(ax_leg, 0.345, 0.5, 'Chain 1', 'VerticalAlignment', 'middle', 'FontSize', 9);
text(ax_leg, 0.485, 0.5, 'Chain 2', 'VerticalAlignment', 'middle', 'FontSize', 9);
text(ax_leg, 0.625, 0.5, 'Posterior mean', 'VerticalAlignment', 'middle', 'FontSize', 9);
xlim(ax_leg, [0 1]); ylim(ax_leg, [0 1]);
hold(ax_leg, 'off');
print(fig_trace, fullfile(fig_dir, 'trace_plots'), '-dpdf');
print(fig_trace, fullfile(fig_dir, 'trace_plots'), '-dpng', '-r200');
close(fig_trace);

% --- Control plots (running posterior mean) ---
fig_ctrl = figure('visible', 'off', 'position', [100 100 1400 1000]);
set(fig_ctrl, 'PaperUnits', 'inches', 'PaperSize', [14 10], ...
    'PaperPosition', [0 0 14 10]);
for p = 1:npar
    subplot(4, 2, p);
    hold on;
    cm_all = [];
    for b = 1:nblck
        y = kept{b}(:,p);
        cm = cumsum(y) ./ (1:numel(y))';
        cm_all = [cm_all; cm]; %#ok<AGROW>
        if b == 1
            col = col_ch1;
        else
            col = col_ch2;
        end
        plot(1:numel(cm), cm, '-', 'color', col, 'linewidth', 1.5);
    end
    nm = bnames{p};
    if isfield(pm, 'parameters') && isfield(pm.parameters, nm)
        mv = pm.parameters.(nm);
    elseif isfield(pm, 'shocks_std') && isfield(pm.shocks_std, nm)
        mv = pm.shocks_std.(nm);
    else
        mv = NaN;
    end
    if isfinite(mv)
        plot([0 nchain], [mv mv], '--', 'color', col_mean, 'linewidth', 1.2);
    end
    ylo = min(cm_all); yhi = max(cm_all);
    if isfinite(mv)
        ylo = min([ylo mv]); yhi = max([yhi mv]);
    end
    if yhi > ylo
        yp = 0.08*(yhi-ylo);
        ylim([ylo-yp, yhi+yp]);
    end
    xlim([0 nchain]);
    title(dispnames{p}, 'interpreter', 'none', 'fontweight', 'bold');
    grid on;
    set(gca, 'box', 'on', 'layer', 'top');
    if mod(p-1, 2) == 0
        ylabel('Running mean');
    end
    if p > npar - 2
        xlabel('MCMC draw (after burn-in)');
    end
    hold off;
end
% Spolecna legenda mimo mrizku panelu (vyhrazeny horni pas)
ax_all = findall(fig_ctrl, 'type', 'axes');
for a = 1:numel(ax_all)
    pos = get(ax_all(a), 'Position');
    set(ax_all(a), 'Position', [pos(1), pos(2)*0.94 + 0.015, pos(3), pos(4)*0.94]);
end
ax_leg = axes('Position', [0 0.955 1 0.035], 'Visible', 'off');
hold(ax_leg, 'on');
plot(ax_leg, [0.30 0.34], [0.5 0.5], '-', 'color', col_ch1, 'linewidth', 1.5);
plot(ax_leg, [0.44 0.48], [0.5 0.5], '-', 'color', col_ch2, 'linewidth', 1.5);
plot(ax_leg, [0.58 0.62], [0.5 0.5], '--', 'color', col_mean, 'linewidth', 1.2);
text(ax_leg, 0.345, 0.5, 'Chain 1', 'VerticalAlignment', 'middle', 'FontSize', 9);
text(ax_leg, 0.485, 0.5, 'Chain 2', 'VerticalAlignment', 'middle', 'FontSize', 9);
text(ax_leg, 0.625, 0.5, 'Posterior mean', 'VerticalAlignment', 'middle', 'FontSize', 9);
xlim(ax_leg, [0 1]); ylim(ax_leg, [0 1]);
hold(ax_leg, 'off');
print(fig_ctrl, fullfile(fig_dir, 'control_plots'), '-dpdf');
print(fig_ctrl, fullfile(fig_dir, 'control_plots'), '-dpng', '-r200');
close(fig_ctrl);

fprintf('Hotovo: analyze_m5.m (geweke_diagnostics.csv, mcmc_convergence.csv, m5_convergence_check.txt, figures/)\n');
fprintf('OVERALL: %s\n', overall_str);
