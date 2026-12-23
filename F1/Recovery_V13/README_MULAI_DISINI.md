# F1 HYBRID V13 — Simscape Multibody Physics + V12 Live Racing World

**Target: MATLAB / Simulink R2025b.**  This patch is an incremental integration of the user's existing working projects, not a replacement Formula 1 multibody vehicle.

## Apa yang benar-benar digabungkan

```
sm_car.slx (Simscape Multibody)
   Driver/Controller -> vehicle chassis, suspension, wheels, tire dynamics
                         |
                         v
         Visualization / Vehicle VehBus + Driver DrvBus (same sensors as Data for Unreal)
         [ xyz, rpy, ws, aCamber, aSteerWheel ]
                         |
              Bus Selector + numeric Mux
                         |
                         v
   F1_HYBRID_MULTIBODY_TO_V12 (Level-2 MATLAB S-Function)
                         |
                         v
              f1_hybrid_bridge.m
                         |
                         v
     V12 MATLAB 3D live world (full Hockenheim + crowded scenery)
```

In Hybrid mode, **sm_car.slx IS the only physics solver**. V9 14-state F1 dynamics is not run alongside it, preventing the incompatible approach of two physics solvers claiming authority over the same car. `Mechanics Explorer` still shows real Simscape mechanism; the V12 3D window renders it using the measured pose. The bridge does not feed forces, steering, or torques back to the physics model.

The animated F1 shell in V12 is still a **visual model**. The real Simscape template remains Formula Student until you modify physical wheelbase, suspension hardpoints, chassis mass and inertia, tire contact data, etc. There is no Unreal integration in this patch.

## Persyaratan

- MATLAB R2025b + Simulink + Simscape + Simscape Multibody.
- Installed working `sm_car.slx` in the Formula Student Simscape project root (the folder containing `SSVT_FSAE.prj`).
- V9 project with V11/V12 runtime installed, in `<V9 ROOT>/10_Phase3`, containing:
  - `f1_v11_viewer.m`
  - `assets/f1_v10_visual_assets.mat` (the dense V12 patch is fine).
- The official project must be opened and its initialization completed, as required for your normal working `sm_car` simulation.

## Instalasi, aman dengan backup

1. Stop semua simulasi. Save your changes to `sm_car` yourself if prompted.
2. Extract `F1_HYBRID_V13_R2025b.zip` to a separate folder.
3. Open MATLAB R2025b. Open the existing `SSVT_FSAE.prj` project first and let setup finish.
4. Set MATLAB Current Folder to the extracted V13 folder.
5. Run:

```matlab
INSTALL_F1_HYBRID_R2025b
```

The installer will discover the project roots when possible, otherwise prompt you to select:

- **Simscape project root** containing `sm_car.slx`, not a backup or ZIP parent folder.
- **V9 project root** containing `02_Dynamics` and `10_Phase3`, not the extracted V11/V12 ZIP folder.

An explicit invocation also works:

```matlab
INSTALL_F1_HYBRID_R2025b( ...
    'C:\\PATH\\TO\\Formula-Student-Vehicle-Simscape-25.2.4.12', ...
    'C:\\PATH\\TO\\F1_Grand_Project_R2025b')
```

It creates a dated copy of your original `sm_car.slx` under `F1_HYBRID_BACKUPS`. The physical model subsystems are not altered; only a passive observation block, scalar bus selectors, and numeric Mux are added under `sm_car/Visualization`.

## Validate

After install, MATLAB should be in the Simscape project root. Run:

```matlab
F1_HYBRID_CHECK
F1_HYBRID_AUDIT
```

`F1_HYBRID_CHECK` should report:

```text
Physical pose sensor    : 1
Hybrid sink block       : 1
Connected input ports   : 2 / 2
[PASS] Installation and connections exist.
```

If `F1_HYBRID_AUDIT` says `Vehicle` struct missing, open the original project and initialize a Vehicle configuration, then rerun the audit.

