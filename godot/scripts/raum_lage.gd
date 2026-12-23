class_name RaumLage
## Liegt eine Position im Innenraum? Innenräume sind Felder [x0, y0, x1, y1] mit x1 und y1 nicht mehr dazu.
## Eine Person auf dem linken oder oberen Rand eines Raums steht trotzdem im Raum, deshalb zählt ein Feld
## ab x0 und ab y0.

static func im_raum(p: Vector2, rect: Array) -> bool:
	return floorf(p.x) >= float(rect[0]) and floorf(p.x) < float(rect[2]) and floorf(p.y) >= float(rect[1]) and floorf(p.y) < float(rect[3])
