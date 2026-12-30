# Hardware Virtualization (`primer.hypervisor`)

`primer.hypervisor` lets Primer programs create and run hardware-virtualized microVMs matching the host architecture directly on host silicon, with no C code, libc, or external VMM:

- macOS on Apple Silicon (`macos-arm64`): loads `Hypervisor.framework` lazily via `dlopen`/`dlsym` from `libSystem.B.dylib`. Binaries need the `com.apple.security.hypervisor` entitlement (see [Entitlement on macOS Apple Silicon](#entitlement-on-macos-apple-silicon)).
- Linux on ARM64 (`linux-arm64`): talks directly to `/dev/kvm` via raw `openat`/`ioctl`/`mmap` syscalls. Requires read/write permission on `/dev/kvm` (typically membership in the `kvm` group).
- Linux on x86-64 (`linux-x86_64`): same `/dev/kvm` interface on x86-64 hosts; see [On x86-64](#on-x86-64) for guest differences.

On ARM64, the guest has no built-in interrupt controller: device accesses arrive as `mmio_read`/`mmio_write`, the virtual timer arrives as `vtimer`, and `vm.set_irq` injects guest IRQs. This avoids host GICv2 vs GICv3 differences on Linux.

Functions that create VMs declare `uses hypervisor`, so `primer check --effects` reports virtualization usage explicitly.

## API Overview

```primer
import primer.hypervisor
```

| Function / Method | Signature | Description |
|---|---|---|
| `hypervisor.create` | `(memory_mb: Integer) returns hypervisor.Vm fails HypervisorError` | Allocates `memory_mb` (4-4096 MB; up to 2048 on x86-64) of guest RAM mapped at IPA `0x4000_0000`, creates 1 vCPU (ARM64 EL1h, `CPSR = 0x3c5`), and returns a single-owner `Vm` handle (auto-closed on drop). |
| `hypervisor.create_cores` | `(memory_mb: Integer, cores: Integer) returns hypervisor.Vm fails HypervisorError` | Creates a VM with 1-16 concurrent vCPUs (see [Multi-core VMs](#multi-core-vms)). |
| `hypervisor.create_from` | `(file: File, cores: Integer) returns hypervisor.Vm fails HypervisorError` | Creates a multi-core VM backed by a memory snapshot written with `vm.save_memory` (see [Memory snapshots](#memory-snapshots)). |
| `vm.write_memory` | `(address: Integer, data: Bytes) fails HypervisorError` | Bounds-checked copy into guest physical RAM (`[0x4000_0000, 0x4000_0000 + size)`). |
| `vm.read_memory` | `(address: Integer, length: Integer) returns Bytes fails HypervisorError` | Bounds-checked read from guest physical RAM. |
| `vm.save_memory` | `(file: File, length: Integer) fails HypervisorError` | Writes the first `length` bytes of guest RAM to an open file. |
| `vm.set_reg` | `(reg: Integer, value: Integer)` | Sets `x0..x30` (`0..30`), `SP_EL1` (`31`), `PC` (`32`), or `CPSR`/`PSTATE` (`33`). |
| `vm.get_reg` | `(reg: Integer) returns Integer` | Reads `x0..x30` (`0..30`), `SP_EL1` (`31`), `PC` (`32`), or `CPSR`/`PSTATE` (`33`). |
| `vm.set_irq` | `(pending: Boolean)` | Asserts or clears a pending virtual IRQ on the current vCPU. |
| `vm.unmask_vtimer` | `()` | Unmasks the ARM generic virtual timer after servicing IRQ #27 (`vm.run` will not report another timer exit until unmasked). |
| `vm.run` | `() returns VmExit fails HypervisorError` | Runs vCPUs natively until the next MMIO exit, `HVC`, virtual timer exit, or shutdown. |
| `vm.core` | `() returns Integer` | Zero-based core index for the most recent `vm.run` exit; `set_reg`, `get_reg`, `set_irq`, `unmask_vtimer`, and `mmio_reply` target that core. |
| `vm.set_timer` | `(microseconds: Integer) fails HypervisorError` | Linux single-core only: forces `vm.run` to return with `kind == 4, value == 0` after `microseconds` of wall-clock time (`0` cancels). |
| `vm.mmio_reply` | `(value: Integer)` | Supplies the read value for an `mmio_read` (`kind == 1`) or `port_read` (`kind == 7`) exit and advances `PC`. |
| `vm.close` | `()` | Destroys vCPUs, unmaps guest RAM, and tears down the VM immediately (also runs on drop). |

### `VmExit` Fields

`vm.run()` returns `VmExit(kind, address, size, reg, value, pc)`:

| `kind` | Meaning | Relevant Fields |
|---|---|---|
| `1` | `mmio_read` | `address` (guest IPA), `size` (1/2/4/8 bytes), `pc`. Complete with `vm.mmio_reply(value)`. |
| `2` | `mmio_write` | `address` (guest IPA), `size` (1/2/4/8 bytes), `value`, `pc` (already advanced). |
| `3` | `hvc` | `value` (`x0` hypercall ID), `pc`. Requires Linux 6.4+ on Linux. |
| `4` | `vtimer` | `value = 27` (ARM virtual timer fired; assert IRQ via `vm.set_irq(true)` and unmask via `vm.unmask_vtimer()` on EOI). |
| `5` | `shutdown` | PSCI `SYSTEM_OFF` (`0x8400_0008`). |
| `7` | `port_read` | x86-64: `address` (I/O port), `size` (1/2/4 bytes), `pc`. Complete with `vm.mmio_reply(value)`. |
| `8` | `port_write` | x86-64: `address` (I/O port), `size`, `value`, `pc`. |
| `6` | `other` | Unhandled trap/exit (`size` = EC/reason, `value` = syndrome). |

### Multi-core VMs

`hypervisor.create_cores(2048, cores: 4)` spawns one host thread per vCPU while keeping the host VMM loop single-threaded: `vm.run()` returns the next exit from any core, and `vm.core()` identifies which core exited. That core stays paused until the next `vm.run()` while the other cores keep executing.

```primer
const event = vm.run() else return 1
if event.kind == 1
    vm.mmio_reply(vm.core())
end
```

Before the first `vm.run()`, `set_reg` applies to core 0 (the only running core at boot). Inter-core communication is handled directly by the runtime without exiting to your VMM loop. On ARM64 (for x86-64 see [Multi-core on x86-64](#multi-core-on-x86-64)):

| Guest action | Behavior |
|---|---|
| `hvc` with `x0 = 0xC400_0003`, `x1 = core`, `x2 = entry`, `x3 = arg` | Starts `core` (PSCI `CPU_ON`), returning `0`, `-2` (invalid core), or `-4` (already on). For Primer kernels, pass `hardware.secondary_entry()` in `x2`. |
| `MPIDR_EL1` low 8 bits | Current core index |
| 32-bit write of `core` to `0x3FFF_F000` | Sends an IPI to `core` and wakes it from `wfi` |
| Write to `0x3FFF_F004` | Acknowledges/clears the current core's IPI |
| Read from `0x3FFF_F000` | Total core count |
| `wfi` | Sleeps without burning host CPU until an IPI or local timer fires (even with IRQs masked) |

Secondary cores start with interrupts, caches, and MMU disabled, so they must enable page tables before using shared atomics. Once started, a core remains online until VM teardown.

Per-core virtual timers still exit with `kind == 4`. `vm.set_timer` is unavailable on multi-core VMs, and multi-core VMs are not supported under `primer run --record` / `primer replay`.

### Memory snapshots

`vm.save_memory(file, length:)` dumps the first `length` bytes of guest RAM to an open file (trailing zeros are sparse). `hypervisor.create_from(file, cores:)` maps that file copy-on-write into any number of new VMs: untouched pages are shared across VMs and startup is instant. The backing file is left unmodified and must not be mutated while any VM uses it.

```primer
const kept = files.create("ready.memory") else return 1
vm.save_memory(kept, length: used) else return 1
...
const from = files.open("ready.memory") else return 1
const next = hypervisor.create_from(from, cores: 4) else return 1
```

Snapshots capture RAM only, not CPU registers, timers, or caches. Guests that intend to snapshot should flush state to RAM, signal the VMM (via MMIO or hypercall) while quiescent, and resume from the entry point configured with `set_reg` on core 0.

### Limitations

- `vm.run` blocks until the guest performs MMIO, a hypercall, or a timer exit; a guest in an infinite compute loop needs its own `vtimer`, `vm.set_timer` on Linux, or external process termination.
- `mmio_write`: only the low `size` bytes of `value` are valid (upper bits may contain stale register contents on macOS).
- Linux hypercalls: KVM handles SMCCC ranges `0x8000_0000..0x8000_FFFF` and `0xC000_0000..0xC000_FFFF` in-kernel. Kernels older than Linux 6.4 intercept all HVCs except `SYSTEM_OFF`.
- Nested Linux KVM on macOS hosts: `vm.set_irq` delivery does not work inside nested KVM VMs on Apple Silicon (a nested KVM limitation).

## On x86-64

Guests boot in 64-bit long mode at `PC` (register 32), interrupts disabled, with no GDT/IDT or APIC (except in [Multi-core on x86-64](#multi-core-on-x86-64)) and RAM mapped at `0x4000_0000`. The first 3 GB are identity-mapped by host-provided page tables until the guest loads its own `CR3`.

- Registers for `set_reg`/`get_reg`: `0..15` map to `rax`, `rcx`, `rdx`, `rbx`, `rsp`, `rbp`, `rsi`, `rdi`, `r8..r15`; `31` is `rsp`, `32` is `rip`, `33` is `rflags`.
- `vm.set_irq(true)` injects vector 32 once guest interrupts are enabled.
- TSC frequency is exposed via KVM and readable in Primer kernels with `hardware.read_system("tsc_khz")`.
- There is no `hvc` or ARM virtual timer; guests talk to the VMM via I/O ports (`kind == 7`/`8`), and `vm.set_timer` bounds execution time.
- Triple faults exit with `kind == 6, size == 8`.

### Multi-core on x86-64

Each core gets an in-kernel local APIC (supporting x2APIC) with no I/O APIC:

- AP bringup uses `INIT` + `SIPI` to a real-mode trampoline page in `0x1000..0xF000` (guest-only memory not accessible via `vm.write_memory`; see [Kernels for x86-64](kernel.md#kernels-for-x86-64)).
- IPIs and APIC timers are handled in-kernel (no `kind == 4` exits).
- `hlt` idles the core without consuming host CPU until an interrupt arrives.
- `vm.set_irq(true)` injects vector 32 once on the core that produced the last exit (`false` is a no-op).

Build an x86-64 kernel for `primer.hypervisor` with:

```sh
primer build kernel.primer --kernel --target x86_64 --load-address 0x4020_0000 --format bin
```

Load it at `0x4020_0000` and set register `32` (`rip`) to `0x4020_0000`. See [Kernels for x86-64](kernel.md#kernels-for-x86-64).

## Entitlement on macOS Apple Silicon

macOS requires the `com.apple.security.hypervisor` entitlement on any binary using `Hypervisor.framework`. Sign ad-hoc with `codesign` after building:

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

Note: Apple's `Hypervisor.framework` allows only one active VM per process (`vm.close()` before creating another, or spawn separate worker processes). Linux `/dev/kvm` supports multiple VMs per process.

See [docs/kernel.md](kernel.md) for building bare-metal kernels (`--kernel`) and user workloads (`--target user-arm64` / `user-x86_64`) to boot inside `primer.hypervisor`.
