function run_all(matpower_dir, skip_table3)
%RUN_ALL  Reproduce every table of the paper in MATLAB and compare with it.
%
%   run_all                    MATPOWER already on the path
%   run_all('C:\matpower8.1')  add MATPOWER from that folder first
%   run_all(dir, true)         skip the 10-20 minute Table 3 benchmark
%
%   Steps:
%     1. 41 unit tests of the study code (power flow against MATPOWER, statistics)
%     2. Tables 1 and 2 with the study code            (code/reproduce_table2.m)
%     3. Tables 1 and 2 again from the CSV files alone (verification/verify_from_csv.m)
%     4. Table 3 benchmark, 30 seeds per method        (code/reproduce_table3.m)
%   Each published number is compared with the paper and marked OK or DIFFERS.
%   Results are written to code/results/.
if nargin < 1, matpower_dir = ''; end
if nargin < 2, skip_table3 = false; end
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'code'), fullfile(root, 'code', 'src'), fullfile(root, 'code', 'tests'), ...
        fullfile(root, 'verification'));
setup_matpower(matpower_dir);
nbad = 0;

fprintf('\n==== Step 1. Unit tests ====\n');
verify_all;

fprintf('\n==== Step 2. Tables 1 and 2 (study code) ====\n');
T2 = reproduce_table2();
% Table 2, standard-data losses and gaps as published, in the order of src/published_plans.m
% (33-bus: Tamilselvan, Tahir 1, Tahir 2, Shuaib GSO, Shuaib GSA, Kishore;
%  69-bus: Sultana and Roy, Tamilselvan, Abdelaziz, Tahir 1, Tahir 2, Shuaib GSA, Kishore)
std_kW = [134.30 131.22 136.08 136.20 181.72 145.62 147.25 145.66 148.88 146.42 146.90 226.75 159.18];
gap_kW = [0.00 0.01 0.77 0.48 57.03 13.84 0.03 0.00 1.25 1.63 1.63 80.85 11.79];
nbad = nbad + check('Table 2 standard-data losses (kW)', cell2mat(T2(:, 9))', std_kW, 0.005);
nbad = nbad + check('Table 2 reproduction gaps (kW)',     cell2mat(T2(:, 8))', gap_kW, 0.005);

fprintf('\n==== Step 3. Independent check from the CSV files ====\n');
verify_from_csv;

if ~skip_table3
    fprintf('\n==== Step 4. Table 3 benchmark (10 to 30 minutes) ====\n');
    S = reproduce_table3();
    fprintf('\nTable 3 compared with the paper:\n');
    want = {'case33bw','PSO',              [131.53 134.88 2225 0], 28;
            'case33bw','PSO-HS',           [133.21 135.39 2175 0], NaN;
            'case69',  'PSO',              [145.56 146.78 2275 1], 29;
            'case69',  'PSO-HS',           [144.85 146.60 2250 2], NaN};
    for k = 1:size(want, 1)
        r = find(strcmp(S(:,1), want{k,1}) & strcmp(S(:,2), want{k,2}));
        got = [S{r,3} S{r,4} S{r,5} S{r,6}];
        nbad = nbad + check(sprintf('%s %s best, median, median kVAr, runs below best', want{k,1}, want{k,2}), got, want{k,3}, 0.005);
        fprintf('    plans dominated by a published plan: %d of 30 (paper: 28 to 29)\n', S{r,8});
    end
    lo = {'case33bw', 129.69, 0.12; 'case69', 143.62, 0.18};
    for k = 1:2
        r = find(strcmp(S(:,1), lo{k,1}) & strcmp(S(:,2), 'Loss-only search'));
        nbad = nbad + check([lo{k,1} ' loss-only search (kW)'], S{r,3}, lo{k,2}, 0.005);
        r = find(strcmp(S(:,1), lo{k,1}) & strncmp(S(:,2), 'Signed-rank', 11));
        nbad = nbad + check([lo{k,1} ' signed-rank p, PSO vs PSO-HS'], round(S{r,3}*100)/100, lo{k,3}, 0.005);
    end
end

fprintf('\n==== Summary ====\n');
if nbad == 0
    fprintf('Every checked number matches the paper.\n');
else
    fprintf('%d check(s) DIFFER from the paper. Correct the paper or the code before submitting.\n', nbad);
end
fprintf('Results: %s\n', fullfile(root, 'code', 'results'));
end

function bad = check(label, got, want, tol)
ok = numel(got) == numel(want) && all(abs(got - want) <= tol);
if ok, tag = 'OK     '; else, tag = 'DIFFERS'; end
fprintf('  [%s] %s\n', tag, label);
if ~ok
    fprintf('            paper: %s\n            code:  %s\n', mat2str(want, 6), mat2str(round(got*100)/100, 6));
end
bad = ~ok;
end

function setup_matpower(d)
if ~isempty(d)
    if ~exist(d, 'dir'), error('run_all:matpower', 'Folder not found: %s', d); end
    sub = {'lib', 'data', fullfile('mips','lib'), fullfile('mp-opt-model','lib'), ...
           fullfile('most','lib'), fullfile('mptest','lib')};
    for k = 1:numel(sub)
        p = fullfile(d, sub{k});
        if exist(p, 'dir'), addpath(genpath(p)); end
    end
end
if exist('case33bw', 'file') ~= 2 || exist('runpf', 'file') ~= 2
    error('run_all:matpower', ['MATPOWER was not found. Install it from https://matpower.org, ', ...
        'then either run install_matpower once, or call run_all(''<MATPOWER folder>'').']);
end
fprintf('MATPOWER found: %s\n', fileparts(which('runpf')));
end
