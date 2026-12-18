
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$GITHUB_WORKSPACE"
WORK="$ROOT/work"

# 固定参考构建脚本版本
BUILD_REPO="https://github.com/s1lently/oneplus_ace5pro_kernel_build.git"
BUILD_COMMIT="ded6e28a8120694ece2f657fe8cec3e4a6477ec3"

mkdir -p "$WORK" "$ROOT/output"

echo "=== Clone build scripts ==="

git init "$WORK/kernel-builder"
cd "$WORK/kernel-builder"

git remote add origin "$BUILD_REPO"
git fetch --depth=1 origin "$BUILD_COMMIT"
git checkout --detach FETCH_HEAD

echo "=== Build Android 16 baseline ==="

# 仅用于验证编译环境，不代表 uwu-17.0 内核
set +e
bash build_android16.sh 2>&1 | tee "$ROOT/build.log"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

if [[ "$BUILD_STATUS" -ne 0 ]]; then
    echo "Kernel build failed."
    exit "$BUILD_STATUS"
fi

echo "=== Collect output ==="

IMAGE="kernel_workspace/kernel_platform/common/out/arch/arm64/boot/Image"
CONFIG="kernel_workspace/kernel_platform/common/out/.config"

test -s "$IMAGE" || {
    echo "Kernel Image not found!"
    exit 1
}

cp "$IMAGE" "$ROOT/output/Image"

if [[ -f "$CONFIG" ]]; then
    cp "$CONFIG" "$ROOT/output/kernel.config"
fi

sha256sum "$ROOT/output/Image" \
  > "$ROOT/output/kernel.sha256"

echo "=== Build information ==="
file "$ROOT/output/Image"
cat "$ROOT/output/kernel.sha256"

echo "=== Build completed ==="

#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$GITHUB_WORKSPACE"
WORK="$ROOT/work"

# 固定参考构建脚本版本，避免上游变化导致结果不可复现
BUILD_REPO="https://github.com/s1lently/oneplus_ace5pro_kernel_build.git"
BUILD_COMMIT="ded6e28a8120694ece2f657fe8cec3e4a6477ec3"

mkdir -p "$WORK" "$ROOT/output" "$ROOT/.ccache"

export CCACHE_DIR="$ROOT/.ccache"
export CCACHE_MAXSIZE=2G
export CCACHE_COMPILERCHECK=content

ccache -z || true

echo "=== Clone build scripts ==="

git init "$WORK/kernel-builder"
cd "$WORK/kernel-builder"

git remote add origin "$BUILD_REPO"
git fetch --depth=1 origin "$BUILD_COMMIT"
git checkout --detach FETCH_HEAD

echo "=== Enable ccache ==="

# 让 Kbuild 通过 ccache 调用 Clang
grep -q 'CC=clang' build_common.sh

sed -i 's/CC=clang/CC="ccache clang"/g' \
  build_common.sh

echo "=== Build Android 16 baseline ==="

# 该基线仅用于验证编译环境，不代表 uwu-17.0 内核
set +e
bash build_android16.sh 2>&1 | tee "$ROOT/build.log"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

if [[ "$BUILD_STATUS" -ne 0 ]]; then
    echo "Kernel build failed."
    exit "$BUILD_STATUS"
fi

echo "=== Collect output ==="

IMAGE="kernel_workspace/kernel_platform/common/out/arch/arm64/boot/Image"
CONFIG="kernel_workspace/kernel_platform/common/out/.config"

test -s "$IMAGE" || {
    echo "Kernel Image not found!"
    exit 1
}

cp "$IMAGE" "$ROOT/output/Image"

if [[ -f "$CONFIG" ]]; then
    cp "$CONFIG" "$ROOT/output/kernel.config"
fi

sha256sum "$ROOT/output/Image" \
  > "$ROOT/output/kernel.sha256"

echo "=== Build information ==="
file "$ROOT/output/Image"
cat "$ROOT/output/kernel.sha256"

ccache -s

echo "=== Build completed ==="
