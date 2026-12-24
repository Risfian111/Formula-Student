# F1 V14O — Independent Wheel Travel & Progressive Soft Stops (MATLAB R2025b)

**Input:** your already calibrated `F1_V14M_ALL_StaticCalibrated.slx`, accepted `F1_V14M_Report.mat`, and V14N solver-pass report `F1_V14N_Report.mat` in the main project's `04_Results` directory. **No prior project file is modified.** V14O copies the model and backs up its own prior build.

## Run in MATLAB

If MATLAB lost the workspace variable `root`, set it again:

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first
```

Point Current Folder to the extracted `F1_V14O_Physical_Stops_And_Clearance_R2025b` package, then:

```matlab
INSTALL_V14O(root)
F1_V14O_preflight(root)
F1_V14O_build(root)
report = F1_V14O_run(root);
screening = F1_V14O_clearance_screen(root);
```

Do not reinstall or rebuild if the new model already builds successfully; only run analysis. Keep the accepted V14M and V14N originals.

## What V14O DOES

- Copies V14M to `04_Results/F1_V14O_ALL_SoftTravelStops.slx`.
- Retains four calibrated coilovers and four wheel-center Transform Sensors.
- Adds world-Z **soft penalty forces** on the wheel and an equal/opposite force on the fixed chassis for each corner (i.e., mechanical reaction forces, not kinematic position clamps).
- A stop is inactive while relative wheel-center Z is within its static position plus/minus 20 mm. Past this illustrative threshold, the stop applies `F = -K1*p - K3*p^3`, where signed penetration `p` is relative to the closest bound; `K1=150000 N/m` and `K3=3e9 N/m^3` are **unvalidated design assumptions**. The pre-existing coilover supplies viscous damping; this added stop has no independent impact damping.
- Tests **one corner at a time**, while other three nominal support loads remain unchanged. Uses offset forces `+600, +1150, -600, -1150 N` per corner. For each large perturbation, also tests the same model with stop gains set temporarily to zero, for an on/off comparison.
- Logs direct 3D wheel-center position, direct coilover force (on the original V14M sensor), soft-stop force, solver responses and conservative lateral travel in the CSV files.

## What V14O DOES NOT do

- Stop forces are **surrogate world-Z penalty-force boundaries**. They are **not actual material contact**, CAD interference, clearance proof, rigid hard joint stops, tire-road contact, or a validated F1 legal/setup limit. No collision geometry is included.
- Chassis is still fixed; balance and free-body moments have NOT been validated.
- The clearance screen compares nominal tire width against the **axis-aligned bounding box (AABB)** of the simplified chassis, subtracting measured lateral shift. This is useful as a **flag** for inspection and can give false positives or negatives. It is **not a minimum surface-to-surface distance**. It cannot certify arm, upright, pushrod or rocker clearance.
- Parameters (body dimensions, tires, spring stiffness, stop properties, load split, road) remain illustrative.

## Acceptance criteria

**Confirmed by MATLAB:** every sim completes, direct position and stop force data are finite. Confirm physically that the stop force has the proper sign, and compare end-stop ON/OFF travel. *An absence of stop engagement is a CHECK, not a PASS for end-stop functionality.* Hold drift and activation must be read from the report, not assumed. The `screening` table is never a clearance certificate.

## Common errors

If MATLAB prints `root requires Symbolic Math Toolbox`, the workspace variable `root` is missing; define the path above. No Symbolic Math Toolbox is required.

If the `Position_Converter` signal shape is not 3 components, inspect the `FL_Position_Converter`/`FL_Wheel_Transform_Sensor` pair before changing the model.

If Simscape cannot converge at ±1150 N, that is a valid test limitation. Use lower forces (edit `F1_V14O_config.m`) and treat end-stop activation as unverified; do not invent a PASS.

Outputs go into `04_Results/F1_V14O_*`. A later stage must add true geometry contacts, camber/toe sweep and physically grounded mechanical clearances before declaring a complete suspension.
