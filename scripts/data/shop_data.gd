class_name ShopData
extends Resource
## A shop: its name, when it's open, and what it sells (at each item's own price).
## Make new shops in data/shops/.

@export var id: String = ""
@export var display_name: String = ""
## Venue id for OpeningHours (e.g. "magicburger").
@export var venue: String = ""
## Item ids it sells.
@export var stock: Array[String] = []
## Extra items, sold only at its drive-through window (you have to be in a car).
@export var car_stock: Array[String] = []
## Extra items, sold only once this story flag is set.
@export var flag_stock: Array[String] = []
@export var stock_flag: String = ""
## The same for regulars: {flag: [item ids]}.
@export var later_stock: Dictionary = {}
## Item ids it buys from you, at their own price.
@export var buys: Array[String] = []


## What it sells you right now.
func for_sale(in_car: bool = false) -> Array[String]:
	var out := stock.duplicate()
	if in_car:
		out.append_array(car_stock)
	if stock_flag != "" and GameState.get_flag(stock_flag):
		out.append_array(flag_stock)
	for flag: String in later_stock:
		if GameState.get_flag(flag):
			out.append_array(later_stock[flag])
	return out
