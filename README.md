# HakiOS — OnePlus 9 (`lemonade`, Snapdragon 888 / SM8350)

Port mínimo de arranque del kernel **XNU (`xnu-12377.121.6`)** de [HakiOS](https://github.com/oosexgang/hakios-xnu-kernel) para el **OnePlus 9 (`lemonade`, Qualcomm SM8350 / Lahaina)** mediante **OpenCore / OpenDuet** (`fastboot boot boot.img`, ejecución 100% en RAM, sin flashear particiones ni requerir un IPSW de Apple).

> **Alcance:** Este port está diseñado únicamente para **arrancar el kernel XNU + consola OpenCore/OpenLaunchd en pantalla** (`features = <>;`), sin drivers opcionales ni userland completo de iOS. Al reiniciar (o mantener encendido 15 s) el teléfono vuelve intacto a Android.

---

## Cadena de arranque

```text
fastboot boot boot.img (header v3, DTBs desde vendor_boot)
  └─ ABL (OnePlus 9)
      └─ OpenDuet (UEFI freestanding, framebuffer 1080×2400 @ 0xE4D00000)
          └─ loader.efi (XNULOADER v3, detecta board "lemonade")
              └─ XNU 12377.121.6 (mach.development.bcm2837, linked con ld64)
                  └─ OpenLaunchd (ramdisk APFS 4 MiB: menú OpenCore + shell #)
```

---

## Cómo arrancarlo en tu OnePlus 9 (solo RAM)

1. Descarga [`boot.img` (6.7 MiB)](https://github.com/sudo-apt-update-user/HakiOS-lemonade/releases/download/v0.1-kernel-boot/boot.img) o el paquete completo [`hakios-27.2-20261225-lemonade.zip` (20 MiB)](https://github.com/sudo-apt-update-user/HakiOS-lemonade/releases/download/v0.1-kernel-boot/hakios-27.2-20261225-lemonade.zip) desde [Releases](https://github.com/sudo-apt-update-user/HakiOS-lemonade/releases/tag/v0.1-kernel-boot) (o usa `./boot-ram.sh`, que lo descarga y verifica automáticamente).
2. Verifica el hash SHA-256 (opcional, ver [`SHA256SUMS`](SHA256SUMS)).
3. Reinicia tu OnePlus 9 con bootloader desbloqueado en modo **fastboot** (`Volumen Abajo + Encendido`, o `adb reboot bootloader`).
4. Arranca la imagen **en RAM** (no uses `fastboot flash`):
   ```bash
   fastboot boot boot.img
   ```
5. En pantalla deberías ver las franjas superiores de **OpenDuet** (blanco → azul → verde → amarillo), los logs del `XNULOADER v3` (`platform lemonade`), el log del kernel **Darwin 12377.121.6** y el menú/shell de **OpenCore**.
6. Para volver a Android, mantén presionado el botón de encendido ~15 segundos.

### Diagnóstico de franjas de OpenDuet

| Franja superior | Significado |
| :--- | :--- |
| **Blanca** | OpenDuet inició y escribió al framebuffer con MMU apagada (`0xE4D00000`) |
| **Azul** | Tablas de páginas creadas y MMU activada |
| **Verde** | Payload XNUP copiado a `0xF0000000` y tablas UEFI listas |
| **Amarilla** | `loader.efi` iniciado (sigue la consola del loader y el kernel XNU) |
| **Roja** | Fallo o chequeo detenido (el motivo exacto aparece escrito bajo las franjas) |

---

## Mapa de hardware verificado (`lemonade` / `sm8350`)

| Bloque | Valor | Fuente |
| :--- | :--- | :--- |
| **SoC** | Qualcomm SM8350 (`lahaina`, Snapdragon 888) | Linux mainline `sm8350.dtsi` |
| **Núcleos** | 8 (`4×A55 + 3×A78 + 1×X1`), `core-shift = 8`, `small-cores = 0x0f`, PSCI `smc` | Linux mainline `sm8350.dtsi` |
| **GICv3** | `GICD = 0x17A00000`, `GICR = 0x17A60000` (tamaño `0x100000`, stride `0x20000`) | Linux mainline `sm8350.dtsi` |
| **UFS** | `0x01D84000` | Linux mainline `sm8350.dtsi` |
| **Ventana MMIO** | `io-base = 0x00400000`, `io-size = 0x3FC00000` | Estándar HakiOS Qualcomm |
| **Framebuffer** | `0xE4D00000` (`Display Reserved`, `0x02400000`, `1080×2400 @ 32bpp`) | `Project-Silicium/Mu-Silicium` (`lemonadePkg`) |
| **Boot image** | Android Header `v3`, página `4096` (DTBs servidos por `vendor_boot`) | LineageOS `oneplus/sm8350-common` |

---

## Estructura del repositorio

- `board.dts` y `soc.dtsi` — Paquete de dispositivo HakiOS para OnePlus 9 (`lemonade` / `sm8350`). Compatible con `tools/device.py add --from <repo>`.
- `device/oneplus/lemonade/` — Manifiesto de producto HakiOS (`product.json`, `board.mk`, `hakios_lemonade.mk`).
- `patches/0001-opencore-header-v3-vendor-boot.patch` — Parche mínimo en `OpenCoreBuild.py` para conservar Android Boot Header `v3` cuando `vendor_boot` provee los DTBs.
- `logs/duet-qemu.log` — Log real de verificación end-to-end en QEMU (`OpenDuet → loader.efi → XNU 12377.121.6 → OpenLaunchd #`).
- `docs/index.html` — Página web del proyecto (GitHub Pages).
- `SHA256SUMS` y `manifest.json` — Hashes y metadatos reproducibles de la compilación.

## Recompilar desde fuentes

```bash
git clone https://github.com/oosexgang/hakios-xnu-kernel.git hakios
cd hakios
tools/device.py add --from https://github.com/sudo-apt-update-user/HakiOS-lemonade.git
cp -r <este-repo>/device/oneplus device/
git apply <este-repo>/patches/0001-opencore-header-v3-vendor-boot.patch

arch/arm64/boot/build.sh
XNU_CLANG_DIR=/usr/lib/llvm-20/bin kernel/build.sh -j$(nproc)
PATH="/usr/lib/llvm-20/bin:$PATH" make package DEVICE=lemonade MODE=open
```

> **Nota:** Si tu variante de OnePlus 9 (`LE2110/LE2111/LE2113/LE2115/LE2117`) usa otro offset de framebuffer o ABL requiere el footer AVB de tu `boot.img` stock, puedes ejecutar `tools/opencore.sh dump --root` con el teléfono conectado por ADB y volver a empaquetar.

## Licencia

Basado en [oosexgang/hakios-xnu-kernel](https://github.com/oosexgang/hakios-xnu-kernel) (MIT / APSL 2.0). No incluye ningún archivo propietario de Apple ni firmware de Qualcomm/OnePlus.
