# 应用管家 · 横竖屏自适应适配

将车机专用强制横屏应用 `com.yunpan.appmanage 1.9.2` 改造为**横屏 / 竖屏自适应**，并针对荣耀 Magic8 Pro 挖孔屏完成竖屏 UI 深度适配的完整记录与发行版。

> 仓库名称按 GitHub 命名规则使用连字符形式：`ying-yong-guan-jia`（仓库名不允许空格），对应中文名「应用管家」。

## 效果对比

| 维度 | 原始 APK | 本发行版 |
|---|---|---|
| 屏幕方向 | 强制 `sensorLandscape`（93 处） | 横竖屏自适应，旋转不崩溃 |
| 密度基准 | 固定 960×540dp 车机基准 | 竖屏 420dp / 横屏 960dp 动态切换 |
| 状态栏 / 挖孔 | 全屏沉浸，遮挡状态栏 | 竖屏完整显示状态栏，内容起点 `y=136` 避开挖孔 |
| 主界面 | 图标小、挤在上 1/3 | 3 列网格铺满竖屏，图标约 132px、文字约 41px |
| 设置页 | 右侧裁切、选项挤压 | 独立竖屏布局，适配模式 7 项一屏显示 |
| 执行命令页 | 按钮横排一行、靠左 | 3×3 多行网格，全部按钮居中 |
| 其它弹窗 | 按横屏宽屏写死易裁切 | 146 个 `layout-port` 竖屏布局覆盖 |
| 横屏体验 | 原车机风格 | **完全保留** |

## 下载

- 成品安装包：[`dist/com.yunpan.appmanage_1.9.2_portable.apk`](dist/com.yunpan.appmanage_1.9.2_portable.apk)
- 同名附件亦已发布到本仓库 **Releases** 页（Tag `v1.9.2-portable`）。

> 签名说明：重新打包使用自生成测试签名，与原厂签名不同。首次安装需先卸载原版（`adb uninstall com.yunpan.appmanage`），应用内设置会重置；此后同签名更新可直接覆盖安装。本仓库不包含签名私钥。

## 详细经验总结

**[docs/经验总结.md](docs/经验总结.md)** —— 包含设备参数实测、五层改造架构、7 大问题的「现象 → 定位 → 根因 → 方案 → 验证」全过程、关键 smali 代码、8 条踩坑对照表、完整重打包命令与真机验收数据。

## 真机截图

| 修改前（横屏强制） | 修改后（竖屏主界面） |
|---|---|
| ![修改前](screenshots/01_before_landscape.png) | ![竖屏主界面](screenshots/02_after_portrait_home.png) |

| 竖屏设置页 | 竖屏执行命令页 |
|---|---|
| ![设置页](screenshots/03_after_portrait_settings.png) | ![执行命令页](screenshots/04_after_portrait_shell.png) |

横屏回归效果：[`screenshots/05_after_landscape_restored.png`](screenshots/05_after_landscape_restored.png)

## 目录结构

```
.
├── README.md                       # 本文件
├── docs/经验总结.md                # 详细经验总结（核心文档）
├── dist/                           # 成品 APK
├── screenshots/                    # 真机对比截图
├── patches/                        # 关键修改文件快照
│   ├── smali/                      # 4 个核心 smali 修改
│   └── res/                        # 竖屏布局与尺寸/主题资源
└── scripts/build_portable.sh       # 重打包命令参考脚本
```

## 核心修改点速览

1. `AndroidManifest.xml`：删除 93 处 `screenOrientation="sensorLandscape"`，移除 94 个 Activity 的 `orientation|screenSize` `configChanges`。
2. `smali/da/g.smali`：公共基类按 `widthPixels < heightPixels` 动态 `UnitsManager.setDesignWidth(420f/960f)` 并调用 `AutoSize.autoConvertDensity()`；`onConfigurationChanged()` 仅透传父类，不再手动 `recreate()`。
3. `smali/if/a.smali`：`Lif/a;->A0(Window;IZ)V` 竖屏分支清除 `FLAG_FULLSCREEN(0x400)` 与 `FLAG_LAYOUT_NO_LIMITS(0x200)`，调用 `B0(window, 1)` 显示系统栏。
4. `smali/com/owen/tvrecyclerview/widget/V7GridLayoutManager.smali`：竖屏缩减列数（`>=7 → 3`，其余 `>=3 → 2`）。
5. `smali/com/yunpan/appmanage/ui/ActivityShell.smali`：竖屏用 Activity `getResources()` 判方向，切原生 `GridLayoutManager(3)` 实现多行按钮。
6. `res/layout-port/*`（146 个）与 `res/values-port/*`：竖屏专属布局，横屏资源零改动。

## 复现构建

参见 [scripts/build_portable.sh](scripts/build_portable.sh) 与 [docs/经验总结.md](docs/经验总结.md) 第六节。需要 `apktool`、`zipalign`、`apksigner`、`keytool`、`adb`。

---

仅作软件兼容性与逆向适配技术学习记录使用。
