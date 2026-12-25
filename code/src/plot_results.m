function plot_results(R, cfg)
%PLOT_RESULTS  Figures for Chapter Four: convergence of gbest loss,
%   tuned membership functions and voltage profiles.
od = cfg.results_dir; seeds = cfg.seeds;
cols = {'b','r','k'}; methods = {'FPSO','PSO','PSOHS'};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name;
    % convergence of swarm-best active power loss (Section 3.10.4)
    h = figure('visible','off'); hold on;
    for mi = 1:3
        S1 = R.net(n).stage1.(methods{mi})(seeds);
        H = [arrayfun(@(o) o.hist.Ploss(:), S1, 'UniformOutput', false)]; H = [H{:}];
        mu = mean(H, 2); sd = std(H, 0, 2); t = (1:numel(mu))';
        plot(t, mu, cols{mi}, 'LineWidth', 1.5);
        plot(t, mu+sd, [cols{mi} ':']); plot(t, mu-sd, [cols{mi} ':']);
    end
    xlabel('Iteration'); ylabel('Swarm-best active power loss (kW)');
    title(sprintf('%s: mean and \\pm1 s.d. over %d runs', nm, numel(seeds)), 'Interpreter','none');
    legend({'FPSO','','','PSO','','','PSO-HS','',''}); grid on; box on;
    print(h, fullfile(od, sprintf('fig_convergence_%s.png', nm)), '-dpng', '-r200'); close(h);
    % fitness convergence: each method's own fitness J (Equations 3.12, 3.13)
    h = figure('visible','off');
    for mi = 1:3
        S1 = R.net(n).stage1.(methods{mi})(seeds);
        H = arrayfun(@(o) o.hist.J(:), S1, 'UniformOutput', false); H = [H{:}];
        subplot(3,1,mi); hold on;
        plot(H, 'Color', [0.75 0.75 0.75]); plot(mean(H,2), cols{mi}, 'LineWidth', 1.5);
        ylabel('Best J'); title(sprintf('%s: %s fitness (grey: runs, line: mean)', nm, methods{mi}), 'Interpreter', 'none'); grid on; box on;
    end
    xlabel('Iteration');
    print(h, fullfile(od, sprintf('fig_fitness_convergence_%s.png', nm)), '-dpng', '-r200'); close(h);
    % fitness terms of the final plans, mean over runs (F1, F2, F3 and F)
    h = figure('visible','off'); M = zeros(3,4);
    for mi = 1:3
        F = R.net(n).fixed.(methods{mi})(seeds, cfg.nominal_idx);
        M(mi,:) = [mean([F.F1]) mean([F.F2]) mean([F.F3]) mean([F.Fscore])];
    end
    bar(M'); set(gca, 'XTickLabel', {'F_1 loss','F_2 voltage','F_3 cost','F weighted'});
    ylabel('Normalised value (mean over runs)'); legend({'FPSO','PSO','PSO-HS'}); grid on; box on;
    title(sprintf('%s: fitness terms of final plans at nominal load', nm), 'Interpreter', 'none');
    print(h, fullfile(od, sprintf('fig_fitness_terms_%s.png', nm)), '-dpng', '-r200'); close(h);
    % cost against loss: every final plan of every method
    h = figure('visible','off'); hold on; mk = {'o','s','^'};
    for mi = 1:3
        F = R.net(n).fixed.(methods{mi})(seeds, cfg.nominal_idx);
        plot([F.Qtot_kvar], [F.Ploss_kW], [cols{mi} mk{mi}]);
    end
    cs = R.net(n).cs;
    plot([cs.Q_budget cs.Q_budget], ylim, 'k--');
    xlabel('Installed compensation (kVAr)'); ylabel('Active power loss at nominal load (kW)');
    legend({'FPSO','PSO','PSO-HS','Budget'}); grid on; box on;
    title(sprintf('%s: cost and loss of every final plan', nm), 'Interpreter', 'none');
    print(h, fullfile(od, sprintf('fig_cost_vs_loss_%s.png', nm)), '-dpng', '-r200'); close(h);
    % initial and mean tuned membership functions (Section 3.11.4)
    TH = reshape([R.net(n).stage1.FPSO(seeds).th], 9, []).';
    x = linspace(0,1,501); lab = {'x_1 (loss)','x_2 (voltage)','x_3 (cost)'};
    h = figure('visible','off');
    for c = 1:3
        subplot(3,1,c); hold on;
        m0 = strong_partition(x, cfg.fis.peaks0); m1 = strong_partition(x, [0 mean(TH(:,(c-1)*3+(1:3)),1) 1]);
        plot(x, m0', 'Color', [0.6 0.6 0.6]); plot(x, m1', 'b', 'LineWidth', 1.2);
        ylabel('\mu'); title(lab{c}); grid on; box on;
    end
    xlabel('Normalised input (grey: initial, blue: mean tuned)');
    print(h, fullfile(od, sprintf('fig_membership_%s.png', nm)), '-dpng', '-r200'); close(h);
    % voltage profile: base case and best FPSO solution at nominal load
    cs = R.net(n).cs; S1 = R.net(n).stage1.FPSO(seeds);
    [~, ib] = min(arrayfun(@(o) o.ev.pf.Ploss_kW, S1));
    h = figure('visible','off'); hold on;
    plot(cs.base(cfg.nominal_idx).pf.Vm, 'k-o', 'MarkerSize', 3);
    plot(S1(ib).ev.pf.Vm, 'b-s', 'MarkerSize', 3);
    plot([1 cs.net.nb], [cfg.Vmin cfg.Vmin], 'r--');
    xlabel('Bus (internal index)'); ylabel('|V| (pu)'); legend({'Base case','FPSO (lowest-loss run)','0.95 pu'}); grid on; box on;
    print(h, fullfile(od, sprintf('fig_voltage_%s.png', nm)), '-dpng', '-r200'); close(h);
end
end
