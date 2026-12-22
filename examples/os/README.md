# Primer ARM64 Mini-OS Example

A complete, self-contained ARM64 operating system example written 100% in Primer — **both** the EL1 kernel and the EL0 user-space program.

## What it demonstrates

- **ARM64 Linux boot protocol (`--format image`)** with live Device Tree Blob (`DTB`) verification via `hardware.boot_info()`.
- **4 KB-granule L1→L2→L3 page tables with hardware W^X enforcement** for both kernel and user space:
  - Kernel `[image_start(), code_end())` mapped EL1 RO+X; `[code_end(), image_end())` mapped EL1 RW+NX.
  - User ELF64 `PF_R|PF_X` code segment mapped EL0 RO+X (`PXN=1, UXN=0`); `PF_R|PF_W` data and stack pages mapped EL0 RW+NX (`PXN=1, UXN=1`).
- **In-kernel ELF64 `PT_LOAD` loader** parsing the W^X 2-segment ELF produced by `primer build --target user-arm64`.
- **2-core SMP boot** using PSCI `CPU_ON` (`hardware.hvc`) → `hardware.secondary_entry()` → `core_started(context)` with `hardware.Place` atomics and `sev`/`wfe`.
- **EL0 user-space execution & syscalls** via `kernel.user_frame`, `hardware.enter_user`, `trapped`, `hardware.svc` / `hardware.svc6`, and hardware-enforced fault-safe `hardware.copy_from_user` / `hardware.copy_to_user` (`ldtrb`/`sttrb`).
- **Clean VM poweroff** via PSCI `SYSTEM_OFF` (`hardware.hvc`).

## Build and run on QEMU

```sh
primer build examples/os/user.primer --target user-arm64 -o /tmp/os-user.elf
primer build examples/os/kernel.primer --kernel --format image -o /tmp/os-kernel.img

qemu-system-aarch64 \
  -M virt,gic-version=2 -cpu cortex-a72 -smp 2 -nographic \
  -kernel /tmp/os-kernel.img \
  -device loader,file=/tmp/os-user.elf,addr=0x41200000,force-raw=on
```
