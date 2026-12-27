class_name Levels
## LEVELS: 5 level, har ek ki apni file. Yahan sirf un ka data raaste, ilaqon aur zombies ko diya jata hai.

const ALL := [Level1.DATA, Level2.DATA, Level3.DATA, Level4.DATA, Level5.DATA]


static func use(d: Dictionary) -> void:
	Areas.LIST = d.areas
	Terrain.use(d)
	Horde.BOSSES = d.bosses
	Horde.stage = ALL.find(d)
