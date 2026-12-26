extends Node

signal play(mode: String, address: String)
signal leave(message: String)
signal sound(cue: String, at: Vector3)
signal notice(message: String,argument: Variant)
signal story_changed(step: int)
signal enemy_defeated(killer_id: int, kind: int)

const PORT := 24558
const HERE := Vector3.INF
