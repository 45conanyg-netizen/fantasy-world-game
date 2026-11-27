# 白龙紫白界面

scripts/dragon_theme.gd 管理圆角、面板、按钮、字体、提示、滑杆和紫白配色。首页插画、独立 Logo、纹章、吉祥物和启动资源位于 assets/ui/brand。六张章节封面位于 assets/ui/chapters，第一章为单独创作的潮汐海岸。

首页与吉祥物依据 assets/references/warrior_reference.webp 中的白龙三视图。插画生成描述包括紫藤庭院与银发白龙、坐在紫色书本上挥手的 Q 版白龙，以及有浅滩、礁石、海浪和远岛的明亮像素海岸。程序启动画面和首页使用相同的中英文 Logo。

Windows 发布预设使用 D:/FantasyWorld/tools/white-dragon-ui/windows-branded-release.exe 作为模板。该模板由 Godot 4.4.1 原始 Windows x64 发布模板写入现有 Bailong.ico 和「幻想大陆」的程序名称后生成。生成源码位于模板同目录的 BrandResources.cs。更新 Godot 版本后，用匹配版本的官方模板重新生成。

预览与验收见 D:/FantasyWorld/tools/white-dragon-ui。六章的通关状态继续从现有存档计算。章节页面只使用封面资源和既有章节编号。
