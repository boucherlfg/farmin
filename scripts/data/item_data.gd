class_name ItemData
extends Resource
## Anything that can sit in the inventory. Create instances in data/items/ and edit them in the Inspector.

@export var display_name := ""
@export var icon: Texture2D
@export var sell_price := 0  ## what the shop pays you for one. 0 = can't be sold
@export var buy_price := 0  ## what the shop charges, when it lists this item
@export_enum("none", "hoe", "can", "axe", "pickaxe") var tool_kind := "none"
@export var crop: CropData  ## set on seeds: the crop planted on tilled soil
@export var plants_tree := false  ## set on acorns: plants a sapling on grass
@export var place_scene: PackedScene  ## set on placeable items: scene put on a grass tile
@export var base_value := 0  ## vegetables: what the task board pays per unit (they can't be sold)
