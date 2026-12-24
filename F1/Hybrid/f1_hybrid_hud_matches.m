function tf = f1_hybrid_hud_matches(value)
%F1_HYBRID_HUD_MATCHES Robust SCALAR logical for multiline HUD content.
% Accepts char row/matrix, string scalar/array, and cellstr.
% Only the FIRST line is evaluated; returns scalar logical in all cases.
tf = false;
if iscell(value)
    if isempty(value), return; end
    value = value{1};
end
if isstring(value)
    if isempty(value), return; end
    % Critical V13.3a fix: string is NOT char; convert first element.
    value = char(value(1));
end
if ~ischar(value) || isempty(value), return; end
line = strtrim(value(1,:));
tf = logical(startsWith(line,'SIM  ') || startsWith(line,'MULTIBODY LIVE'));
end
