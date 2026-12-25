function [Q, J, CV, nev] = local_refine(cs, cfg, fis, lvl, Q, method, th, z)
%LOCAL_REFINE  Deterministic best-improvement local search on a discrete
%   capacitor plan (Section 3.6.2, utopia probe). Neighbourhood of a plan:
%     - one bank moved one step up or down the size set S (0 adds or removes a bank)
%     - one installed bank moved, with its rating, to an empty candidate bus
%   Each sweep evaluates every neighbour and moves to the best one under the
%   feasibility rules (is_better). Stops when no neighbour improves the plan.
%   The result is a local optimum: it can only improve the starting plan.
if nargin < 7, th = []; end
if nargin < 8, z = cfg.z_main; end
S = cfg.S(:); Q = Q(:); M = numel(Q); nev = 0;
[J, CV] = fitness(cs, cfg, fis, lvl, Q, th, method, z); nev = nev + 1;
improved = true;
while improved
    improved = false; bestJ = J; bestCV = CV; bestQ = Q;
    cands = {};
    for k = 1:M                                   % size steps
        [~, ix] = min(abs(S - Q(k)));
        if ix < numel(S), q = Q; q(k) = S(ix+1); cands{end+1} = q; end %#ok<AGROW>
        if ix > 1,        q = Q; q(k) = S(ix-1); cands{end+1} = q; end %#ok<AGROW>
    end
    on = find(Q > 0); off = find(Q == 0);          % relocations
    for i = on', for j = off', q = Q; q(j) = Q(i); q(i) = 0; cands{end+1} = q; end, end %#ok<AGROW>
    for c = 1:numel(cands)
        [Jc, CVc] = fitness(cs, cfg, fis, lvl, cands{c}, th, method, z); nev = nev + 1;
        if is_better(Jc, CVc, bestJ, bestCV, cfg), bestJ = Jc; bestCV = CVc; bestQ = cands{c}; improved = true; end
    end
    J = bestJ; CV = bestCV; Q = bestQ;
end
end
