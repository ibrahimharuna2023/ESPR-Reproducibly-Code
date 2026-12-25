function s2 = stage2_switch(cs, cfg, fis, lvl, Qplan, th)
%STAGE2_SWITCH  Adaptive switching at loading level lvl
%   (Algorithm 3.2 and Table 3.11). Qplan: Stage 1 ratings (M x 1, in S),
%   the maximum rating of each bank. th: the FIS peaks used in Stage 1.
%   Records why the procedure stopped (s2.stop_reason):
%     'target_reached'          rule 1: PQ >= theta_max
%     'reversed_no_improvement' rule 2: the last step did not raise PQ and was undone
%     'no_bank_can_rise'        rule 5: import (Q_slack > 0) but every bank is at its maximum
%     'no_bank_can_fall'        rule 5: over-compensation (Q_slack <= 0) but every bank is off
%     'step_limit'              safety bound reached (should not occur)
%   and the PQ value after every step (s2.PQ_trace).
S = cfg.S(:);
banks = find(Qplan > 0);
[~, imax] = ismember(Qplan(banks), S);
idx = imax;
actions = zeros(0, 2);
[PQ, ev] = score(idx);
PQ_start = PQ; last = []; trace = PQ; reason = 'step_limit'; PQ_prev = PQ;
Qs_start = ev.pf.Qslack;
nmax = sum(imax) + 2;
for step = 1:nmax
    if PQ >= cfg.s2.theta_max, reason = 'target_reached'; break; end                 % rule 1
    if ~isempty(last) && PQ <= PQ_prev                                               % rule 2
        idx(last(1)) = idx(last(1)) - last(2);
        actions(end+1,:) = [banks(last(1)) -last(2)];                                 %#ok<AGROW>
        [PQ, ev] = score(idx); trace(end+1) = PQ;                                     %#ok<AGROW>
        reason = 'reversed_no_improvement'; break;
    end
    Vb = ev.pf.Vm(cs.cand(banks));
    if ev.pf.Qslack > 0                                                               % rule 3
        can = find(idx < imax);
        if isempty(can), reason = 'no_bank_can_rise'; break; end                      % rule 5
        [~, k] = min(Vb(can)); k = can(k); dirn = +1;
    else                                                                              % rule 4
        can = find(idx > 1);
        if isempty(can), reason = 'no_bank_can_fall'; break; end                      % rule 5
        [~, k] = max(Vb(can)); k = can(k); dirn = -1;
    end
    PQ_prev = PQ;
    idx(k) = idx(k) + dirn; last = [k dirn];
    actions(end+1,:) = [banks(k) dirn];                                               %#ok<AGROW>
    [PQ, ev] = score(idx); trace(end+1) = PQ;                                         %#ok<AGROW>
end
s2.Q = current(idx);
s2.PQ_start = PQ_start; s2.PQ = PQ;
s2.n_actions = size(actions,1); s2.actions = actions;
s2.acceptable = PQ >= cfg.s2.theta_min;
s2.stop_reason = reason; s2.PQ_trace = trace;
s2.Qslack_start_kvar = Qs_start * cs.net.baseMVA * 1000;
    function Q = current(ix)
        Q = zeros(size(Qplan)); Q(banks) = S(ix);
    end
    function [pq, e] = score(ix)
        e = eval_solution(cs, cfg, lvl, current(ix));
        pq = fis_eval(fis, [e.x1 e.x2 e.x3], th);
    end
end
