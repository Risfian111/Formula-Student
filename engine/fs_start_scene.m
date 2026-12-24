function fs_start_scene(mdl)
% The 4 s test retains its flat tyre contact and open-loop pedal inputs.
% Only the World frame's anchored graphics change. Both World variants
% produce the same Ground signal on Obs. RACE selects CRG through the preset.
set_param([mdl '/World'],'popup_scene','CRG Hockenheim F');
assert(strcmp(get_param([mdl '/World'],'popup_scene'),'CRG Hockenheim F'));
end
