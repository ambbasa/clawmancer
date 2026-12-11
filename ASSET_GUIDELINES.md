# Clawmancer `@papercraft` Asset & Visual Craft Guidelines

Every terrain structure, machine, prop, item, skill orb, chest, and unit added to **Clawmancer** MUST strictly follow this handcrafted `@papercraft` standard. **Never use bare untextured primitives (plain `BoxMesh`/`SphereMesh`/`CylinderMesh` with flat colors) for any visible game asset.**

## 1. Material Model (Dead-Matte Layered Cardstock)
- **Zero plastic/gloss**: Use `PapercraftBuilder.make_glb_shader_mat(...)` or `StandardMaterial3D` with `roughness >= 0.88`, `metallic = 0.0`, `diffuse_mode = DIFFUSE_LAMBERT_WRAP`, and `specular_mode = SPECULAR_DISABLED`.
- **UV-mapped cardstock geometry**: Always use `PapercraftStructures.make_uv_box_mesh(...)` or folded paper net meshes so printed cardstock textures align cleanly across every face.
- **Quiet paper fibre**: Every asset texture must include subtle organic paper grain (never smooth digital gradients or noisy felt).

## 2. Layered Printed Collage Rules (Textures)
Every procedural or illustrated texture in `godot/assets/pc_v2/` must read as **cut-and-layered printed paper**:
- **3–5 inks in 3+ value steps** derived from the warm workshop-fortress palette (warm cream `#f2e4c7`, caramel walnut-kraft `#b98656`, sandstone `#d0c2aa`, antique brass ink `#d9aa4c`, deep espresso ink `#4a3525`, muted crimson `#b84a39`, slate teal `#2a7d82`).
- **Cut-edge discipline**: Thin dark-brown ink outline (`2–4 px`) at panel borders, paired with a thin pale highlight lip (`#fff6e2`) on top/left lit edges and a short warm drop shadow under every layered cutout (rivets, straps, panels, chevrons, corner brackets).
- **Bold, countable motifs**: Rivets, wood plank seams, brick courses, origami crease lines, keyholes, and brass brackets must be large enough to read crisply on mobile 16:9 screens.

## 3. Structural Craft & Physical Coherence
- **Architectural framing**: Pillars, cabinets, and machines must have multi-layered bases (plinths), capitals, and corner trim — never skinny raw sticks or mismatched tape strips.
- **Physical elevation & flow**: Connected mechanisms (such as `ClawRig` chutes feeding `PusherRig` or `BattleBoard`) must have physically coherent heights so items visibly travel downhill from exit to destination.
- **Claw physics preservation**: Visual cabinet/frame upgrades to `ClawRig` must NEVER alter its internal Jolt Physics (cable pendulum, 3-prong motorized jaws, box tumbling, or chute sensor reliability).
