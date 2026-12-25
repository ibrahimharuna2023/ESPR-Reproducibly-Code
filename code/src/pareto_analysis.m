function pareto_analysis(R, cfg)
%PARETO_ANALYSIS  Loss against installed compensation of the final plans at
%   nominal load (Section 3.11.2). For each network:
%   - the pooled non-dominated front of all compliant plans of all methods,
%     and how many of each method's plans lie on it;
%   - the hypervolume of each method's compliant plans for two reference
%     points (worst plan plus a margin, and budget with base-case loss);
%   - per seed, whether the FPSO plan dominates the PSO plan, is dominated
%     by it, is identical, or neither (a trade-off).
%   These are descriptive set measures; no significance test is applied.
od = cfg.results_dir; seeds = cfg.seeds;
methods = {'FPSO','PSO','PSOHS'};
if isfield(R.net(1).stage1, 'FPSO_joint'), methods{end+1} = 'FPSO_joint'; end
srows = {}; frows = {}; prow = {};
for n = 1:numel(R.net)
    cs = R.net(n).cs; nm = cs.net.name;
    X = []; Mi = []; Sd = [];
    for mi = 1:numel(methods)
        F = R.net(n).fixed.(methods{mi})(seeds, cfg.nominal_idx);
        ok = [F.compliant];
        X = [X; [[F(ok).Qtot_kvar]' [F(ok).Ploss_kW]']]; Mi = [Mi; mi*ones(sum(ok),1)]; Sd = [Sd; seeds(ok)']; %#ok<AGROW>
    end
    nd = nondom(X);
    for i = find(nd)', frows(end+1,:) = {nm, R.net(n).stage1.(methods{Mi(i)})(seeds(1)).method, Sd(i), X(i,1), X(i,2)}; end %#ok<AGROW>
    ref1 = [max(X(:,1)) + 50, max(X(:,2)) + 1];
    ref2 = [cs.Q_budget, cs.base(cfg.nominal_idx).pf.Ploss_kW];
    for mi = 1:numel(methods)
        P = X(Mi == mi, :);
        srows(end+1,:) = {nm, R.net(n).stage1.(methods{mi})(seeds(1)).method, size(P,1), sum(nd & Mi == mi), hv2(P, ref1), hv2(P, ref2)}; %#ok<AGROW>
    end
    cnt = zeros(1,5);   % FPSO dominates, PSO dominates, identical, trade-off, not both compliant
    A = R.net(n).fixed.FPSO(seeds, cfg.nominal_idx); B = R.net(n).fixed.PSO(seeds, cfg.nominal_idx);
    for k = 1:numel(seeds)
        if ~(A(k).compliant && B(k).compliant), cnt(5) = cnt(5) + 1; continue; end
        p = [A(k).Qtot_kvar A(k).Ploss_kW]; q = [B(k).Qtot_kvar B(k).Ploss_kW];
        if all(abs(p - q) < 1e-9), cnt(3) = cnt(3) + 1;
        elseif all(p <= q) && any(p < q), cnt(1) = cnt(1) + 1;
        elseif all(q <= p) && any(q < p), cnt(2) = cnt(2) + 1;
        else, cnt(4) = cnt(4) + 1; end
    end
    prow(end+1,:) = [{nm}, num2cell(cnt)]; %#ok<AGROW>
end
write_csv(fullfile(od,'pareto_summary.csv'), {'network','method','compliant_plans','plans_on_pooled_front','hypervolume_ref_worst','hypervolume_ref_budget_baseloss'}, srows);
write_csv(fullfile(od,'pareto_front.csv'), {'network','method','seed','Q_installed_kvar','Ploss_kW'}, frows);
write_csv(fullfile(od,'pareto_per_seed_FPSO_vs_PSO.csv'), {'network','FPSO_dominates','PSO_dominates','identical','trade_off','not_both_compliant'}, prow);
end
function nd = nondom(X)
n = size(X,1); nd = true(n,1);
for i = 1:n
    nd(i) = ~any(all(X <= X(i,:), 2) & any(X < X(i,:), 2));
end
end
function h = hv2(P, ref)
P = unique(P, 'rows'); P = P(all(P < ref, 2), :);
if isempty(P), h = 0; return; end
P = P(nondom(P), :); P = sortrows(P, 1); h = 0; prev = ref(2);
for i = 1:size(P,1), h = h + (ref(1) - P(i,1)) * (prev - P(i,2)); prev = P(i,2); end
end
