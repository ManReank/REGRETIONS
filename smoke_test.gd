extends SceneTree
# Smoke test: memuat dan membuat instance SEMUA scene di res://scenes, menjalankannya
# beberapa frame, lalu melaporkan scene yang gagal dimuat.
#
# Jalankan dari root project:
#   godot --headless --path . -s scripts/tools/smoke_test.gd
# Hasil: daftar [OK]/[GAGAL] di terminal; exit code 1 kalau ada yang gagal.
# Error runtime (SCRIPT ERROR, dll.) tercetak oleh Godot di sela output.

const SCENE_ROOT: String = "res://scenes"
const FRAMES_PER_SCENE: int = 5
# Scene yang melakukan pindah scene/ending sendiri hanya diuji dimuat, tidak dijalankan.
const LOAD_ONLY: Array[String] = ["res://scenes/main/main.tscn"]


func _initialize() -> void:
	_run.call_deferred()


func _collect(dir_path: String, out: Array[String]) -> void:
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".tscn"):
			out.append(dir_path.path_join(file))

	for sub in DirAccess.get_directories_at(dir_path):
		_collect(dir_path.path_join(sub), out)


func _run() -> void:
	var scenes: Array[String] = []
	_collect(SCENE_ROOT, scenes)
	scenes.sort()

	var failed: int = 0

	for path in scenes:
		var packed: PackedScene = load(path) as PackedScene

		if packed == null:
			print("[GAGAL] load: ", path)
			failed += 1
			continue

		if LOAD_ONLY.has(path):
			print("[OK]    (load saja) ", path)
			continue

		var instance: Node = packed.instantiate()

		if instance == null:
			print("[GAGAL] instantiate: ", path)
			failed += 1
			continue

		root.add_child(instance)

		for i in range(FRAMES_PER_SCENE):
			await process_frame

		instance.queue_free()
		await process_frame
		print("[OK]    ", path)

	print("Selesai. Scene diuji: %d | gagal: %d" % [scenes.size(), failed])
	quit(1 if failed > 0 else 0)
