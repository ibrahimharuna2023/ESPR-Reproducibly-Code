function P = published_plans(casename)
%PUBLISHED_PLANS  Capacitor plans reported in the literature for the IEEE
%   33- and 69-bus systems, as checked for the Chapter 4 benchmark.
%   Each entry: method, source, external bus numbers, ratings (kVAr),
%   reported loss (kW, NaN if not yet checked) and a note.
%   Plans marked as not reproducible are kept so that the check itself can
%   be reported; do not use them as benchmarks.
P = struct('method', {}, 'source', {}, 'bus', {}, 'kvar', {}, 'reported_kW', {}, 'note', {});
switch casename
    case 'case69'
        P(end+1) = mk('TLBO', 'Sultana and Roy (2014)', [22 61 62], [300 1050 300], 146.80, 'reproduces');
        P(end+1) = mk('FPA', 'Tamilselvan et al. (2018)', [11 61 22], [450 1350 150], 145.86, 'reproduces exactly with constant-kVAr capacitors');
        P(end+1) = mk('FPA', 'Abdelaziz et al. (2016)', [21 61], [250 1250], 145.78, 'gives 147.03 kW as Tamilselvan et al. also found (147.04 kW)');
        P(end+1) = mk('MPSO case 1', 'Tahir et al. (2022)', [21 61 64], [320 1200 230], 144.79, 'reproduces within about 1.6 kW');
        P(end+1) = mk('MPSO case 2', 'Tahir et al. (2022)', [18 61], [300 1400], 145.27, 'reproduces within about 1.6 kW');
        P(end+1) = mk('GSA', 'Shuaib et al. (2015)', [26 13 15], [150 150 1050], 145.9, 'does not reproduce');
        P(end+1) = mk('Fuzzy-IBFOA', 'Kishore et al. (2018)', [65 60 10], [432 420 828], 143.97, 'does not reproduce');
    case 'case33bw'
        % Reported losses for these papers are on the 210.97 kW data variant,
        % in which line 7-8 is 1.7114 + j1.2351 ohm instead of 0.7114 + j0.2351.
        P(end+1) = mk('FPA', 'Tamilselvan et al. (2018)', [30 13 24], [900 450 450], 139.075, 'reproduces exactly on the 210.97 kW variant');
        P(end+1) = mk('MPSO case 1', 'Tahir et al. (2022)', [8 16 24 30 32], [320 340 500 660 380], 137.37, 'reproduces exactly on the 210.97 kW variant');
        P(end+1) = mk('MPSO case 2', 'Tahir et al. (2022)', [13 30], [425 1125], 141.23, 'reproduces within about 1 kW on the 210.97 kW variant');
        P(end+1) = mk('GSO', 'Shuaib et al. (2014)', [8 30 31], [900 760 250], 143.76, 'reproduces within about 0.5 kW on the 210.97 kW variant');
        P(end+1) = mk('GSA', 'Shuaib et al. (2015)', [13 15 26], [450 800 350], 134.5, 'does not reproduce on either data variant');
        P(end+1) = mk('Fuzzy-IBFOA', 'Kishore et al. (2018)', [18 30 25], [695 850 525], 131.78, 'does not reproduce');
end
end
function e = mk(method, source, bus, kvar, rep, note)
e = struct('method', method, 'source', source, 'bus', bus, 'kvar', kvar, 'reported_kW', rep, 'note', note);
end
