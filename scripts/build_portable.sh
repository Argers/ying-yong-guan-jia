#!/usr/bin/env bash
# 应用管家 1.9.2 横竖屏自适应重打包参考脚本
# 用法：
#   APK_SRC="/path/to/com.yunpan.appmanage_1.9.2.apk" \
#   KEYSTORE="/path/to/test.jks" STORE_PASS="..." KEY_ALIAS="test" KEY_PASS="..." \
#   bash scripts/build_portable.sh
#
# 不内置任何私钥或密码； patches/ 中存放了需要对照的关键修改文件快照。

set -euo pipefail

APK_SRC="${APK_SRC:?请设置 APK_SRC 指向原始 APK}"
WORK_DIR="${WORK_DIR:-.work}"
DECODED="$WORK_DIR/decoded"
KEYSTORE="${KEYSTORE:?请设置 KEYSTORE 指向签名密钥库}"
STORE_PASS="${STORE_PASS:?请设置 STORE_PASS}"
KEY_ALIAS="${KEY_ALIAS:-test}"
KEY_PASS="${KEY_PASS:-$STORE_PASS}"
OUT_APK="${OUT_APK:-dist/com.yunpan.appmanage_1.9.2_portable.apk}"

mkdir -p "$WORK_DIR" "$(dirname "$OUT_APK")"

echo "[1/6] 隔离原始 APK"
cp -f "$APK_SRC" "$WORK_DIR/orig.apk"

echo "[2/6] 反编译"
apktool d -f "$WORK_DIR/orig.apk" -o "$DECODED"

echo "[3/6] 应用修改（请按 docs/经验总结.md 与 patches/ 对照执行）"
echo "  - AndroidManifest.xml：删除 screenOrientation=sensorLandscape；移除 orientation|screenSize"
echo "  - smali/da/g.smali：动态 setDesignWidth(420f/960f) + AutoSize.autoConvertDensity；清理 onConfigurationChanged"
echo "  - smali/if/a.smali：A0() 竖屏分支清 0x400/0x200 并 B0(window,1)"
echo "  - smali/.../V7GridLayoutManager.smali：竖屏降列"
echo "  - smali/com/yunpan/appmanage/ui/ActivityShell.smali：竖屏 GridLayoutManager(3)"
echo "  - res/layout-port/* 与 res/values-port/*：竖屏布局与尺寸"
read -r -p "确认已完成修改后按回车继续回编译..." _

echo "[4/6] 回编译"
apktool b "$DECODED" -o "$WORK_DIR/unsigned.apk"

echo "[5/6] 对齐与签名"
zipalign -f -v 4 "$WORK_DIR/unsigned.apk" "$WORK_DIR/aligned.apk"
apksigner sign --ks "$KEYSTORE" \
  --ks-key-alias "$KEY_ALIAS" \
  --ks-pass "pass:$STORE_PASS" \
  --key-pass "pass:$KEY_PASS" \
  --out "$WORK_DIR/signed.apk" \
  "$WORK_DIR/aligned.apk"
apksigner verify --verbose "$WORK_DIR/signed.apk"

echo "[6/6] 输出成品"
cp -f "$WORK_DIR/signed.apk" "$OUT_APK"
echo "完成：$OUT_APK"
echo "安装提示（测试签名与原厂签名不同，需先卸载）："
echo "  adb uninstall com.yunpan.appmanage"
echo "  adb install -r $OUT_APK"
