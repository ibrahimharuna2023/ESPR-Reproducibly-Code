function joint_analysis(R, cfg)
%JOINT_ANALYSIS  Calibrated FIS against joint tuning (Section 3.11.4, RQ4).
%   Paired by seed: loss, installed compensation, common score F and minimum
%   voltage at nominal load, with Holm correction across networks and metrics.
%   Divergence check per run: after the first feasible plan, did the fitness
%   improve while the loss of the best plan did not?
od = cfg.results_dir; seeds = cfg.seeds;
if ~isfield(R.net(1).stage1, 'FPSO_joint'), return; end
tm = {'Ploss_kW',1; 'Qtot_kvar',1; 'Fscore',1; 'Vmin',0};
rows = {}; P = []; drows = {}; prows = {};
names = {'loss','voltage','cost'}; tn = {'L','M','H'};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    A = R.net(n).fixed.FPSO(seeds, cfg.nominal_idx); B = R.net(n).fixed.FPSO_joint(seeds, cfg.nominal_idx);
    for k = 1:size(tm,1)
        q = signrank_paired([A.(tm{k,1})], [B.(tm{k,1})], tm{k,2} == 1);
        rows(end+1,:) = {nm, tm{k,1}, q.med_diff, q.wins, q.ties, q.losses, q.p, NaN, q.r_rb}; %#ok<AGROW>
        P(end+1,1) = q.p; %#ok<AGROW>
    end
    rows(end+1,:) = {nm, 'compliant_runs', sum([A.compliant]) - sum([B.compliant]), sum([A.compliant]), NaN, sum([B.compliant]), NaN, NaN, NaN}; %#ok<AGROW>
    for v = {'FPSO','FPSO_joint'}
        S1 = R.net(n).stage1.(v{1})(seeds); nd = 0; nf = 0;
        for k = 1:numel(S1)
            h = S1(k).hist; f = find(h.CV <= cfg.constraint.cv_tol, 1);
            if isempty(f), continue; end
            nf = nf + 1;
            if h.J(end) < h.J(f) - 1e-9 && h.Ploss(end) >= h.Ploss(f) - 1e-9, nd = nd + 1; end
        end
        drows(end+1,:) = {nm, v{1}, nf, nd}; %#ok<AGROW>
    end
    TH = reshape([R.net(n).stage1.FPSO_joint(seeds).th], 9, []).';
    for c = 1:3, for j = 1:3
        x = TH(:, (c-1)*3 + j);
        prows(end+1,:) = {nm, names{c}, tn{j}, cfg.fis.peaks0(j+1), mean(x), std(x), min(x), max(x)}; %#ok<AGROW>
    end, end
end
isp = ~isnan(P); pa = NaN(size(P)); pa(isp) = holm_adjust(P(isp));
k = 0;
for i = 1:size(rows,1)
    if ~strcmp(rows{i,2}, 'compliant_runs'), k = k + 1; rows{i,8} = pa(k); end
end
write_csv(fullfile(od,'joint_comparison_paired.csv'), {'network','metric','median_paired_diff_calibrated_minus_joint', ...
    'calibrated_better','tied','calibrated_worse','p_signrank','p_holm','rank_biserial_calibrated_better'}, rows);
write_csv(fullfile(od,'joint_divergence.csv'), {'network','variant','runs_reaching_feasibility','runs_fitness_improved_but_loss_not'}, drows);
write_csv(fullfile(od,'joint_tuned_peaks.csv'), {'network','input','peak','initial','mean','std','min','max'}, prows);
end
