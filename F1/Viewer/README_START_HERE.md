# F1 GRAND PROJECT V9 — MATLAB R2025b

## Ini bukan patch STL lagi

Paket ini dibuat sebagai proyek teknik terpisah dari `sm_car.slx` yang sudah jalan di komputer Anda. Arsitekturnya:

```
                       ┌────────────────────────┐
 throttle, brake, steer │    Driver / Controls   │
            ──────────>│    F1 Driver Profile   │
                       └───────────┬────────────┘
                                   │
                       ┌───────────v────────────┐
                       │ F1 Racing Dynamics     │
                       │ 14 continuous states   │
                       │ wheelbase 3.40 m       │
                       │ aero + tire + load     │
                       │ transfer + roll/pitch  │
                       └───────────┬────────────┘
                                   │ X,Y,Yaw + states
                     ┌─────────────┴──────────────┐
                     │                            │
              ┌──────v─────┐                ┌─────v────────────────┐
              │ MATLAB log │                │ Unreal bridge       │
              │ / plotting │                │ Simulink 3D blocks  │
              └────────────┘                │ (licensed/optional)  │
                                            └──────────────────────┘
```

**Scope:** 4-wheel nonlinear tire forces; x/y/yaw; longitudinal & lateral speed; body roll/pitch and damping; wheel angular speeds; simple rear-drive power limit and brake distribution; aerodynamic drag/downforce; track width and axle placement as actual model parameters. This is an engineering concept model with representative—not Red Bull factory—parameters.

**NOT included:** A validated F1 double-wishbone Simscape Multibody chassis, kinematic hardpoints, measured Pacejka MF tire file, F1 hybrid powertrain and ERS, a validated racing-line-optimized Hockenheim controller, custom Unreal F1 skeletal mesh, or a runnable `.uproject`. Those are substantial further engineering and asset tasks. Do not interpret Simulink model as FIA-certified or team-specific.

### Usage (MATLAB R2025b)

1. Extract ZIP.
2. In MATLAB, use **Current Folder** to select extracted `F1_Grand_Project_R2025b` folder.
3. Run `START_HERE`.
4. Run `build_F1_Simulink_R2025b` to generate `03_Simulink_Builder/F1_Racing_Dynamics_R2025b.slx` with physical wheelbase, mass, aero, tires and roll/pitch modes.
5. Run `run_F1_demo` for a 60-second acceleration, cornering and braking exercise; plots and MATLAB data saved in `08_Results`.
6. Run `run_F1_full_lap` to build the `Track` driver and simulate 220 seconds of closed-loop Hockenheim centerline following (572 points). This is a controller prototype and may leave the road on tight bends.
7. To set up Unreal, read `04_Unreal_Bridge/MANUAL_UNREAL_SETUP.md`, then run `f1_connect_unreal_R2025b`. This action needs Simulink 3D Animation and supported 3D scene assets. First validate with stock scene; custom track/Red Bull import remains separate.
8. If you need a temporary experimental *existing Simscape* vehicle parameter set, open your **working V8 Formula Student project**, then run `save_F1_candidate_from_workspace`; this creates a .MAT **candidate for inspection**, does not overwrite V8 and does not claim F1-rated tire/suspension.

### Parameter table

| Variable | Initial value | Status |
|---|---:|---|
| Wheelbase | 3.40 m | 2026 F1 rule maximum |
| Overall width | 1.90 m | 2026 rule limit |
| Tracks F/R | 1.60 / 1.56 m | concept assumption |
| Total mass | 770 kg | regulatory-era representative baseline |
| CG height | 0.32 m | concept assumption |
| Tire radii | 0.355 m | concept assumption |
| Roll stiffness | 220 kN m/rad | concept assumption |
| Pitch stiffness | 285 kN m/rad | concept assumption |
| Motor power cap | 600 kW | simplified equivalent input, not F1 hybrid |
| Peak mu | 1.7 | illustrative dry-racing-tire coefficient |

### Visual files

`07_Assets/F1_RedBull_V8_Reference.glb` is a previous CAD visual reference, **not** a mesh correctly rigged for an Unreal 4-wheel vehicle. Your V8 scenery/track `.stl` files are still in the older project. The **new model uses an independent state vector**, not V8's vehicle suspension links. `07_Assets/F1_2026_3p40m_Concept.glb` is a derived concept mesh stretched between axles to the 3.40 m wheelbase and has correctly located wheel objects, but is not a properly skinned/skeletal Unreal driving mesh.

### Testing and failures

- `test_F1_geometry_and_rhs` checks parameter consistency and vector output, not full Simulink integration.
- `run_F1_demo` compiles/runs via your local MATLAB session; send Diagnostic Viewer error if there are model-build issues.
- If MATLAB Function chart integration fails or Stateflow is unavailable, run `build_F1_legacy_Simulink_no_Stateflow` (uses R2025b deprecated Interpreted MATLAB Fcn; slower, Normal mode, no code generation). Do not alter V8 to work around it.
- This package was written and statically checked in a Python runtime without MATLAB R2025b; **no claim of having already executed Simulink/Unreal**.

### What to do next

Once the prototype model passes MATLAB checks, calibrate suspension hardpoints, tire curves and CG from a 2026-style F1 vehicle, create 3D wheel rig / Unreal scene and couple tire-ground forces. This is a nontrivial multidisciplinary project, not a simple visual conversion.

### Sources

- FIA dimensions: https://api.fia.com/system/files/documents/fia_2026_f1_regulations_-_section_c_technical_-_iss11_-_2025-02-26.pdf
- Formula Student Vehicle Templates: https://github.com/simscape/Formula-Student-Vehicle-Simscape
- MATLAB Simulation 3D Scene Configuration: https://www.mathworks.com/help/sl3d/simulation3dsceneconfiguration.html
- MATLAB Simulation 3D Vehicle with Ground Following: https://www.mathworks.com/help/vdynblks/ref/simulation3dvehiclewithgroundfollowing.html
- Simulink add_block: https://www.mathworks.com/help/simulink/slref/add_block.html

### Redistribution note

The Hockenheim centerline data, V8-derived concept CAD, and exported track GLB are based on the user-provided MathWorks Formula Student Vehicle Simscape project. Its upstream BSD-like licensing conditions are included in `07_Assets/MATHWORKS_SOURCE_LICENSE.md` and require use with MathWorks products/services.

### Unreal import files

- `07_Assets/F1_2026_3p40m_Concept.glb`: corrected static car geometry, separate wheel nodes but **not skinned/rigged**.
- `07_Assets/Hockenheim_F_V8_Decor_Concept.glb`: 4.57 km road + 16 groups of V8 scenery, static meshes. It is **not** a native Unreal project, does not include collision/lighting/material shaders.
- Convert/import with Blender or the R2025b-supported scene pipeline. Ensure units, axes, wheel bone hierarchy, collision, and X/Y/Yaw transforms match before running.
