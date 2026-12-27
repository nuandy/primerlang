# Hardware Virtualization (`primer.hypervisor`)

`primer.hypervisor` lets a Primer program create and run hardware-virtualized microVMs, of the processor it runs on, directly on the host silicon — with **no C code, no libc, and no external VMM required**:

- **macOS on Apple Silicon (`macos-arm64`):** calls Apple's built-in `Hypervisor.framework` lazily via `dlopen`/`dlsym` from `libSystem.B.dylib`. Binaries must be signed with the `com.apple.security.hypervisor` entitlement (see below).
- **Linux on ARM64 (`linux-arm64`):** talks directly to `/dev/kvm` using raw `openat`/`ioctl`/`mmap` syscalls. The user needs to be allowed to open `/dev/kvm`, for example by being in the group `kvm`.
- **Linux on x86-64 (`linux-x86_64`):** the same, on Intel's and AMD's processors. What differs in the guest is [below](#on-x86-64).

On ARM64, the guest has no interrupt controller but the one your program gives it: accesses to one come as `mmio_read` and `mmio_write`, the virtual timer as `vtimer`, and `vm.set_irq` interrupts the guest. So it works the same on a Linux machine with GICv2 and with GICv3.

Every function that opens a VM declares `uses hypervisor`, so `primer check --effects` reports hardware virtualization explicitly.

---

## API Overview

```primer
import primer.hypervisor
```

| Function / Method | Signature | Description |
|---|---|---|
| `hypervisor.create` | `(memory_mb: Integer) returns hypervisor.Vm fails HypervisorError` | Allocates `memory_mb` (4–4096 MB; on x86-64 up to 2048) of guest RAM mapped at IPA `0x4000_0000`, creates 1 ARM64 vCPU in EL1h (`CPSR = 0x3c5`), and returns a single-owner `Vm` handle (auto-closed on drop). |
| `hypervisor.create_cores` | `(memory_mb: Integer, cores: Integer) returns hypervisor.Vm fails HypervisorError` | The same, with 1 to 16 cores that run at the same time: see [Several cores](#several-cores). |
| `hypervisor.create_from` | `(file: File, cores: Integer) returns hypervisor.Vm fails HypervisorError` | A VM of `create_cores` that begins with the memory that `vm.save_memory` wrote to a file: see [Saved memory](#saved-memory). |
| `vm.write_memory` | `(address: Integer, data: Bytes) fails HypervisorError` | Bounds-checked copy into guest physical RAM (`[0x4000_0000, 0x4000_0000 + size)`). |
| `vm.read_memory` | `(address: Integer, length: Integer) returns Bytes fails HypervisorError` | Bounds-checked read from guest physical RAM. |
| `vm.save_memory` | `(file: File, length: Integer) fails HypervisorError` | Writes the first `length` bytes of guest RAM to a file: see [Saved memory](#saved-memory). |
| `vm.set_reg` | `(reg: Integer, value: Integer)` | Sets `x0..x30` (`0..30`), `SP_EL1` (`31`), `PC` (`32`), or `CPSR`/`PSTATE` (`33`). |
| `vm.get_reg` | `(reg: Integer) returns Integer` | Reads `x0..x30` (`0..30`), `SP_EL1` (`31`), `PC` (`32`), or `CPSR`/`PSTATE` (`33`). |
| `vm.set_irq` | `(pending: Boolean)` | Asserts or clears a pending virtual IRQ on the vCPU. |
| `vm.unmask_vtimer` | `()` | Unmasks the ARM generic virtual timer after servicing IRQ `#27` (until then, `vm.run` does not return for the timer again). |
| `vm.run` | `() returns VmExit fails HypervisorError` | Runs the vCPU natively until the next MMIO access, `HVC`, virtual timer activation, or shutdown. |
| `vm.core` | `() returns Integer` | Which core the last `vm.run` was about, from 0. `set_reg`, `get_reg`, `set_irq`, `unmask_vtimer` and `mmio_reply` are for that core. |
| `vm.set_timer` | `(microseconds: Integer) fails HypervisorError` | Linux only: `vm.run` returns after that time with `kind == 4` and `value == 0`, whatever the guest does. `0` takes the timer back. It counts the clock's time, also between two calls of `vm.run`. |
| `vm.mmio_reply` | `(value: Integer)` | Supplies the read result for an `mmio_read` (`kind == 1`) exit and advances `PC` transparently across macOS and Linux. |
| `vm.close` | `()` | Destroys the vCPU, unmaps and frees guest RAM, and tears down the VM immediately (also called automatically when `vm` leaves scope). |

### `VmExit` Fields

`vm.run()` returns a `VmExit(kind, address, size, reg, value, pc)`:

| `kind` | Meaning | Relevant Fields |
|---|---|---|
| `1` | `mmio_read` | `address` (guest IPA), `size` (1/2/4/8 bytes), `pc`. Complete with `vm.mmio_reply(value)`. |
| `2` | `mmio_write` | `address` (guest IPA), `size` (1/2/4/8 bytes), `value` (written register value), `pc`. `PC` is already advanced. |
| `3` | `hvc` | `value` (`x0` hypercall ID), `pc`. On Linux this needs Linux 6.4 or later: see below. |
| `4` | `vtimer` | `value = 27` (ARM generic virtual timer fired; assert IRQ via `vm.set_irq(true)` and unmask via `vm.unmask_vtimer()` on EOI). |
| `5` | `shutdown` | PSCI `SYSTEM_OFF` (`0x8400_0008`). |
| `7` | `port_read` | x86-64: `address` (the port), `size` (1/2/4 bytes), `pc`. Complete with `vm.mmio_reply(value)`. |
| `8` | `port_write` | x86-64: `address` (the port), `size`, `value`, `pc`. |
| `6` | `other` | Unhandled trap/exit (`size` holds EC/reason, `value` holds syndrome). |

### Several cores

`hypervisor.create_cores(2048, cores: 4)` makes a VM whose cores run at the same time, each on a thread that Primer makes for it. Your program stays as it is, one thing after the other: `vm.run()` gives the next thing that any core needs it for, and `vm.core()` says which core that is. That core stands still until the next `vm.run()`; the others go on meanwhile.

```primer
const event = vm.run() else return 1
if event.kind == 1            // a core reads from a device
    vm.mmio_reply(vm.core())  // and it is that core that gets the answer
end
```

Before the first `vm.run()`, `set_reg` is for core 0, the only one that is on. What the cores do among themselves does not come to your program. On ARM64 (for x86-64 see [below](#several-cores-on-x86-64)):

| In the guest | What it does |
|---|---|
| `hvc` with `x0 = 0xC400_0003`, `x1` a core's number, `x2` where it begins and `x3` what it gets in `x0` | Starts that core (PSCI's `CPU_ON`): `0`, or `-2` when there is no such core, or `-4` when it is on. In a kernel of Primer's, `x2` is `hardware.secondary_entry()`. |
| `MPIDR_EL1`, its lowest 8 bits | The core's own number |
| A write of a core's number, 32 bits, to `0x3FFF_F000` | Interrupts that core, and wakes it if it sleeps |
| A write to `0x3FFF_F004` | Ends the interrupt of this core: until then it has it |
| A read from `0x3FFF_F000` | How many cores there are |
| `wfi` | The core sleeps, and takes no time of the host's, until it is interrupted or its own timer comes, also with interrupts off |

A core begins with its interrupts, caches and page tables off, so it has to turn on the tables before it shares anything by atomic operations. Once started, a core stays on.

A core's timer comes as `kind == 4`, as in a VM with one core. `vm.set_timer` is not there for these VMs. A program that is recorded or replayed cannot make one. A task that waits in `vm.run` of such a VM can be stopped.

### Saved memory

`vm.save_memory(file, length:)` writes the guest's memory to an open file, and `hypervisor.create_from(file, cores:)` makes any number of VMs that begin with it. Nothing is read beforehand: the file is the memory, and each VM has its own copy of only what it writes, so one starts as fast as an empty one, and several share what none of them changes. The file itself stays as it is. It must not be changed while a VM uses it.

```primer
const kept = files.create("ready.memory") else return 1
vm.save_memory(kept, length: used) else return 1   // the rest of the memory is zeros
...
const from = files.open("ready.memory") else return 1
const next = hypervisor.create_from(from, cores: 4) else return 1
```

Only the memory is kept, not the registers of the cores, their timers or their caches. So the guest has to be ready for that: it brings what its cores are doing into memory, says so (by a device or a hypercall, while no other core changes anything), and goes on from there when core 0 is started again by `set_reg`. The file is as long as the VM's memory, but what is only zeros takes no room in it.

### Limits

- **`vm.run` does not return by itself** when the guest neither accesses a device nor makes a hypercall: a guest that loops forever has to be stopped by its own timer (`vtimer`), by `vm.set_timer` on Linux, or by ending the process from another one. A task that is waiting in `vm.run` is not stopped either.
- **`mmio_write`:** only the low `size` bytes of `value` are what the guest wrote. On macOS the others may be what else was in its register.
- **Hypercalls on Linux:** KVM answers those with an ID from `0x8000_0000` to `0x8000_FFFF` and from `0xC000_0000` to `0xC000_FFFF` itself. Before Linux 6.4 it answers all of them, and only `SYSTEM_OFF` ends `vm.run`.
- **Linux in a virtual machine on a Mac:** KVM there runs guests, but does not give them the interrupts of `vm.set_irq`. That is so for any program, not only Primer's.

---

## On x86-64

The guest starts in 64-bit mode at its `PC` (register 32), with interrupts off, no descriptor tables or interrupt controller (but for [several cores](#several-cores-on-x86-64)), and its memory at `0x4000_0000`, as on ARM64. The first 3 GB of addresses, and so all of its memory, are mapped to themselves, by tables outside its memory, until it has its own.

- **Registers** of `set_reg` and `get_reg`: 0 to 15 are `rax`, `rcx`, `rdx`, `rbx`, `rsp`, `rbp`, `rsi`, `rdi`, `r8` to `r15`; 31 is `rsp`, 32 `rip` and 33 `rflags`.
- **`vm.set_irq(true)`** interrupts the guest with vector 32, as soon as it takes interrupts.
- **Its clock:** the guest is told how fast its `tsc` counts, where KVM says it. A kernel of Primer reads that with `hardware.read_system("tsc_khz")`.
- There is no `hvc` and no timer of the guest's own: a port is how it reaches its host, and `vm.set_timer` ends one that goes on for too long.
- A guest that cannot take its own exception (a triple fault) ends with `kind == 6` and `size == 8`.

### Several cores on x86-64

Each core of `hypervisor.create_cores` has its own interrupt controller (a local APIC, also as x2APIC), as the processors of every PC have, and there is no other. So the cores do among themselves what they do there, and none of it comes to your program:

- **Starting a core:** `INIT` and then `SIPI`, sent to the core's number. It begins in 16-bit mode at one of the pages from `0x1000` to `0xF000`, which are memory in such a VM, for the guest alone: `vm.write_memory` does not reach it. [Kernels for x86-64](kernel.md#kernels-for-x86-64) says where it goes from there.
- **Interrupting one, and its timer:** by the controller, too. So there is no `kind == 4`.
- **`hlt`:** the core sleeps, and takes no time of the host's, until an interrupt comes.
- **`vm.set_irq(true)`** interrupts the core of the last event once, with vector 32. `false` does nothing.

`primer build kernel.primer --kernel --target x86_64 --load-address 0x4020_0000 --format bin` makes a kernel for it: write it to `0x4020_0000`, and set register 32 to that. See [Kernels for x86-64](kernel.md#kernels-for-x86-64).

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
