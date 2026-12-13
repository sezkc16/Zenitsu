#!/bin/bash
set -e
cd "$(dirname "$0")/.."
mkdir -p build

SDK=$(xcrun --sdk iphoneos --show-sdk-path)
echo "SDK: $SDK"

# Collect Dobby sources (platform-specific files selected by Dobby's own #ifdefs)
DOBBY_SRCS=$(find dobby/src -name '*.cc' -o -name '*.cpp' -o -name '*.c' | sort)

xcrun --sdk iphoneos clang++ \
  -arch arm64 \
  -isysroot "$SDK" \
  -miphoneos-version-min=14.0 \
  -std=c++17 \
  -fobjc-arc \
  -O2 \
  -dynamiclib \
  -Wl,-install_name,@rpath/Zenitsu.dylib \
  -Isrc \
  -Iimgui \
  -Iimgui/backends \
  -Idobby/include \
  -Idobby/src \
  src/main.mm \
  src/Overlay.mm \
  src/Menu.mm \
  src/Esp.mm \
  src/GameEsp.mm \
  src/Scanner.cpp \
  src/Hooks.mm \
  imgui/imgui.cpp \
  imgui/imgui_draw.cpp \
  imgui/imgui_tables.cpp \
  imgui/imgui_widgets.cpp \
  imgui/backends/imgui_impl_metal.mm \
  $DOBBY_SRCS \
  -framework Foundation \
  -framework UIKit \
  -framework CoreGraphics \
  -framework Metal \
  -framework MetalKit \
  -framework QuartzCore \
  -o build/Zenitsu.dylib

echo "Built build/Zenitsu.dylib"
ls -lh build/Zenitsu.dylib
