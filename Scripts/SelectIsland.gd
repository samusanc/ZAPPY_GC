extends StaticBody3D


@onready var island = $"../.."
@onready var selection = $"../../Terrain"


func objectPressed():
	SignalBus.select_tile.emit(island.index)
	
func hide_island(n):
	var mat = selection.get_surface_override_material(0)
	if mat != null:
		mat.emission_enabled = false
	
	
func select_island(n):
	var mat = selection.get_surface_override_material(0)
	if mat == null:
		return
	if island.index == n:
		mat.emission_enabled = true
	else:
		mat.emission_enabled = false
		

# Called when the node enters the scene tree for the first time.
func _ready():
	SignalBus.select_tile.connect(select_island)
	SignalBus.hide_tile_viewer.connect(hide_island)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
