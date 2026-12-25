function save_run(f, out) %#ok<INUSD>
%SAVE_RUN  Save one run to file (callable inside parfor).
save(f, 'out');
end
