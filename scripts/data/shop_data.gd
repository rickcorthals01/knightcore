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
