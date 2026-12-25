function thd = thd_check(cs, cfg, Qcand) %#ok<INUSD>
%THD_CHECK  Harmonic compliance check (Section 3.10.2).
%   No harmonic source data exist for the benchmark networks, so THD is
%   reported as not assessed (NaN). If harmonic data become available,
%   implement the harmonic power flow here and return the maximum bus
%   voltage THD in percent.
if cfg.harmonics.available
    error('thd_check:notImplemented', 'Harmonic data flagged as available but no harmonic model has been implemented.');
end
thd = NaN;
end
