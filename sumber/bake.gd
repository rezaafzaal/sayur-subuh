extends Node3D
# Dijalankan sekali: raw -> data Terrain3D + navmesh
func raw(p, f): return Image.create_from_data(1024, 1024, false, f, FileAccess.get_file_as_bytes(p))
func _ready():
	var id := "kelok"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peta="): id = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute("res://data/%s/terrain" % id)
	var cam := Camera3D.new(); add_child(cam)
	var t := Terrain3D.new(); t.name = "Terrain3D"; add_child(t); t.set_camera(cam)
	t.region_size = Terrain3D.SIZE_256
	t.data.import_images([raw(ProjectSettings.globalize_path("res://sumber/") + "height.raw", Image.FORMAT_RF), raw(ProjectSettings.globalize_path("res://sumber/") + "control.raw", Image.FORMAT_RF), raw(ProjectSettings.globalize_path("res://sumber/") + "color.raw", Image.FORMAT_RGBA8)], Vector3(-512, 0, -512), 0.0, 1.0)
	print("regions ", t.data.get_region_count(), " h ", t.data.get_height(Vector3(0,0,-385)), " base ", t.data.get_control_base_id(Vector3(100,0,100)), " nav ", t.data.get_control_navigation(Vector3(0,0,-385)))
	t.data.save_directory("res://data/%s/terrain" % id)
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5; nm.cell_height = 0.25; nm.agent_radius = 0.5; nm.agent_height = 1.5; nm.agent_max_climb = 0.75; nm.agent_max_slope = 50; nm.region_min_size = 20; nm.edge_max_error = 2.0
	var g := NavigationMeshSourceGeometryData3D.new()
	var f: PackedVector3Array = t.generate_nav_mesh_source_geometry(AABB(Vector3(-512,-50,-512), Vector3(1024,300,1024)), true)
	print("faces ", f.size()); g.add_faces(f, Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(nm, g)
	print("polys ", nm.get_polygon_count()); ResourceSaver.save(nm, "res://data/%s/navmesh.res" % id, ResourceSaver.FLAG_COMPRESS)
	get_tree().quit()
