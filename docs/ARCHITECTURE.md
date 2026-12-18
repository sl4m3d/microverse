# Architecture

The project uses GDScript and Resource-style data dictionaries. `scripts/world/world.gd` owns presentation and placed objects, `world_generator.gd` owns deterministic terrain, `core/main.gd` coordinates UI, camera and gestures, and `save/` owns persistence.

No system requires network access.
