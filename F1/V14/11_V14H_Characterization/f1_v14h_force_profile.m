function [t,fm,upward,pulse]=f1_v14h_force_profile(force_N)
% Long-hold command for the already-validated V14G Internal Force block.
% Signed command is negative: attractive force towards anchor above the wheel.
% This force direction is NEAR vertical, not exact world-Z.
if nargin<1||isempty(force_N),force_N=450;end
validateattributes(force_N,{'numeric'},{'real','finite','scalar','>=',0,'<=',1000});
t=(0:0.01:3.00).';
pulse=zeros(size(t));
rise=[0.30 0.60]; fall=[2.25 2.55];
idx=t>=rise(1)&t<rise(2);
s=(t(idx)-rise(1))/diff(rise);
pulse(idx)=s.^2.*(3-2*s);
pulse(t>=rise(2)&t<=fall(1))=1;
idx=t>fall(1)&t<fall(2);
s=(t(idx)-fall(1))/diff(fall);
pulse(idx)=1-s.^2.*(3-2*s);
upward=force_N*pulse;
fm=-upward;
end
