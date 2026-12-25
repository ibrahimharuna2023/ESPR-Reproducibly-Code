function mpc_to_csv(casename, folder, extra_meta)
%MPC_TO_CSV  Export a MATPOWER radial case to the CSV network format
%   used by csv_to_mpc (physical units). Useful as a worked example of
%   the format and for round-trip checks.
%   mpc_to_csv('case33bw', 'networks/_example_case33bw_csv')
if nargin < 3, extra_meta = struct(); end
mpc = loadcase(casename);
if ~exist(folder, 'dir'), mkdir(folder); end
kV = mpc.bus(1,10); MVA = mpc.baseMVA; Zb = kV^2/MVA;
br = mpc.branch(mpc.branch(:,11) == 1, :);
fid = fopen(fullfile(folder,'bus.csv'),'w'); fprintf(fid,'bus_id,type,P_kW,Q_kVAr\n');
for i = 1:size(mpc.bus,1)
    t = 1; if mpc.bus(i,2) == 3, t = 3; end
    fprintf(fid,'%d,%d,%.10g,%.10g\n', mpc.bus(i,1), t, mpc.bus(i,3)*1000, mpc.bus(i,4)*1000);
end
fclose(fid);
fid = fopen(fullfile(folder,'branch.csv'),'w'); fprintf(fid,'from_bus,to_bus,R_ohm,X_ohm,status\n');
for k = 1:size(br,1)
    fprintf(fid,'%d,%d,%.12g,%.12g,1\n', br(k,1), br(k,2), br(k,3)*Zb, br(k,4)*Zb);
end
fclose(fid);
fid = fopen(fullfile(folder,'meta.csv'),'w'); fprintf(fid,'key,value\n');
fprintf(fid,'name,%s\nbase_kV,%.10g\nbase_MVA,%.10g\nslack_V_pu,%.10g\nsource,exported from MATPOWER %s\n', ...
    casename, kV, MVA, mpc.bus(mpc.bus(:,2)==3,8), casename);
fn = fieldnames(extra_meta);
for k = 1:numel(fn), fprintf(fid,'%s,%s\n', fn{k}, extra_meta.(fn{k})); end
fclose(fid);
end
