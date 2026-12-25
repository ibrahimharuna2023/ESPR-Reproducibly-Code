function ec = economics(cs, cfg, Qinst, Ploss_levels_kW, Sslack_heavy_kVA, Cu, Ec)
%ECONOMICS  Net annual saving and payback (Equations 3.21 to 3.24).
%   Qinst: installed ratings (kVAr). Ploss_levels_kW: loss at each level
%   for the plan as operated. Sslack_heavy_kVA: substation kVA at heavy load.
%   Cu: capacitor cost (allows the +/-20 % sensitivity).
e = cfg.econ;
if nargin < 6 || isempty(Cu), Cu = e.C_u; end
if nargin < 7 || isempty(Ec), Ec = e.E_c; end
hours = e.hours(:) * supply_hours(cs, cfg) / 24;     % energised hours only
ec = struct('S_dem',NaN,'S_en',NaN,'kWh',NaN,'C_ann',NaN,'S',NaN,'I',NaN,'PP',NaN);
if any(~isfinite([Cu e.T_d Ec e.hours])), return; end
P0 = [cs.base.Ploss0] * cs.net.baseMVA * 1000;          % kW
S0H = cs.base(cfg.heavy_idx).Sslack0 * cs.net.baseMVA * 1000;
ec.S_dem = e.T_d * (S0H - Sslack_heavy_kVA);              % Equation 3.22
ec.S_en  = Ec * sum((P0(:) - Ploss_levels_kW(:)) .* hours);           % Equation 3.23
ec.kWh   = sum((P0(:) - Ploss_levels_kW(:)) .* hours);
ec.I     = Cu * sum(Qinst);                               % Equation 3.24
ec.C_ann = ec.I / cfg.T_life;
ec.S     = ec.S_dem + ec.S_en - ec.C_ann;                  % Equation 3.21
ec.PP    = ec.I / (ec.S_dem + ec.S_en);
end

function h = supply_hours(cs, cfg)
h = cfg.econ.default_supply_hours_per_day;
if isfield(cs.net, 'info') && isfield(cs.net.info, 'supply_hours_per_day')
    v = str2double(cs.net.info.supply_hours_per_day);
    if isfinite(v) && v > 0 && v <= 24, h = v; end
end
end
