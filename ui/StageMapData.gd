class_name StageMapData
extends RefCounted

const WORLD_RECT := Rect2(-10.0, 500.0, 720.0, 410.0)

const SECTIONS: Array[Dictionary] = [
	{"name": "Ragho's Farm & Farmhouse", "short": "Ragho's Farm", "rect": Rect2(26.0, 840.0, 48.0, 42.0), "center": Vector2(50.0, 862.0), "color": Color(0.42, 0.36, 0.16, 0.48)},
	{"name": "Tabela / Gotha", "short": "Tabela", "rect": Rect2(12.0, 816.0, 26.0, 26.0), "center": Vector2(26.0, 830.0), "color": Color(0.48, 0.32, 0.18, 0.52)},
	{"name": "Village & Market", "short": "Village", "rect": Rect2(26.0, 760.0, 84.0, 72.0), "center": Vector2(64.0, 796.0), "color": Color(0.30, 0.44, 0.25, 0.42)},
	{"name": "Lohar Ironsmith Forge", "short": "Forge", "rect": Rect2(46.0, 789.0, 10.0, 10.0), "center": Vector2(34.0, 774.0), "color": Color(0.85, 0.48, 0.16, 0.72)},
	{"name": "Market Stalls & Pottery", "short": "Market", "rect": Rect2(70.0, 792.0, 22.0, 28.0), "center": Vector2(98.0, 816.0), "color": Color(0.76, 0.52, 0.22, 0.55)},
	{"name": "Dense Forest & Hunting", "short": "Forest Hunt", "rect": Rect2(118.0, 680.0, 185.0, 200.0), "center": Vector2(208.0, 774.0), "color": Color(0.14, 0.34, 0.18, 0.48)},
	{"name": "Temple Ruins — Training", "short": "Temple Train", "rect": Rect2(325.0, 675.0, 175.0, 165.0), "center": Vector2(372.0, 766.0), "color": Color(0.34, 0.34, 0.22, 0.38)},
	{"name": "Lake & Stream", "short": "Lake", "rect": Rect2(440.0, 760.0, 40.0, 43.0), "center": Vector2(460.0, 788.0), "color": Color(0.16, 0.50, 0.74, 0.80)},
	{"name": "Old Temple Ruin", "short": "Temple Ruin", "rect": Rect2(429.0, 737.0, 12.0, 10.0), "center": Vector2(456.0, 728.0), "color": Color(0.68, 0.56, 0.34, 0.80)},
	{"name": "Main Fort & Cannons", "short": "Fort", "rect": Rect2(490.0, 540.0, 165.0, 150.0), "center": Vector2(565.0, 578.0), "color": Color(0.84, 0.24, 0.20, 0.52)},
]

const BUILDINGS: Array[Rect2] = [
	Rect2(36.0, 779.0, 15.0, 12.0),
	Rect2(35.5, 796.0, 8.6, 7.4),
	Rect2(35.5, 812.0, 8.6, 7.4),
	Rect2(71.5, 776.0, 8.6, 7.4),
	Rect2(85.5, 776.0, 8.6, 7.4),
	Rect2(48.0, 816.5, 8.0, 6.8),
	Rect2(87.0, 800.5, 8.0, 6.8),
	Rect2(36.0, 858.0, 8.0, 9.0),
	Rect2(21.0, 826.0, 10.0, 7.0),
	Rect2(80.5, 811.0, 6.5, 5.0),
	Rect2(48.6, 792.1, 2.0, 1.6),
	Rect2(71.3, 809.9, 3.0, 1.6),
	Rect2(429.0, 737.0, 12.0, 10.0),
	Rect2(548.0, 576.0, 14.0, 3.0),
	Rect2(568.0, 576.0, 14.0, 3.0),
]

const TRAIL_POINTS: Array[Vector2] = [
	Vector2(50.0, 862.0),
	Vector2(30.0, 834.0),
	Vector2(64.0, 824.0),
	Vector2(64.0, 800.0),
	Vector2(88.0, 796.0),
	Vector2(142.0, 786.0),
	Vector2(208.0, 774.0),
	Vector2(298.0, 766.0),
	Vector2(396.0, 756.0),
	Vector2(435.0, 742.0),
	Vector2(495.0, 680.0),
	Vector2(530.0, 635.0),
	Vector2(565.0, 578.0),
]
