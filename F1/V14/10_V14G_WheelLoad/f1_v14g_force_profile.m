function [t,fm,pulse]=f1_v14g_force_profile(peakUpward_N,duration_s)
% f1_v14g_force_profile: smoothed upward load at a moving wheel-centre frame.
% Internal Force: negative signed magnitude = attraction toward the chassis
% anchor located above the wheel. Thus near-vertical upward at wheel centre.
if nargin<1||isempty(peakUpward_N),peakUpward_N=450;end
if nargin<2||isempty(duration_s),duration_s=1.2;end
validateattributes(peakUpward_N,{'numeric'},{'real','finite','scalar','>=',0,'<=',1000});
validateattributes(duration_s,{'numeric'},{'real','scalar','>=',1.0});
t=(0:0.005:duration_s)';
pulse=zeros(size(t));
rise=[.30 .40];fall=[.70 .85];
i=t>=rise(1)&t<rise(2);
pulse(i)=smooth01((t(i)-rise(1))/diff(rise));
i=t>=rise(2)&t<=fall(1);
pulse(i)=1;
i=t>fall(1)&t<=fall(2);
pulse(i)=1-smooth01((t(i)-fall(1))/diff(fall));
fm=-peakUpward_N*pulse; % negative = attractive = upward, if anchor above
end
function a=smooth01(x)
a=x.^2.*(3-2*x);
end
