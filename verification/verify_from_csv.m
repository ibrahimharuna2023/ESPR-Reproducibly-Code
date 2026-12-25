function verify_from_csv()
%VERIFY_FROM_CSV  Independent check of Tables 1 and 2 from the CSV files alone.
%   A small backward-forward sweep written separately from the study code in
%   code/. It reads only data/*.csv and plans/published_plans.csv, so it
%   needs neither MATPOWER nor the study code. Run it from this folder or
%   from the repository root.
%
%   Expected (Table 1): 202.68, 211.00, 211.01, 210.99 and 224.99 kW.
here = fileparts(mfilename('fullpath')); root = fileparts(here);
data = fullfile(root, 'data');
V_BASE = 12.66e3; TOL = 1e-8;

fprintf('%-45s %10s %10s %5s\n', 'Case', 'Loss (kW)', 'Vmin (pu)', 'Bus');
cases = {'33-bus, standard data',                    'ieee33', 'ieee33_line_standard.csv',      {};
         '33-bus, line 7-8 = 1.7114 + j1.2351 only', 'ieee33', 'ieee33_line_standard.csv',      {[7 8 1.7114 1.2351]};
         '33-bus, line 7-8 = 1.7114 + j1.2531 only', 'ieee33', 'ieee33_line_standard.csv',      {[7 8 1.7114 1.2531]};
         '33-bus, Tahir et al. data as printed',     'ieee33', 'ieee33_line_variant_tahir.csv', {};
         '69-bus, standard data',                    'ieee69', 'ieee69_line_standard.csv',      {}};
for k = 1:size(cases, 1)
    net = load_net(data, cases{k,2}, cases{k,3}, cases{k,4}, V_BASE);
    [L, vmin, b] = sweep(net, zeros(net.nb, 1), 'susceptance', V_BASE, TOL);
    fprintf('%-45s %10.2f %10.4f %5d\n', cases{k,1}, L, vmin, b);
end

% ---- published plans (Table 2) ----
fid = fopen(fullfile(root, 'plans', 'published_plans.csv'), 'r');
if fid < 0, error('verify_from_csv:plans', 'Cannot open plans/published_plans.csv'); end
C = textscan(fid, '%s %s %s %s %f %s %s', 'Delimiter', ',', 'HeaderLines', 1);
fclose(fid);
fprintf('\n%-40s %-9s %10s %11s %9s\n', 'Plan', 'Data', 'kVAr model', 'Susc. model', 'Reported');
for i = 1:numel(C{1})
    study = C{1}{i}; method = C{2}{i}; sysname = C{3}{i}; used = C{4}{i};
    reported = C{5}(i); capstr = C{6}{i};
    tag = 'ieee69'; if strncmp(sysname, '33', 2), tag = 'ieee33'; end
    if strcmp(used, 'variant'), lf = [tag '_line_variant_tahir.csv']; else, lf = [tag '_line_standard.csv']; end
    net = load_net(data, tag, lf, {}, V_BASE);
    q = zeros(net.nb, 1);
    parts = strsplit(capstr, ';');
    for j = 1:numel(parts)
        bq = sscanf(parts{j}, '%d:%f');
        q(net.bus == bq(1)) = bq(2) * 1e3;
    end
    Lk = sweep(net, q, 'kvar', V_BASE, TOL);
    Ls = sweep(net, q, 'susceptance', V_BASE, TOL);
    fprintf('%-40s %-9s %10.2f %11.2f %9.2f\n', [study ', ' method ', ' sysname], used, Lk, Ls, reported);
end
end

function net = load_net(data, tag, linefile, mods, V_BASE) %#ok<INUSD>
fid = fopen(fullfile(data, [tag '_bus_standard.csv']), 'r');
B = textscan(fid, '%f %f %f %f %f', 'Delimiter', ',', 'HeaderLines', 1); fclose(fid);
fid = fopen(fullfile(data, linefile), 'r');
Ln = textscan(fid, '%f %f %f %f %f', 'Delimiter', ',', 'HeaderLines', 1); fclose(fid);
bus = B{1}; nb = numel(bus);
S = (B{3} + 1j*B{4}) * 1e3;                     % VA
on = Ln{5} == 1;                                  % drop normally open tie switches
f = Ln{1}(on); t = Ln{2}(on); Z = Ln{3}(on) + 1j*Ln{4}(on);
for k = 1:numel(mods)
    m = mods{k}; j = find(f == m(1) & t == m(2)); Z(j) = m(3) + 1j*m(4);
end
slack = find(B{2} == 3);
par = zeros(nb, 1); Zp = zeros(nb, 1); seen = false(nb, 1); seen(slack) = true;
order = slack; queue = slack;
while ~isempty(queue)
    u = queue(1); queue(1) = [];
    for j = find(f == bus(u) | t == bus(u))'
        v = find(bus == (f(j) + t(j) - bus(u)));
        if ~seen(v)
            seen(v) = true; par(v) = u; Zp(v) = Z(j);
            order(end+1) = v; queue(end+1) = v; %#ok<AGROW>
        end
    end
end
net = struct('bus', bus, 'nb', nb, 'S', S, 'par', par, 'Z', Zp, 'order', order, 'slack', slack);
end

function [L, vmin, vbus] = sweep(net, qcap, model, V_BASE, TOL)
V = V_BASE * ones(net.nb, 1);
for it = 1:200
    qc = qcap;
    if strcmp(model, 'susceptance'), qc = qcap .* (abs(V) / V_BASE).^2; end
    I = conj((net.S - 1j*qc) ./ V); I(net.slack) = 0;
    Ib = I;
    for k = numel(net.order):-1:2
        v = net.order(k); Ib(net.par(v)) = Ib(net.par(v)) + Ib(v);
    end
    Vn = V;
    for k = 2:numel(net.order)
        v = net.order(k); Vn(v) = Vn(net.par(v)) - net.Z(v) * Ib(v);
    end
    d = max(abs(abs(Vn) - abs(V))) / V_BASE; V = Vn;
    if d < TOL, break; end
end
br = net.order(2:end);
L = sum(real(net.Z(br)) .* abs(Ib(br)).^2) / 1e3;
[vmin, i] = min(abs(V) / V_BASE); vbus = net.bus(i);
end
