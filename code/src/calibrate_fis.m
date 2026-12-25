function [th, rep] = calibrate_fis(cs, cfg, fis)
%CALIBRATE_FIS  Tune the FIS input membership peaks by PSO before planning
%   (Section 3.6.8). Sample plans are drawn at random on the candidate
%   buses at nominal load, their objective terms are computed by power
%   flow, and every pair in which one plan Pareto-dominates the other is
%   recorded. PSO tunes the nine interior peaks to maximise the share of
%   training pairs that the FIS orders strictly correctly. The result is
%   checked on held-out pairs and compared with the uniform partition.
rng(cfg.calib.seed, 'twister');
K = cfg.calib.K; M = cs.M; lvl = cfg.nominal_idx;
X = zeros(K, 3); F = zeros(K, 3);
for k = 1:K
    b = rand(M,1) < rand;                                  % varied number of banks
    q = round_to_S(rand(M,1) * cfg.Qmax, cfg.S) .* b;
    s = sum(q); lim = cs.Q_budget * (0.2 + 1.0*rand);      % spread total size around the budget
    if s > lim && s > 0, q = round_to_S(q * lim / s, cfg.S); end
    ev = eval_solution(cs, cfg, lvl, q);
    F(k,:) = [ev.F1 ev.F2 ev.F3]; X(k,:) = [ev.x1 ev.x2 ev.x3];
end
% dominance pairs
[A, Bm] = meshgrid(1:K, 1:K); A = A(:); Bm = Bm(:);
le = all(F(A,:) <= F(Bm,:), 2) & any(F(A,:) < F(Bm,:), 2);
pairs = [A(le) Bm(le)];
% split plans (not pairs) into training and held-out sets
idx = randperm(K); ntr = round(cfg.calib.train_frac * K);
tr = false(K,1); tr(idx(1:ntr)) = true;
C.X = X;
C.pairs_train = pairs(tr(pairs(:,1)) & tr(pairs(:,2)), :);
C.pairs_test  = pairs(~tr(pairs(:,1)) & ~tr(pairs(:,2)), :);
c2 = cs; c2.calib = C;
cc = cfg; cc.pso.Npop = cfg.calib.Npop; cc.pso.Tmax = cfg.calib.Tmax;
o = pso_optimise(c2, cc, fis, 'CALIB', cfg.calib.seed);
th = o.th;
th0 = repmat(cfg.fis.peaks0(2:4), 1, 3);
[~, a] = calib_score(C, fis, th0, 'train'); [~, b] = calib_score(C, fis, th0, 'test');
[~, c] = calib_score(C, fis, th,  'train'); [~, d] = calib_score(C, fis, th,  'test');
rep = struct('uniform_train', a.consistency, 'uniform_test', b.consistency, ...
             'tuned_train', c.consistency, 'tuned_test', d.consistency, ...
             'n_train_pairs', size(C.pairs_train,1), 'n_test_pairs', size(C.pairs_test,1), 'th', th, 'fe', o.fe);
% Model selection on held-out pairs: keep the tuned peaks only if they
% order the held-out pairs better than the uniform partition does.
rep.selected = 'tuned';
if d.consistency <= b.consistency
    th = th0; rep.selected = 'uniform'; rep.th = th0;
end
fprintf('  FIS calibration: dominance consistency uniform %.3f / %.3f, tuned %.3f / %.3f (train / held-out) -> %s selected\n', ...
    a.consistency, b.consistency, c.consistency, d.consistency, rep.selected);
end
