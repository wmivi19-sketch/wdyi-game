extends RefCounted
## Observation points reuse the original rooms and their material vocabulary.

const CHAPTERS := [
	{"title": "灰烬尚温", "subtitle": "木屋 / 从日常之物开始", "thought": "醒来时，炉火还没有熄。桌上的手记只剩一句：先看清你手边的东西。"},
	{"title": "光穿过什么", "subtitle": "回廊 / 材料改变光的模样", "thought": "同一束光，穿过彩窗便有了颜色。这里的人把这种变化称为「回应」。"},
	{"title": "被留下的微光", "subtitle": "教堂 / 为神性留下一个疑问", "thought": "第四天清晨，钟没有响。孩子们搁在长椅旁的玻璃瓶还亮着。绕过祭坛，回廊深处的石阶通往钟楼。"},
]

const ENTRIES := [
	{
		"id": "wood", "stage": 0, "kind": "material", "name": "旧木", "object": "木箱边沿", "tag": "纤维 · 承托 · 可燃",
		"node": "Storage/Crate3", "offset": Vector3(0, 0.72, 0),
		"texture": "res://worlds/cabin/assert/asset/delivery_20261028/images/f01.png",
		"body": "木纹顺着箱角延伸，磨损处露出浅色纤维。它曾是活着的树，如今承托着另一个人的日常。",
		"use": "收下一小片松动的木屑。可作为引火物，也能用于简单修补。",
		"echo": "你分不清掌心的暖意来自炉火，还是来自它曾经生长的日子。",
	},
	{
		"id": "copper", "stage": 0, "kind": "material", "name": "灯铜", "object": "桌上的旧油灯", "tag": "金属 · 导热 · 易留痕",
		"node": "Study/OilLamp", "offset": Vector3(0, 0.48, 0),
		"texture": "res://worlds/cabin/assert/asset/delivery_20261028/images/o03.png",
		"body": "灯身的铜色已被手指磨亮，凹处仍积着暗绿。火焰并不属于铜，铜却替人把火留在身边。",
		"use": "收好灯座旁的旧铜屑。可以导热、连结，也可以承载一道刻痕。",
		"echo": "手记的页边写着：「容器不必成为火，才能守住一点光。」",
	},
	{
		"id": "letter", "stage": 0, "kind": "echo", "name": "未署名的手记", "object": "摊开的书页", "tag": "回声 / 关于观物",
		"node": "Study/OpenBook", "offset": Vector3(0, 0.02, 0),
		"body": "「把那个框叫出来。它不会替你造出东西，只会让你看见已经存在的性质。先认识材料，再谈改变。」\n\n下面有一行较浅的字，像被人反复擦去：\n「不要急着把所有回应都叫作神迹。」",
		"echo": "这套观物之法，似乎曾属于另一个在此醒来的人。",
	},
	{
		"id": "glass", "stage": 1, "kind": "material", "name": "彩璃", "object": "左侧彩窗", "tag": "脆质 · 透光 · 染色",
		"point": Vector3(-4.08, 3.5, -7.5),
		"texture": "res://assets/elements/W03_stained_glass.png",
		"body": "细小的铅条把彩色玻璃连接起来。光穿过时没有变得更多，只是把原本看不见的颜色铺在石上。",
		"use": "拾起窗台上已有的彩璃碎片。它可以筛选光，也提醒你：美丽的材料同样会破裂。",
		"echo": "这里的匠人先学会了让光改变颜色，后来才开始为它写下颂词。",
	},
	{
		"id": "stone", "stage": 1, "kind": "material", "name": "廊石", "object": "光里的石板", "tag": "矿质 · 坚硬 · 蓄温",
		"point": Vector3(1.35, 0.06, -6.6),
		"texture": "res://assets/ground/T01_floor_stone.png",
		"body": "石板有一处被鞋底磨平的浅凹。彩窗投下的颜色停在表面；阴影移过后，石头仍是石头。",
		"use": "收起接缝里松脱的一粒石屑。适于承重、研磨，也能保存受力的痕迹。",
		"echo": "如果光是短暂的，是什么让它留下了温度？",
	},
	{
		"id": "threshold", "stage": 1, "kind": "echo", "name": "门上的残句", "object": "回廊尽头的大门", "tag": "回声 / 关于回应",
		"point": Vector3(0, 2.7, -19.65),
		"body": "门环下刻着一段几乎磨平的句子：\n\n「材料各有其性，心念不能令石成蜡。\n所谓回应，始于承认它本来的样子。」\n\n你用手背碰了碰石墙。它比窗光照着的地方更凉。",
		"echo": "或许，改变世界之前，得先学会听它说话。",
	},
	{
		"id": "wax", "stage": 2, "kind": "material", "name": "余蜡", "object": "左侧烛台", "tag": "软质 · 遇热熔化 · 供燃",
		"node": "Elements/Candles/Candelabrum_Outer_Left", "offset": Vector3(0, 1.15, 0),
		"texture": "res://assets/elements/P02_single_candle.png",
		"body": "烛台底部积着一圈冷蜡。新蜡覆盖旧蜡，像许多个夜晚被安静地叠在一起。",
		"use": "收下一滴已经凝固的余蜡。可封缄、塑形，也能为灯芯延续片刻火光。",
		"echo": "它每少去一点，四周便亮一点。你忽然理解了人们为何会在这里停留。",
	},
	{
		"id": "white_stone", "stage": 2, "kind": "material", "name": "白垩石", "object": "祭坛的石缘", "tag": "矿质 · 可雕刻 · 留痕",
		"node": "Elements/Altar/Altar_Table", "offset": Vector3(0.95, 0.7, 0),
		"texture": "res://worlds/church/assets/building/家具陈设/F48_白石祭坛桌-v1.png",
		"body": "白石并非毫无瑕疵，近看能辨出细孔和刻刀的偏移。神圣的形状，也曾从一块普通的石料开始。",
		"use": "收好石缘掉落的一点白色粉末。可留下记号，也能用于填补细小缝隙。",
		"echo": "石头没有宣称自己神圣。是雕刻它、擦拭它、向它低头的人，留下了这些痕迹。",
	},
	{
		"id": "offering", "stage": 2, "kind": "echo", "name": "无声的圣器", "object": "祭坛中央的圣器", "tag": "回声 / 关于神性",
		"node": "Elements/Altar/Gold_Monstrance", "offset": Vector3(0, 0.4, 0),
		"body": "圣器没有发光。你看见的金色，来自彩窗和烛火。\n\n但在你想起木的承托、铜的守护、玻璃的透光、石的留温与蜡的消耗时，观物框的边缘轻轻亮了一下。\n\n你还不知道那意味着什么。",
		"echo": "也许神性并不急着被命名。先记住这些微小的回应。",
	},
]


static func entry(id: String) -> Dictionary:
	for item in ENTRIES:
		if item.id == id:
			return item
	return {}


static func for_stage(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in ENTRIES:
		if item.stage == index:
			result.append(item)
	return result
