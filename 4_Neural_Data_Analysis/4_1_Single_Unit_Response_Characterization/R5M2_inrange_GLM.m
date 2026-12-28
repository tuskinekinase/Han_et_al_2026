%% ============================================================
%  R5-M2  in-range vs out-of-range, per-unit GLM
%  Same pipeline as Fig 4-6 (glmfit 'normal', Norm susFR, 195 units)
%  ------------------------------------------------------------
%  y  : Norm susFR, 40 conditions = [20 flat ; 20 trill]
%       within each block:  rows 1-4   = 16 Hz
%                           5-8   = 22.5 Hz
%                           9-12  = 32 Hz
%                          13-16  = 45 Hz
%                          17-20  = 64 Hz
%       within each group of 4: 125, 250, 500, 1000 Hz
%  X  : x_mat (40 x 3) = [contour, log FM rate, log FM depth]  + inrange
%  in-range cells (95% ellipse of all 309 Trill calls, log10 space):
%       (22.5,250) (32,125) (32,250) (45,125) (45,250)
%       -> rows 6, 9, 10, 13, 14 in each block
% ============================================================

clear; close all
addpath('C:\Users\emily\Documents\MATLAB\synapse');
addpath('C:\Users\emily\Documents\MATLAB\synapse\GLMfit');

load Data_vocTrill_data.mat
load GLM_x_matrix.mat

nUnit = size(flatdepth.mean_sus, 1);

