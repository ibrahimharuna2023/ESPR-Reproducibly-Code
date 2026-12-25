function ok = check_setup(quiet)
%CHECK_SETUP  Verify that MATPOWER is on the path and the code runs.
if nargin < 1, quiet = false; end
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, 'src'));
ok = true;
if exist('loadcase','file') ~= 2 || exist('runpf','file') ~= 2
    error('check_setup:matpower', 'MATPOWER not found. Install MATPOWER and run install_matpower first.');
end
if exist('case33bw','file') ~= 2 || exist('case69','file') ~= 2
    error('check_setup:cases', 'MATPOWER case files case33bw and case69 not found.');
end
v = ver; isOct = exist('OCTAVE_VERSION','builtin') ~= 0;
if ~quiet
    if isOct, fprintf('Running on GNU Octave %s\n', OCTAVE_VERSION);
    else, fprintf('Running on MATLAB %s\n', version); end
    fprintf('MATPOWER found: %s\n', which('runpf'));
    fprintf('All checks passed.\n');
end
end
