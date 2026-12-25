function w = rank_weights(z)
%RANK_WEIGHTS  Rank exponent weights, Equation 3.10, ranks [1 2 3], K = 3.
K = 3; r = 1:3;
w = (K + 1 - r).^z; w = w / sum(w);
end
