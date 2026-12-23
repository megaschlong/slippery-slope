class_name Walker
extends CharacterBody3D
## Anything that walks: shared gravity, swimming, turning and knockback.
var actor: Actor
var land: Land
var hp := 50.0
var team := "town"
var knock := Vector3.ZERO
var stun := 0.0
var dead := false
var radius := 0.32

func setup(look: Dictionary, l: Land, layer: int, mask: int) -> void:
	land = l
	actor = Actor.make(look); add_child(actor)
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = radius; s.height = maxf(0.9, actor.h); c.shape = s; c.position.y = s.height * 0.5; add_child(c)
	collision_layer = layer; collision_mask = mask
	floor_snap_length = 0.5; floor_max_angle = deg_to_rad(52)

func move(want: Vector3, dt: float, turn := 12.0) -> void:
	var v := velocity
	var acc := 30.0 if is_on_floor() else 12.0
	v.x = move_toward(v.x, want.x, acc * dt); v.z = move_toward(v.z, want.z, acc * dt)
	var g := land.isl.ground(global_position.x, global_position.z)
	var swim := g < -1.0 and global_position.y < -0.75
	if swim: v.y = lerpf(v.y, (-0.85 + Ocean.height(global_position.x, global_position.z) * 0.6 - global_position.y) * 5.0, dt * 6.0); v.x *= 1.0 - dt * 1.6; v.z *= 1.0 - dt * 1.6
	else: v.y -= 24.0 * dt
	velocity = v + knock; knock = knock.move_toward(Vector3.ZERO, 34.0 * dt)
	var kn := knock
	move_and_slide()
	velocity -= kn
	if global_position.y < g - 1.5 and not land.isl.is_deck: global_position.y = g + 0.2; velocity.y = 0
	var flat := Vector2(want.x, want.z)
	if flat.length() > 0.3: rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.y), minf(1.0, dt * turn))
	actor.speed = Vector2(get_real_velocity().x, get_real_velocity().z).length() if not dead else 0.0
	actor.airborne = not is_on_floor() and not swim and absf(velocity.y) > 2.5

func face(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05: rotation.y = atan2(d.x, d.z)
