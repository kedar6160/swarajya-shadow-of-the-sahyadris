class_name StageMapData
extends RefCounted

const WORLD_RECT := Rect2(0.0, 480.0, 780.0, 460.0)

const SECTIONS: Array[Dictionary] = [
	{"name": "Village", "short": "Village", "rect": Rect2(14.0, 740.0, 100.0, 120.0), "center": Vector2(64.0, 848.0), "color": Color(0.30, 0.44, 0.25, 0.40)},
	{"name": "Lohar Ironsmith Forge", "short": "Forge", "rect": Rect2(46.0, 789.0, 10.0, 10.0), "center": Vector2(36.0, 760.0), "color": Color(0.85, 0.48, 0.16, 0.72)},
	{"name": "Dense Forest", "short": "Dense Forest", "rect": Rect2(140.0, 680.0, 220.0, 210.0), "center": Vector2(242.0, 768.0), "color": Color(0.14, 0.34, 0.18, 0.48)},
	{"name": "Temple Ruins — Training", "short": "Temple Training", "rect": Rect2(370.0, 640.0, 190.0, 240.0), "center": Vector2(465.0, 675.0), "color": Color(0.34, 0.34, 0.22, 0.36)},
	{"name": "Lake & Stream", "short": "Lake", "rect": Rect2(440.0, 760.0, 40.0, 43.0), "center": Vector2(460.0, 788.0), "color": Color(0.16, 0.50, 0.74, 0.80)},
	{"name": "Old Temple Ruin", "short": "Temple Ruin", "rect": Rect2(492.0, 742.0, 16.0, 16.0), "center": Vector2(500.0, 750.0), "color": Color(0.68, 0.56, 0.34, 0.78)},
	{"name": "Fort Ridge", "short": "Fort Ridge", "rect": Rect2(560.0, 520.0, 200.0, 240.0), "center": Vector2(660.0, 650.0), "color": Color(0.42, 0.18, 0.18, 0.34)},
	{"name": "Fort", "short": "Fort", "rect": Rect2(626.0, 570.0, 28.0, 12.0), "center": Vector2(640.0, 576.0), "color": Color(0.84, 0.24, 0.20, 0.82)},
]

const BUILDINGS: Array[Rect2] = [
	Rect2(38.0, 779.5, 12.6, 10.0),
	Rect2(36.5, 797.0, 7.0, 6.0),
	Rect2(36.5, 813.0, 7.0, 6.0),
	Rect2(72.5, 777.0, 7.0, 6.0),
	Rect2(86.5, 777.0, 7.0, 6.0),
	Rect2(48.75, 817.25, 6.5, 5.5),
	Rect2(87.75, 801.25, 6.5, 5.5),
	Rect2(48.6, 792.1, 1.6, 1.3),
	Rect2(71.3, 809.9, 2.3, 1.1),
	Rect2(495.5, 746.5, 9.0, 7.0),
	Rect2(625.0, 575.0, 12.0, 2.0),
	Rect2(643.0, 575.0, 12.0, 2.0),
]

const TRAIL_POINTS: Array[Vector2] = [
	Vector2(64.0, 800.0),
	Vector2(145.0, 785.0),
	Vector2(242.0, 768.0),
	Vector2(370.0, 765.0),
	Vector2(450.0, 765.0),
	Vector2(500.0, 750.0),
	Vector2(575.0, 680.0),
	Vector2(640.0, 576.0),
]
