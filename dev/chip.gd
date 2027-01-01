extends RefCounted
## Dev only: how fast the graphics chip runs right now, so that two timings can be compared although it changes its speed all the time.
## The graphics chip's own clock. Line by line: read as a whole, these files can come back padded with zero bytes.
static func chip() -> String:
	for i in 24:
		var p := "/sys/class/hwmon/hwmon%d/" % i; var f := FileAccess.open(p + "name", FileAccess.READ)
		if f and f.get_line() == "amdgpu": return p + "freq1_input"
	return ""
static func ghz(p: String) -> float: return FileAccess.open(p, FileAccess.READ).get_line().to_float() * 1e-9
