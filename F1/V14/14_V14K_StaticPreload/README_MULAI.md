# F1 V14K — Static Ride-Position & Coilover Preload Calibration (R2025b)

## What this package ACTUALLY calibrates

A **fixed-chassis single-front-left bench rig**, cloned from your solver-validated **V14J** model. A smooth wheel support force is applied **exactly along +World Z** at the wheel-center frame. A **real Transform Sensor** measures wheel-center Z relative to the fixed chassis. A **real Spring and Damper Force sensor** measures coilover force. Numerical trials change **NaturalLength** (the zero-force spring length) in a `SimulationInput`, until the loaded suspension approaches a specified wheel-center relative position.

**This does NOT simulate a free chassis, tire–road contact, ride height above asphalt, real aero loading, or a measured F1 corner weight.** It selects a *bench-equivalent spring setting*. The physical chassis and real static ride height can only be calibrated after modeling wheel contact + correct sprung/unsprung mass and geometry.

## Before running

- MATLAB R2025b with Simscape Multibody and Simulink.
- Existing **original** project folder with `04_Results`.
- Passed source `04_Results/F1_V14J_FL_ExactWorldZ.slx` (five load cases pass).
- `04_Results/V14C2_Candidate_Hardpoints.csv`.
- Installed V14F dependencies under `09_V14F_Physical`.

## Running

Extract the ZIP and set MATLAB **Current Folder** to the extracted `F1_V14K_Static_RideHeight_Preload_R2025b` folder.

```matlab
% Reuse your existing root variable from V14J:
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first

INSTALL_V14K(root)
C = F1_V14K_config(root)
F1_V14K_preflight(root)
F1_V14K_build(root)
report = F1_V14K_run(root)
```

If the same `root` variable already exists, do not retype it. Always pass it explicitly to avoid the path issues from V14J.

**No need to rerun V14J**. Install copies scripts into `14_V14K_StaticPreload`. Build copies the source V14J `.slx` into `04_Results/F1_V14K_FL_StaticPreload.slx`, backing up a previous V14K before replacing it. The runner modifies/saves **only the V14K copy** when calibration criteria are met. All other models untouched.

## Initial engineering assumptions (EDIT `F1_V14K_config.m`)

| Parameter | Default | Source/limit |
|---|---:|---|
| Total mass | 770 kg | Previous prototype design hypothesis, **not** applied to rig |
| Sprung mass | 642 kg | Previous prototype assumption, **not** applied as a chassis mass in V14K |
| Front sprung fraction | 45% | **NEW ASSUMPTION, NOT MEASURED** |
| Sprung support force per front corner | 1,417.0 N | 642 × 0.45 × 9.81 / 2 |
| Spring stiffness | 140,000 N/m | V14F assumed value |
| Damper coefficient | 1,200 N·s/m | V14F assumed value |
| Nominal coilover eye-eye length | ~303.4 mm | From existing V14F hardpoints, evaluated at runtime |
| Estimated motion ratio | 0.5808 | Earlier simulation: local assumption (may vary with position) |
| Nominal direct wheel rate | 48.205 N/mm | Prior V14J, measured only across 0–600 N |
| Initial preload estimate | ~17.4 mm | First guess only, **NOT final** |
| Target wheel Z | initial assembled pose | Relative to fixed chassis, not road clearance |
| Search bounds | natural length −5 mm to +40 mm from nominal | Numerical bounds only, not physical stroke limit |
| Target tolerance | ±0.5 mm, drift ≤0.30 mm/s | Analysis acceptance thresholds |

For correct full-vehicle static model, derive true front-corner wheel load from actual mass distribution, include unsprung masses, wheel/tire geometry, gravity and real road normal reactions. The 1.417 kN is an **equivalent load to probe the suspended corner** and not a verified track weight.

## How search works

1. Simulate unloaded with natural length at nominal, record **initial** assembly Z as neutral reference (not unloaded sag).
2. With target upward world-Z load, simulate several natural lengths. The first guess is `nominal + F/(k × MR)`.
3. At `3.40–3.90 s`, evaluate mean direct wheel Z and average speed drift; update length with bounded secant iterations, maximum 9 trials.
4. Accept ONLY if mean Z error ≤0.5 mm AND hold drift ≤0.30 mm/s.
5. If accepted, run additional loads `Ftarget±150 N`, compute local load-vs-Z slope, then save calibrated natural length to **V14K copy**.
6. Otherwise keep the uncalibrated V14K source model and save diagnostic CSV. Do not claim a calibrated suspension.

## Outputs in `04_Results`

- `F1_V14K_FL_StaticPreload.slx` (new isolated model)
- `F1_V14K_Preload_Search.csv`
- `F1_V14K_Local_Static_Sweep.csv` (only if calibrated)
- `F1_V14K_Static_Calibration_Report.mat`
- `F1_V14K_Static_Preload_Plots.png`

## How to interpret

- `NominalPreload_mm` = `NaturalLength − nominal eye distance`. Positive means spring **compressed at nominal eye-to-eye distance**; true installed equilibrium compression may differ.
- `targetStaticWheelZ_m` = fixed-chassis-to-wheel-center vertical coordinate target, NOT aerodynamic ride height/ground clearance.
- `bestSensedCoiloverForce_N` = signed force measured **directly** by Simscape. Positive repulsive; negative attractive.
- `localWheelRate_Npermm` = local simulated support-force gradient after preload, NOT full F1 ride stiffness.
- Real bump/rebound reserve and mechanical stops remain unverified until actual joint limits and tires are modeled.

## Troubleshooting

- If `f1_v14f_config` not found, execute `INSTALL_V14K(root)` from the extracted folder again. Verify original project's `09_V14F_Physical` folder exists.
- If model is loaded, close `F1_V14J_FL_ExactWorldZ` and `F1_V14K_FL_StaticPreload` before building; unsaved edits are not discarded.
- If high load fails to assemble or sim diverges, **do not increase force blindly**. Review hardpoint range and solver; edit assumptions, trial bounds, or use a smaller `frontSprungLoadFraction` only when grounded in real data.
- If drift stays high despite accurate position, increase **simulation settling time** and hold times together; do not relax drift threshold just to force a PASS.

## References

- MathWorks: Spring and Damper Force — `Natural Length`, `Sense Force`.
- MathWorks: External Force and Torque — `Force Resolution Frame = World` and force-Z physical input.

**This package has been structurally inspected; the physics builder/solver must be verified in your MATLAB R2025b installation.**
