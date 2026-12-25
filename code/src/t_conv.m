function t = t_conv(J, tol, win)
%T_CONV  First iteration after which the best fitness changes by less
%   than tol over win consecutive iterations (Section 3.10.4).
J = J(:); T = numel(J); t = T;
for k = 1:T-win
    if abs(J(k+win) - J(k)) < tol, t = k; return; end
end
end