%% ---- 0. sanity checks on the design matrix ----
fprintf('x_mat size: %d x %d\n', size(x_mat,1), size(x_mat,2));
fprintf('col1 (contour) unique: %s\n', mat2str(unique(x_mat(:,1))'));
fprintf('col2 (rate)    unique: %s\n', mat2str(unique(x_mat(:,2))',4));
fprintf('col3 (depth)   unique: %s\n', mat2str(unique(x_mat(:,3))',4));
assert(size(x_mat,1)==40, 'x_mat should be 40 rows');
assert(all(x_mat(1:20,1)==0) && all(x_mat(21:40,1)==1), 'contour block order mismatch');
for b = 1:5
    assert(numel(unique(x_mat((b-1)*4+(1:4),2)))==1, 'rate not constant inside a 4-row block');
    assert(numel(unique(x_mat((b-1)*4+(1:4),3)))==4, 'depth not cycling inside a 4-row block');
end

%% ---- 1. in-range indicator ----
inCell = false(20,1);
inCell([6 9 10 13 14]) = true;      % (22.5,250) (32,125) (32,250) (45,125) (45,250)
inrange = [inCell; inCell];         % same cells in the flat and the trill block
fprintf('in-range rows: %s\n', mat2str(find(inrange)'));
X = [x_mat, inrange];

%% ---- 2. normalization, exactly as in the Fig 4-6 pipeline ----
NormFlat  = zeros(nUnit,20);
NormTrill = zeros(nUnit,20);
for i = 1:nUnit
    m = flatdepth.mean_sus(i,:);
    if max(m) > 0, NormFlat(i,:)  = m / max(m); end
    m = trilldepth.mean_sus(i,:);
    if max(m) > 0, NormTrill(i,:) = m / max(m); end
end

okind  = max(trilldepth.mean_spont,[],2) > 5 | max(trilldepth.mean_on,[],2) >= 6;
oklist = find(okind);
fprintf('selected units: %d\n', numel(oklist));

Y = [NormFlat(oklist,:)'; NormTrill(oklist,:)'];   % 40 x n
n = numel(oklist);

%% ---- 3. main per-unit GLM ----
coef = nan(n,5); pval = nan(n,5);
for k = 1:n
    [b,~,st] = glmfit(X, Y(:,k), 'normal');
    coef(k,:) = b'; pval(k,:) = st.p';
end
fprintf('units with NaN coefficients: %d\n', sum(any(isnan(coef),2)));

bIn = coef(:,5);  pIn = pval(:,5);
fprintf('\n--- in-range coefficient (all %d units) ---\n', n);
fprintf('median = %.4f, IQR = [%.4f %.4f], mean = %.4f\n', ...
    median(bIn), quantile(bIn,0.25), quantile(bIn,0.75), mean(bIn));
fprintf('beta_in > 0: %d / %d (%.1f%%)\n', sum(bIn>0), n, 100*mean(bIn>0));
fprintf('units with p_in < 0.05: %d (%.1f%%)\n', sum(pIn<0.05), 100*mean(pIn<0.05));
[pw,~,sw] = signrank(bIn);
fprintf('Wilcoxon signed-rank (two-sided): p = %.4g, zero diffs excluded = %d\n', pw, sum(bIn==0));

%% ---- 4. permutation: shuffle which 5 of the 20 cells are "in range" ----
nPerm = 2000;
rng(20261225);
obsMean = mean(bIn);
nullMean = nan(nPerm,1);
for ip = 1:nPerm
    ic = false(20,1); ic(randperm(20,5)) = true;
    Xp = [ones(40,1), x_mat, [ic; ic]];   % intercept + contour + rate + depth + inrange
    B  = Xp \ Y;                      % OLS == glmfit 'normal', fast
    nullMean(ip) = mean(B(5,:));
end
pPerm = mean(abs(nullMean) >= abs(obsMean));
fprintf('\npermutation (%d): observed mean beta = %.4f, null 95%% range [%.4f %.4f], p = %.4g\n', ...
    nPerm, obsMean, quantile(nullMean,0.025), quantile(nullMean,0.975), pPerm);

%% ---- 5. descriptive: per-unit mean in vs out ----
d = mean(Y(inrange,:),1) - mean(Y(~inrange,:),1);
[pd,~] = signrank(d);
fprintf('\nmean(Norm susFR) in-range minus out-of-range: median = %.4f, IQR = [%.4f %.4f], Wilcoxon p = %.4g\n', ...
    median(d), quantile(d,0.25), quantile(d,0.75), pd);

%% ---- 6. argmax location (ceiling check) ----
[~, am] = max(Y,[],1);
fprintf('argmax falls on an in-range cell: %d / %d (%.1f%%), expected by chance 25%%\n', ...
    sum(inrange(am)), n, 100*mean(inrange(am)));

%% ---- 7. robustness ----
fprintf('\n--- robustness ---\n');

% 7a. drop the boundary cell (22.5, 250) -> 4 in-range cells
ic4 = false(20,1); ic4([9 10 13 14]) = true;
X4 = [x_mat, [ic4; ic4]];
b4 = nan(n,1);
for k = 1:n, bb = glmfit(X4, Y(:,k), 'normal'); b4(k) = bb(end); end
report('drop (22.5,250), 4 cells', b4);

% 7b. rate and depth as categorical factors (guards against mid-rate tuning)
Rl = repelem((1:5)',4);  Dl = repmat((1:4)',5,1);
Rf = [Rl;Rl];            Df = [Dl;Dl];
DR = dummyvar(Rf);  DD = dummyvar(Df);
Xfac = [x_mat(:,1), DR(:,2:end), DD(:,2:end), inrange];
bfac = nan(n,1);
for k = 1:n, bb = glmfit(Xfac, Y(:,k), 'normal'); bfac(k) = bb(end); end
report('rate x depth as factors', bfac);

% 7c. raw susFR (no normalization)
Yraw = [flatdepth.mean_sus(oklist,:)'; trilldepth.mean_sus(oklist,:)'];
braw = nan(n,1);
for k = 1:n, bb = glmfit(X, Yraw(:,k), 'normal'); braw(k) = bb(end); end
report('raw susFR (spikes/s)', braw);

% 7d. one normalization over all 40 conditions
Yall = [flatdepth.mean_sus(oklist,:), trilldepth.mean_sus(oklist,:)];
mx = max(Yall,[],2); mx(mx==0) = 1;
Yone = (Yall ./ mx)';
bone = nan(n,1);
for k = 1:n, bb = glmfit(X, Yone(:,k), 'normal'); bone(k) = bb(end); end
report('single max over 40 conditions', bone);

% 7e. by unit type and BF group
load Data_FRA_data.mat
inh = list_inhib(oklist);  bf = best_tone(oklist);
report('excited only',   bIn(inh==0));
report('inhibited only', bIn(inh==1));
report('BF <= 5 kHz',    bIn(bf<=5000));
report('BF 5-10 kHz',    bIn(bf>5000 & bf<=10000));
report('BF > 10 kHz',    bIn(bf>10000));

% 7f. flat and trill contours analysed separately (20 conditions each)
%     NOTE: glmfit adds the intercept by itself (a 4-column X returns 5 b's),
%     so do NOT prepend a column of ones here.
XF = [x_mat(1:20,2:3),  inrange(1:20)];
XT = [x_mat(21:40,2:3), inrange(21:40)];
bF = nan(n,1); bT = nan(n,1);
for k = 1:n
    bb = glmfit(XF, Y(1:20,k),  'normal'); bF(k) = bb(end);
    bb = glmfit(XT, Y(21:40,k), 'normal'); bT(k) = bb(end);
end
report('flat contour only',  bF);
report('trill contour only', bT);

% 7g. continuous naturalness: -log10(Mahalanobis D2), all 309 calls
%     (same 20-cell order as the rows of the stimulus grid)
d2 = [24.42 17.15 19.00 29.97 ...
      10.36  5.53  9.82 23.23 ...
       2.89  0.58  7.39 23.32 ...
       2.50  2.63 11.88 30.25 ...
       9.16 11.81 23.58 44.47]';
nat = [-log10(d2); -log10(d2)];
Xc  = [x_mat, nat];
bc  = nan(n,1);
for k = 1:n, bb = glmfit(Xc, Y(:,k), 'normal'); bc(k) = bb(end); end
report('continuous naturalness (-log10 D2)', bc);

%% ---- 8. save ----
T = table(oklist(:), bIn, pIn, d(:), 'VariableNames', {'unit','coef_inrange','p_inrange','diff_in_minus_out'});
writetable(T, 'R5M2_inrange_perunit.csv');
fprintf('\nsaved R5M2_inrange_perunit.csv\n');

%% ---- local helpers ----
function report(name, b)
    b = b(~isnan(b));
    [p,~] = signrank(b);
    fprintf('%-34s median=%8.4f  IQR=[%8.4f %8.4f]  >0: %5.1f%%  Wilcoxon p=%.4g  (n=%d)\n', ...
        name, median(b), quantile(b,0.25), quantile(b,0.75), 100*mean(b>0), p, numel(b));
end
