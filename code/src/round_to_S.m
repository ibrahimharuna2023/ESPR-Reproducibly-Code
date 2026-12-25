function q = round_to_S(q, S)
%ROUND_TO_S  Round continuous ratings to the nearest standard size.
q = q(:);
[~, idx] = min(abs(q - S(:).'), [], 2);
q = S(idx); q = q(:);
end
