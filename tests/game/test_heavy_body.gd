extends GutTest
## The Heavy's body (D631, docs/13 §The Heavy in the game): who's drawn with it on the fight screen, and that it's built
## like the usual body, so every pose and mask fits it. Presentation only.

var _roster: FighterLibrary


func before_all() -> void:
	_roster = FighterLibrary.load_dir()


func _figure(profile: Dictionary) -> FighterFigure:
	var figure := FighterFigure.new(Color.RED, false, 0)
	add_child_autofree(figure)
	assert_true(figure.use_body(ArenaView.BODY, profile), "the body loads")
	return figure


func _mesh(body: SkinnedBody) -> Mesh:
	return (body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh


func test_the_brawler_is_drawn_with_the_heavys_body_and_the_boxer_isnt() -> void:
	assert_eq(_figure(_roster.profile("brawler")).body.file, SkinnedBody.HEAVY_BODY)
	assert_eq(_figure(_roster.profile("boxer")).body.file, SkinnedBody.TRIPO_BODY)
	assert_eq(_figure({}).body.file, SkinnedBody.TRIPO_BODY, "nobody in particular")


func test_the_heavy_has_the_usual_bodys_bones_and_texture_layout() -> void:
	var usual: SkinnedBody = _figure({}).body
	var heavy: SkinnedBody = _figure(_roster.profile("brawler")).body
	assert_eq(heavy.skeleton.get_bone_count(), usual.skeleton.get_bone_count())
	for i in usual.skeleton.get_bone_count():
		assert_eq(heavy.skeleton.get_bone_name(i), usual.skeleton.get_bone_name(i))
		assert_lt(heavy.skeleton.get_bone_global_rest(i).origin.distance_to(usual.skeleton.get_bone_global_rest(i).origin), 0.08,
			"%s sits about where it did" % usual.skeleton.get_bone_name(i))
	var a: Array = _mesh(usual).surface_get_arrays(0)
	var b: Array = _mesh(heavy).surface_get_arrays(0)
	assert_eq((b[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), "as many triangles")
	var usual_uv := Rect2(a[Mesh.ARRAY_TEX_UV][0], Vector2.ZERO)
	var heavy_uv := Rect2(b[Mesh.ARRAY_TEX_UV][0], Vector2.ZERO)
	for uv: Vector2 in a[Mesh.ARRAY_TEX_UV]:
		usual_uv = usual_uv.expand(uv)
	for uv: Vector2 in b[Mesh.ARRAY_TEX_UV]:
		heavy_uv = heavy_uv.expand(uv)
	assert_almost_eq(heavy_uv.position, usual_uv.position, Vector2.ONE * 0.001, "the masks fit him")
	assert_almost_eq(heavy_uv.end, usual_uv.end, Vector2.ONE * 0.001)


func test_the_heavys_shaved_head_doesnt_sink_his_hair() -> void:
	for style: String in FighterLook.HAIR_STYLES:
		assert_eq(float(SkinnedBody.HEAVY_HAIR_SINK[style]), 0.0, style + ": his hair already lies on his skull")