## Uji live simulator — first 20 seconds

```matlab
F1_HYBRID_RUN('Pace',1,'StopTime',20,'Scenery',true)
```

If it works, stop, then try 120 seconds:

```matlab
F1_HYBRID_RUN('Pace',2,'StopTime',120,'Scenery',true)
```

The live viewer title begins `F1 HYBRID V13`; it explicitly reads **MULTIBODY LIVE** in the HUD. From now on, the original Simscape car determines the car's trajectory.

If the car appears displaced from the V12 track, stop and run:

```matlab
F1_HYBRID_RUN('Pace',1,'StopTime',20, ...
    'Scenery',true,'Alignment','start')
```

This option anchors the initial Simscape pose to the V12 start line for visualization, so it is a **display alignment only**, not a correction of vehicle dynamics.

The wheel rotation signal is presumed to be in RPM (named `n` in the template). If the source configuration uses rad/s, change the visualization setting:

```matlab
F1_HYBRID_RUN('Pace',1,'StopTime',20,'WheelRateUnit','rad/s')
```

### Kontrol dalam mode Hybrid

**Penting:** steering/throttle/brake keys and sliders in the old V12 viewer **do not command the physical Simscape car**. They are disabled. Use the original `sm_car/Driver` and `sm_car/Controller` settings to change steering/acceleration/braking. The camera dropdown works as before.

## How to undo

```matlab
F1_HYBRID_REMOVE
```

This removes the passive bridge and saves the model. The original `sm_car.slx` is also preserved separately in `F1_HYBRID_BACKUPS` for full restoration if necessary. Never overwrite a model while it is running. To fully restore, close the model and restore the backed-up `sm_car.slx` manually.

## Realism: what remains for a true F1 multibody build

This first V13 milestone gives one shared source of pose and mechanical behavior, but **it does NOT convert FSAE mechanical geometry into an FIA 2026 F1 car**. The following is a coordinated engineering rebuild and requires test data:

1. Build a new **3.40 m wheelbase** chassis and front/rear axle positions (not just stretch an STL).
2. Use front and rear double-wishbone/pushrod or pullrod kinematics, specifying **hardpoints, tie rods, rocker pivots, spring/damper lengths and anti-roll systems** consistently.
3. Update **total mass, sprung and unsprung mass, CG, full inertia tensor**, and tire size/compound/force characteristics.
4. Calibrate **steering system, brake split, differential, aerodynamic maps and ride-height-sensitive downforce**.
5. Run static assembly checks, K&C tests, heave/roll/pitch sweeps, tire contact tests, straight-line maneuvers and cornering; check the change in yaw/roll/pitch, accelerations, wheel loads, lap time, stability.
6. Only after the physical model is stable should it be used as a predictive F1 dynamics model.

Unreal integration is a **separate** optional rendering stage once the required Simulink 3D Animation capabilities are installed and available. This patch does not require them.

## Common errors

- `sm_car.slx not found`: pick the exact folder containing this file.
- `V12 viewer not found`: select the *installed V9 root* with `10_Phase3`.
- `WrongModelOpen`: close the same-name model loaded from a different folder.
- `Dirty`: save the original changes yourself before installation.
- `f1_hybrid_sink_sfun not found`: add the Simscape project root to MATLAB path.
- `ViewerInit`: V12 scene not ready; confirm `f1_v11_viewer.m` and its assets in `10_Phase3`.
- `sm_car` error concerning libraries or Vehicle data: initialize the official Simscape project and use its original startup procedure first.
- Live V12 view not photorealistic: this is MATLAB graphics and STL-based geometry, not Unreal rendering.

### Validation status of this package

The `sm_car.slx` archive structure and names `Visualization/Data for Unreal` with outputs `xyz`, `rpy`, `ws`, `aCamber`, `aSteerWheel` were verified. MATLAB R2025b execution **has not been run in the authoring environment**; live compilation and dynamic correctness must be checked in your local MATLAB installation.
