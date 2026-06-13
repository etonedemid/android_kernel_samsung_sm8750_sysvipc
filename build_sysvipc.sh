#!/usr/bin/env bash
# Build the SM8750 (Galaxy S25) ReSukiSU kernel with ABI-safe SYSVIPC.
# Produces out/arch/arm64/boot/Image (flash with AnyKernel3).
#
# Prereqs:
#   1. ReSukiSU driver present at ./KernelSU (gitignored):
#        curl -LSs https://raw.githubusercontent.com/ReSukiSU/ReSukiSU/main/kernel/setup.sh | bash -s main
#   2. AOSP clang r510928 toolchain. Point $TOOLCHAIN at its root (the dir containing bin/clang).
#        export TOOLCHAIN=/path/to/clang-r510928
#
# The SuSFS overlay + SYSVIPC-via-KABI changes are already committed in this tree.
set -euo pipefail

KROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$KROOT/out"
TOOLCHAIN="${TOOLCHAIN:?Set TOOLCHAIN to your clang-r510928 root (dir containing bin/clang)}"
JOBS="$(nproc)"

export PATH="$TOOLCHAIN/bin:$PATH"
export ARCH=arm64 SUBARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu- CLANG_TRIPLE=aarch64-linux-gnu-
export KCFLAGS="-O2 -pipe -Wno-error -D__ANDROID_COMMON_KERNEL__"
export KCPPFLAGS="$KCFLAGS"
export IN_KERNEL_MODULES=1 DO_NOT_STRIP_MODULES=1 PAGE_SIZE=4096

MK=(make O="$OUT" ARCH=arm64 SUBARCH=arm64 LLVM=1 LLVM_IAS=1
    LD=ld.lld HOSTLD=ld.lld AR=llvm-ar NM=llvm-nm
    OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump OBJSIZE=llvm-size)

cd "$KROOT"
[ -e KernelSU/kernel ] || { echo "ERROR: run the ReSukiSU setup.sh first (see header)"; exit 1; }

echo "==> clang: $("$TOOLCHAIN/bin/clang" --version | head -1)"
"${MK[@]}" defconfig
grep -E "^CONFIG_SYSVIPC=|^CONFIG_KSU=|^CONFIG_KSU_SUSFS=" "$OUT/.config"
"${MK[@]}" -j"$JOBS" Image
echo "==> built: $OUT/arch/arm64/boot/Image"
