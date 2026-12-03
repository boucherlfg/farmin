class_name RecipeData
extends Resource
## One workshop recipe: spend the costs, get the output.

@export var output: ItemData
@export var costs: Dictionary[ItemData, int] = {}  ## item -> amount
