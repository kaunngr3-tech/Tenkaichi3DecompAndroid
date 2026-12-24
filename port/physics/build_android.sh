#!/bin/sh
# Active Ragdolls for Android arm64: MuJoCo 3.3.7 from source and the ImpactPhysics module, into the APK's jniLibs.
# Needs ANDROID_NDK_HOME, cmake, ninja and git. Run after port/tools/android.py.
set -eu
: "${ANDROID_NDK_HOME:?set ANDROID_NDK_HOME}"
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
WORK="$ROOT/port/build/physics-android"
OUT="$ROOT/android/app/src/main/jniLibs/arm64-v8a"
TC="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64"

[ -d "$WORK/mujoco" ] || git clone --depth 1 --branch 3.3.7 https://github.com/google-deepmind/mujoco "$WORK/mujoco"
cmake -S "$WORK/mujoco" -B "$WORK/build" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-29 -DANDROID_STL=c++_static \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_SHARED_LINKER_FLAGS=-Wl,-z,max-page-size=16384 \
    -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF -DMUJOCO_HARDEN=OFF -DMUJOCO_BUILD_EXAMPLES=OFF \
    -DMUJOCO_BUILD_SIMULATE=OFF -DMUJOCO_BUILD_TESTS=OFF -DMUJOCO_TEST_PYTHON_UTIL=OFF
cmake --build "$WORK/build" --target mujoco

mkdir -p "$OUT"
cp "$WORK/build/lib/libmujoco.so" "$OUT/"
"$TC/bin/aarch64-linux-android29-clang++" -std=c++20 -O2 -fPIC -shared -ffp-contract=off \
    -fvisibility=hidden -fvisibility-inlines-hidden -static-libstdc++ \
    -I"$WORK/mujoco/include" "$HERE/game/physics.cpp" -L"$OUT" -lmujoco \
    -Wl,-z,defs -Wl,-z,max-page-size=16384 -Wl,-soname,libImpactPhysics.so -o "$OUT/libImpactPhysics.so"
"$TC/bin/llvm-nm" -D "$OUT/libImpactPhysics.so" | grep ActiveRagdollStep
