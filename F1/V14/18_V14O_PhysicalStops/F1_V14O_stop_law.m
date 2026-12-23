function F=F1_V14O_stop_law(z,zStatic,bumpLimit,reboundLimit,k1,k3)
% Reference analytic force law, also used to unit-test builder's structure.
% z, zStatic, limits in m. Positive Z upward (relative chassis).
% Applies reaction opposing travel beyond allowable dead zone.
assert(all(isfinite([zStatic,bumpLimit,reboundLimit,k1,k3])) && ...
    bumpLimit>0 && reboundLimit>0 && k1>0 && k3>=0, ...
    'Invalid soft-stop parameters.');
zmax=zStatic+bumpLimit;zmin=zStatic-reboundLimit;
p=zeros(size(z));
selHi=z>zmax;selLo=z<zmin;
p(selHi)=z(selHi)-zmax;p(selLo)=z(selLo)-zmin;
F=-k1.*p-k3.*p.^3;
end
