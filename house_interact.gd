extends Area3D

signal player_entered_range
signal player_exited_range

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.name == "Player2":
		player_entered_range.emit()

func _on_body_exited(body: Node) -> void:
	if body.name == "Player2":
		player_exited_range.emit()
