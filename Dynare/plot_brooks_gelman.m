% plot_brooks_gelman.m
%
% Vlastni, citelnejsi Brooks-Gelman (1998) diagnostika z ulozenych MH drawu
% (bez noveho odhadu). Vystupy:
%   results/CZ/graphs/brooks_gelman_univariate_1.pdf/.png  (parametry 1-4)
%   results/CZ/graphs/brooks_gelman_univariate_2.pdf/.png  (parametry 5-8)
%   results/CZ/graphs/brooks_gelman_multivariate.pdf/.png
%
% Spusteni z korene repozitare:
%   octave --no-gui --eval "run('Dynare/plot_brooks_gelman.m')"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
out_dir = fullfile(root, 'results', 'CZ');
metro = fullfile(out_dir, 'metropolis');
graph_dir = fullfile(out_dir, 'graphs');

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
hist = load(fullfile(metro, 'CGG99_estimation_mh_history_0.mat'));
rec = hist.record;
npar = numel(res.bayestopt_.name);
if isfield(rec, 'Nblck'), nblck = rec.Nblck; else, nblck = size(rec.AcceptanceRatio, 2); end
if isfield(rec, 'MhDraws')
    NumberOfDraws = rec.MhDraws(1,1);
else
    NumberOfDraws = 20000;
end
mh_drop = res.options_.mh_drop;
Origin = 1000;
StepSize = ceil((NumberOfDraws - Origin) / 100);
xx = Origin:StepSize:NumberOfDraws;
NumberOfLines = numel(xx);
ALPHA = 0.2;

% Nazvy parametru jako v originalnich Dynare grafech (get_the_name)
bnames = cellfun(@strtrim, cellstr(res.bayestopt_.name), 'UniformOutput', false);
dispnames = bnames;
for k = 1:npar
    switch bnames{k}
        case 'demand_', dispnames{k} = 'SE_demand_';
        case 'inflation_', dispnames{k} = 'SE_inflation_';
        case 'interest_', dispnames{k} = 'SE_interest_';
    end
end

% --- Univariate UDIAG (stejna logika jako mcmc_diagnostics_core.m) ---
myinputs = struct();
myinputs.MetropolisFolder = metro;
myinputs.nblck = nblck;
myinputs.NumberOfMcFilesPerBlock = rec.LastFileNumber;
myinputs.Origin = Origin;
myinputs.StepSize = StepSize;
myinputs.mh_drop = mh_drop;
myinputs.NumberOfDraws = NumberOfDraws;
myinputs.NumberOfLines = NumberOfLines;
myinputs.time = 1:NumberOfDraws;
myinputs.M_ = res.M_;
fout = mcmc_diagnostics_core(myinputs, 1, npar, 0);
UDIAG = fout.UDIAG;
UDIAG(:,[2 4 6],:) = UDIAG(:,[2 4 6],:) / nblck;

% --- Multivariate MDIAG (stejna logika jako mcmc_diagnostics.m) ---
tmp = zeros(NumberOfDraws * nblck, 3);
for b = 1:nblck
    d = load(fullfile(metro, sprintf('CGG99_estimation_mh1_blck%d.mat', b)));
    nlog = size(d.logpo2, 1);
    tmp((b-1)*NumberOfDraws + (1:nlog), 1) = d.logpo2;
