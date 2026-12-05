function p = loadProfile(t, ev, scale)
p = 1500 + 300*sin(2*pi*t/3600);
if mod(t,1200) < 600, p = p + 150; end
if mod(t,1500) < 300, p = p + 1500; end
for k = 1:size(ev,1)
    if t >= ev(k,1) && t <= ev(k,1)+ev(k,2)
        p = p + ev(k,3);
    end
end
p = max(p,300)*scale;
end