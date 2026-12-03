class_name PropData
extends Resource
## A world prop you work on with a tool (tree, boulder, ...). Referenced by the prop's scene (Obstacle.prop).

@export var display_name := ""
@export_enum("axe", "pickaxe") var tool_kind := "axe"  ## tool needed to work on it
@export var hit_points := 3  ## successful hits needed to destroy it
@export var time_per_hit := 0.8  ## seconds one hit takes
@export var drop: ItemData  ## what every successful hit gives
@export var amount_per_hit := 1
@export var bonus_drop: ItemData  ## extra loot given when it is destroyed (optional)
@export var bonus_min := 0
@export var bonus_max := 0
