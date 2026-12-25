function th = mf_repair(th, delta)
%MF_REPAIR  Clip, sort and separate the interior peaks of each input
%   (Section 3.6.3). th is a 9-element vector, three interior peaks per
%   input. Outer peaks are fixed at 0 and 1.
th = reshape(min(max(th, 0), 1), 3, 3);
for c = 1:3
    p = sort(th(:,c));
    p(1) = max(p(1), delta);
    for k = 2:3, p(k) = max(p(k), p(k-1) + delta); end
    p(3) = min(p(3), 1 - delta);
    for k = 2:-1:1, p(k) = min(p(k), p(k+1) - delta); end
    th(:,c) = p;
end
th = th(:).';
end
