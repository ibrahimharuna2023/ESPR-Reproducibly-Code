function T = reproduce_table2()
%REPRODUCE_TABLE2  Base cases (Table 1) and published plans (Table 2).
%   Evaluates every plan in src/published_plans.m under both capacitor
%   models (constant kVAr and constant susceptance), on the data each study
%   used (the 33-bus variant of Tahir et al. for the 33-bus studies except
%   Kishore et al., the standard data otherwise) and on the standard data.
%   Writes results/table1_base_cases.csv and results/table2_published_plans.csv.
%   Needs MATPOWER on the path for case33bw and case69.
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, 'src'));
od = fullfile(here, 'results'); if ~exist(od, 'dir'), mkdir(od); end
tol = 1e-8;   % converged values for the tables (the optimisers use 1e-6)
% ---------------- Table 1 ----------------
cases = {'33-bus standard',            'case33bw', {};
         '33-bus line 7-8 = 1.7114 + j1.2351', 'case33bw', {[7 8 1.7114 1.2351]};
         '33-bus line 7-8 = 1.7114 + j1.2531', 'case33bw', {[7 8 1.7114 1.2531]};
         '33-bus Tahir et al. as printed',     'case33bw', tahir_variant();
         '69-bus standard',                    'case69',   {}};
rows = {};
fprintf('%-36s %10s %10s\n', 'Case', 'Loss (kW)', 'Vmin (pu)');
for k = 1:size(cases, 1)
    net = radial_net(cases{k,2}, cases{k,3});
    [L, Vm] = bfs(net, zeros(net.nb,1), 'susceptance', tol);
    fprintf('%-36s %10.2f %10.4f\n', cases{k,1}, L, min(Vm));
    rows(end+1,:) = {cases{k,1}, L, min(Vm)}; %#ok<AGROW>
end
write_csv(fullfile(od, 'table1_base_cases.csv'), {'case','loss_kW','Vmin_pu'}, rows);
% ---------------- Table 2 ----------------
rows = {};
fprintf('\n%-26s %-12s %8s %16s %8s %10s %9s\n', 'Study', 'System', 'Reported', 'Recomputed', 'Gap', 'Standard', 'Vmin std');
for cn = {'case33bw', 'case69'}
    P = published_plans(cn{1});
    for i = 1:numel(P)
        own = {};
        if strcmp(cn{1}, 'case33bw') && isempty(strfind(P(i).source, 'Kishore')), own = tahir_variant(); end
        netO = radial_net(cn{1}, own); netS = radial_net(cn{1}, {});
        qO = place(netO, P(i)); qS = place(netS, P(i));
        Lk = bfs(netO, qO, 'kvar', tol); Ls = bfs(netO, qO, 'susceptance', tol);
        [Lstd, Vstd] = bfs(netS, qS, 'susceptance', tol);
        gap = min(abs([Lk Ls] - P(i).reported_kW));
        fprintf('%-26s %-12s %8.2f %7.2f-%7.2f %8.2f %10.2f %9.4f\n', P(i).source, [cn{1} ' ' P(i).method], ...
            P(i).reported_kW, min(Lk,Ls), max(Lk,Ls), gap, Lstd, min(Vstd));
        rows(end+1,:) = {cn{1}, P(i).method, P(i).source, P(i).reported_kW, ~isempty(own), Lk, Ls, gap, Lstd, min(Vstd)}; %#ok<AGROW>
    end
end
write_csv(fullfile(od, 'table2_published_plans.csv'), {'network','method','source','reported_kW', ...
    'own_data_is_variant','own_data_kvar_model_kW','own_data_susceptance_model_kW','gap_kW', ...
    'standard_data_susceptance_kW','standard_data_Vmin_pu'}, rows);
T = rows;
end

function m = tahir_variant()
% line data as printed by Tahir et al. (2022): [from to R_ohm X_ohm]
m = {[1 2 0.0922 0.0477], [7 8 1.7114 1.2351], [9 10 1.040 0.74]};
end

function net = radial_net(casename, mods)
% Radial network in physical units, branches ordered from the substation.
mpc = feval(casename);                 % MATPOWER case: impedances in pu, loads in MW
Vbase = mpc.bus(1, 10) * 1e3; Zb = Vbase^2 / (mpc.baseMVA * 1e6);
br = mpc.branch(mpc.branch(:, 11) == 1, :);
R = br(:, 3) * Zb; X = br(:, 4) * Zb;
for k = 1:numel(mods)
    j = find(br(:,1) == mods{k}(1) & br(:,2) == mods{k}(2));
    R(j) = mods{k}(3); X(j) = mods{k}(4);
end
nb = size(mpc.bus, 1); slack = find(mpc.bus(:, 2) == 3);
net.S = (mpc.bus(:, 3) + 1j*mpc.bus(:, 4)) * 1e6;   % VA
net.nb = nb; net.Vb = Vbase; net.bus = mpc.bus(:, 1);
% order branches outward from the slack bus
f = br(:,1); t = br(:,2); par = zeros(nb,1); Zp = zeros(nb,1); order = slack; seen = false(nb,1); seen(slack) = true; q = slack;
while ~isempty(q)
    u = q(1); q(1) = [];
    for j = find(f == net.bus(u) | t == net.bus(u))'
        v = find(net.bus == (f(j) + t(j) - net.bus(u)));
        if ~seen(v), seen(v) = true; par(v) = u; Zp(v) = R(j) + 1j*X(j); order(end+1) = v; q(end+1) = v; end %#ok<AGROW>
    end
end
net.order = order; net.par = par; net.Z = Zp; net.slack = slack;
end

function q = place(net, p)
q = zeros(net.nb, 1);
for j = 1:numel(p.bus), q(net.bus == p.bus(j)) = p.kvar(j) * 1e3; end   % var
end

function [L, Vm] = bfs(net, qcap, model, tol)
V = net.Vb * ones(net.nb, 1);
for it = 1:200
    qc = qcap; if strcmp(model, 'susceptance'), qc = qcap .* (abs(V)/net.Vb).^2; end
    I = conj((net.S - 1j*qc) ./ V); I(net.slack) = 0;
    Ib = I;
    for k = numel(net.order):-1:2, v = net.order(k); Ib(net.par(v)) = Ib(net.par(v)) + Ib(v); end
    Vn = V;
    for k = 2:numel(net.order), v = net.order(k); Vn(v) = Vn(net.par(v)) - net.Z(v) * Ib(v); end
    d = max(abs(abs(Vn) - abs(V))) / net.Vb; V = Vn;
    if d < tol, break; end
end
L = sum(real(net.Z(net.order(2:end))) .* abs(Ib(net.order(2:end))).^2) / 1e3;
Vm = abs(V) / net.Vb;
end
