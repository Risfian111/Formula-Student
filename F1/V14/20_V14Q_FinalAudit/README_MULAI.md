# V14Q — Final Engineering Audit (MATLAB R2025b)

## Purpose

This package **does not build another car model**. It audits the already successful V14M, V14N, V14O and V14P reports, explicitly distinguishes solver success from validation readiness, and offers an optional 8-second transient-settling test for selected problem cases. It does not modify SLX models or original reports.

## Steps

1. Extract the ZIP and set MATLAB Current Folder to the extracted folder.
2. If `root` is missing (e.g. after reopening MATLAB), set it to the **existing** V14 project directory that contains `04_Results`, for example:

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first
```

3. Run:

```matlab
INSTALL_V14Q(root);
audit = F1_V14Q_audit(root);
```

4. Optional, strongly recommended for drift diagnosis (runs **five more 8-second Simscape simulations**):

```matlab
holdReport = F1_V14Q_extended_hold(root);
```

## Expected output

- `04_Results/F1_V14Q_Gate_Checklist.csv`
- `04_Results/F1_V14Q_Key_Metrics.csv`
- `04_Results/F1_V14Q_Audit_Report.mat`
- Optional: `04_Results/F1_V14Q_Extended_Hold.csv` and `.mat`

**Safety**: no SLX model save or edits, no hardpoint modification. The optional hold test loads V14P for read-only simulation with temporary SimulationInput variables.

## Important engineering restrictions

- V14P provides relative **wheel-frame orientation**, which is not a certification of actual tire camber/toe with complete steering geometry.
- The V14P 3.4–3.9s hold had maximum reported differential drift around 2.15 mm/s: the selected extended-hold test helps determine whether this settles. The 0.10 mm/s review threshold is a chosen analysis gate, NOT a manufacturer tolerance.
- The rear AABB side gap around -42.7 mm is an **overlap warning**, not proven contact. Real longitudinal position, chassis CAD, wheel widths and swept surfaces must be checked in a 3D interference tool before geometric clearance can be passed.
- V14O soft stop lets travel exceed +/-20 mm; this is not a mechanical hard limit.
- Existing wishbones are still equivalent simplified links. Two-pivot A-arms, caster/KPI, steering rack and tire compliance require proper physical validation.
- Fixed chassis simulations are NOT full-vehicle ride-height, ground-contact or lap-physics validation.

A successful V14Q audit should report **PASS** for the data and fixed-rig milestones but **HOLD/OPEN** for unresolved readiness gates. Do not override the gates to force a pass.
