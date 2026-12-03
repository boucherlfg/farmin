class_name CropData
extends Resource
## A plantable crop. Referenced by its seed item (ItemData.crop).

@export var display_name := ""
@export var max_age := 3  ## growth steps until ripe
@export var tile_source := 0  ## first tile id of this crop in tilesets/crops.tres (+ growth stage 0-3)
@export var produce: ItemData  ## what harvesting gives
@export var wild_textures: Array[Texture2D] = []  ## the wild plant growing in 3 stages; the last one is ready to forage
