function print_summary(R, cfg)
%PRINT_SUMMARY  Console summary of loss, cost and fitness at nominal load.
methods = {'FPSO','PSO','PSOHS'}; seeds = cfg.seeds;
fprintf('\n================ SUMMARY (nominal load, mean over %d runs) ================\n', numel(seeds));
for n = 1:numel(R.net)
    cs = R.net(n).cs;
    fprintf('\n%s   base-case loss %.2f kW, budget %.0f kVAr\n', cs.net.name, cs.base(cfg.nominal_idx).pf.Ploss_kW, cs.Q_budget);
    fprintf('  %-15s %9s %7s %9s %7s %7s %7s %7s %8s %9s\n', 'method','Ploss kW','LRI %','Q kVAr','F1','F2','F3','F','J own','compliant');
    for mi = 1:numel(methods)
        F = R.net(n).fixed.(methods{mi})(seeds, cfg.nominal_idx); S1 = R.net(n).stage1.(methods{mi})(seeds);
        fprintf('  %-15s %9.2f %7.2f %9.0f %7.3f %7.3f %7.3f %7.3f %8.4f %6d/%d\n', S1(1).method, mean([F.Ploss_kW]), mean([F.LRI]), ...
            mean([F.Qtot_kvar]), mean([F.F1]), mean([F.F2]), mean([F.F3]), mean([F.Fscore]), mean([S1.Jbest]), sum([F.compliant]), numel(F));
    end
end
e = cfg.econ;
if all(isfinite([e.C_u e.T_d e.E_c e.hours]))
    fprintf('\nECONOMICS (central prices: C_u = N%.0f/kVAr, E_c = N%.2f/kWh, no demand charge)\n', e.C_u, e.E_c);
    for n = 1:numel(R.net)
        cs = R.net(n).cs; fprintf('  %s\n', cs.net.name);
        fprintf('    %-24s %14s %16s %16s %10s\n', 'plan', 'kWh saved/yr', 'Investment N', 'Net saving N/yr', 'Payback y');
        for mi = 1:numel(methods)
            ops = {'fixed'}; if strcmp(methods{mi}, 'FPSO'), ops{end+1} = 'switched'; end %#ok<AGROW>
            for op = ops
                v = zeros(numel(seeds), 4);
                for k = 1:numel(seeds)
                    s = seeds(k); Qi = R.net(n).stage1.(methods{mi})(s).Qcand;
                    if strcmp(op{1}, 'fixed'), M = R.net(n).fixed.(methods{mi})(s,:); else, M = [R.net(n).stage2(s,:).metrics]; end
                    ec = economics(cs, cfg, Qi, [M.Ploss_kW], M(cfg.heavy_idx).Sslack_kVA);
                    v(k,:) = [ec.kWh ec.I ec.S ec.PP];
                end
                lab = sprintf('%s (%s)', R.net(n).stage1.(methods{mi})(seeds(1)).method, op{1});
                fprintf('    %-24s %14.0f %16.0f %16.0f %10.2f\n', lab, mean(v(:,1)), mean(v(:,2)), mean(v(:,3)), mean(v(:,4)));
            end
        end
    end
    fprintf('  Payback < 0 or net saving < 0 means the plan does not recover its cost at these prices.\n');
end
end
