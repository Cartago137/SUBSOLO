extends Node
## Persists a small, non-personal startup trace before potentially failing operations.
const PATH := "user://startup_diag.txt"
var previous := ""
var current := ""
var phase := ""

func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			previous = f.get_as_text().strip_edges()
			f.close()
	note("00 • Autoload de diagnóstico iniciado")
	note("Renderizador: %s | driver: %s | GPU: %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),RenderingServer.get_video_adapter_name()])

func note(message: String) -> void:
	phase = message
	current += message + "\n"
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(current)
		f.flush()
		f.close()
	print("SUBSOLO DIAG: ",message)

func summary() -> String:
	return "SUBSOLO 0.1.2-diagnóstico Vulkan\n\nEXECUÇÃO ANTERIOR:\n" + (previous if not previous.is_empty() else "(primeira abertura)") + "\n\nEXECUÇÃO ATUAL:\n" + current
