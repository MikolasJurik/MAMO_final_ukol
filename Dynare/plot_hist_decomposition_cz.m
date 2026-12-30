function plot_hist_decomposition_cz()
% plot_hist_decomposition_cz.m
%
% Vykresli historickou sokkouvou dekompozici CR (M6) z CSV vystupu
% results/CZ/historical_decomposition/. Vystupy:
%   results/CZ/historical_decomposition/graphs/
%     hist_decomposition_outputgap.pdf/.png
%     hist_decomposition_inflationq.pdf/.png
%     hist_decomposition_combined.pdf/.png
%
% Spusteni z korene repozitare (Octave/MATLAB):
%   octave --no-gui --eval "addpath('Dynare'); plot_hist_decomposition_cz"
%   matlab -batch "addpath('Dynare'); plot_hist_decomposition_cz"

this_file = mfilename('fullpath');
if isempty(this_file)
    dynare_dir = fullfile(pwd, 'Dynare');
else
    dynare_dir = fileparts(this_file);
end
root = fileparts(dynare_dir);
out_dir = fullfile(root, 'results', 'CZ', 'historical_decomposition');
fig_dir = fullfile(out_dir, 'graphs');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

if exist('OCTAVE_VERSION', 'builtin')
    try, graphics_toolkit('gnuplot'); catch, end
    set(0, 'defaultfigurevisible', 'off');
end
set(0, 'defaultaxesfontname', 'DejaVu Sans');
set(0, 'defaulttextfontname', 'DejaVu Sans');
set(0, 'defaultaxesfontsize', 9);
set(0, 'defaulttextfontsize', 9);

vars = {'outputgap', 'inflationq'};
titles = {'Czech Republic: Historical Decomposition of Output Gap', ...
          'Czech Republic: Historical Decomposition of Inflation'};
ylabs = {'Output gap (% deviation from trend)', ...
         'Inflation (% p.a., annualized)'};
colors = struct();
colors.demand_ = [0.145 0.490 0.878];
colors.inflation_ = [0.957 0.447 0.188];
colors.interest_ = [0.106 0.620 0.467];
colors.initial_conditions = [0.66 0.66 0.66];
plot_order = {'demand_', 'inflation_', 'interest_', 'initial_conditions'};
legend_labels = {'Demand shock (demand_)', 'Supply shock (inflation_)', ...
                 'Monetary shock (interest_)', 'Initial conditions'};

% --- Jednotlive grafy pro kazdou promennou ---
for v = 1:2
    [dates, header, data] = read_wide(fullfile(out_dir, ...
        ['shock_decomposition_' vars{v} '.csv']));
    fig = figure('visible', 'off', 'position', [100 100 1200 520]);
    set(fig, 'PaperUnits', 'inches', 'PaperSize', [12 5.2], ...
        'PaperPosition', [0 0 12 5.2]);
    ax = axes('Position', [0.07 0.22 0.90 0.67]);
    h = draw_panel(ax, dates, header, data, plot_order, colors, ...
                   titles{v}, ylabs{v}, false);
    legend(ax, h, [legend_labels, {'Total (smoothed)'}], ...
           'location', 'southoutside', 'orientation', 'horizontal', ...
           'interpreter', 'none');
    legend('boxoff');
    print(fig, fullfile(fig_dir, ['hist_decomposition_' vars{v}]), '-dpdf');
    print(fig, fullfile(fig_dir, ['hist_decomposition_' vars{v}]), '-dpng', '-r200');
    close(fig);
end

% --- Spolecny dvoupanelovy graf ---
fig = figure('visible', 'off', 'position', [100 100 1200 900]);
set(fig, 'PaperUnits', 'inches', 'PaperSize', [12 9], ...
    'PaperPosition', [0 0 12 9]);
for v = 1:2
    [dates, header, data] = read_wide(fullfile(out_dir, ...
        ['shock_decomposition_' vars{v} '.csv']));
    ax = subplot(2, 1, v);
    set(ax, 'Position', [0.07, 0.58 - 0.44*(v-1), 0.90, 0.34]);
    h = draw_panel(ax, dates, header, data, plot_order, colors, ...
                   titles{v}, ylabs{v}, v == 2);
    if v == 2
        legend(ax, h, [legend_labels, {'Total (smoothed)'}], ...
               'location', 'southoutside', 'orientation', 'horizontal', ...
               'interpreter', 'none');
        legend('boxoff');
    end
