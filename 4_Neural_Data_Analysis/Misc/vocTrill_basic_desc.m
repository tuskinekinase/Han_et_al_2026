%% R6M2_basic_desc.m
% 为 R6-2 第 (i) 条准备"基础响应刻画"段需要的几个描述量。
% 只用已有结构体（flatdepth / trilldepth）里的 mean_sus、mean_spont、ray，
% 不做任何统计检验，全部是描述性数字。
%
% 输出：
%   1) 峰值 susFR（40 条件内最大）分布，对照 spontFR
%   2) 至少一个条件通过 Rayleigh 判据 (R>3) 的 unit 数 / 通过条件数
%   3) 每个 unit 在 40 条件内 susFR 的 max/min 动态范围
% 另外打印 flatdepth 的字段名，看有没有 trial 级数据可算 split-half 可靠性。

clear all;

%% ---- 数据 ----
addpath('C:\Users\emily\Documents\MATLAB\synapse');
load Data_vocTrill_data.mat
addpath('C:\Users\emily\Documents\MATLAB\synapse\GLMfit');
load GLM_x_matrix.mat

nUnit = numel(chan);

okind  = max(trilldepth.mean_spont') > 5 | max(trilldepth.mean_on') >= 6;
oklist = find(okind);
oklist = oklist(:);
fprintf('selected units: %d\n', numel(oklist));

%% ---- 看有没有 trial 级字段 ----
fprintf('\nfields of flatdepth : %s\n', strjoin(fieldnames(flatdepth)', ', '));
fprintf('fields of trilldepth: %s\n', strjoin(fieldnames(trilldepth)', ', '));

%% ---- 1. 峰值 susFR 与 spontFR ----
SUS  = [flatdepth.mean_sus,  trilldepth.mean_sus];    % nUnit x 40
SPON = [flatdepth.mean_spont, trilldepth.mean_spont]; % nUnit x 40

peak  = max(SUS(oklist,:), [], 2);
spont = max(SPON(oklist,:), [], 2);

fprintf('\n--- 1. response magnitude (n = %d units) ---\n', numel(oklist));
fprintf('peak susFR (spikes/s): median %.1f, IQR [%.1f %.1f], range [%.1f %.1f]\n', ...
    median(peak), prctile(peak,25), prctile(peak,75), min(peak), max(peak));
fprintf('max spontFR (spikes/s): median %.1f, IQR [%.1f %.1f]\n', ...
    median(spont), prctile(spont,25), prctile(spont,75));
fprintf('peak / spont: median %.2f, IQR [%.2f %.2f]\n', ...
    median(peak./max(spont,eps)), prctile(peak./max(spont,eps),25), prctile(peak./max(spont,eps),75));

%% ---- 2. Rayleigh 判据 ----
RAY = [flatdepth.ray, trilldepth.ray];   % nUnit x 40
nPass = sum(RAY(oklist,:) > 3, 2);       % 每个 unit 过线的条件数

fprintf('\n--- 2. Rayleigh criterion (R > 3) ---\n');
fprintf('units with >=1 condition passing : %d / %d (%.1f%%)\n', ...
    sum(nPass>0), numel(oklist), 100*mean(nPass>0));
fprintf('conditions passing per unit: median %.1f, IQR [%.1f %.1f], max %d\n', ...
    median(nPass), prctile(nPass,25), prctile(nPass,75), max(nPass));
fprintf('of those, flat block median %.1f, trill block median %.1f\n', ...
    median(sum(flatdepth.ray(oklist,:)>3,2)), median(sum(trilldepth.ray(oklist,:)>3,2)));

%% ---- 3. 动态范围 ----
mn = min(SUS(oklist,:), [], 2);
mx = peak;
ok = mn > 0;
fprintf('\n--- 3. dynamic range (n = %d units with min > 0) ---\n', sum(ok));
fprintf('max/min susFR across 40 conditions: median %.2f, IQR [%.2f %.2f]\n', ...
    median(mx(ok)./mn(ok)), prctile(mx(ok)./mn(ok),25), prctile(mx(ok)./mn(ok),75));
fprintf('units with max/min >= 2 : %d / %d (%.1f%%)\n', ...
    sum(mx(ok)./mn(ok) >= 2), sum(ok), 100*mean(mx(ok)./mn(ok) >= 2));

%% ---- 落盘 ----
T = table(oklist, peak, spont, nPass, mx./max(mn,eps), ...
    'VariableNames', {'unit','peak_susFR','max_spont','n_rayleigh_pass','dyn_range'});
writetable(T, 'R6M2_basic_desc_units.csv');
fprintf('\nsaved: R6M2_basic_desc_units.csv\n');
