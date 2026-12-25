function out = nr_crosscheck(net, lambda, Qcap_kvar)
%NR_CROSSCHECK  Newton-Raphson solution of the same case with MATPOWER
%   (Section 3.4, Step 4). Capacitors are entered as bus shunts (MVAr at
%   1.0 pu), which are also constant-susceptance devices.
mpc = net.mpc;
mpc.bus(:,3) = lambda * net.P0 * net.baseMVA;
mpc.bus(:,4) = lambda * net.Q0 * net.baseMVA;
mpc.bus(:,6) = Qcap_kvar(:) / 1000;               % Bs in MVAr
mpc.branch = mpc.branch(mpc.branch(:,11) == 1, :);
mpopt = mpoption('verbose', 0, 'out.all', 0);
r = runpf(mpc, mpopt);
out.success = r.success;
out.Vm = r.bus(:,8);
out.Ploss_kW = sum(real(get_losses(r))) * 1000;
end
