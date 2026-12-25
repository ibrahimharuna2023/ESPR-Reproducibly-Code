function out = stage1_run(cs, cfg, fis, method, seed)
%STAGE1_RUN  One Stage 1 run of the named method (Section 3.8.2).
switch method
    case 'FPSO',  out = pso_optimise(cs, cfg, fis, 'FPSO', seed);
    case 'PSO',   out = pso_optimise(cs, cfg, fis, 'PSO', seed, cfg.z_main);
    case 'PSOHS', out = psohs_optimise(cs, cfg, fis, seed);
    case 'FPSO_joint'                        % joint-tuning comparison (RQ4)
        c = cs; c.th_fixed = [];
        cj = cfg; cj.fis.tuning = 'joint';
        out = pso_optimise(c, cj, fis, 'FPSO', seed);
        out.method = 'FPSO_joint';
    otherwise, error('stage1_run:method', 'Unknown method %s', method);
end
end
