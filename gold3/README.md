# 木屋 → 走廊 → 教堂

正式《逐神终焉》序章依次经过 **原封面 → 木屋 → 彩窗走廊 → 教堂 → 圣物教堂 → 余光医室 → 彩窗阶厅 → 公会接待大厅 → 苍翠大陆**。双击本目录中的 `启动逐神终焉.cmd` 可打开正式工程 `../../../wdyi-game/map/project.godot`。在本目录按 F5 可预览下文的三个场景。接入说明见正式工程的 `INITIAL_CHAPTER.md`。

三个场景已合并到当前 gold3 工程。打开 `project.godot`，按 **F5** 启动，默认先进入木屋。

1. `scenes/01_cabin.tscn`：木屋，来自 gold2 的暖光阁楼。
2. `scenes/02_corridor.tscn`：走廊，来自 gold3 的彩窗回廊。
3. `scenes/03_church.tscn`：教堂，来自原“新建游戏项目”，保留测试人物与换图面板。

点击底部的 **上一场景 / 下一场景** 按顺序切换；也可点击场景名称或按 **1 / 2 / 3** 直达。**PageUp / PageDown** 对应上一处 / 下一处。第一处和最后一处不会循环跳转。

总入口为 `scenes/main.tscn`，切换逻辑在 `scripts/scene_sequence.gd`。每次只激活一个场景，切换时卸载前一场景，防止相机、环境、光照和碰撞互相影响。每次进入场景会恢复原始状态。场景资源会在后台依次预加载并保留，返回时无需重新读盘；教堂的 90 个固定物件使用已保存的精确贴图边界，避免反复扫描透明像素。

木屋和教堂的依赖已复制到 `worlds/cabin`、`worlds/church`，保留各自的元素脚本和贴图导入参数；运行无需依赖上级目录。原 gold2 和教堂工程未修改。

木屋使用固定正交斜俯视镜头。走廊使用 WASD / 方向键移动、滚轮缩放、Home 回到入口。教堂采用正交斜俯视镜头并平滑跟随人物，WASD / 方向键对应画面方向，Shift 加速、空格跳跃、R 复位，人物可在测试面板中换图。

木屋已调整窗格投影、柔光、家具接触阴影、床品亮度、壁炉动态和镜头构图，并缓存 110 个物件的固定贴图边界。本机无窗口加载实测由约 **4.03 秒降至 0.57 秒**。换图或调整透明度阈值时会自动重新识别；维护入口和预览见 [`docs/cabin_optimization.md`](docs/cabin_optimization.md)。

场景切换优化后，本机无窗口实测教堂首次进入由约 **7.82 秒降至 0.22 秒**；预加载后的三个场景往返切换约 **0.22 秒**（包含过渡动画）。测量条件、原始记录与缓存维护见 [`docs/scene_switch_optimization.md`](docs/scene_switch_optimization.md)。

验证命令：`godot --headless --path . --script res://tests/test_scene_sequence.gd`。去掉 `--headless` 并添加 `-- --capture`，可将三个场景的运行截图保存到 `docs/sequence_01.png` 至 `docs/sequence_03.png`。

## 原彩窗走廊与元素模板

用 Godot 4.4 或更新版本导入本目录的 `project.godot`，按 **F5** 运行。已使用本机 Godot **4.7.2** 验证。

- 走廊场景：`res://scenes/02_corridor.tscn`，长 25 米、宽 8.6 米的封闭式彩窗走廊。两侧彩窗与石柱、尖拱顶肋、石板地面、烛台和尽头的哥特式双开大门均已配置。
- 运行后用 **WASD / 方向键** 沿走廊移动，滚轮缩放，**Home** 回到入口视角。大门目前是关闭状态的场景装饰。
- 修改前的场景保留在 `res://scenes/stained_gallery_original.tscn`；可复用墙体模块为 `res://scenes/corridor_wall_bay.tscn`。
- 大门资源与生成提示词见 [`docs/gothic_corridor_changes.md`](docs/gothic_corridor_changes.md)。
- 元素模板：`res://scenes/scene_element.tscn`，拖入主场景的 `Elements` 节点即可实例化。
- 使用说明：[`docs/场景元素模板使用说明.md`](docs/场景元素模板使用说明.md)。

选中元素实例的根节点，在检查器里拖入 **Texture**，调整 **Size Scale**、九宫格 **Pivot** 和 **Flip H / Flip V**。默认原点位于可见图像的下边中点，放到 Y=0 即可贴地。编辑器内直接预览变化，碰撞同步重建。

原始资源保留在 `output/asset`；其中28张 PNG 已复制到 `assets/ground` 和 `assets/elements`，可直接从 Godot 文件系统拖入。天空沿用上级“新建游戏项目”的 `assets/sky.png`，复制到 `assets/environment/sky.png`，本项目不依赖外部路径。

![主场景预览](docs/main_preview.png)
