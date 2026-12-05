function wearStats(ts, name)
Cap = 40;                                 % battery capacity, Ah
Ib  = squeeze(ts.Data); Ib = Ib(:);       % battery current, A
tt  = ts.Time(:);                         % time, s

Ipk  = max(abs(Ib));                      % peak current, A
Irms = sqrt(mean(Ib.^2));                 % RMS current, A
Ah   = trapz(tt, max(Ib,0))/3600;         % Ah discharged in the 2 h

fprintf('%s\n', name);
fprintf('  Peak current : %.1f A (%.2f C)\n', Ipk, Ipk/Cap);
fprintf('  RMS current  : %.1f A\n', Irms);
fprintf('  Ah per 2 h   : %.1f Ah\n', Ah);
end