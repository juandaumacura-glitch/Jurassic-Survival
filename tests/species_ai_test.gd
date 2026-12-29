extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	var island := (load("res://tests/fixtures/island_base.tscn") as PackedScene).instantiate() as IslandWorld
	root.add_child(island)
	await frames(30)
	var raptor := island.get_node("RaptorBruma1") as Dinosaur
	var dilo := island.get_node("DilophosaurusBosque1") as Dinosaur
	var rex := island.get_node("TyrannosaurusCentro") as Dinosaur
	var trike := island.get_node("TriceratopsPradera1") as Dinosaur
	var stego := island.get_node("StegosaurusRisco1") as Dinosaur
	var para := island.get_node("ParasaurolophusLaguna1") as Dinosaur
	var allo := island.get_node("AllosaurusNorte1") as Dinosaur
	var allo_partner := island.get_node("AllosaurusNorte2") as Dinosaur
	var galli := island.get_node("GallimimusNorte1") as Dinosaur
	var anky := island.get_node("AnkylosaurusPradera1") as Dinosaur
	var anky_partner := island.get_node("AnkylosaurusPradera2") as Dinosaur
	check(raptor.data.diet == DinosaurData.Diet.CARNIVORE and rex.data.diet == DinosaurData.Diet.CARNIVORE,
		"raptor y T. rex se identifican como carnívoros")
	check(trike.data.diet == DinosaurData.Diet.HERBIVORE and stego.data.diet == DinosaurData.Diet.HERBIVORE,
		"triceratops y estegosaurio se identifican como herbívoros")
	check(allo.data.diet == DinosaurData.Diet.CARNIVORE and galli.data.diet == DinosaurData.Diet.HERBIVORE
		and anky.data.diet == DinosaurData.Diet.HERBIVORE,
		"allosaurus, gallimimus y ankylosaurus tienen dietas propias")
	check(raptor.can_hunt_species(&"parasaurolophus") and rex.can_hunt_species(&"triceratops"),
		"las fichas de los depredadores definen presas válidas")
	var raptor_pair := island.get_node("RaptorBruma2") as Dinosaur
	var northern_raptor := island.get_node("RaptorZonaNorte") as Dinosaur
	check(raptor.data.pack == raptor_pair.data.pack and raptor.data.pack == &"raptor_pack"
		and northern_raptor.data.pack.is_empty(),
		"la pareja de raptores conserva su manada y el ejemplar norte no intenta cruzar la isla")
	check(raptor.data != raptor_pair.data and raptor.data != northern_raptor.data,
		"cada dinosaurio conserva una ficha independiente para ajustes individuales")
	check(not raptor.can_hunt_species(&"tyrannosaurus"), "los carnívoros no se seleccionan entre sí como presa")
	rex.global_position = trike.territory_center + Vector3(4, 0, 0)
	check(trike.should_defend_against(rex), "el triceratops reconoce a un carnívoro dentro de su territorio")
	rex.global_position = stego.territory_center + Vector3(4, 0, 0)
	check(stego.should_defend_against(rex), "el estegosaurio también defiende su territorio")
	check(not para.should_defend_against(rex) and not galli.should_defend_against(rex),
		"parasaurolophus y gallimimus son huidizos, no combatientes territoriales")
	rex.global_position = anky.territory_center + Vector3(4, 0, 0)
	check(anky.should_defend_against(rex), "ankylosaurus reconoce intrusos carnívoros en su territorio")
	check(anky.data.pack == anky_partner.data.pack and anky_partner.data.pack == &"ankylosaurus_group",
		"los ankylosaurus comparten grupo defensivo")
	check(trike.data.attack_style == DinosaurData.AttackStyle.CHARGE and stego.data.attack_style == DinosaurData.AttackStyle.TAIL_SWING
		and anky.data.attack_style == DinosaurData.AttackStyle.TAIL_SWING,
		"triceratops embiste; estegosaurio y ankylosaurus usan la cola")
	check(trike.locomotion.front_legs.size() == 2 and stego.locomotion.front_legs.size() == 2,
		"los cuadrúpedos tienen extremidades delanteras animadas")
	check(dilo.data.crest_style == &"dilophosaurus" and para.data.crest_style == &"parasaurolophus"
		and anky.data.crest_style == &"ankylosaurus" and allo.data.species == &"allosaurus",
		"las nuevas especies cargan identidad y silueta propias")	
	check(galli.data.pack == &"gallimimus_herd" and allo.data.pack == &"allosaurus_pair",
		"manadas de gallimimus y pareja de allosaurus están coordinadas")
	# Un miembro separado vuelve a una posición lateral cercana al líder.
	allo_partner.global_position = allo.global_position + Vector3(18, 0, 0)
	allo._update_ecology(0.016)
	allo_partner._update_ecology(0.016)
	check(allo_partner._follow_pack_if_separated() and allo_partner._has_destination,
		"el compañero de allosaurus intenta reunirse con su líder")
	# Las llamadas de alarma hacen que los depredadores cercanos investiguen.
	raptor.state = Dinosaur.State.WANDER
	raptor._calm_time = 0.0
	raptor.global_position = galli.global_position + Vector3(5, 0, 0)
	galli._broadcast_distress()
	check(raptor.state == Dinosaur.State.INVESTIGATE,
		"el grito de un herbívoro herido atrae la atención de un carnívoro cercano")
	trike.state = Dinosaur.State.WANDER
	trike._calm_time = 0.0
	trike.hear_weapon_noise(trike.global_position + Vector3(3, 0, 0), 30.0)
	check(trike.state == Dinosaur.State.INVESTIGATE,
		"un herbívoro territorial investiga disparos, pero reserva el ataque para carnívoros identificados")
	para.hunger = 100.0
	check(para._try_eat() and para.state == Dinosaur.State.GRAZE,
		"el herbívoro busca una zona para pastar cuando tiene hambre")
	print("Fallos: ", failures)
	quit(1 if failures else 0)
