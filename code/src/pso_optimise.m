function out = pso_optimise(cs, cfg, fis, method, seed, z)
%PSO_OPTIMISE  Stage 1 planning by standalone PSO or FPSO
%   (Algorithm 3.1, Sections 3.7.1 to 3.7.6).
%   method = 'PSO', 'FPSO' or 'PROBE'. z = rank exponent ('PSO' only).
%   Personal and global bests are updated with is_better, so the active
%   constraint-handling rule (cfg.constraint.mode) applies throughout.
if nargin < 6, z = cfg.z_main; end
rng(seed, 'twister');
p = cfg.pso; M = cs.M; N = p.Npop; lvl = cfg.nominal_idx;
if isfield(cs, 'opt_level') && ~isempty(cs.opt_level), lvl = cs.opt_level; end
useMF = (strcmp(method, 'FPSO') && strcmp(cfg.fis.tuning, 'joint')) || strcmp(method, 'CALIB');
if strcmp(method, 'CALIB'), M = 0; end
nmf = 9 * useMF;
D = 2*M + nmf;
iB = 1:M; iQ = M+(1:M); iM = 2*M+(1:nmf);
th0 = cfg.fis.peaks0(2:4); th0 = repmat(th0, 1, 3);     % uniform initial peaks
if strcmp(method, 'FPSO') && isfield(cs, 'th_fixed') && ~isempty(cs.th_fixed), th0 = cs.th_fixed; end   % calibrated FIS
% ---- initialisation (Section 3.7.4)
X = zeros(N, D); Vel = zeros(N, D);
X(:,iB) = double(rand(N, M) < 0.5);
X(:,iQ) = rand(N, M) * cfg.Qmax;
if useMF
    X(:,iM) = rand(N, nmf);
    for i = 1:N, X(i,iM) = mf_repair(X(i,iM), cfg.fis.delta); end
end
vmax = zeros(1, D); vmax(iB) = p.vmax_bin; vmax(iQ) = p.vmax_Q; vmax(iM) = p.vmax_mf;
fe = 0; nfail = 0;
J = zeros(N,1); CV = zeros(N,1); Ploss = zeros(N,1);
t0 = tic;
for i = 1:N
    [J(i), CV(i), ev] = evalp(X(i,:)); fe = fe + 1; Ploss(i) = ev.pf.Ploss_kW;
end
Pb = X; Jb = J; CVb = CV;
ig = 1; for i = 2:N, if is_better(Jb(i), CVb(i), Jb(ig), CVb(ig), cfg), ig = i; end, end
Jg = Jb(ig); CVg = CVb(ig); G = Pb(ig,:); Pg_loss = Ploss(ig);
hist.J = zeros(p.Tmax,1); hist.CV = zeros(p.Tmax,1); hist.Ploss = zeros(p.Tmax,1);
stall = 0;
for t = 1:p.Tmax
    w = p.wmax - (p.wmax - p.wmin) * t / p.Tmax;          % Equation 3.20
    r1 = rand(N, D); r2 = rand(N, D);
    Vel = w*Vel + p.c1*r1.*(Pb - X) + p.c2*r2.*(repmat(G, N, 1) - X);   % Equation 3.18
    Vel = max(min(Vel, repmat(vmax, N, 1)), -repmat(vmax, N, 1));
    % binary placement genes: sigmoid rule (Section 3.7.3)
    X(:,iB) = double(rand(N, M) < 1 ./ (1 + exp(-Vel(:,iB))));
    % continuous genes: Equation 3.19, then clip
    X(:,iQ) = min(max(X(:,iQ) + Vel(:,iQ), 0), cfg.Qmax);
    if useMF
        X(:,iM) = X(:,iM) + Vel(:,iM);
        for i = 1:N, X(i,iM) = mf_repair(X(i,iM), cfg.fis.delta); end
    end
    improved = false;
    for i = 1:N
        [J(i), CV(i), ev] = evalp(X(i,:)); fe = fe + 1; Ploss(i) = ev.pf.Ploss_kW;
        if is_better(J(i), CV(i), Jb(i), CVb(i), cfg), Jb(i) = J(i); CVb(i) = CV(i); Pb(i,:) = X(i,:); end
        if is_better(J(i), CV(i), Jg, CVg, cfg), Jg = J(i); CVg = CV(i); G = X(i,:); Pg_loss = Ploss(i); improved = true; end
    end
    hist.J(t) = Jg; hist.CV(t) = CVg; hist.Ploss(t) = Pg_loss;
    % stall guard (Section 3.7.5)
    if improved, stall = 0; else, stall = stall + 1; end
    if stall >= p.stall_iters
        nre = round(p.stall_frac * N);
        worst = rank_worst(Jb, CVb, cfg, nre);
        X(worst,iB) = double(rand(nre, M) < 0.5);
        X(worst,iQ) = rand(nre, M) * cfg.Qmax;
        if useMF
            X(worst,iM) = rand(nre, nmf);
            for i = worst', X(i,iM) = mf_repair(X(i,iM), cfg.fis.delta); end
        end
        Vel(worst,:) = 0; stall = 0;
    end
end
out.time = toc(t0);
out.method = method; out.seed = seed; out.z = z;
out.fe = fe; out.nfail = nfail;
out.Jbest = Jg; out.CVbest = CVg; out.hist = hist;
[Qc, th] = decode(G);
out.Qcand = Qc; out.th = th; out.cand = cs.cand;
[out.J_check, out.CV_check, out.ev, out.PQ] = fitness(cs, cfg, fis, lvl, Qc, th, method, z);

    function [Jx, CVx, ev] = evalp(x)
        [Qc_, th_] = decode(x);
        [Jx, CVx, ev] = fitness(cs, cfg, fis, lvl, Qc_, th_, method, z);
        if ~ev.converged, nfail = nfail + 1; end
    end
    function [Qc_, th_] = decode(x)
        Qc_ = round_to_S(x(iQ), cfg.S) .* x(iB)';
        if useMF, th_ = x(iM); else, th_ = th0; end
    end
end
