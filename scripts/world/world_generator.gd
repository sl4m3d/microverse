class_name WorldGenerator
extends RefCounted

const Config = preload("res://scripts/core/config.gd")

static func axial_to_world(q: int, r: int, size: float = Config.HEX_RADIUS) -> Vector3:
	return Vector3(size * sqrt(3.0) * (q + r * 0.5), 0.0, size * 1.5 * r)

static func hex_hash(q: int, r: int, seed_value: int) -> float:
	var n: int = q * 374761393 + r * 668265263 + seed_value * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return (float(n & 0x7fffffff) / 2147483647.0)

static func generate(seed_value: int) -> Dictionary:
	var tiles: Dictionary = {}
	var radius: int = Config.MAP_RADIUS
	for q in range(-radius, radius + 1):
		for r in range(-radius, radius + 1):
			if abs(q + r) > radius or abs(q) > radius or abs(r) > radius:
				continue
			var distance: float = sqrt(float(q * q + q * r + r * r))
			var noise: float = sin(q * 0.61 + seed_value * 0.01) * 0.55 + cos(r * 0.53 + seed_value * 0.013) * 0.45
			noise += hex_hash(q, r, seed_value) * 0.9
			var elevation: float = (1.0 - distance / (radius + 1.0)) * 3.4 + noise * 0.55
			var moisture: float = clamp(0.65 - distance / 18.0 + hex_hash(r, q, seed_value + 71) * 0.45, 0.0, 1.0)
			var terrain: String
			var biome: String
			if distance > radius - 0.25:
				terrain = "deep_water"
				elevation = -0.9
				biome = "wetland"
			elif distance > radius - 1.5:
				terrain = "sand"
				elevation = 0.15
				biome = "meadow"
			elif elevation < 0.55:
				terrain = "shallow_water"
				elevation = -0.18
				biome = "wetland"
			elif elevation > 2.45:
				terrain = "stone"
				biome = "rocky_highlands"
			elif elevation > 1.85:
				terrain = "elevated"
				biome = "forest" if moisture > 0.48 else "meadow"
			elif moisture > 0.72:
				terrain = "forest"
				biome = "forest"
			elif moisture < 0.28:
				terrain = "meadow"
				biome = "desert"
			else:
				terrain = "grass"
				biome = "meadow"
			var key: String = "%d,%d" % [q, r]
			tiles[key] = {
				"q": q, "r": r, "terrain": terrain, "elevation": elevation,
				"moisture": moisture, "fertility": clamp(moisture * 0.7 + elevation * 0.08, 0.0, 1.0),
				"biome": biome, "occupied": false, "object_id": "", "resources": 3
			}
	return {"seed": seed_value, "tiles": tiles}
