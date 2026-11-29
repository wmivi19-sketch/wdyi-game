# 哥特式彩窗走廊

主场景：`res://scenes/main.tscn`。

保留原有 HD-2D 彩窗与石构件，组成长 25 米、宽 8.6 米的双侧封闭走廊。添加真实的尖拱顶、横向石肋、端墙、两级门槛和大门两侧的烛台。入口相机正对尽头大门，地面保留彩窗投影与石板接缝。

大门参考用户提供的教堂图像，采用深木双扇、黄铜花饰与门环、层叠尖拱石框。门框和门扇合并在同一张透明贴图中，当前为关闭的装饰门，不含开门动画。

- 大门贴图：`res://assets/elements/D01_gothic_grand_door.png`，1024 × 1536 RGBA。
- 墙体模块：`res://scenes/corridor_wall_bay.tscn`。
- 修改前场景：`res://scenes/stained_gallery_original.tscn`。
- 重建工具：`tools/build_cathedral_corridor.py`，无需在运行游戏时执行。会使用保留的原场景重建主场景及墙体模块。
- 运行操作：WASD / 方向键沿走廊移动，滚轮缩放，中键拖动平移，Home 重置。

已用本机 Godot 4.7.2 Compatibility 渲染器运行并检查入口画面，运行日志无错误。`tests/capture_preview.gd` 生成的实际场景截图位于 `docs/main_preview.png`。

![实际场景预览](main_preview.png)

## 贴图生成记录

工具：内置 `image_gen`，通过 imagegen 技能生成，启用透明背景。输出已复制到项目 `assets/elements/D01_gothic_grand_door.png`。

参考图 1：用户提供的教堂图像 `codex-clipboard-07a28a7f-36b6-4311-84f6-5831771394fe.png`，仅参考风格与材质。

参考图 2：项目已有 `assets/elements/A01_pointed_window_frame.png`，用于匹配石框风格。

最终提示词：

```text
Use case: stylized-concept. Asset type: single transparent game sprite for a Godot HD-2D cathedral corridor. Generate ONE monumental CLOSED Gothic double door inside an ornate tall pointed stone arch portal. Image 1 is STYLE AND MATERIAL REFERENCE ONLY: use its atmospheric medieval cathedral architecture, aged charcoal-brown stone, warm gold highlights, detailed painterly pixel-art / HD2D game look. Image 2 is the existing matching stone window-frame asset, use compatible stone block scale, layered arch moulding and crisp detailed edges. Main subject: a massive cathedral entrance, two dark walnut door leaves with vertical timber panels, intricate antique bronze/gold Gothic tracery, small carved quatrefoil details, large paired bronze ring handles at lower center. Deeply layered pointed stone archivolts, slender clustered side columns, carved capitals, subtle worn gold edging, broad stone plinth feet. Warm restrained light on carved edges, door timber remains clearly visible and rich dark brown; no blown highlights. The door and complete portal are symmetrical, architectural FRONT ELEVATION, orthographic, zero perspective, verticals parallel. Portrait 2:3 composition, portal fills canvas with small transparent margin, entire frame and feet fully visible. Heavy stone portal about 1.6x as tall as wide, door opening about 2x as tall as wide. True transparent alpha background outside the stone silhouette. The inside of the portal is fully filled by the closed wood door. No corridor, room, people, altar, stairs, ground plane, background, text, logo, watermark, shadow plane or surrounding glow. Deliver only this single isolated door with its stone portal, production-ready detailed game sprite.
```
