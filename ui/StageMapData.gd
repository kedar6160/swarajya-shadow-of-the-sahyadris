class_name StageMapData
extends RefCounted

const WORLD_RECT := Rect2(-10.0, 500.0, 720.0, 410.0)

const SECTIONS: Array[Dictionary] = [
	{"name": "Ragho's Farm & Farmhouse", "short": "Ragho's Farm", "rect": Rect2(26.0, 840.0, 48.0, 42.0), "center": Vector2(50.0, 862.0), "color": Color(0.42, 0.36, 0.16, 0.48)},
	{"name": "Tabela / Gotha", "short": "Tabela", "rect": Rect2(14.0, 822.0, 26.0, 24.0), "center": Vector2(28.0, 834.0), "color": Color(0.48, 0.32, 0.18, 0.52)},
	{"name": "Village & Market", "short": "Village", "rect": Rect2(26.0, 758.0, 68.0, 84.0), "center": Vector2(62.0, 798.0), "color": Color(0.30, 0.44, 0.25, 0.42)},
	{"name": "Lohar Ironsmith Forge", "short": "Forge", "rect": Rect2(44.0, 791.0, 9.0, 9.0), "center": Vector2(48.0, 795.5), "color": Color(0.85, 0.48, 0.16, 0.72)},
	{"name": "Market Stalls & Pottery", "short": "Market", "rect": Rect2(68.0, 806.0, 21.0, 32.0), "center": Vector2(72.0, 818.0), "color": Color(0.76, 0.52, 0.22, 0.55)},
	{"name": "Dense Forest & Hunting", "short": "Forest Hunt", "rect": Rect2(118.0, 680.0, 185.0, 200.0), "center": Vector2(208.0, 774.0), "color": Color(0.14, 0.34, 0.18, 0.48)},
	{"name": "Temple Ruins — Training", "short": "Temple Train", "rect": Rect2(325.0, 675.0, 175.0, 165.0), "center": Vector2(372.0, 766.0), "color": Color(0.34, 0.34, 0.22, 0.38)},
	{"name": "Lake & Stream", "short": "Lake", "rect": Rect2(440.0, 760.0, 40.0, 43.0), "center": Vector2(460.0, 788.0), "color": Color(0.16, 0.50, 0.74, 0.80)},
	{"name": "Old Temple Ruin", "short": "Temple Ruin", "rect": Rect2(429.0, 737.0, 12.0, 10.0), "center": Vector2(456.0, 728.0), "color": Color(0.68, 0.56, 0.34, 0.80)},
	{"name": "Main Fort & Cannons", "short": "Fort", "rect": Rect2(490.0, 540.0, 165.0, 150.0), "center": Vector2(565.0, 578.0), "color": Color(0.84, 0.24, 0.20, 0.52)},
]

const BUILDINGS: Array[Rect2] = [
	Rect2(42.5, 770.0, 15.0, 12.0),
	Rect2(33.7, 799.3, 8.6, 7.4),
	Rect2(33.7, 812.3, 8.6, 7.4),
	Rect2(67.7, 762.3, 8.6, 7.4),
	Rect2(80.7, 762.3, 8.6, 7.4),
	Rect2(46.5, 822.0, 7.0, 8.0),
	Rect2(73.5, 772.1, 8.0, 6.8),
	Rect2(29.0, 772.0, 8.0, 8.0),
	Rect2(80.5, 830.0, 8.0, 8.0),
	Rect2(36.0, 858.0, 8.0, 9.0),
	Rect2(23.0, 830.5, 10.0, 7.0),
	Rect2(72.0, 829.7, 5.0, 5.6),
	Rect2(46.8, 794.3, 2.4, 2.4),
	Rect2(69.0, 808.5, 3.0, 1.8),
	Rect2(69.3, 816.0, 3.0, 1.8),
	Rect2(69.3, 823.5, 3.0, 1.8),
	Rect2(429.0, 737.0, 12.0, 10.0),
	Rect2(548.0, 576.0, 14.0, 3.0),
	Rect2(568.0, 576.0, 14.0, 3.0),
]

const TRAIL_POINTS: Array[Vector2] = [
	Vector2(50.0, 862.0),
	Vector2(30.0, 834.0),
	Vector2(60.0, 826.0),
	Vector2(62.0, 796.0),
	Vector2(92.0, 782.0),
	Vector2(142.0, 786.0),
	Vector2(208.0, 774.0),
	Vector2(298.0, 766.0),
	Vector2(396.0, 756.0),
	Vector2(435.0, 742.0),
	Vector2(495.0, 680.0),
	Vector2(530.0, 635.0),
	Vector2(565.0, 578.0),
]
