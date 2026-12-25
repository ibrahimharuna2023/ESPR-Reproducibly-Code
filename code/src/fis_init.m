function fis = fis_init(cfg)
%FIS_INIT  Build the fixed parts of the Mamdani FIS (Section 3.6):
%   125-rule table from Table 3.7 and Table 3.8, and the fixed output
%   membership functions on the centroid grid.
R = zeros(5,5,5);
for k = 1:5
    R(:,:,k) = min(5, max(1, cfg.fis.base_rules + cfg.fis.cost_shift(k)));
end
fis.rules = R;                                   % R(i_loss, j_volt, k_cost) in 1..5
fis.y = linspace(0, 1, cfg.fis.ngrid);
fis.mu_out = strong_partition(fis.y, cfg.fis.out_peaks);   % 5 x ngrid
fis.delta = cfg.fis.delta;
% logical masks: rules whose output is term o
for o = 1:5, fis.mask{o} = (R == o); end
end
