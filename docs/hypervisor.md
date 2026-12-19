# Hardware Virtualization (`primer.hypervisor`)

`primer.hypervisor` lets a Primer program create and run hardware-virtualized ARM64 microVMs directly on the host silicon — with **no C code, no libc, and no external VMM required**:

- **macOS on Apple Silicon (`macos-arm64`):** calls Apple's built-in `Hypervisor.framework` lazily via `dlopen`/`dlsym` from `libSystem.B.dylib`. Binaries must be signed with the `com.apple.security.hypervisor` entitlement (see below).
- **Linux on ARM64 (`linux-arm64`):** talks directly to `/dev/kvm` using raw `openat`/`ioctl`/`mmap` syscalls, configuring an in-kernel VGICv2 at `0x0800_0000` (distributor) and `0x0801_0000` (CPU interface). *(Cross-compilation and encoding are verified; live Linux ARM64 `/dev/kvm` hardware verification is ongoing.)*

Every function that opens a VM declares `uses hypervisor`, so `primer check --effects` reports hardware virtualization explicitly.

---

## API Overview

```primer
import primer.hypervisor
```

| Function / Method | Signature | Description |
|---|---|---|
| `hypervisor.create` | `(memory_mb: Integer) returns hypervisor.Vm fails HypervisorError` | Allocates `memory_mb` (4–1024 MB) of guest RAM mapped at IPA `0x4000_0000`, creates 1 ARM64 vCPU in EL1h (`CPSR = 0x3c5`), and returns a single-owner `Vm` handle (auto-closed on drop). |
| `vm.write_memory` | `(address: Integer, data: Bytes) fails HypervisorError` | Bounds-checked copy into guest physical RAM (`[0x4000_0000, 0x4000_0000 + size)`). |
| `vm.read_memory` | `(address: Integer, length: Integer) returns Bytes fails HypervisorError` | Bounds-checked read from guest physical RAM. |
| `vm.set_reg` | `(reg: Integer, value: Integer)` | Sets `x0..x30` (`0..30`), `SP_EL1` (`31`), `PC` (`32`), or `CPSR`/`PSTATE` (`33`). |
| `vm.get_reg` | `(reg: Integer) returns Integer` | Reads `x0..x30` (`0..30`), `SP_EL1` (`31`), `PC` (`32`), or `CPSR`/`PSTATE` (`33`). |
| `vm.set_irq` | `(pending: Boolean)` | Asserts or clears a pending virtual IRQ on the vCPU. |
| `vm.unmask_vtimer` | `()` | Unmasks the ARM generic virtual timer after servicing IRQ `#27` (required on macOS `Hypervisor.framework`; no-op on Linux KVM). |
| `vm.run` | `() returns VmExit fails HypervisorError` | Runs the vCPU natively until the next MMIO access, `HVC`, virtual timer activation, or shutdown. |
| `vm.mmio_reply` | `(value: Integer)` | Supplies the read result for an `mmio_read` (`kind == 1`) exit and advances `PC` transparently across macOS and Linux. |
| `vm.close` | `()` | Destroys the vCPU, unmaps and frees guest RAM, and tears down the VM immediately (also called automatically when `vm` leaves scope). |

### `VmExit` Fields

`vm.run()` returns a `VmExit(kind, address, size, reg, value, pc)`:

| `kind` | Meaning | Relevant Fields |
|---|---|---|
| `1` | `mmio_read` | `address` (guest IPA), `size` (1/2/4/8 bytes), `pc`. Complete with `vm.mmio_reply(value)`. |
| `2` | `mmio_write` | `address` (guest IPA), `size` (1/2/4/8 bytes), `value` (written register value), `pc`. `PC` is already advanced. |
| `3` | `hvc` | `value` (`x0` hypercall ID), `pc`. |
| `4` | `vtimer` | `value = 27` (ARM generic virtual timer fired; assert IRQ via `vm.set_irq(true)` and unmask via `vm.unmask_vtimer()` on EOI). |
| `5` | `shutdown` | PSCI `SYSTEM_OFF` (`0x8400_0008`). |
| `6` | `other` | Unhandled trap/exit (`size` holds EC/reason, `value` holds syndrome). |

---

## Entitlement on macOS Apple Silicon

macOS requires the `com.apple.security.hypervisor` entitlement on any binary that calls `Hypervisor.framework`. After compiling with `primer build`, sign ad-hoc with `codesign`:

```xml
<!-- hypervisor.entitlements -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.hypervisor</key>
    <true/>
</dict>
</plist>
```

```sh
primer build vmm.primer -o vmm
codesign --force --sign - --entitlements hypervisor.entitlements vmm
./vmm
```

> **Note:** Apple's `Hypervisor.framework` allows one active VM per OS process at a time (`vm.close()` frees it before creating another, or run separate VMM worker processes for concurrent VMs). On Linux `/dev/kvm`, multiple VMs may coexist in the same process.

See [`docs/kernel.md`](kernel.md) for building bare-metal ARM64 kernels (`--kernel`) and EL0 workloads (`--target user-arm64`) that boot inside `primer.hypervisor`.
