@tool
class_name SpeechBubble
extends Container

## Resizable speech bubble drawn from a 5x3 sliced sprite sheet (16px tiles).
##
## Columns: [corner] [stretch] [fixed centre - bump/tail] [stretch] [corner]
## Rows:    [top with bump] [middle] [bottom with tail]
## The stretch columns and the middle row stretch. The centre column never stretches,
## so the bump and tail stay centred whatever the size.
##
## Children are laid out inside the content margins, and the bubble grows to fit them.

const TILE := 16

@export var texture: Texture2D = preload("res://assets/sprites/ss_speechbubble.png"):
	set(value):
		texture = value
		queue_redraw()

@export_group("Content Margins")
@export var margin_left: int = 8:
	set(value):
		margin_left = value
		_layout_changed()
@export var margin_top: int = 8:
	set(value):
		margin_top = value
		_layout_changed()
@export var margin_right: int = 8:
	set(value):
		margin_right = value
		_layout_changed()
@export var margin_bottom: int = 12: ## includes the tail
	set(value):
		margin_bottom = value
		_layout_changed()


func _layout_changed() -> void:
	update_minimum_size()
	queue_sort()


func _get_minimum_size() -> Vector2:
	var content := Vector2.ZERO
	for child in get_children():
		if child is Control and child.visible and not child.top_level:
			content = content.max(child.get_combined_minimum_size())
	var min_size := content + Vector2(margin_left + margin_right, margin_top + margin_bottom)
	min_size = min_size.max(Vector2(TILE * 3, TILE * 2))
	# Keep the two stretch columns equal so the centre column (tail) is exactly centred.
	min_size.x = ceilf(min_size.x)
	if int(min_size.x) % 2 != 0:
		min_size.x += 1
	min_size.y = ceilf(min_size.y)
	return min_size


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			var content_rect := Rect2(
				Vector2(margin_left, margin_top),
				size - Vector2(margin_left + margin_right, margin_top + margin_bottom))
			for child in get_children():
				if child is Control and not child.top_level:
					fit_child_in_rect(child, content_rect)
			queue_redraw()


func _draw() -> void:
	if texture == null:
		return

	var fill_w := size.x - TILE * 3
	var left_fill := floorf(fill_w / 2.0)
	var right_fill := fill_w - left_fill
	var col_x := [0.0, TILE, TILE + left_fill, TILE * 2 + left_fill, TILE * 2 + left_fill + right_fill]
	var col_w := [TILE, left_fill, TILE, right_fill, TILE]

	var row_y := [0.0, TILE, size.y - TILE]
	var row_h := [TILE, size.y - TILE * 2, TILE]
	var src_row_y := [0, TILE, TILE * 2]

	for r in 3:
		if row_h[r] <= 0:
			continue
		for c in 5:
			if col_w[c] <= 0:
				continue
			draw_texture_rect_region(
				texture,
				Rect2(col_x[c], row_y[r], col_w[c], row_h[r]),
				Rect2(c * TILE, src_row_y[r], TILE, TILE))
