extends AssetSource
## Shells on the beach.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["shell"]


func build() -> void:
	k.blob(Vector3(0, 0.03, 0), Vector3(0.11, 0.07, 0.13), Color(Color("ffe3cf"), 0.0), Color(Color("e6a08c"), 0.0), 0.12, 2, 7, 4)
	k.blob(Vector3(0.35, 0.02, 0.2), Vector3(0.07, 0.05, 0.07), Color(Color("fff3e2"), 0.0), Color(Color("cfa98c"), 0.0), 0.0, 0, 6, 4)
