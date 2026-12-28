extends RefCounted
class_name JurassicDevProfiles

## Edición sobre copias de las fichas; nunca escribe en res://.
const SPECIES := ["raptor", "tyrannosaurus", "allosaurus", "dilophosaurus", "triceratops", "stegosaurus", "ankylosaurus", "gallimimus", "parasaurolophus"]
const DRAFT_DIR := "user://jurassic_dev/profiles"
# Etiqueta, mínimo, máximo, paso. Límites de los perfiles del juego.
const FIELDS := {
	"boldness": ["Audacia", 0.0, 1.0, 0.05],
	"curiosity": ["Curiosidad", 0.0, 1.0, 0.05],
	"persistence": ["Persistencia", 0.0, 1.0, 0.05],
	"cooperation": ["Cooperación", 0.0, 1.0, 0.05],
	"decision_interval": ["Intervalo de decisión (s)", 0.1, 2.0, 0.05],
	"lost_sight_grace": ["Memoria visual (s)", 0.5, 8.0, 0.5],
	"search_duration": ["Búsqueda (s)", 3.0, 60.0, 1.0],
	"pursuit_budget": ["Persecución (s)", 5.0, 80.0, 1.0],
	"hunt_leash": ["Límite de caza (m)", 5.0, 50.0, 1.0],
	"switch_margin": ["Margen cambio de objetivo", 0.0, 40.0, 1.0],
	"retreat_stamina": ["Resistencia para retirada", 0.0, 50.0, 1.0],
	"defense_notice_range": ["Aviso defensivo (m)", 2.0, 15.0, 0.25],
	"defense_attack_range": ["Ataque defensivo (m)", 1.0, 10.0, 0.25],
	"defense_release_range": ["Liberación defensiva (m)", 3.0, 20.0, 0.25],
	"defense_leash": ["Límite defensa (m)", 1.0, 15.0, 0.5],
	"defense_budget": ["Defensa (s)", 2.0, 20.0, 0.5],
	"defense_warning": ["Duración advertencia (s)", 0.2, 3.0, 0.1],
	"hungry_at": ["Umbral de hambre", 0.0, 100.0, 1.0],
	"hunger_rate": ["Hambre por segundo", 0.0, 5.0, 0.01],
	"sight_range": ["Visión (m)", 1.0, 100.0, 0.5],
	"half_fov_degrees": ["Medio cono de visión (°)", 1.0, 179.0, 1.0],
	"player_hunt_range": ["Distancia inicial caza humana (m)", 1.0, 40.0, 0.5],
}
const FLAGS := {"hunts_player": "Caza al jugador", "territorial": "Territorial", "timid": "Tímido"}

static func original(id: String) -> DinosaurData:
	if not SPECIES.has(id):
		return null
	var source := load("res://resources/dinosaurs/%s.tres" % id) as DinosaurData
	return source.duplicate(true) as DinosaurData if source != null else null

static func validate(profile: DinosaurData) -> String:
	if profile == null or not SPECIES.has(String(profile.species)):
		return "Perfil no reconocido."
	for key: String in FIELDS:
		var bounds: Array = FIELDS[key]
		var value := float(profile.get(key))
		if not is_finite(value) or value < float(bounds[1]) or value > float(bounds[2]):
			return "%s fuera del intervalo permitido." % bounds[0]
	if profile.defense_attack_range > profile.defense_notice_range or profile.defense_notice_range >= profile.defense_release_range:
		return "Defensa: ataque ≤ aviso < liberación."
	return ""

static func save_draft(profile: DinosaurData, folder: String = DRAFT_DIR) -> String:
	if not validate(profile).is_empty() or not folder.begins_with("user://"):
		return ""
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		return ""
	var path := "%s/%s_%d_%d.tres" % [folder, profile.species, int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	if FileAccess.file_exists(path):
		return ""
	return path if ResourceSaver.save(profile, path) == OK else ""
