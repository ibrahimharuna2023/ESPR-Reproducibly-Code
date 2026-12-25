function analyse_results(R, cfg, fis) %#ok<INUSD>
%ANALYSE_RESULTS  Data analysis of Section 3.11. Writes CSV tables to
%   cfg.results_dir. Nothing here changes the results; it only summarises.
od = cfg.results_dir; L = numel(cfg.levels); seeds = cfg.seeds;
methods = {'FPSO','PSO','PSOHS'};
% ---------- base cases and Tier 1 verification (Section 3.10.5) ----------
rows = {};
for n = 1:numel(R.net)
    cs = R.net(n).cs;
    for l = 1:L
        b = cs.base(l);
        rows(end+1,:) = {cs.net.name, cfg.levels(l), b.pf.Ploss_kW, b.nr_Ploss_kW, b.nr_maxdV, ...
            min(b.pf.Vm), sqrt(mean((1-b.pf.Vm).^2)), b.pf.Pslack/abs(b.pf.Pslack+1j*b.pf.Qslack), cs.M}; %#ok<AGROW>
    end
end
% network register
irows = {};
for n = 1:numel(R.net)
    net = R.net(n).cs.net;
    irows(end+1,:) = {net.name, net.kind, net.source, net.nb, net.nbr, net.baseKV, net.baseMVA, ...
        sum(net.P0)*net.baseMVA*1000, sum(net.Q0)*net.baseMVA*1000, R.net(n).cs.M, R.net(n).cs.Q_sub, R.net(n).cs.Q_basis, R.net(n).cs.Q_budget, R.net(n).cs.Q_budget/R.net(n).cs.Q_basis, R.net(n).cv_tol}; %#ok<AGROW>
end
write_csv(fullfile(od,'network_register.csv'), {'network','kind','source','buses','branches','base_kV','base_MVA','P_load_kW','Q_load_kVAr','M_candidates','Q_substation_kvar','Q_basis_kvar','Q_budget_kvar','beta_used','search_cv_tolerance'}, irows);
% feasibility probe
prow = {};
for n = 1:numel(R.net)
    if isfield(R.net(n), 'probe') && ~isempty(R.net(n).probe)
        for k = 1:numel(R.net(n).probe)
            q = R.net(n).probe(k);
            prow(end+1,:) = {R.net(n).cs.net.name, q.setting, q.Vmin, q.min_violation_pu, q.Qtot_kvar, q.budget_kvar, q.Q_basis_kvar, q.beta_required, q.reachable}; %#ok<AGROW>
        end
    end
end
if ~isempty(prow)
    write_csv(fullfile(od,'feasibility_probe.csv'), {'network','setting','best_Vmin_pu','min_total_violation_pu','Q_installed_kvar','budget_kvar','Q_basis_kvar','beta_required','band_reachable'}, prow);
end
% utopia points and FIS calibration (Sections 3.6.2, 3.6.8)
urows = {}; crows = {};
for n = 1:numel(R.net)
    cs = R.net(n).cs; nm = cs.net.name;
    if isfield(cs, 'utopia') && ~isempty(cs.utopia)
        for l = 1:numel(cs.utopia)
            u = cs.utopia(l);
            b1 = ''; b2 = ''; if isfield(u, 'basis1'), b1 = u.basis1; b2 = u.basis2; end
            urows(end+1,:) = {nm, cfg.levels(l), u.F1min, b1, u.Ploss_min_kW, 100*(1-u.F1min), u.F2min, b2}; %#ok<AGROW>
        end
    end
    if isfield(R.net(n), 'calib') && ~isempty(R.net(n).calib)
        c = R.net(n).calib;
        crows(end+1,:) = {nm, c.n_train_pairs, c.n_test_pairs, c.uniform_train, c.uniform_test, c.tuned_train, c.tuned_test, c.selected, mat2str(c.th,4)}; %#ok<AGROW>
    end
