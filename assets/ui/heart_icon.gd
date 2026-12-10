class_name HeartIcon
extends Control

## Ikon hati pixel art yang digambar langsung lewat UI Godot (mendukung penuh, setengah, kosong).

const OUTLINE_COLOR := Color("#434A5F")
const FILL_FULL := Color("#FF4D79")
const FILL_HIGHLIGHT := Color("#FFC4CA")
const FILL_SHINE := Color("#FFFFFF")
const FILL_EMPTY := Color("#E7DAD4")
const PIXEL_SCALE := 3.0

# Grid 9x8: '.' transparan, 'O' outline, 'F' isi hati
const HEART_GRID: Array[String] = [
	".OO...OO.",
	"OFFO.OFFO",
	"OFFFFFFFO",
	"OFFFFFFFO",
	".OFFFFFO.",
	"..OFFFO..",
	"...OFO...",
	"....O....",
]

var fill_amount: float = 1.0:
	set(value):
		fill_amount = clampf(value, 0.0, 1.0)
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(9.0 * PIXEL_SCALE, 8.0 * PIXEL_SCALE)


func _draw() -> void:
	for y in range(HEART_GRID.size()):
		var row := HEART_GRID[y]
		for x in range(row.length()):
			var ch := row[x]
			if ch == ".":
				continue
			var col := OUTLINE_COLOR
			if ch == "F":
				var is_filled := false
				if fill_amount >= 1.0:
					is_filled = true
				elif fill_amount >= 0.5:
					# Setengah hati: sisi kiri (x <= 4) penuh, sisi kanan kosong
					is_filled = x <= 4

				if is_filled:
					if x == 2 and y == 2:
						col = FILL_SHINE
					elif y == 1 and x <= 2:
						col = FILL_HIGHLIGHT
					else:
						col = FILL_FULL
				else:
					col = FILL_EMPTY

			draw_rect(Rect2(x * PIXEL_SCALE, y * PIXEL_SCALE, PIXEL_SCALE, PIXEL_SCALE), col)
