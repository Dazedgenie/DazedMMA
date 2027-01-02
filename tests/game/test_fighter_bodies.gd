extends GutTest
## The bodies from Kyle's drawings (D631-D633, docs/13 §The Heavy in the game and §The other four bodies): who's drawn
## with which on the fight screen, and that each is built like the usual body, so every pose and mask fits it.
## Presentation only.

## The test fighters, and the body each is drawn with.
const SHOWN := {
	"boxer": "", "judoka": "", "muay_thai": "wire", "kicker": "spider", "volume_striker": "spider",
	"wrestler": "tank", "pressure_wrestler": "tank", "gnp_wrestler": "statue", "brawler": "heavy",
}

var _roster: FighterLibrary


func before_all() -> void:
	_roster = FighterLibrary.load_dir()


func _figure(profile: Dictionary) -> FighterFigure:
	var figure := FighterFigure.new(Color.RED, false, 0)
	add_child_autofree(figure)
	assert_true(figure.use_body(ArenaView.BODY, profile), "the body loads")
	return figure


func _body(key: String) -> SkinnedBody:
	var body := SkinnedBody.new()
	add_child_autofree(body)
	assert_true(body.load_body(SkinnedBody.BODIES[key]), "%s loads" % key)
	return body


func _mesh(body: SkinnedBody) -> Mesh:
	return _instance(body).mesh


func _instance(body: SkinnedBody) -> MeshInstance3D:
	return body.find_children("*", "MeshInstance3D", true, false)[0]


func test_each_test_fighter_is_drawn_with_his_own_body() -> void:
	for id: String in SHOWN:
		assert_eq(_figure(_roster.profile(id)).body.file, SkinnedBody.BODIES[SHOWN[id]], id)
	assert_eq(_figure({}).body.file, SkinnedBody.TRIPO_BODY, "nobody in particular")


func test_every_body_a_man_can_have_has_a_file_and_a_build() -> void:
	assert_eq_deep(SkinnedBody.BODIES.keys(), FighterLook.BODY_BMI.keys())
	assert_eq_deep(SkinnedBody.BODIES.keys(), FighterLook.BODY_GIRTH_RANGE.keys())


func test_every_body_has_the_usual_bodys_bones_and_texture_layout() -> void:
	var usual: SkinnedBody = _body("")
	var a: Array = _mesh(usual).surface_get_arrays(0)
	var usual_uv: Rect2 = _uv_box(a)
	for key: String in SkinnedBody.BODIES:
		var other: SkinnedBody = _body(key)
		assert_eq(other.skeleton.get_bone_count(), usual.skeleton.get_bone_count(), key)
		for i in usual.skeleton.get_bone_count():
			assert_eq(other.skeleton.get_bone_name(i), usual.skeleton.get_bone_name(i), key)
			assert_lt(other.skeleton.get_bone_global_rest(i).origin.distance_to(usual.skeleton.get_bone_global_rest(i).origin),
				0.1, "%s: %s sits about where it did" % [key, usual.skeleton.get_bone_name(i)])
		var b: Array = _mesh(other).surface_get_arrays(0)
		assert_eq((b[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size(),
			"%s: as many triangles" % key)
		assert_almost_eq(_uv_box(b).position, usual_uv.position, Vector2.ONE * 0.001, "%s: the masks fit him" % key)
		assert_almost_eq(_uv_box(b).end, usual_uv.end, Vector2.ONE * 0.001, key)


func _uv_box(arrays: Array) -> Rect2:
	var box := Rect2(arrays[Mesh.ARRAY_TEX_UV][0], Vector2.ZERO)
	for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
		box = box.expand(uv)
	return box


func test_buzzed_and_shaved_men_have_their_hair_pressed_onto_the_skull() -> void:
	for key: String in SkinnedBody.BODIES:
		var shape: int = _instance(_body(key)).find_blend_shape_by_name(SkinnedBody.CROPPED_SHAPE)
		if key == "heavy":
			assert_eq(shape, -1, "the Heavy's hair already lies on his skull")
			continue
		assert_gt(shape, -1, "%s has the cropped shape" % key)
		for style: String in FighterLook.HAIR_STYLES:
			var body: SkinnedBody = _body(key)
			body.set_look(Color.RED, { "skin": 2, "hair": "black", "hair_style": style, "beard": "none" })
			assert_almost_eq(_instance(body).get_blend_shape_value(shape), float(SkinnedBody.CROPPED[style]), 0.001, style)
	assert_eq(float(SkinnedBody.CROPPED.short), 0.0, "short hair stands as it was made")
