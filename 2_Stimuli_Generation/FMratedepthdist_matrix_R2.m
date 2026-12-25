%% Fig 2C: Trill FM rate/depth distribution + 95% CI ellipse of real calls
%  (modified from FMratedepthdist_matrix.m; ellipse drawn with scatter_ci)
%
%  The axes are logarithmic, so everything (points, grid, ellipse) is plotted
%  in log10 space and the tick labels are written back in Hz.
%  scatter_ci computes the ellipse in the coordinates it is given, so giving
%  it log10 data is what makes the ellipse a proper 95% CI in log space
%  (chi2_2 = 5.991; scatter_ci uses chisquare_val = 2.4477 = sqrt(5.991)).

clear; close all
load TrillList20240829.mat

%% ---------- settings ----------
drawAllCallsCI = true;    % 95% CI ellipse of all 309 calls
drawYoungCI    = false;   % optional: young-adult only (229 calls)
ciColor        = [0 0 0];
youngColor     = [0.6 0.2 0.2];

%% ---------- data in log10 space ----------
x  = log10(FMrate(:));
y  = log10(FMdepth(:));
isYoung = contains(string(group2), 'Young');   % if group2 exists in the .mat

%% ---------- figure ----------
figure('Position', [100 100 320 300]);
hold on

% real calls
scatter(x, y, 15, 'MarkerEdgeColor', [0.7 0.7 0.7], 'Marker', '+', 'HandleVisibility', 'off')

% 95% CI ellipses
if drawAllCallsCI
    scatter_ci([x y], ciColor, '-', '95% CI, all calls (n = 309)');
end
if drawYoungCI && exist('isYoung', 'var')
    scatter_ci([x(isYoung) y(isYoung)], youngColor, '--', '95% CI, young adult (n = 229)');
end

% stimulus grid (5 FM rates x 4 FM depths)
rates  = [16 22.5 32 45 64];
depths = [125 250 500 1000];
for d = depths
    plot(log10(rates), repmat(log10(d), size(rates)), '.-', ...
        'MarkerSize', 10, 'Color', [0 0 1], 'HandleVisibility', 'off');
end
for r = rates
    plot(repmat(log10(r), size(depths)), log10(depths), '.-', ...
        'MarkerSize', 10, 'Color', [0 0 1], 'HandleVisibility', 'off');
end

% model call
plot(log10(25.92), log10(200), '.', 'MarkerSize', 20, 'Color', [0 0 0], 'HandleVisibility', 'off')
text(log10(27), log10(200), 'Model Call', 'HandleVisibility', 'off');

%% ---------- axes ----------
set(gca, 'XScale', 'linear', 'YScale', 'linear')   % already log10 values
xlim(log10([14 70]))
ylim(log10([100 1250]))
xticks(log10(rates));  xticklabels({'16','22.5','32','45','64'})
yticks(log10(depths)); yticklabels({'125','250','500','1000'})
set(gca, 'XMinorTick', 'off', 'YMinorTick', 'off')
xlabel('FM Rate (Hz)')
ylabel('FM Depth (Hz)')
title('Trill FM rate/depth distribution')
box off
legend('Location', 'northeast')