end
if ~isempty(urows), write_csv(fullfile(od,'utopia_points.csv'), {'network','level','F1_ideal','F1_basis','Ploss_of_F1_ideal_plan_kW','LRI_ideal_pct','F2_ideal','F2_basis'}, urows); end
if ~isempty(crows), write_csv(fullfile(od,'fis_calibration.csv'), {'network','train_pairs','heldout_pairs','uniform_train','uniform_heldout','tuned_train','tuned_heldout','selected','peaks'}, crows); end
% bus voltage profiles of the base cases, for the manual PSAT cross-check
vrows = {};
for n = 1:numel(R.net)
    cs = R.net(n).cs;
    for l = 1:L
        nr = nr_crosscheck(cs.net, cfg.levels(l), zeros(cs.net.nb,1));
        for i = 1:cs.net.nb
            vrows(end+1,:) = {cs.net.name, cfg.levels(l), cs.net.ext_bus(i), cs.base(l).pf.Vm(i), nr.Vm(i)}; %#ok<AGROW>
        end
    end
end
write_csv(fullfile(od,'base_case_voltages.csv'), {'network','level','bus','Vm_BFS_pu','Vm_NR_MATPOWER_pu'}, vrows);
write_csv(fullfile(od,'base_cases.csv'), {'network','level','Ploss_BFS_kW','Ploss_NR_kW','max_dV_BFS_vs_NR_pu','Vmin_pu','VDI','PF','M'}, rows);
% ---------- Stage 1 runs and fixed-plan metrics ----------
rows = {}; frows = {}; sm = {};
mets = {'Ploss_kW','LRI','VDI','Vmin','PF','Qtot_kvar','Fscore'};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    for mi = 1:numel(methods)
        S1 = R.net(n).stage1.(methods{mi});
        for s = seeds
            o = S1(s); m = R.net(n).fixed.(methods{mi})(s, cfg.nominal_idx);
            rows(end+1,:) = {nm, o.method, s, o.Jbest, o.CVbest, o.PQ, m.Ploss_kW, m.LRI, m.VDI, m.Vmin, m.PF, m.Qtot_kvar, ...
                m.Fscore, m.compliant, o.fe, o.nfail, o.t_last, o.t_within1, o.t_feasible, o.time, mat2str(o.Qcand'), mat2str(o.th,4)}; %#ok<AGROW>
            for l = 1:L
                m = R.net(n).fixed.(methods{mi})(s,l);
                frows(end+1,:) = {nm, o.method, s, cfg.levels(l), m.Ploss_kW, m.LRI, m.VDI, m.Vmin, m.Vmax, m.PF, m.PF_leading, m.compliant, m.THD}; %#ok<AGROW>
            end
        end
        % descriptive statistics at nominal load (Section 3.11.1)
        F = R.net(n).fixed.(methods{mi})(seeds, cfg.nominal_idx);
        for k = 1:numel(mets)
            v = [F.(mets{k})];
            sm(end+1,:) = {nm, S1(seeds(1)).method, mets{k}, mean(v), std(v), min(v), max(v)}; %#ok<AGROW>
        end
        tm = [S1(seeds).time];
        for cm = {'t_last','t_within1','t_feasible'}
            T = [S1(seeds).(cm{1})]; Tf = T(isfinite(T));
            if isempty(Tf), Tf = NaN; end
            sm(end+1,:) = {nm, S1(seeds(1)).method, cm{1}, mean(Tf), std(Tf), min(Tf), max(Tf)}; %#ok<AGROW>
        end
        sm(end+1,:) = {nm, S1(seeds(1)).method, 'runs_never_feasible', sum(~isfinite([S1(seeds).t_feasible])), NaN, NaN, NaN}; %#ok<AGROW>
        sm(end+1,:) = {nm, S1(seeds(1)).method, 'time_s', mean(tm), std(tm), min(tm), max(tm)}; %#ok<AGROW>
        nc = sum(~[F.compliant]);
        sm(end+1,:) = {nm, S1(seeds(1)).method, 'non_compliant_count', nc, NaN, NaN, NaN}; %#ok<AGROW>
    end
end
write_csv(fullfile(od,'stage1_runs.csv'), {'network','method','seed','J_best','CV_best','PQ','Ploss_kW','LRI_pct','VDI','Vmin_pu','PF','Q_installed_kvar','F_common','compliant','fitness_evals','nonconverged','t_last_change','t_within_1pct','t_first_feasible','time_s','Q_candidates_kvar','mf_peaks'}, rows);
write_csv(fullfile(od,'fixed_plan_all_levels.csv'), {'network','method','seed','level','Ploss_kW','LRI_pct','VDI','Vmin_pu','Vmax_pu','PF','PF_leading','compliant','THD_pct'}, frows);
write_csv(fullfile(od,'summary_stage1_nominal.csv'), {'network','method','metric','mean','std','min','max'}, sm);
% ---------- method comparison with Holm correction (Section 3.11.2) ----------
cmp = {'PSO','PSOHS'}; tm = {'Ploss_kW',1; 'VDI',1; 'Vmin',0; 'Qtot_kvar',1; 'Fscore',1};  % 1 = lower is better
rows = {}; P = [];
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    A = R.net(n).fixed.FPSO(seeds, cfg.nominal_idx);
    for c = 1:numel(cmp)
        Bm = R.net(n).fixed.(cmp{c})(seeds, cfg.nominal_idx);
        for k = 1:size(tm,1)
            x = [A.(tm{k,1})]; y = [Bm.(tm{k,1})];
            p = ranksum_test(x, y); a = vd_a12(x, y, tm{k,2} == 1);
            rows(end+1,:) = {nm, ['FPSO vs ' R.net(n).stage1.(cmp{c})(seeds(1)).method], tm{k,1}, median(x), median(y), p, NaN, a, NaN}; %#ok<AGROW>
            P(end+1,1) = p; %#ok<AGROW>
        end
    end
end
if ~isempty(P)
    if strcmp(cfg.holm_scope, 'per_network')
        pa = zeros(size(P)); nets = rows(:,1);
        for u = unique(nets)'
            ix = strcmp(nets, u{1}); pa(ix) = holm_adjust(P(ix));
        end
    else
        pa = holm_adjust(P);       % one family across all networks (Chapter 3)
    end
    for i = 1:numel(pa), rows{i,7} = pa(i); rows{i,9} = pa(i) < cfg.alpha; end
end
write_csv(fullfile(od,'stats_method_comparison.csv'), {'network','comparison','metric','median_FPSO','median_other','p_ranksum','p_holm','A12_FPSO_better','significant_holm'}, rows);
% ---------- paired method comparison ----------
% FPSO, PSO and PSO-HS share seeds; with the same particle structure their
% runs start from identical swarms, so the samples are paired by seed and
% the signed-rank test is the appropriate one. Holm correction as above.
rows = {}; P = [];
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    A = R.net(n).fixed.FPSO(seeds, cfg.nominal_idx);
    for c = 1:numel(cmp)
        Bm = R.net(n).fixed.(cmp{c})(seeds, cfg.nominal_idx);
        for k = 1:size(tm,1)
            x = [A.(tm{k,1})]; y = [Bm.(tm{k,1})];
            q = signrank_paired(x, y, tm{k,2} == 1);
            rows(end+1,:) = {nm, ['FPSO vs ' R.net(n).stage1.(cmp{c})(seeds(1)).method], tm{k,1}, q.med_diff, q.wins, q.ties, q.losses, q.p, NaN, q.r_rb, NaN}; %#ok<AGROW>
            P(end+1,1) = q.p; %#ok<AGROW>
        end
    end
end
if ~isempty(P)
    if strcmp(cfg.holm_scope, 'per_network')
        pa = zeros(size(P)); nets = rows(:,1);
        for u = unique(nets)'
            ix = strcmp(nets, u{1}); pa(ix) = holm_adjust(P(ix));
        end
    else
        pa = holm_adjust(P);
    end
    for i = 1:numel(pa), rows{i,9} = pa(i); rows{i,11} = pa(i) < cfg.alpha; end
end
write_csv(fullfile(od,'stats_method_comparison_paired.csv'), {'network','comparison','metric','median_paired_diff_FPSO_minus_other', ...
    'FPSO_better_runs','tied_runs','FPSO_worse_runs','p_signrank','p_holm','rank_biserial_FPSO_better','significant_holm'}, rows);
% ---------- Stage 2 analysis (Section 3.11.3) ----------
rows = {}; srows = {};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    for l = 1:L
        sw = R.net(n).stage2(seeds, l);
        fx = R.net(n).fixed.FPSO(seeds, l);
        swm = [sw.metrics];
        for s = 1:numel(seeds)
            rows(end+1,:) = {nm, seeds(s), cfg.levels(l), sw(s).PQ_start, sw(s).PQ, sw(s).acceptable, sw(s).n_actions, sw(s).stop_reason, sw(s).Qslack_start_kvar, ...
                fx(s).Ploss_kW, swm(s).Ploss_kW, fx(s).VDI, swm(s).VDI, fx(s).Vmin, swm(s).Vmin, fx(s).Qtot_kvar, swm(s).Qtot_kvar}; %#ok<AGROW>
        end
        for k = {'Ploss_kW','VDI'}
            x = [swm.(k{1})]; y = [fx.(k{1})];
            srows(end+1,:) = {nm, cfg.levels(l), k{1}, mean([sw.acceptable]), median(x), median(y), signrank_test(x, y), vd_a12(x, y, true)}; %#ok<AGROW>
        end
    end
end
write_csv(fullfile(od,'stage2_runs.csv'), {'network','seed','level','PQ_before','PQ_after','acceptable','n_actions','stop_reason','Qslack_at_start_kvar','Ploss_fixed_kW','Ploss_switched_kW','VDI_fixed','VDI_switched','Vmin_fixed','Vmin_switched','Q_fixed_kvar','Q_online_kvar'}, rows);
reasons = {'target_reached','reversed_no_improvement','no_bank_can_rise','no_bank_can_fall','step_limit'};
rr = {};
for n = 1:numel(R.net)
    for l = 1:L
        sw = R.net(n).stage2(seeds, l); rs = {sw.stop_reason};
        cnt = cellfun(@(r) sum(strcmp(rs, r)), reasons);
        rr(end+1,:) = [{R.net(n).cs.net.name, cfg.levels(l)}, num2cell(cnt)]; %#ok<AGROW>
    end
end
write_csv(fullfile(od,'stage2_stop_reasons.csv'), [{'network','level'}, reasons], rr);
write_csv(fullfile(od,'stats_stage2.csv'), {'network','level','metric','share_PQ_ge_theta_min','median_switched','median_fixed','p_signrank','A12_switched_better'}, srows);
% ---------- self-scoring check and tuned membership functions (3.11.3, 3.11.4) ----------
rows = {}; mrows = {};
names = {'loss','voltage','cost'}; tn = {'L','M','H'}; p0 = cfg.fis.peaks0(2:4);
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    S1 = R.net(n).stage1.FPSO(seeds);
    Fx = R.net(n).fixed.FPSO(seeds, cfg.nominal_idx);
    rows(end+1,:) = {nm, spearman_rho([S1.PQ], [Fx.Fscore]), numel(seeds)}; %#ok<AGROW>
    TH = reshape([S1.th], 9, []).';
    for c = 1:3
        for k = 1:3
            v = TH(:, (c-1)*3 + k);
            mrows(end+1,:) = {nm, names{c}, tn{k}, p0(k), mean(v), std(v), min(v), max(v)}; %#ok<AGROW>
        end
    end
end
write_csv(fullfile(od,'self_scoring_spearman.csv'), {'network','rho_PQ_vs_Fcommon','n_solutions'}, rows);
write_csv(fullfile(od,'mf_tuned_peaks.csv'), {'network','input','peak','initial','mean','std','min','max'}, mrows);
% ---------- weight sensitivity (Section 3.11.6) ----------
rows = {};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name; cs = R.net(n).cs;
    for z = [cfg.z_main cfg.z_sensitivity]
        if z == cfg.z_main, M = R.net(n).fixed.PSO(seeds, cfg.nominal_idx);
        else, M = R.net(n).sens.(sprintf('z%d', z))(seeds); end
        rows(end+1,:) = {nm, 'PSO', z, mean([M.Ploss_kW]), mean([M.VDI]), mean([M.Qtot_kvar]), mean([M.Fscore])}; %#ok<AGROW>
        Fs = arrayfun(@(o) getfield(perf_metrics(cs, cfg, cfg.nominal_idx, o.Qcand, z), 'Fscore'), R.net(n).stage1.FPSO(seeds));
        rows(end+1,:) = {nm, 'FPSO (rescored)', z, NaN, NaN, NaN, mean(Fs)}; %#ok<AGROW>
    end
end
write_csv(fullfile(od,'weight_sensitivity.csv'), {'network','method','z','mean_Ploss_kW','mean_VDI','mean_Q_kvar','mean_F_at_z'}, rows);
% ---------- fitness function results (Sections 3.5.3 to 3.5.7) ----------
% Every final plan is broken down into the terms of the fitness function:
% F1 (loss), F2 (voltage), F3 (cost), the weighted function F (Eq. 3.9),
% the method's own fitness J (Eq. 3.12 or 3.13), PQ and the violation CV.
w = rank_weights(cfg.z_main);
rows = {}; frs = {};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name; cs = R.net(n).cs;
    for mi = 1:numel(methods)
        S1 = R.net(n).stage1.(methods{mi});
        for s = seeds
            o = S1(s); m = R.net(n).fixed.(methods{mi})(s, cfg.nominal_idx);
            rows(end+1,:) = {nm, o.method, s, m.F1, m.F2, m.F3, w(1)*m.F1, w(2)*m.F2, w(3)*m.F3, m.Fscore, ...
                o.Jbest, o.PQ, o.CVbest, m.compliant, o.ev.x1, o.ev.x2, o.ev.x3}; %#ok<AGROW>
        end
        F = R.net(n).fixed.(methods{mi})(seeds, cfg.nominal_idx);
        J = [S1(seeds).Jbest];
        for k = {'F1','F2','F3','Fscore'}
            v = [F.(k{1})]; frs(end+1,:) = {nm, S1(seeds(1)).method, k{1}, mean(v), std(v), min(v), max(v)}; %#ok<AGROW>
        end
        frs(end+1,:) = {nm, S1(seeds(1)).method, 'J_own_fitness', mean(J), std(J), min(J), max(J)}; %#ok<AGROW>
    end
end
write_csv(fullfile(od,'fitness_results.csv'), {'network','method','seed','F1_loss','F2_voltage','F3_cost', ...
    'w1F1','w2F2','w3F3','F_weighted_common','J_own_fitness','PQ','CV','compliant','FIS_x1','FIS_x2','FIS_x3'}, rows);
write_csv(fullfile(od,'fitness_summary.csv'), {'network','method','term','mean','std','min','max'}, frs);
% ---------- cost results (physical, price-free; Naira when prices given) ----------
rows = {}; drows = {}; crs = {};
kb_all = arrayfun(@(x) x.cs.net.baseMVA*1000, R.net);
for n = 1:numel(R.net)
    cs = R.net(n).cs; nm = cs.net.name; kb = kb_all(n);
    P0 = [cs.base.Ploss0] * kb;
    S0H = cs.base(cfg.heavy_idx).Sslack0 * kb;
    for mi = 1:numel(methods)
        S1 = R.net(n).stage1.(methods{mi});
        for s = seeds
            o = S1(s); Qi = o.Qcand(:); on = Qi > 0;
            buses = cs.net.ext_bus(cs.cand(on));
            fx = R.net(n).fixed.(methods{mi})(s,:);
            I = cfg.econ.C_u * sum(Qi);                     % NaN until C_u is supplied
            rows(end+1,:) = {nm, o.method, s, sum(on), sum(Qi), mat2str(buses(:)'), mat2str(Qi(on)'), ...
                cs.Q_budget, 100*sum(Qi)/cs.Q_budget, sum(Qi)/cfg.T_life, I, I/cfg.T_life}; %#ok<AGROW>
            dP = P0(:) - [fx.Ploss_kW]';                       % loss reduction at each level, kW
            dS = S0H - fx(cfg.heavy_idx).Sslack_kVA;           % peak demand reduction, kVA
            dE = sum(dP .* cfg.econ.hours(:));                 % kWh per year, NaN until hours supplied
            drows(end+1,:) = {nm, o.method, 'fixed', s, dP(1), dP(2), dP(3), dS, dE}; %#ok<AGROW>
            if strcmp(methods{mi}, 'FPSO')
                swm = [R.net(n).stage2(s,:).metrics];
                dP2 = P0(:) - [swm.Ploss_kW]'; dS2 = S0H - swm(cfg.heavy_idx).Sslack_kVA;
                drows(end+1,:) = {nm, 'FPSO', 'switched', s, dP2(1), dP2(2), dP2(3), dS2, sum(dP2 .* cfg.econ.hours(:))}; %#ok<AGROW>
            end
        end
        Qs = arrayfun(@(o) sum(o.Qcand), S1(seeds)); nbk = arrayfun(@(o) sum(o.Qcand > 0), S1(seeds));
        crs(end+1,:) = {nm, S1(seeds(1)).method, mean(Qs), std(Qs), min(Qs), max(Qs), mean(nbk), mean(100*Qs/cs.Q_budget)}; %#ok<AGROW>
    end
end
write_csv(fullfile(od,'cost_results.csv'), {'network','method','seed','n_banks','Q_installed_kvar','bank_buses','bank_ratings_kvar', ...
    'Q_budget_kvar','budget_used_pct','kvar_years_per_year','Investment_Naira','Annualised_cost_Naira_per_year'}, rows);
write_csv(fullfile(od,'cost_summary.csv'), {'network','method','mean_Q_kvar','std_Q_kvar','min_Q_kvar','max_Q_kvar','mean_n_banks','mean_budget_used_pct'}, crs);
write_csv(fullfile(od,'economic_drivers.csv'), {'network','method','operation','seed','loss_reduction_light_kW','loss_reduction_nominal_kW', ...
    'loss_reduction_heavy_kW','peak_kVA_reduction','energy_saved_kWh_per_year'}, drows);
% ---------- economics (Section 3.11.7) ----------
% Scenarios: central prices, capacitor cost +/-20 %, low capacitor cost,
% and energy valued at the Band A tariff instead of the cost of supply.
e = cfg.econ; rows = {};
if all(isfinite([e.C_u e.T_d e.E_c e.hours]))
    sc = {'central', e.C_u, e.E_c; ...
          'C_u -20%', e.C_u*(1-e.cost_variation), e.E_c; ...
          'C_u +20%', e.C_u*(1+e.cost_variation), e.E_c; ...
          'C_u low (literature)', e.C_u_usd_low*e.fx_NGN_per_USD, e.E_c; ...
          'E_c = Band A tariff', e.C_u, e.E_c_alt};
    for n = 1:numel(R.net)
        cs = R.net(n).cs; nm = cs.net.name;
        for mi = 1:numel(methods)
            for s = seeds
                fx = R.net(n).fixed.(methods{mi})(s,:); Qi = R.net(n).stage1.(methods{mi})(s).Qcand;
                ops = {'fixed', [fx.Ploss_kW], fx(cfg.heavy_idx).Sslack_kVA};
                if strcmp(methods{mi}, 'FPSO')
                    swm = [R.net(n).stage2(s,:).metrics];
                    ops(end+1,:) = {'switched', [swm.Ploss_kW], swm(cfg.heavy_idx).Sslack_kVA}; %#ok<AGROW>
                end
                for oi = 1:size(ops,1)
                    for k = 1:size(sc,1)
                        ec = economics(cs, cfg, Qi, ops{oi,2}, ops{oi,3}, sc{k,2}, sc{k,3});
                        rows(end+1,:) = {nm, R.net(n).stage1.(methods{mi})(s).method, ops{oi,1}, s, sc{k,1}, sc{k,2}, sc{k,3}, ...
                            ec.kWh, ec.S_dem, ec.S_en, ec.C_ann, ec.S, ec.I, ec.PP}; %#ok<AGROW>
                    end
                end
            end
        end
    end
    write_csv(fullfile(od,'economics.csv'), {'network','method','operation','seed','scenario','C_u_NGN_per_kVAr','E_c_NGN_per_kWh', ...
        'energy_saved_kWh_per_year','S_dem_NGN','S_en_NGN','C_ann_NGN','S_net_NGN_per_year','Investment_NGN','Payback_years'}, rows);
    % summary: mean over seeds, central scenario
    sm = {};
    for n = 1:numel(R.net)
        nm = R.net(n).cs.net.name;
        for k = 1:size(sc,1)
            for mi = 1:numel(methods)
                lab = R.net(n).stage1.(methods{mi})(seeds(1)).method;
                for op = {'fixed','switched'}
                    ix = strcmp(rows(:,1), nm) & strcmp(rows(:,2), lab) & strcmp(rows(:,3), op{1}) & strcmp(rows(:,5), sc{k,1});
                    if ~any(ix), continue; end
                    v = cell2mat(rows(ix, [8 10 11 12 13 14]));
                    sm(end+1,:) = {nm, lab, op{1}, sc{k,1}, mean(v(:,1)), mean(v(:,2)), mean(v(:,3)), mean(v(:,4)), mean(v(:,5)), mean(v(:,6)), sum(v(:,4) > 0)}; %#ok<AGROW>
                end
            end
        end
    end
    write_csv(fullfile(od,'economics_summary.csv'), {'network','method','operation','scenario','mean_kWh_saved','mean_S_en_NGN','mean_C_ann_NGN', ...
        'mean_S_net_NGN','mean_Investment_NGN','mean_Payback_years','runs_with_positive_net_saving'}, sm);
else
    fprintf('Economic inputs incomplete in config_fpso: economics.csv not written.\n');
end
% ---------- utopia check: plans that beat the ideal estimate ----------
urows = {};
for n = 1:numel(R.net)
    cs = R.net(n).cs;
    if ~isfield(cs, 'utopia') || isempty(cs.utopia), continue; end
    ideal = cs.utopia(cfg.nominal_idx).F1min * cs.base(cfg.nominal_idx).pf.Ploss_kW;
    fm = fieldnames(R.net(n).fixed);
    for mi = 1:numel(fm)
        F = R.net(n).fixed.(fm{mi})(seeds, cfg.nominal_idx);
        below = [F.compliant] & [F.Ploss_kW] < ideal - 1e-6;
        urows(end+1,:) = {cs.net.name, fm{mi}, ideal, sum(below), min([F([F.compliant]).Ploss_kW])}; %#ok<AGROW>
    end
end
if ~isempty(urows), write_csv(fullfile(od,'utopia_check.csv'), {'network','method','ideal_loss_estimate_kW','compliant_plans_below_estimate','lowest_compliant_loss_kW'}, urows); end
pareto_analysis(R, cfg);
joint_analysis(R, cfg);
fprintf('Analysis tables written to %s\n', od);
end
