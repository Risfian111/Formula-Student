function dx = f1_rhs_interpreted(z)
% Compatibility entry point for Interpreted MATLAB Fcn block.
z=z(:);
P=f1_parameters_2026();
dx=f1_rhs_core(z(1:14),z(15:17),P);
end
