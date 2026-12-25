function [J, info] = calib_score(C, fis, th, part)
%CALIB_SCORE  Pareto-dominance consistency of the FIS on fixed sample plans.
%   For every pair (A, B) in which plan A dominates plan B on the three
%   objective terms, the FIS should give A a strictly higher score. The
%   consistency is the share of such pairs ordered strictly correctly.
%   J = 1 - consistency (minimised). part = 'train' or 'test'.
X = C.X; P = C.(['pairs_' part]);
pq = zeros(size(X,1),1);
for i = 1:size(X,1), pq(i) = fis_eval(fis, X(i,:), th); end
ok = pq(P(:,1)) > pq(P(:,2)) + 1e-9;
cons = mean(ok);
J = 1 - cons;
info.consistency = cons; info.n_pairs = size(P,1);
info.pf = struct('Ploss_kW', NaN); info.converged = true; info.feasible = true;
end
