# ILCA First Person Simulator

Godot 4 prototype for a non-arcade ILCA dinghy simulator. The boat is a `RigidBody3D`; player input changes trim, rudder, and crew position, while motion comes from applied aerodynamic and hydrodynamic forces.

## Run

Open this folder in Godot 4 and run `scenes/main.tscn`.

## Controls

- `A/D`: pull/push tiller, holds its angle until changed
- `W/S`: mainsheet in/out
- `Q/E`: move between center seat and hiking position
- `F`: cross to the opposite gunwale
- `Z/X`: outhaul ease/tighten
- `C/V`: cunningham ease/tighten
- `B/N`: vang ease/tighten
- `R`: place the boat on a beam reach
- `Esc`: release mouse
- `Tab`: capture mouse

## Main Scripts

- `scripts/environment/WindSystem.gd`: true wind, gusts, shifts, vertical gradient
- `scripts/boat/SailRig.gd`: apparent wind, sail angle of attack, lift/drag, trim effects
- `scripts/boat/HydroHull.gd`: buoyancy, hull drag, roll/pitch/yaw damping
- `scripts/boat/Foil.gd`: reusable daggerboard/rudder lift and drag
- `scripts/boat/ILCABoat.gd`: force aggregation and rigid body application
- `scripts/ui/DebugHUD.gd`: live tuning readout
