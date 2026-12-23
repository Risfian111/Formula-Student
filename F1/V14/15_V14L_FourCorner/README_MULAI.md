# F1 Grand Project V14L — Four-Corner Mechanical Assembly (R2025b)

**Status:** MATLAB source generated and statically reviewed. This package has **NOT** been executed in MATLAB R2025b; do not claim physics validated until MATLAB reports a successful solver run.

## What this is

A new Simscape Multibody test rig with **ONE shared, WORLD-FIXED rigid chassis** and four separately connected physical corner mechanisms. The four corners use the same scheme as V14D/V14F: simplified revolute wishbone equivalent pivots, upright spherical joints, fixed-length tuned toe constraint, wheel revolute, rigid pushrod with spherical joints, revolute rocker, physical Spring and Damper Force, direct coilover force output, Transform Sensor XYZ and exact +world Z external force.

Not included: real two-pivot wishbone arms, compliant bushings, anti-roll bar, heave spring, free chassis, tire contact, mechanical stops, validated aerodynamic loads or real ride height.

## Inputs and preload limitations

- Reads existing `04_Results/V14C2_Candidate_Hardpoints.csv` (all four sides); original points never modified.
- Reads **actual calibrated `NaturalLength`** from `04_Results/F1_V14K_FL_StaticPreload.slx` for FL. Your completed V14K gave approximately 317.2306 mm; the script does not hard-code this value.
- FR mirrors the calibrated FL length **as an unverified seed**, not a separate FR calibration.
- RL/RR lengths are **initial estimates**, from rear vs front assumed sprung corner loads and motion ratio 0.5808. Calibrate independently later.
- Assumes 642 kg sprung, 45% front and 55% rear, symmetric L/R, 140 kN/m spring, 1200 N s/m damping. These are design assumptions, not Red Bull specifications.
- Static force command for four wheels is a fixed-chassis **bench support force**, not a tire-road contact model. Chassis mass is *fixed* and does not dynamically transmit weight to the wheels.

## Installation

Extract the ZIP. Set MATLAB Current Folder to the extracted package folder, ensure V14K has no UNSAVED modifications, and run:

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first
INSTALL_V14L(root)
F1_V14L_preflight(root)
```

Then build the **one-model, four-corner shared chassis** and run both unloaded and loaded solver cases:

```matlab
F1_V14L_build(root,'ALL')
report = F1_V14L_run(root,'ALL');
```

**If the ALL builder or solver fails**, isolate the faulty corner without editing V14K:

```matlab
F1_V14L_build(root,'FR')
reportFR = F1_V14L_run(root,'FR');
F1_V14L_build(root,'RL')
reportRL = F1_V14L_run(root,'RL');
F1_V14L_build(root,'RR')
reportRR = F1_V14L_run(root,'RR');
```

You may also test FL separately with `'FL'`. Models are named `F1_V14L_ALL_FixedChassis.slx`, `F1_V14L_FR_FixedChassis.slx`, etc., in **04_Results**. Each is a separate new file, and a timestamped backup is made before replacing an earlier experimental V14L model. No other .slx is saved.

## What a pass proves

The 4 closed-loop suspension branches share one rigid fixed chassis, and **both** the unloaded and loaded cases compile and run. Direct sensors give wheel XYZ and coilover forces. Results in `04_Results/F1_V14L_ALL_FourCorner_Summary.csv`, `F1_V14L_ALL_Telemetry.csv`, `F1_V14L_ALL_Report.mat`, and `F1_V14L_ALL_Plots.png`.

A solver pass **does not certify** all four preload values or free-chassis static balance. Inspect `ErrorFromNominalPose_mm` and `HoldDrift_mmps`. A large error on FR/RL/RR is a calibration task, not necessarily an assembly failure.

## Engineering caution

This is a concept vehicle study. Link mounting brackets, actual F1 suspension topology, rocker ratios, tire road loads, anti-roll linkage, damping, bump stops and mass split must be validated before using results for real mechanical or safety decisions.
