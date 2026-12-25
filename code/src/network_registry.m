function specs = network_registry(cfg)
%NETWORK_REGISTRY  Resolve cfg.networks into a list of network sources.
%   Each spec has fields: name (unique, filename-safe), kind ('matpower'
%   or 'csv') and source (case name, case-file path or CSV folder).
%   With cfg.networks = 'auto', the built-in benchmarks are combined with
%   every network found in cfg.network_dir:
%     - each sub-folder containing bus.csv and branch.csv
%     - each MATPOWER case file *.m
%   Entries whose name starts with '_' or '.' are ignored (templates).
if ischar(cfg.networks) && strcmpi(cfg.networks, 'auto')
    list = cfg.builtin_networks;
    d = cfg.network_dir;
    if exist(d, 'dir')
        ent = dir(d);
        for k = 1:numel(ent)
            nm = ent(k).name;
            if nm(1) == '_' || nm(1) == '.', continue; end
            p = fullfile(d, nm);
            if ent(k).isdir
                if exist(fullfile(p,'bus.csv'),'file') && exist(fullfile(p,'branch.csv'),'file')
                    list{end+1} = p; %#ok<AGROW>
                end
            elseif numel(nm) > 2 && strcmpi(nm(end-1:end), '.m')
                list{end+1} = p; %#ok<AGROW>
            end
        end
    end
else
    list = cfg.networks;
    if ischar(list), list = {list}; end
end
specs = struct('name', {}, 'kind', {}, 'source', {});
for k = 1:numel(list)
    src = list{k};
    if exist(src, 'dir')
        [~, nm] = fileparts(regexprep(src, '[\\/]+$', ''));
        kind = 'csv';
    elseif exist(src, 'file') == 2 && any(src == filesep | src == '/')
        [~, nm] = fileparts(src); kind = 'matpower';
    elseif exist(src, 'file') == 2
        nm = src; kind = 'matpower';
    else
        error('network_registry:notFound', 'Network source not found: %s', src);
    end
    nm = regexprep(nm, '[^A-Za-z0-9_]', '_');
    if any(strcmp({specs.name}, nm))
        error('network_registry:duplicate', 'Two networks share the name %s. Rename one.', nm);
    end
    specs(end+1) = struct('name', nm, 'kind', kind, 'source', src); %#ok<AGROW>
end
if isempty(specs), error('network_registry:empty', 'No networks found.'); end
end
