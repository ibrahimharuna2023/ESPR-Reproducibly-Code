function [mpc, info] = csv_to_mpc(folder)
%CSV_TO_MPC  Build a MATPOWER case from a CSV network folder.
%   Required files (physical units, first row = header):
%     bus.csv    : bus_id, type, P_kW, Q_kVAr        (type 3 = slack, 1 = load)
%     branch.csv : from_bus, to_bus, R_ohm, X_ohm [, status]
%     meta.csv   : key,value rows with at least base_kV and base_MVA.
%                  Optional: slack_V_pu (default 1.0), name, source, permission.
%   Branch impedances are converted to per unit on base_kV and base_MVA.
meta = read_meta(fullfile(folder, 'meta.csv'));
need = {'base_kV','base_MVA'};
for k = 1:numel(need)
    if ~isfield(meta, need{k}), error('csv_to_mpc:meta', '%s: meta.csv must define %s.', folder, need{k}); end
end
kV = str2double(meta.base_kV); MVA = str2double(meta.base_MVA);
Vs = 1.0; if isfield(meta, 'slack_V_pu'), Vs = str2double(meta.slack_V_pu); end
B = read_numeric(fullfile(folder, 'bus.csv'));
L = read_numeric(fullfile(folder, 'branch.csv'));
if size(B,2) < 4, error('csv_to_mpc:bus', '%s: bus.csv needs 4 columns.', folder); end
if size(L,2) < 4, error('csv_to_mpc:branch', '%s: branch.csv needs at least 4 columns.', folder); end
if size(L,2) < 5, L(:,5) = 1; end
% ---- validation ----
ids = B(:,1);
if numel(unique(ids)) ~= numel(ids), error('csv_to_mpc:dup', '%s: duplicate bus_id.', folder); end
if sum(B(:,2) == 3) ~= 1, error('csv_to_mpc:slack', '%s: exactly one bus must have type 3 (slack).', folder); end
if ~all(ismember(L(:,1), ids)) || ~all(ismember(L(:,2), ids))
    error('csv_to_mpc:ref', '%s: branch.csv refers to a bus not in bus.csv.', folder);
end
if any(L(:,3) <= 0), error('csv_to_mpc:R', '%s: every branch resistance must be positive.', folder); end
if any(L(:,4) < 0), error('csv_to_mpc:X', '%s: negative branch reactance found.', folder); end
if any(B(:,3) < 0) || any(B(:,4) < 0)
    warning('csv_to_mpc:load', '%s: negative load found (check for generation). Kept as given.', folder);
end
% ---- build MATPOWER case ----
nb = size(B,1); nl = size(L,1);
Zb = kV^2 / MVA;
mpc.version = '2'; mpc.baseMVA = MVA;
type = B(:,2); type(type ~= 3) = 1;
mpc.bus = [ids type B(:,3)/1000 B(:,4)/1000 zeros(nb,2) ones(nb,1) ones(nb,1) zeros(nb,1) ...
           kV*ones(nb,1) ones(nb,1) 1.1*ones(nb,1) 0.9*ones(nb,1)];
sl = ids(type == 3);
mpc.bus(type == 3, 8) = Vs;
mpc.gen = [sl 0 0 10 -10 Vs MVA 1 10 0 zeros(1,11)];
mpc.branch = [L(:,1) L(:,2) L(:,3)/Zb L(:,4)/Zb zeros(nl,1) zeros(nl,3) zeros(nl,2) L(:,5) -360*ones(nl,1) 360*ones(nl,1)];
mpc.gencost = [2 0 0 2 1 0];
info = meta; info.folder = folder;
end

function M = read_numeric(f)
if ~exist(f, 'file'), error('csv_to_mpc:missing', 'Missing file %s', f); end
M = csvread(f, 1, 0);
M = M(M(:,1) ~= 0, :);                          % drop blank lines
end

function meta = read_meta(f)
meta = struct();
if ~exist(f, 'file'), error('csv_to_mpc:missing', 'Missing file %s', f); end
fid = fopen(f, 'r'); fgetl(fid);                 % skip header
while true
    ln = fgetl(fid); if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    c = strfind(ln, ',');
    if isempty(c), continue; end
    key = strtrim(ln(1:c(1)-1)); val = strtrim(ln(c(1)+1:end));
    key = regexprep(key, '[^A-Za-z0-9_]', '_');
    meta.(key) = val;
end
fclose(fid);
end
