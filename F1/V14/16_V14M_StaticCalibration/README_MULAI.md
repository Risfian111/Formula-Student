# F1 V14M — Four-Corner Static Preload Calibration (MATLAB R2025b)

**Scope:** Experimental fixed-chassis four-corner Simscape Multibody suspension derived from a validated `F1_V14L_ALL_FixedChassis.slx`. It is **not** F1 ride-height certification, tire-ground contact, or full vehicle static equilibrium.

## Installation and execution

1. Extract this folder, set MATLAB Current Folder to the extracted `F1_V14M_FourCorner_Calibration_R2025b` folder.
2. Ensure variable `root` contains your ORIGINAL V14 project root (the one with `04_Results`). If necessary:

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first
```

3. Run:

```matlab
INSTALL_V14M(root)
F1_V14M_preflight(root)
F1_V14M_build(root)
report = F1_V14M_run(root);
```

**Model name:** `04_Results/F1_V14M_ALL_StaticCalibrated.slx`.

**Results:** `F1_V14M_Calibration_Trials.csv`, `F1_V14M_Final_Summary.csv`, `F1_V14M_Report.mat`, and a comparison PNG in `04_Results`.

## Calibrated quantity and criteria

- Four independent coilover `NaturalLength` values, initialized from the existing V14L model.
- Exactly world Z support loads from existing V14L (FL/FR 1417.05 N, RL/RR ~1731.95 N), based on unverified 642 kg sprung mass and 45% front distribution.
- Target each measured Transform Sensor wheel Z to nominal assembly pose extracted from the tuned hardpoint CSV.
- Accept only when all four wheel-position errors are <= **0.05 mm** and hold-time drifts <= **0.10 mm/s**. These are numerical calibration criteria, not verified mechanical tolerances.
- Sensitivity probe: +0.30 mm to all spring natural-length parameters (fixed chassis makes each branch independent); then damped corrections. Runs `Simulink.SimulationInput` so trials do not overwrite source SLX.
- Only if all four corners pass, save NaturalLength parameters into the **new V14M copy**. Earlier models are never modified.

## Important limitations

- Mechanical geometry still uses simplified wishbones (single pivot equivalent) and Distance Constraint toe link.
- There is no tire/road contact, no six-DOF free chassis, no measured mass split, and no physical bump/rebound stops.
- `NaturalLength - nominal length` is an **approximate nominal preload parameter**. It is not necessarily the real spring compression at the simulated equilibrium.
- Independent corners on a fixed chassis do not capture roll/pitch or load transfer; full vehicle configuration remains pending.
- V14M MATLAB scripts have been checked by static inspection but **not executed in MATLAB R2025b** here. Solver success must be confirmed in your local install.

## If MATLAB reports an error

Do not run the installer again without need; send the complete `F1_V14M_build` or `F1_V14M_run` log. A previous V14M destination is backed up before overwriting. Original V14L ALL remains untouched.
