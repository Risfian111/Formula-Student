# F1 Grand Project V14R2C — isolated force-driven rack test

## Installation

1. Extract this patch **into the actual `F1_V14_Multibody_Engineering_R2025b` project root** (the folder containing `04_Results`, `25_V14R2B_PhysicalRack`, and `START_F1_V14.m`). A new `26_V14R2C_ForceRack` folder appears. Do not copy anything into `Official_Base` or the Formula Student templates.
2. In MATLAB R2025b, **close V14R2B and R2C without saving unsaved changes**. Select the V14 root as Current Folder.
3. Run:

```matlab
root = pwd;
addpath(fullfile(root,'26_V14R2C_ForceRack'));
root = F1_V14R2C_setup(root);
info = F1_V14R2C_build(root);
zero = F1_V14R2C_run(root,'ZERO');
```

Only if **zero solver completes**, run:

```matlab
short = F1_V14R2C_run(root,'SHORT');
```

Only if `short.solverCompleted`, `short.rackMotionFollowedCommand`, `short.sampledTireChassisClearancePass`, and `short.yawWithinPreliminaryAnalyticTolerance` are all true, run:

```matlab
full = F1_V14R2C_run(root,'FULL');
```

## What the patch does

- Copies `04_Results/F1_V14R2B_ALL_PhysicalRack.slx` **to a distinct new file**: `04_Results/F1_V14R2C_ALL_ForceRack.slx`.
- Removes the old prescribed-motion Simulink-PS converter, sets `TorqueActuationMode=InputTorque`, `MotionActuationMode=ComputedMotion` on the Prismatic Joint, and dynamically locates the physical force input port.
- Uses the existing Transform Sensor translation Y to close a basic PD loop (Kp=12000 N/m, Kd=200 Ns/m), derivative filter tau=0.03 s, force saturator ±250 N.
- Preserves R2B geometry and all inherited FL/FR ideal Distance Constraints and suspension submodels.
- Logs force, rack translation and steering response; writes new R2C reports *only when the requested run completes*.

## Safe rollback

R2C is a clone; no overwrite of the source SLX is performed. The builder **refuses to overwrite an existing R2C SLX**. To abandon the experiment, close the R2C model without saving and keep the original R2B model as baseline. Do not delete or overwrite the V14R1, V14R2B, V14Q3, V13 or `sm_car` files.

## Honest validation status

This patch has been statically reviewed against the uploaded MATLAB source scripts and Simulink model XML, but **has not been executed inside MATLAB/Simscape**. The force-driven approach removes a prescribed-motion constraint; it **does not prove** that the inherited closed kinematic linkage has a free DOF. A force-saturated or stationary rack after a solver pass means additional kinematic analysis is required. Do **not** escalate Kp/force arbitrarily before diagnosing DOF and assembly. Only use the next gate after actual R2025b solver results.

**First return:** Copy the MATLAB Command Window output of `info = F1_V14R2C_build(root)` and `zero = F1_V14R2C_run(root,'ZERO')`. We will use those *specific outputs* to make the next surgical correction.
