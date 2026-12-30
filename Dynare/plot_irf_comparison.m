function plot_irf_comparison(csv_a, csv_b, out_base, label_a, label_b, ttl)
% plot_irf_comparison.m
%
% Vykresli srovnani IRF ze dvou CSV souboru ve formatu
% shock,variable,period,response do mrizky 3x3:
%   radky: monetarni (interest_), poptavkovy (demand_), nabidkovy (inflation_)
%   sloupce: outputgap, inflationq, interest
%
% Vystup: out_base.pdf a out_base.png.

f = read_irfs_csv_local(csv_a);
g = read_irfs_csv_local(csv_b);

if exist('OCTAVE_VERSION', 'builtin')
    warning('off', 'all');
    try, graphics_toolkit('gnuplot'); catch, end
    set(0, 'defaultfigurevisible', 'off');
end
set(0, 'defaultaxesfontname', 'DejaVu Sans');
set(0, 'defaulttextfontname', 'DejaVu Sans');
set(0, 'defaultaxesfontsize', 9);
set(0, 'defaulttextfontsize', 9);

shocks = {'interest_', 'demand_', 'inflation_'};
slabels = {'Monetary shock', 'Demand shock', 'Supply shock'};
vars = {'outputgap', 'inflationq', 'interest'};
vlabels = {'Output gap (p.p.)', 'Inflation (p.p. p.a.)', 'Interest rate (p.p. p.a.)'};
col_a = [0.000 0.447 0.741];
col_b = [0.850 0.325 0.098];

fig = figure('visible', 'off', 'position', [100 100 1300 950]);
set(fig, 'PaperUnits', 'inches', 'PaperSize', [13 9.5], ...
    'PaperPosition', [0 0 13 9.5]);
for r = 1:3
    for c = 1:3
        ax = subplot(3, 3, (r-1)*3 + c);
        hold on;
        y_a = get_series(f, shocks{r}, vars{c});
        y_b = get_series(g, shocks{r}, vars{c});
        if isempty(y_a) || isempty(y_b), continue; end
        h1 = plot(y_a, '-', 'color', col_a, 'linewidth', 1.6);
        h2 = plot(y_b, '--', 'color', col_b, 'linewidth', 1.6);
        plot([1 numel(y_a)], [0 0], '-', 'color', [0.7 0.7 0.7], 'linewidth', 0.6);
        grid on;
        set(ax, 'box', 'on', 'layer', 'top');
        if r == 1
            title(vlabels{c}, 'interpreter', 'none', 'fontweight', 'bold');
        end
        if c == 1
            ylabel(slabels{r}, 'interpreter', 'none');
        end
        if r == 3
            xlabel('Quarters after shock');
        end
        if r == 1 && c == 1
            legend([h1 h2], {label_a, label_b}, 'location', 'best', ...
                   'interpreter', 'none');
            legend('boxoff');
        end
        hold off;
    end
end
if ~isempty(ttl)
    axes('Position', [0 0.965 1 0.03], 'Visible', 'off');
    text(0.5, 0.5, ttl, 'HorizontalAlignment', 'center', ...
         'FontSize', 11, 'FontWeight', 'bold');
end
print(fig, out_base, '-dpdf');
print(fig, out_base, '-dpng', '-r200');
close(fig);
fprintf('Hotovo: %s.pdf/.png\n', out_base);
end

function r = read_irfs_csv_local(path)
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

function y = get_series(r, sh, vn)
sel = strcmp(r.shock, sh) & strcmp(r.variable, vn);
if ~any(sel)
    y = [];
    return;
end
p = r.period(sel);
[~, idx] = sort(p);
y = r.value(sel);
y = y(idx);
end