end
tmp(:,2) = kron(transpose(1:nblck), ones(NumberOfDraws,1));
tmp(:,3) = kron(ones(nblck,1), (1:NumberOfDraws)');
tmp = sortrows(tmp, 1);
MDIAG = zeros(NumberOfLines, 6);
ligne = 0;
for iter = Origin:StepSize:NumberOfDraws
    ligne = ligne + 1;
    linea = ceil(mh_drop * iter);
    n = iter - linea + 1;
    cinf = max(1, round(n * ALPHA / 2));
    csup = round(n * (1 - ALPHA / 2));
    CINF = max(1, round(nblck * n * ALPHA / 2));
    CSUP = round(nblck * n * (1 - ALPHA / 2));
    temp = tmp((tmp(:,3) >= linea) & (tmp(:,3) <= iter), 1:2);
    temp = sortrows(temp, 1);
    MDIAG(ligne,1) = temp(CSUP,1) - temp(CINF,1);
    moyenne = mean(temp(:,1));
    MDIAG(ligne,3) = sum((temp(:,1) - moyenne).^2) / (nblck*n - 1);
    MDIAG(ligne,5) = sum(abs(temp(:,1) - moyenne).^3) / (nblck*n - 1);
    for i = 1:nblck
        pmet = temp(temp(:,2) == i);
        pmet = sort(pmet);
        MDIAG(ligne,2) = MDIAG(ligne,2) + pmet(csup,1) - pmet(cinf,1);
        wm = mean(pmet);
        MDIAG(ligne,4) = MDIAG(ligne,4) + sum((pmet - wm).^2) / (n - 1);
        MDIAG(ligne,6) = MDIAG(ligne,6) + sum(abs(pmet - wm).^3) / (n - 1);
    end
end
MDIAG(:,[2 4 6]) = MDIAG(:,[2 4 6]) / nblck;

% --- Styl (stejne barvy a typy car jako v originalnim Dynare grafu) ---
set(0, 'defaultaxesfontname', 'DejaVu Sans');
set(0, 'defaulttextfontname', 'DejaVu Sans');
set(0, 'defaultaxesfontsize', 8);
set(0, 'defaulttextfontsize', 8);
col_pool = [0.00 0.00 1.00];   % modra plna (jako original '-b')
col_within = [1.00 0.00 0.00]; % cervena plna (jako original '-r')
crit_names = {'Interval', 'm2', 'm3'};

% --- Univariate: 2 soubory po 4 parametrech (4 radky x 3 sloupce) ---
for half = 1:2
    fig = figure('visible', 'off', 'position', [100 100 1400 1200]);
    set(fig, 'PaperUnits', 'inches', 'PaperSize', [14 12], ...
        'PaperPosition', [0 0 14 12]);
    p_start = (half-1)*4 + 1;
    p_end = min(half*4, npar);
    for k = p_start:p_end
        row = k - p_start + 1;
        for crit = 1:3
            subplot(4, 3, (row-1)*3 + crit);
            if crit == 1
                pool = UDIAG(:,1,k); within = UDIAG(:,2,k);
            elseif crit == 2
                pool = UDIAG(:,3,k); within = UDIAG(:,4,k);
            else
                pool = UDIAG(:,5,k); within = UDIAG(:,6,k);
            end
            h1 = plot(xx, pool, '-', 'color', col_pool, 'linewidth', 1.6);
            hold on;
            h2 = plot(xx, within, '-', 'color', col_within, 'linewidth', 1.6);
            grid on;
            set(gca, 'box', 'on', 'layer', 'top');
            title(sprintf('%s (%s)', dispnames{k}, crit_names{crit}), ...
                  'interpreter', 'none', 'fontweight', 'bold');
            xlim([xx(1) xx(end)]);
            hold off;
        end
    end
    % Spolecna legenda mimo mrizku panelu (nahore v rezervnim pasu)
    ax_leg = axes('Position', [0 0.955 1 0.04], 'Visible', 'off');
    hold(ax_leg, 'on');
    plot(ax_leg, [0.38 0.42], [0.5 0.5], '-', 'color', col_pool, 'linewidth', 1.6);
    plot(ax_leg, [0.55 0.59], [0.5 0.5], '-', 'color', col_within, 'linewidth', 1.6);
    text(ax_leg, 0.425, 0.5, 'Pooled', 'VerticalAlignment', 'middle', 'FontSize', 8);
    text(ax_leg, 0.595, 0.5, 'Within (mean)', 'VerticalAlignment', 'middle', 'FontSize', 8);
    xlim(ax_leg, [0 1]); ylim(ax_leg, [0 1]);
    set(ax_leg, 'Visible', 'off');
    hold(ax_leg, 'off');
    print(fig, fullfile(graph_dir, sprintf('brooks_gelman_univariate_%d', half)), '-dpdf');
    print(fig, fullfile(graph_dir, sprintf('brooks_gelman_univariate_%d', half)), '-dpng', '-r200');
    close(fig);
end

% --- Multivariate: 3 radky (Interval, m2, m3) ---
fig = figure('visible', 'off', 'position', [100 100 1200 1000]);
set(fig, 'PaperUnits', 'inches', 'PaperSize', [12 10], ...
    'PaperPosition', [0 0 12 10]);
for crit = 1:3
    subplot(3, 1, crit);
    if crit == 1
        pool = MDIAG(:,1); within = MDIAG(:,2);
    elseif crit == 2
        pool = MDIAG(:,3); within = MDIAG(:,4);
    else
        pool = MDIAG(:,5); within = MDIAG(:,6);
    end
    h1 = plot(xx, pool, '-', 'color', col_pool, 'linewidth', 1.6);
    hold on;
    h2 = plot(xx, within, '-', 'color', col_within, 'linewidth', 1.6);
    grid on;
    set(gca, 'box', 'on', 'layer', 'top');
    title(sprintf('Multivariate (%s)', crit_names{crit}), ...
          'interpreter', 'none', 'fontweight', 'bold');
    xlim([xx(1) xx(end)]);
    hold off;
end
ax_leg = axes('Position', [0 0.955 1 0.04], 'Visible', 'off');
hold(ax_leg, 'on');
plot(ax_leg, [0.38 0.42], [0.5 0.5], '-', 'color', col_pool, 'linewidth', 1.6);
plot(ax_leg, [0.55 0.59], [0.5 0.5], '-', 'color', col_within, 'linewidth', 1.6);
text(ax_leg, 0.425, 0.5, 'Pooled', 'VerticalAlignment', 'middle', 'FontSize', 8);
text(ax_leg, 0.595, 0.5, 'Within (mean)', 'VerticalAlignment', 'middle', 'FontSize', 8);
xlim(ax_leg, [0 1]); ylim(ax_leg, [0 1]);
set(ax_leg, 'Visible', 'off');
hold(ax_leg, 'off');
print(fig, fullfile(graph_dir, 'brooks_gelman_multivariate'), '-dpdf');
print(fig, fullfile(graph_dir, 'brooks_gelman_multivariate'), '-dpng', '-r200');
close(fig);

fprintf('Hotovo: brooks_gelman_univariate_1/2 a brooks_gelman_multivariate (PDF/PNG) v %s\n', graph_dir);
