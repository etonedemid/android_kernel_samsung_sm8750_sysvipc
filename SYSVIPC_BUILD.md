# Galaxy S25 (SM8750) — ReSukiSU kernel with SYSVIPC

A fork of the Kokuban `android_kernel_samsung_sm8750` ReSukiSU kernel (android15-6.6,
6.6.77) that **enables `CONFIG_SYSVIPC`** (System V IPC: shared memory, semaphores,
message queues) — needed to run a Linux distro in chroot — **without bootlooping** on
the stock vendor modules.

Verified booting on a Galaxy S25+ (pa2q).

## What's changed vs the upstream `resukisu` branch

- **`CONFIG_SYSVIPC=y`** in `arch/arm64/configs/defconfig`.
- **ABI-safe SYSVIPC** in `include/linux/sched.h`: enabling `CONFIG_SYSVIPC` normally
  inserts `sysvsem`/`sysvshm` into `struct task_struct`, shifting every later field
  offset and changing its genksyms CRC — which breaks the GKI KMI and makes prebuilt
  Samsung vendor modules fail to load (early bootloop). Instead, those two fields are
  folded into `task_struct`'s spare `ANDROID_KABI_RESERVE` slots (sysv_sem = 8 B → 1
  slot; sysv_shm = list_head 16 B → 2 slots). Under `__GENKSYMS__` they still read as
  the original `u64` reserves, so field offsets **and** symbol CRCs are byte-identical
  to stock → vendor modules keep loading.
- **SuSFS overlay applied** (simonpunk susfs4ksu, `gki-android15-6.6`) so ReSukiSU's
  SuSFS inline hooks (`CONFIG_KSU_SUSFS=y`) are present — this is the hook mechanism the
  official Kokuban release uses and the one that boots.
- Minor host-build fix: dropped `-Werror` from `tools/lib/bpf/Makefile` so
  `resolve_btfids` builds under newer clang.

## Building

```bash
# 1. Fetch the ReSukiSU driver into ./KernelSU (gitignored, external)
curl -LSs https://raw.githubusercontent.com/ReSukiSU/ReSukiSU/main/kernel/setup.sh | bash -s main

# 2. Get AOSP clang r510928 (the tree's target toolchain), e.g.:
#    https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main-kernel-build-2024/clang-r510928.tar.gz
export TOOLCHAIN=/path/to/clang-r510928   # dir containing bin/clang

# 3. Build
./build_sysvipc.sh
# -> out/arch/arm64/boot/Image
```

## Packaging / flashing

Drop `out/arch/arm64/boot/Image` into [AnyKernel3](https://github.com/osm0sis/AnyKernel3)
configured for the S25 (`block=/dev/block/by-name/boot`, `IS_SLOT_DEVICE=1`,
`split_boot`/`flash_boot`), `zip -r9`, and flash via recovery → Apply update → `adb sideload`.

> **SM8750 is 64-bit-only** — replace AnyKernel3's `tools/busybox` and `tools/magiskboot`
> with **arm64** builds (e.g. from a Magisk APK: `lib/arm64-v8a/libbusybox.so`,
> `libmagiskboot.so`), or flashing aborts with "busybox setup failed" / "Repacking image failed".

## Verify after boot

```bash
adb shell zcat /proc/config.gz | grep SYSVIPC   # CONFIG_SYSVIPC=y
adb shell ipcs                                  # prints IPC tables
```

## Credits

Base kernel: [YuzakiKokuban/android_kernel_samsung_sm8750](https://github.com/YuzakiKokuban/android_kernel_samsung_sm8750).
Root: [ReSukiSU](https://github.com/ReSukiSU/ReSukiSU). SuSFS: [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu).
