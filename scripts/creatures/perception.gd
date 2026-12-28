extends Node
class_name Perception

## Vista y oído por separado. La atención se llena poco a poco para que
## el dinosaurio no cambie de idea en cada fotograma.

@export var sight_range: float = 16.0
@export var crouch_sight_range: float = 9.0
@export var half_fov_degrees: float = 65.0
@export var close_range: float = 2.5
@export var time_to_notice: float = 0.6
@export var time_to_forget: float = 2.5

var visibility_factor := 1.0
var awareness: float = 0.0
var sees_target: bool = false
var last_seen := Vector3.ZERO
var time_unseen: float = 999.0


func update(delta: float, body: CharacterBody3D, eye: Vector3, target: Node3D) -> void:
	sees_target = can_see(body, eye, target)
	if sees_target:
		awareness = minf(awareness + delta / time_to_notice, 1.0)
		last_seen = target.global_position
		time_unseen = 0.0
	else:
		awareness = maxf(awareness - delta / time_to_forget, 0.0)
		time_unseen += delta


func is_alerted() -> bool:
	return sees_target and awareness >= 1.0


func reset() -> void:
	awareness = 0.0
	sees_target = false
	time_unseen = 999.0
	last_seen = Vector3.ZERO


func can_see(body: CharacterBody3D, eye: Vector3, target: Node3D) -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion() \
			or not (target is PlayerController or target is DinosaurCore) or not target.is_targetable():
		return false
	var distance := target.global_position.distance_to(body.global_position)
	var crouched: bool = target is PlayerController and target.is_crouching
	if not _within_field(body, target.global_position, crouch_sight_range if crouched else sight_range):
		return false
	# Basta con ver la cabeza o el pecho.
	var height: float = target.get_sight_height()
	var space := body.get_world_3d().direct_space_state
	for h in [height, height * 0.6]:
		var query := PhysicsRayQueryParameters3D.create(
				eye, target.global_position + Vector3.UP * h, 1, [body.get_rid()])
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit.collider == target:
			if distance <= close_range or not line_has_foliage(space,eye,hit.position):
				return true
	return false


## Campo visual común para cuerpos vivos y cadáveres. Se limita
## distancia tridimensional para no proyectar actores elevados al suelo.
func _within_field(body: CharacterBody3D, point: Vector3, radius: float) -> bool:
	var offset := point - body.global_position
	var distance := offset.length()
	if distance > radius * visibility_factor:
		return false
	if distance > close_range:
		offset.y = 0.0
		if offset.length_squared() > 0.001:
			var forward := -body.global_transform.basis.z
			if rad_to_deg(forward.angle_to(offset)) > half_fov_degrees:
				return false
	return true

## Cadáveres sin capa de colisión: se comprueba la línea despejada
## a un punto del cuerpo, no un impacto de rayo contra el cadáver.
func can_see_corpse(body: CharacterBody3D, eye: Vector3, target: DinosaurCore) -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion() \
			or target.state != DinosaurCore.State.DEAD or not _within_field(body, target.global_position, sight_range):
		return false
	var space := body.get_world_3d().direct_space_state
	for height in [0.9, 0.45]:
		var point: Vector3 = target.global_position + Vector3.UP * float(height)
		var query := PhysicsRayQueryParameters3D.create(eye, point, 1, [body.get_rid()])
		var hit := space.intersect_ray(query)
		if (hit.is_empty() or hit.collider == target) and not line_has_foliage(space, eye, point):
			return true
	return false


## Solo las zonas de follaje denso en capa 4 afectan a la vista.
## No bloquean el movimiento ni alteran los rayos de la física anterior.
static func line_has_foliage(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from,to,4)
	query.collide_with_areas=true
	query.collide_with_bodies=false
	query.hit_from_inside=true
	var hit:=space.intersect_ray(query)
	return not hit.is_empty() and hit.collider.is_in_group("foliage_cover")
