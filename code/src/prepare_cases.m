function cs = prepare_cases(spec, cfg)
%PREPARE_CASES  Data preparation, Section 3.4 Steps 1 to 8.
net = load_network(spec); casename = net.name;
L = numel(cfg.levels);
zeroQ = zeros(net.nb,1);
for l = 1:L
    pf = bfs_powerflow(net, cfg.levels(l), zeroQ, cfg);
    if ~pf.converged, error('prepare_cases:pf','Base case did not converge (%s, level %d).', casename, l); end
    nr = nr_crosscheck(net, cfg.levels(l), zeroQ);
    base(l).pf = pf;                                     %#ok<AGROW>
    base(l).Ploss0 = pf.Ploss;                           % Step 6 references
    base(l).dVd0   = sum((1 - pf.Vm).^2);
    base(l).nr_maxdV = max(abs(pf.Vm - nr.Vm));          % Step 4 cross-check
    base(l).nr_Ploss_kW = nr.Ploss_kW;
    base(l).Sslack0 = abs(pf.Pslack + 1j*pf.Qslack);
end
% Step 7: loss sensitivity factor at nominal load (Equation 3.3)
pfn = base(cfg.nominal_idx).pf;
nonslack = net.recv;                                  % one branch per non-slack bus
Vi = pfn.V(nonslack);
Qeff = imag(Vi .* conj(pfn.Ib));                      % reactive flow at receiving end
LSF = 2 * Qeff .* net.R ./ abs(Vi).^2;
[~, ord] = sort(LSF, 'descend');
M = round(cfg.cand_fraction * numel(nonslack));
cand = nonslack(ord(1:M));
% Benchmark mode: add the buses used by published plans (external numbers)
if isfield(cfg, 'benchmark') && cfg.benchmark.on && isfield(cfg.benchmark.extra_cand, casename)
    ext = cfg.benchmark.extra_cand.(casename);
    extra = arrayfun(@(b) find(net.ext_bus == b, 1), ext);
    cand = unique([cand(:); extra(:)], 'stable');
    M = numel(cand);
end
% capacitor budget as a function of network reactive demand (see config)
kb = net.baseMVA * 1000;
Qsub  = base(cfg.nominal_idx).pf.Qslack * kb;      % substation reactive demand, kVAr
Qload = sum(net.Q0) * kb;                           % total reactive load, kVAr
switch cfg.budget.basis
    case 'substation', Qbasis = Qsub;
    case 'load',       Qbasis = Qload;
    otherwise, error('prepare_cases:basis', 'Unknown budget basis %s', cfg.budget.basis);
end
if isfinite(cfg.budget.kvar), Qb = cfg.budget.kvar; else, Qb = cfg.budget.beta * Qbasis; end
cs.net = net; cs.base = base; cs.cand = cand(:); cs.M = M;
cs.LSF = LSF; cs.Q_budget = Qb; cs.Q_basis = Qbasis; cs.Q_sub = Qsub; cs.Q_load = Qload;
end