end
print(fig, fullfile(fig_dir, 'hist_decomposition_combined'), '-dpdf');
print(fig, fullfile(fig_dir, 'hist_decomposition_combined'), '-dpng', '-r200');
close(fig);

fprintf('Hotovo: grafy v %s\n', fig_dir);
end

% -------------------------------------------------------------------------
function [dates, header, data] = read_wide(path)
fid = fopen(path, 'r');
if fid < 0, error('Nelze otevrit %s', path); end
hline = fgetl(fid);
header = strsplit(strtrim(hline), ',');
ncol = numel(header);
dates = {};
rows = [];
while ~feof(fid)
    line = fgetl(fid);
    if isempty(strtrim(line)), continue; end
    parts = strsplit(strtrim(line), ',');
    dates{end+1,1} = parts{1}; %#ok<AGROW>
    vals = zeros(1, ncol-1);
    for k = 2:ncol
        vals(k-1) = str2double(parts{k});
    end
    rows = [rows; vals]; %#ok<AGROW>
end
fclose(fid);
data = struct();
for k = 2:ncol
    nm = strtrim(header{k});
    nm = regexprep(nm, '[^A-Za-z0-9_]', '_');
    data.(nm) = rows(:,k-1);
end
header = header(2:end);
end

% -------------------------------------------------------------------------
function h = draw_panel(ax, dates, header, data, plot_order, colors, ...
                        ttl, ylab, do_xlabel)
axes(ax);
hold on;
n = numel(dates);
x = (1:n)';
bw = 0.42;
handler = [];
% Najdi sloupce a vykresli skladane sloupce (kladne a zaporne zvlast)
pos_base = zeros(n, 1);
neg_base = zeros(n, 1);
for j = 1:numel(plot_order)
    nm = plot_order{j};
    if ~isfield(data, nm)
        error('Chybi sloupec %s v CSV', nm);
    end
    y = data.(nm);
    pos = max(y, 0);
    neg = min(y, 0);
    col = colors.(nm);
    for t = 1:n
        if pos(t) > 0
            patch([x(t)-bw, x(t)+bw, x(t)+bw, x(t)-bw], ...
                  [pos_base(t), pos_base(t), pos_base(t)+pos(t), pos_base(t)+pos(t)], ...
                  col, 'EdgeColor', 'none');
        end
        if neg(t) < 0
            patch([x(t)-bw, x(t)+bw, x(t)+bw, x(t)-bw], ...
                  [neg_base(t)+neg(t), neg_base(t)+neg(t), neg_base(t), neg_base(t)], ...
                  col, 'EdgeColor', 'none');
        end
    end
    % Legendovy vzorek (tlusta cara v barve komponenty; gnuplot korektne
    % vykresli legendu z carovych, nikoli z patch objektu)
    hp = plot(NaN, NaN, '-', 'color', col, 'linewidth', 5);
    handler(end+1) = hp; %#ok<AGROW>
    pos_base = pos_base + pos;
    neg_base = neg_base + neg;
end
% Celkova (smoothed) rada
ht = plot(x, data.smoothed_total, '-', 'color', [0 0 0], 'linewidth', 1.7);
handler(end+1) = ht;
plot([x(1)-0.6, x(end)+0.6], [0 0], '-', 'color', [0.65 0.65 0.65], ...
     'linewidth', 0.7);
grid on;
set(ax, 'box', 'on', 'layer', 'top');
if nargin < 9, do_xlabel = true; end
% Osy x: roky (Q1)
tk = [];
tl = {};
for i = 1:n
    if ~isempty(regexp(dates{i}, 'Q1$', 'once'))
        yr = dates{i}(1:4);
        if mod(str2double(yr), 2) == 1 || strcmp(yr, '2012')
            tk(end+1) = i; %#ok<AGROW>
            tl{end+1} = yr; %#ok<AGROW>
        end
    end
end
if isempty(tk)
    tk = 1:6:n; tl = dates(tk);
end
set(ax, 'XTick', tk, 'XTickLabel', tl);
xlim([x(1)-0.6, x(end)+0.6]);
title(ttl, 'interpreter', 'none', 'fontweight', 'bold');
ylabel(ylab);
if do_xlabel
    xlabel('Year (Q1)');
end
h = handler;
hold off;
end
