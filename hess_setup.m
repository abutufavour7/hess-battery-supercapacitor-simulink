rng(1); W = 7200; ev = zeros(37,3);
for k = 1:25,  ev(k,:) = [randi([1 W-200]) randi([5 180]) randi([800 3000])]; end
for k = 26:37, ev(k,:) = [randi([1 W-10]) randi([4 6]) randi([2000 3000])]; end
pk = max(arrayfun(@(x) loadProfile(x,ev,1), 0:W-1));
scale = 6000/pk;

tau = 60;  dt = 1;  margin = 1.2;  Vsc = 100;
t = (0:7199)';  p = arrayfun(@(x) loadProfile(x,ev,scale), t);
a  = 1/(tau+1);
Pf = filter(a,[1 -(1-a)],p,(1-a)*p(1));
Ecum = cumtrapz(p-Pf)/3600;
Eswing_Wh = max(Ecum) - min(Ecum);
Emax = margin*Eswing_Wh*3600/0.75;
Emin = 0.25*Emax;
E0   = 0.9*Emax;
C    = 2*Emax/Vsc^2;

save('hess_params.mat','ev','scale','tau','dt','Emax','Emin','E0','C','Vsc');
fprintf('Saved. Supercapacitor: %.0f F at %.0f V, Emax %.0f Wh\n', C, Vsc, Emax/3600);
