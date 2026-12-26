# Building HakiOS for OnePlus 9 (`lemonade`, SM8350)

This repository contains the HakiOS device package (`board.dts`, `soc.dtsi`), OpenCore product manifest (`device/oneplus/lemonade/`), and header-v3 OpenCore patch needed to boot the **XNU (`xnu-12377.121.6`)** kernel on the **OnePlus 9 (`lemonade`, Snapdragon 888 / SM8350)**.

Nothing of Apple's (no IPSW, no Darwin userland, no device identity) and no proprietary Qualcomm/OnePlus firmware blobs are committed here.

## Build from source (Linux / Ubuntu 24.04)

```bash
# 1. Clone upstream HakiOS kernel repository
git clone https://github.com/oosexgang/hakios-xnu-kernel.git hakios
cd hakios

# 2. Import this device package and product manifest
tools/device.py add --from https://github.com/sudo-apt-update-user/HakiOS-lemonade.git
git clone https://github.com/sudo-apt-update-user/HakiOS-lemonade.git ../HakiOS-lemonade
cp -r ../HakiOS-lemonade/device/oneplus device/
git apply ../HakiOS-lemonade/patches/0001-opencore-header-v3-vendor-boot.patch

# 3. Validate board & SoC files
tools/boards.py check
tools/boards.py status lemonade

# 4. Build loader.efi, XNU kernel, and OpenCore/OpenDuet boot.img
arch/arm64/boot/build.sh
XNU_CLANG_DIR=/usr/lib/llvm-20/bin kernel/build.sh -j$(nproc)
PATH="/usr/lib/llvm-20/bin:$PATH" make package DEVICE=lemonade MODE=open
```

The resulting `out/target/product/lemonade/boot.img` is an Android Boot Image **Header v3** (`page 4096`) containing OpenDuet, `loader.efi`, XNU `12377.121.6`, and the open-source `OpenLaunchd` ramdisk.

## Boot in QEMU (verification without a phone)

```bash
tools/opencore.sh qemu out/target/product/lemonade/EFI --duet --no-picker
```

## Boot on the OnePlus 9 (RAM-only, no flashing)

```bash
adb reboot bootloader
fastboot boot out/target/product/lemonade/boot.img
```

Hold the power button for ~15 seconds to reboot cleanly back to Android.
