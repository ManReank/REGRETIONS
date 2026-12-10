class_name Platform
extends RefCounted
# Satu-satunya tempat yang menentukan "ini perangkat sentuh atau desktop".
# Pakai di mana saja:  if Platform.is_touch(): ...

static func is_touch() -> bool:
	# HP/tablet (Android, iOS), atau uji coba di PC: godot --path . -- --touch
	return OS.has_feature("mobile") or (
		OS.is_debug_build() and OS.get_cmdline_user_args().has("--touch")
	)
