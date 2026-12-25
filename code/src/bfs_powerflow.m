function pf = bfs_powerflow(net, lambda, Qcap_kvar, cfg)
%BFS_POWERFLOW  Backward-forward sweep power flow (Section 3.5.1).
%   lambda     loading factor (Equation 3.2)
%   Qcap_kvar  nb x 1 vector of capacitor ratings in kVAr at 1.0 pu
%   Capacitors are constant-susceptance devices (Section 3.3.2):
%   delivered Q = rating * |V|^2.
P = lambda * net.P0; Q = lambda * net.Q0;
Qc = Qcap_kvar(:) / (1000 * net.baseMVA);         % pu at 1.0 pu voltage
V = net.Vs * ones(net.nb,1);
converged = false;
for it = 1:cfg.pf.maxit
    Snet = P + 1j*(Q - Qc .* abs(V).^2);
    I = conj(Snet ./ V);  I(net.slack) = 0;
    Ib = net.BIBC * I;                             % backward sweep
    Vnew = net.Vs - net.BIBC.' * (net.Z .* Ib);    % forward sweep
    Vnew(net.slack) = net.Vs;
    dV = max(abs(abs(Vnew) - abs(V)));
    V = Vnew;
    if dV < cfg.pf.tol, converged = true; break; end
end
Snet = P + 1j*(Q - Qc .* abs(V).^2);
I = conj(Snet ./ V); I(net.slack) = 0;
Ib = net.BIBC * I;
pf.V = V; pf.Vm = abs(V);
pf.Ib = Ib;
pf.Ploss = sum(net.R .* abs(Ib).^2);               % pu, Equation 3.5
pf.Qloss = sum(net.X .* abs(Ib).^2);
pf.Ploss_kW = pf.Ploss * net.baseMVA * 1000;
% substation (slack) power = total net load plus losses
Sslack = sum(Snet) + (pf.Ploss + 1j*pf.Qloss);
pf.Pslack = real(Sslack); pf.Qslack = imag(Sslack);  % pu, Qslack > 0 means import
pf.converged = converged; pf.iter = it;
end
