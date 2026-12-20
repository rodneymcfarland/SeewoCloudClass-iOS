#!/usr/bin/env bash
# 在 Mac 上一键构建：./build.sh            构建模拟器版并打包未签名 IPA
# 前置：已安装 Xcode（App Store 免费下载）
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "❌ 未找到 xcodebuild。iOS App 只能在 macOS + Xcode 上编译，请先从 App Store 安装 Xcode。"
  exit 1
fi

echo "▶ Xcode 版本："; xcodebuild -version

echo "▶ 构建模拟器版…"
xcodebuild -project SeewoCloudClass.xcodeproj -scheme SeewoCloudClass \
  -configuration Release -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO build

echo "▶ 归档真机版（未签名）…"
xcodebuild -project SeewoCloudClass.xcodeproj -scheme SeewoCloudClass \
  -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath build/SeewoCloudClass.xcarchive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO archive

echo "▶ 打包 IPA…"
mkdir -p build/Payload
cp -R build/SeewoCloudClass.xcarchive/Products/Applications/SeewoCloudClass.app build/Payload/
(cd build && zip -qry SeewoCloudClass-unsigned.ipa Payload)

echo "✅ 完成："
echo "   模拟器 App: build/DerivedData/Build/Products/Release-iphonesimulator/SeewoCloudClass.app"
echo "   未签名 IPA: build/SeewoCloudClass-unsigned.ipa（装真机需用 Apple ID 重签名）"
