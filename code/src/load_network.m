function net = load_network(spec)
%LOAD_NETWORK  Load a radial distribution network and build the data
%   structures used by the backward-forward sweep (Section 3.4, Steps 1
%   and 2). spec is a struct from network_registry, or a MATPOWER case
%   name. Only in-service branches are used, so the open tie switches of
%   case33bw are excluded.
if ischar(spec), spec = struct('name', spec, 'kind', 'matpower', 'source', spec); end
casename = spec.name; info = struct();
switch spec.kind
    case 'csv'
        [mpc, info] = csv_to_mpc(spec.source);
        mpc = loadcase(mpc);
    otherwise
        [d, f] = fileparts(spec.source);
        if ~isempty(d), addpath(d); end
        mpc = loadcase(f);
end
mpc = ext2int(mpc);                     % consecutive internal bus numbering
bus = mpc.bus; br = mpc.branch;
br  = br(br(:,11) == 1, :);             % in-service branches only
nb  = size(bus,1);
slack = find(bus(:,2) == 3);
if numel(slack) ~= 1, error('load_network:slack','Case must have exactly one slack bus.'); end
if size(br,1) ~= nb - 1
    error('load_network:radial','Case %s is not radial: %d buses, %d in-service branches.', casename, nb, size(br,1));
end
% orient branches away from the slack bus with a breadth-first search
parent = zeros(nb,1); feed = zeros(nb,1);   % feed(i) = branch feeding bus i
order = slack; visited = false(nb,1); visited(slack) = true; head = 1;
f = br(:,1); t = br(:,2);
while head <= numel(order)
    u = order(head); head = head + 1;
    idx = find(f == u | t == u);
    for k = idx'
        v = f(k); if v == u, v = t(k); end
        if ~visited(v)
            visited(v) = true; parent(v) = u; feed(v) = k; order(end+1,1) = v; %#ok<AGROW>
        end
    end
end
if ~all(visited), error('load_network:island','Case %s contains islanded buses.', casename); end
nbr = nb - 1;
non_slack = order(2:end);
% Branch index b = position of the receiving bus in non_slack
recv = non_slack; br_of = feed(recv);
R = br(br_of,3); X = br(br_of,4);
% BIBC: BIBC(b,j) = 1 if bus j lies in the subtree fed by branch b
BIBC = zeros(nbr, nb);
pos = zeros(nb,1); pos(recv) = 1:nbr;
for b = 1:nbr
    BIBC(b, recv(b)) = 1;
end
for b = nbr:-1:1                      % reverse breadth-first order
    j = recv(b); p = parent(j);
    if p ~= slack
        BIBC(pos(p), :) = BIBC(pos(p), :) | BIBC(b, :);
    end
end
net.name   = casename;
net.source = spec.source; net.kind = spec.kind; net.info = info;
net.baseMVA= mpc.baseMVA;
net.baseKV = bus(slack,10);
net.nb = nb; net.nbr = nbr; net.slack = slack;
net.recv = recv; net.parent = parent; net.pos = pos;
net.R = R; net.X = X; net.Z = R + 1j*X;
net.BIBC = BIBC;
net.P0 = bus(:,3) / mpc.baseMVA;      % nominal loads, pu
net.Q0 = bus(:,4) / mpc.baseMVA;
net.Vs = bus(slack,8);                % slack voltage magnitude
net.mpc = mpc;                        % internal-numbered case for NR cross-check
net.ext_bus = mpc.order.bus.i2e;      % external bus numbers for reporting
end
