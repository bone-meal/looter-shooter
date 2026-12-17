# Purpose: developer tool. A file too big to hand over in one piece (over the 400 MB transfer limit, e.g. a raw scan's
# .bin) is copied into parts of at most 300 MB next to it (<file>.part0, .part1 ...), to be joined again elsewhere. The
# original is left as it is. Reads the res:// paths from tools/split_list.txt (one per line), writes tools/split_file.log.
# Run scene tools/split_file.tscn. Dependencies: none.
extends Node

const PART := 300 * 1024 * 1024
const CHUNK := 16 * 1024 * 1024


func _ready() -> void:
	var log_lines: Array[String] = []
	for line in FileAccess.get_file_as_string("res://tools/split_list.txt").split("\n"):
		var path := line.strip_edges()
		if path == "":
			continue
		var src := FileAccess.open(path, FileAccess.READ)
		if src == null:
			log_lines.append("MISSING %s" % path)
			continue
		var size := src.get_length()
		var part := 0
		while src.get_position() < size:
			var out := FileAccess.open("%s.part%d" % [path, part], FileAccess.WRITE)
			var written := 0
			while written < PART and src.get_position() < size:
				var block := src.get_buffer(mini(CHUNK, PART - written))
				out.store_buffer(block)
				written += block.size()
			out.close()
			log_lines.append("PART %s.part%d %d" % [path, part, written])
			part += 1
		log_lines.append("SPLIT %s %d bytes in %d parts" % [path, size, part])
	log_lines.append("SPLIT_DONE")
	var f := FileAccess.open("res://tools/split_file.log", FileAccess.WRITE)
	f.store_string("\n".join(log_lines))
	f.close()
	get_tree().quit()
