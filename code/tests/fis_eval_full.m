function PQ = fis_eval_full(fis, x, th)
%FIS_EVAL_FULL  Reference implementation evaluating all 125 rules, used only to test fis_eval. Mamdani inference (Section 3.6). x = [x1 x2 x3] in [0,1],
%   th = 9 interior peaks (three per input). Min AND, min implication,
%   max aggregation, centroid defuzzification (Equation 3.16).
x = min(max(x, 0), 1);
th = reshape(th, 3, 3);
m = zeros(5,3);
for c = 1:3
    m(:,c) = strong_partition(x(c), [0; th(:,c); 1]);
end
% firing strength of every rule, min over the three antecedents
F = min(min(repmat(m(:,1),[1 5 5]), repmat(m(:,2).',[5 1 5])), ...
        repmat(reshape(m(:,3),[1 1 5]),[5 5 1]));
agg = zeros(1, numel(fis.y));
for o = 1:5
    s = max(F(fis.mask{o}));
    if ~isempty(s) && s > 0
        agg = max(agg, min(s, fis.mu_out(o,:)));
    end
end
den = sum(agg);
if den <= 0, PQ = 0; else, PQ = sum(fis.y .* agg) / den; end
end
