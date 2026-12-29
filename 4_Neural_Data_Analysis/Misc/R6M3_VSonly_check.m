%% R6M3_VSonly_check.m
% 回答 R6-3 第一句："Fig 3 看不到 pure temporal coding 的单元"
%
% 流程完全沿用 GLM_vocTrill_glmfit2025（同一个 y、同一个 x_mat、同一个 glmfit），
% 只是把每个单元在 Norm susFR 和 VS 上的 GLM p 值拿来做分类：
%   susFR significant?   VS significant?
% 看有没有 "VS 显著、Norm susFR 不显著" 的单元，以及各占多少。
%
% 显著性判据：FM rate 或 FM depth 任一 p < 0.05（GLM 系数列 3:4）。
% 另附一个把 contour 也算进去的版本（列 2:4），供参考。

clear all;

%% ---- 数据（与你原脚本一致） ----
addpath('C:\Users\emily\Documents\MATLAB\synapse');
load Data_vocTrill_data.mat
addpath('C:\Users\emily\Documents\MATLAB\synapse\GLMfit');
load GLM_x_matrix.mat

nUnit = numel(chan);

%% ---- 1. VS 预处理（与原脚本一致：Rayleigh<=3 且 spike 太少时置 0） ----
for i = 1:nUnit
    for j = 1:20
        if trilldepth.ray(i,j) <= 3 && trilldepth.mean_sus(i,j) <= 2
            trilldepth.vs(i,j) = 0;
        end
        if flatdepth.ray(i,j) <= 3 && flatdepth.mean_sus(i,j) <= 2
            flatdepth.vs(i,j) = 0;
        end
    end
end

%% ---- 2. Norm susFR（与原脚本一致：除以同一 contour block 内的最大值） ----
NormSusRateflat  = zeros(nUnit,20);
NormSusRatetrill = zeros(nUnit,20);
for i = 1:nUnit
    if max(flatdepth.mean_sus(i,:)) > 0
        NormSusRateflat(i,:) = flatdepth.mean_sus(i,:) ./ max(flatdepth.mean_sus(i,:));
    end
    if max(trilldepth.mean_sus(i,:)) > 0
        NormSusRatetrill(i,:) = trilldepth.mean_sus(i,:) ./ max(trilldepth.mean_sus(i,:));
    end
end

%% ---- 3. GLM（与原脚本一致） ----
% b 的 4 列：1 截距, 2 contour, 3 FM rate, 4 FM depth（glmfit 自动加截距）
p_rate = nan(nUnit,4);
p_vs   = nan(nUnit,4);
for i = 1:nUnit
    y = [NormSusRateflat(i,:)'; NormSusRatetrill(i,:)'];
    [~,~,st] = glmfit(x_mat, y, 'normal');
    p_rate(i,:) = st.p';

    y = [flatdepth.vs(i,:)'; trilldepth.vs(i,:)'];
    [~,~,st] = glmfit(x_mat, y, 'normal');
    p_vs(i,:) = st.p';
end

%% ---- 4. 195 个单元 ----
okind  = max(trilldepth.mean_spont') > 5 | max(trilldepth.mean_on') >= 6;
oklist = find(okind);
oklist = oklist(:);          % 强制成列向量，后面 table 才不会行列数不一致

%% ---- 5. 分类（判据 A：FM rate 或 FM depth 显著） ----
sig_rate = any(p_rate(:,3:4) < 0.05, 2);
sig_vs   = any(p_vs(:,3:4)   < 0.05, 2);

r = sig_rate(oklist);
v = sig_vs(oklist);

fprintf('\n===== Criterion A: p < 0.05 on FM rate or FM depth =====\n');
fprintf('susFR only : %3d  (%.1f%%)\n', sum( r & ~v), 100*mean( r & ~v));
fprintf('VS only    : %3d  (%.1f%%)\n', sum(~r &  v), 100*mean(~r &  v));
fprintf('both       : %3d  (%.1f%%)\n', sum( r &  v), 100*mean( r &  v));
fprintf('neither    : %3d  (%.1f%%)\n', sum(~r & ~v), 100*mean(~r & ~v));
fprintf('any VS significant : %d / %d\n', sum(v), numel(oklist));
fprintf('VS-only unit indices: %s\n', mat2str(oklist(~r & v)'));

%% ---- 6. 判据 B：把 contour 也算进去（列 2:4） ----
sig_rateB = any(p_rate(:,2:4) < 0.05, 2);
sig_vsB   = any(p_vs(:,2:4)   < 0.05, 2);
rB = sig_rateB(oklist);
vB = sig_vsB(oklist);

fprintf('\n===== Criterion B: p < 0.05 on contour, FM rate or FM depth =====\n');
fprintf('susFR only : %3d  (%.1f%%)\n', sum( rB & ~vB), 100*mean( rB & ~vB));
fprintf('VS only    : %3d  (%.1f%%)\n', sum(~rB &  vB), 100*mean(~rB &  vB));
fprintf('both       : %3d  (%.1f%%)\n', sum( rB &  vB), 100*mean( rB &  vB));
fprintf('neither    : %3d  (%.1f%%)\n', sum(~rB & ~vB), 100*mean(~rB & ~vB));

%% ---- 7. 落盘 ----
lab = repmat("neither", numel(oklist), 1);
lab( r & ~v) = "susFR only";
lab(~r &  v) = "VS only";
lab( r &  v) = "both";

T = table(oklist, r, v, lab, ...
          min(p_rate(oklist,3:4), [], 2), min(p_vs(oklist,3:4), [], 2), ...
          'VariableNames', {'unit','sig_susFR','sig_VS','category', ...
                            'min_p_susFR','min_p_VS'});
writetable(T, 'R6M3_VSonly_units.csv');
fprintf('\nsaved: R6M3_VSonly_units.csv\n');
