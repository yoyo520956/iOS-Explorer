#!/bin/sh
# 可选脚本：在装有 XcodeGen 的 Mac 上，根据 project.yml 重新生成 .xcodeproj
# 仓库中已包含生成好的 iOSExplorer.xcodeproj，CI 不依赖本脚本。
set -e
if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate
  echo "已根据 project.yml 重新生成工程"
else
  echo "未安装 XcodeGen（可执行 brew install xcodegen），直接使用仓库自带的 iOSExplorer.xcodeproj 即可"
fi
