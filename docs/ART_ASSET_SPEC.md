# 素材交接
已查看桌面「BOSS和主角」内的两张 WebP 三视图。原件副本位于 assets/references。白龙有浅色长发、角、翅膀和尾巴；女仆有蓝色长发、蓝白围裙和分叉尾鳍。游戏绘制独立的程序像素占位角色，参考图仅用于造型沟通。
|交付内容|单帧规格|动画与帧数建议|交付路径|
|---|---|---|---|
|白龙战士|48×48|idle 4、run 6、jump 2、fall 2、attack 5、cast 6、hurt 2、death 6|assets/characters/warrior/|
|潮汐女仆|80×80|idle 4、move 6、sweep 8、orb 6、ring 8、rush 6、hurt 2、death 8|assets/bosses/maid/|
|三类小怪及精英|48×48|idle 4、move 6、attack 5、hurt 2、death 5|assets/monsters/{id}/|
|地图|16×16 瓦片|海草、水面各 4 帧；地块含边缘和转角|assets/maps/tide_forest/|
|武器装备|24×24|每件 1 张|assets/items/|
|技能与受击|64×64|斩击、水球、水环各 6 帧|assets/effects/|
|界面|16×16 至 64×64|九宫格面板、按钮三态、技能图标|assets/ui/|
透明 PNG、无抗锯齿、面向右、脚底居中、同动作等宽横排。文件名 {id}_{action}.png。正式图集的路径、帧数、尺寸和速度在 assets/animations.json 按角色与动作配置。替换后请实测脚底和攻击时点。地图可替换 scenery.gd 与 map.gd 绘制层；所有占位图形均为开发版。

## 古堡资源
44 个物品图标使用 32 × 32 透明像素 PNG。怪物和 Boss 使用程序绘制可动占位角色。参考图核对结果、锚点、可替换接口见 CRIMSON_CASTLE.md。
## 第二章资源规格
内置 ImageGen 参考桌面「黑暗公爵.webp」所示的金发双马尾、蓝眼、红衬黑裙与黑金戟斧，重绘了待机、奔跑、斧斩、施法、冲锋和受击六个战斗姿势。桌面名为「绯月公女.webp」的文件实际是蓝发女仆。立绘副本仅存放在 assets/references。正式逐帧动画可替换 assets/animations.json 的条目。
四区各有独立全景和平台布局，前景包括可重复的蝠纹石墙、蔷薇平台与尖拱门。六类小怪各用一张原创透明姿势图，移动和飞行由程序驱动。资产在 assets/castle/painted，44 张 32×32 临时物品图标在 assets/castle/items。生成方向为 Q 版哥特人物图集、血月四区环境组画、蝙蝠与蔷薇建筑构件。原始画布在 D:/FantasyWorld/tools/castle-painted。

## 翡翠森境

已核对桌面 BOSS和主角/BOSS/炫彩猫娘.webp，项目副本为 assets/references/boss_03_reference.webp。设定包括蓝紫渐变长发、猫耳、金粉异色瞳、星形装饰和蓬松猫尾。独立绘制的六种战斗姿势分别保存在 assets/emerald/cat_*.png。角色目前使用单姿势、程序运动与技能特效组合，后续由正式透明 PNG 横向动作表替换。建议猫娘每帧 256×256，待机 4 帧、移动 6 帧、横扫 6 帧、护盾与咆哮各 6 帧，受击 3 帧、死亡 6 帧，统一脚底锚点。按 assets/animations.json 配置帧宽高、帧数、帧率和显示缩放。

三只生灵与艾琳使用同目录的透明 PNG，森林三幅远景独立于地形、碰撞和前景。forest_tiles.tres 管理草地、枝条跳台、藤门与摊位。装备、露珠和补给图标均为 32×32 透明 PNG。探索曲与战斗曲为本次原创临时编曲。

## 星辉院长与星辉魔法学院

参考图归档于 assets/references/boss_04_reference.webp。保留侧辫紫色长发、斜戴小帽、紫蓝金饰外袍、白裙、折扇与提灯。assets/academy 的 idle、open、fan、sigil、lamp、hurt 为独立新绘临时姿势。正式动作表建议每帧 256×256 透明 PNG，脚底对齐，待机 4 帧、开扇与挥扇各 6 帧、举灯 6 帧、战败 6 帧。通过 assets/animations.json 更换资源、帧数与缩放。道具继续使用 32×32 透明 PNG。

## 星种研究所

四张参考图已保存在 assets/references/ch5_elite_idle.webp、ch5_elite_laugh.webp、ch5_form1.webp 与 ch5_form2.webp。替换战斗姿势时保留常态和大笑的朝向差异，以及第二形态独立短发角色与支援机的轮廓。推荐 Boss 每帧 256×256、精英每帧 160×160 的透明 PNG 动作表，以脚底为锚点。所有临时战斗姿势与物品图标位于 assets/lab。

## 太阳神女与太阳神殿

原图 assets/references/chapter6/太阳神女.webp 保留橙色长发、向日葵胸针与发饰、白色礼服、黑缎带和棕色神谕书。assets/sun 包含独立重绘的地面、蓄力、虚弱、升降、悬停、飞行移动、空中施法及消散姿势，以及三类怪物和三位护卫的站姿、攻击和倒地姿势。现版通过关键姿势、位移和特效组合播放。正式逐帧替换可使用 256×256 透明 PNG、每行动 4 至 8 帧、脚底居中，在 assets/animations.json 配置裁切与比例。五种武器透明图标均为 32×32。四张背景、花海地层、浮雕地砖和跳台位于同目录。
