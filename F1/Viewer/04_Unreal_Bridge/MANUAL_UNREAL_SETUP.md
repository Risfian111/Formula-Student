# Unreal Engine co-simulation — MATLAB R2025b

## What this package can and cannot do

`f1_connect_unreal_R2025b.m` constructs a separate Simulink model that **feeds X, Y and yaw** to the MathWorks **Simulation 3D Vehicle with Ground Following** block and adds **Simulation 3D Scene Configuration**. The physics engine remains the separate MATLAB Function-based F1 dynamics subsystem. This is a real Simulink signal path when the builder succeeds, but it does not magically create a custom Unreal `.uproject`, modify a scene in Unreal Editor, or convert the existing CRG Hockenheim track.

## Prerequisites

- MATLAB/Simulink R2025b, Simulink 3D Animation installed and licensed.
- Vehicle Dynamics Blockset optional, helpful for additional vehicle examples.
- To customize environments: the support package **Simulink 3D Animation Interface for Unreal Engine Projects** or the corresponding Vehicle Dynamics Blockset interface for Unreal Engine projects, compatible with R2025b. Use MathWorks Add-On Explorer to select correct version.
- Unreal Engine **version compatible with the R2025b support package**. Do not assume your latest Unreal Engine install is compatible. Consult MathWorks' R2025b package requirements.

## Procedure

1. Run `START_HERE` in MATLAB. Then `build_F1_Simulink_R2025b` and `run_F1_demo` to confirm the dynamics model works.
2. Run `f1_connect_unreal_R2025b` to construct a second model with the 3D blocks. If block discovery fails, open Simulink Library Browser and manually add **Simulation 3D Scene Configuration** and **Simulation 3D Vehicle with Ground Following** in the new model, connecting state indices 1, 2 and 3 respectively to X, Y, Yaw.
3. First run with a prebuilt 3D scene (Default Scenes). The first visualization will use a stock vehicle; this is an integration test, not the Red Bull custom asset yet.
4. Create or open your own **compatible** Unreal project using the installed support package. Import `07_Assets/F1_2026_3p40m_Concept.glb` (corrected 3.40 m wheelbase) via a conversion pipeline (Blender -> FBX or other format required by your Unreal build); this model is a visual reference only and is not a fully rigged 4-wheel skeletal mesh.
5. Build a custom *rigged* 4-wheel F1 vehicle mesh. In Unreal, set chassis-to-wheel locations consistent with `f1_parameters_2026.m`: wheelbase 3.40 m, front track 1.60 m, rear track 1.56 m. Match mesh wheel nodes to the simulation actor requirements; use the mesh path in the Unreal Content Browser.
6. Change 3D Scene Configuration source to **Unreal Editor** or the built executable; configure the project, scene, cameras, and actor mesh. Import `07_Assets/Hockenheim_F_V8_Decor_Concept.glb` as static road/decor meshes, then configure collision, lighting, road materials, and actor placements in Unreal; this is not a ready-to-run `.uproject`. The current Visual V8 STL assets are *Multibody scenery*, NOT an Unreal level.
7. IMPORTANT: coordinate systems and yaw sign may need transformation. The new dynamics uses x-forward/y-left/z-up; MathWorks 3D vehicle defaults use specific SAE/scene conventions. If yaw turns backward, convert through a Simulink Gain (+/-1) and, if necessary, transform Y; verify with a 90-degree simple turn before testing a full lap.
8. For a high quality view, create chase, onboard, TV turn cameras in the Unreal Editor; configure road material, sky, kerbs, barriers, crowd as native Unreal meshes. Do not expect Multibody Explorer to render like Unreal.

## Known limitations

- Ground Following sets ground elevation/roll/pitch based on terrain; the standalone F1 dynamics model computes roll and pitch separately but this bridge currently sends only X, Y, Yaw. Thus Unreal car pitch/roll are terrain-following, not coupled suspension motions yet.
- Unmodified 3D Vehicle block may display a default Formula Student vehicle; custom Red Bull mesh/rigging is a separate asset production step.
- No Hockenheim Unreal project or compiled executable is bundled.
- MathWorks integration blocks require a compatible licensed release. This package was authored and statically checked without an installed MATLAB R2025b session.

Official docs: https://www.mathworks.com/help/sl3d/simulation3dsceneconfiguration.html and https://www.mathworks.com/help/vdynblks/ref/simulation3dvehiclewithgroundfollowing.html
