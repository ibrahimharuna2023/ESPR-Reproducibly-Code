function PQ = fis_eval(fis, x, th)
%FIS_EVAL  Mamdani inference (Section 3.6): min AND, min implication,
%   max aggregation, centroid defuzzification (Equation 3.16).
%   x = [x1 x2 x3], th = 9 interior peaks (three per input).
%   Fast form: with strong partitions each input has at most two non-zero
%   terms, so at most 8 of the 125 rules can fire. Only those are
%   evaluated. The result is identical to evaluating all 125 rules
%   (checked in tests/verify_all).
x = min(max(x, 0), 1);
idx = zeros(3,2); mu = zeros(3,2);
for c = 1:3
    p = [0, th(3*c-2:3*c), 1];
    j = find(x(c) >= p(1:4) & x(c) <= p(2:5), 1, 'first');   % interval of x
    s = (x(c) - p(j)) / (p(j+1) - p(j));
    idx(c,:) = [j j+1]; mu(c,:) = [1-s s];
end
S = zeros(5,1);                                   % strength of each output term
for a = 1:2
    for b = 1:2
        for k = 1:2
            f = min([mu(1,a) mu(2,b) mu(3,k)]);
            if f > 0
                o = fis.rules(idx(1,a), idx(2,b), idx(3,k));
                if f > S(o), S(o) = f; end
            end
        end
    end
end
act = find(S > 0);
if isempty(act), PQ = 0; return; end
agg = max(min(repmat(S(act), 1, numel(fis.y)), fis.mu_out(act,:)), [], 1);
PQ = sum(fis.y .* agg) / sum(agg);
end
