# Bare-Metal Kernels and OS Development

Primer compiles freestanding kernels and user-space programs directly to machine code with no C compiler, linker, or external runtime. This page covers ARM64 by default; see [Kernels for x86-64](#kernels-for-x86-64) for x86-64 specifics.

See [`examples/os/`](../examples/os/README.md) for a runnable 2-core SMP OS with a W^X MMU, ELF64 loader, and EL0 user space written in Primer.

## Build Commands

### EL1 Kernel (`--kernel`)

```sh
primer build kernel.primer --kernel [-o OUTPUT] [--load-address ADDR] [--format elf|bin|image] [--check-encoding]
```

- `--load-address ADDR`: Page-aligned (4 KB) load address in hex (`0x40200000`, `0x4020_0000`, including 64-bit higher-half addresses like `0xffff000040080000`) or decimal. Defaults to `0x40080000`.
- `--format elf` (default): 64-bit ARM64 ELF executable with two 4 KB-aligned W^X `PT_LOAD` segments (`PF_R | PF_X` up to `code_end()`, `PF_R | PF_W` for data and stacks).
- `--format bin`: Raw flat position-independent ARM64 machine code starting at `_start`.
- `--format image`: 4 KB-padded ARM64 Linux boot protocol image (`ARM\x64` magic + `b #4096`), directly bootable by QEMU `-kernel` (passing the DTB pointer in `x0`), U-Boot `booti`, and Raspberry Pi firmware while preserving 2 KB `VBAR_EL1` and 4 KB page alignment.
- `--check-encoding`: Assembles the emitted listing with `clang --target=aarch64-none-elf` and checks byte-for-byte agreement with Primer's encoder.

### Freestanding EL0 User Program (`--target user-arm64`)

```sh
primer build app.primer --target user-arm64 [-o OUTPUT] [--load-address ADDR] [--format elf|bin] [--check-encoding]
```

- Emits EL0-safe ARM64 machine code (no privileged EL1 instructions; runs on kernel-supplied `SP_EL0`).
- Defaults to `--load-address 0x40400000` and `--format elf` (2-segment W^X ELF64: `PF_R | PF_X` code + `PF_R | PF_W` data).
- Pure subsets of the standard library work in both kernels and freestanding user programs (for example HTTP parsing, routing, and cookies in `primer.http`, but not `http.get`). Any call reaching `network`, `files`, `clock`, `process`, `random`, `environment`, or `log` fails at compile time with the offending function.
- Saves initial `x0` into `hardware.boot_info()`. When `main` returns, invokes the optional `exited(status: Integer)` hook and falls back to `svc #0` with `x8 = 93` (exit syscall).

## Kernel and User Hooks

Define hooks in the main module using these exact signatures:

| Hook | Purpose |
| --- | --- |
| `function allocate(size: Integer) returns Integer` | Heap allocator (required if using `Text`, `List`, records, etc.) |
| `function free(address: Integer)` | Frees a block returned by `allocate` |
| `function grow(address: Integer, size: Integer) returns Integer` | Optional in-place realloc: returns `1` on success or `0` to fall back to allocate + copy |
| `function print(text: Text)` | Output target for `console.print` |
| `function hash_secret() returns Integer` | Optional hash seed for maps/sets with >8 keys (defaults to the timer counter) |
| `function stopped(line: Integer, message: Text)` | Runtime panic handler (overflow, bounds errors, etc.) |
| `function faulted(entry: Integer, syndrome: Integer, address: Integer, at: Integer)` | Unhandled exception handler (`ESR_EL1`, `FAR_EL1`, `ELR_EL1`) on a dedicated 8 KB fault stack |
| `function interrupted(frame: Integer) returns Integer` | IRQ handler (EL1 entry `5`, EL0 entry `9`); returns the frame pointer to resume |
| `function trapped(frame: Integer, entry: Integer, syndrome: Integer, address: Integer) returns Integer` | EL0 synchronous trap handler (entry `8`: `svc` syscalls and EL0 faults); returns the frame pointer to resume |
| `function core_started(context: Integer)` | Secondary CPU core entry point invoked via PSCI `CPU_ON` + `hardware.secondary_entry()` |
| `function exited(status: Integer)` | Optional exit handler for `--target user-arm64` programs |

## Exception Frame Layout

ARM64 exception frames are 784 bytes (`hardware.frame_size()` returns 784 on ARM64, 896 on x86-64; see [Kernels for x86-64](#kernels-for-x86-64)).

Used by `interrupted`, `trapped`, `kernel.task_frame`, `kernel.user_frame`, and `hardware.enter_user`:

| Offset | Contents |
| --- | --- |
| `0..240` | `x0` through `x30` (8 bytes each) |
| `248` | `ELR_EL1` (program counter) |
| `256` | `SPSR_EL1` (`0` for EL0t with IRQs enabled, `5` for EL1h with IRQs enabled) |
| `264` | `SP_EL0` (EL0 user stack pointer) |
| `272..783` | `q0` through `q31` (FP/SIMD registers, 16 bytes each) |

`primer.kernel` provides two frame constructors:
- `kernel.task_frame(stack, size:, code:, first:, second:, third:) returns Integer`
- `kernel.user_frame(stack, size:, code:, user_stack:, first:, second:, third:) returns Integer`

## `primer.hardware` Reference

All functions below require `uses hardware`.

### Memory, MMIO, and User Access
- `hardware.at(LayoutRecord, address:)`: typed volatile MMIO `hardware.Place<T>`. Fields can be read/written by name, `place.read()` / `place.write(value)` access the whole record field-by-field, and `place.address()` returns the base address.
- Atomic operations on naturally aligned 32- or 64-bit little-endian fields: `place.flags.load()`, `.store(value)`, `.exchange(value)` (returns old value), `.swap_if(was, now:) returns Boolean` (CAS), `.add(amount)`, `.subtract(amount)`, `.set_bits(bits)`, `.clear_bits(bits)` (return old value; `add`/`subtract` trap on overflow).
- `hardware.read_byte(address)` / `read_word32(address)` / `read_word(address)`
- `hardware.write_byte(address, value:)` / `write_word32(address, value:)` / `write_word(address, value:)`
- `hardware.copy_from_user(to, from:, length:) returns Integer`: EL0-permission (`ldtrb`) fault-safe copy from user memory; returns bytes copied before any fault.
- `hardware.copy_to_user(to, from:, length:) returns Integer`: EL0-permission (`sttrb`) fault-safe copy to user memory; returns bytes copied before any fault.

### Boot Info, Image Layout, and Execution Control
- `hardware.boot_info() returns Integer`: initial `x0` passed at `_start` (e.g. DTB pointer).
- `hardware.image_start() returns Integer`: address of `_start`.
- `hardware.code_end() returns Integer`: 4 KB-aligned end of executable code.
- `hardware.image_end() returns Integer`: 4 KB-aligned end of the image.
- `hardware.secondary_entry() returns Integer`: trampoline address for PSCI `CPU_ON` (expects `[stack_top, context]` in `x0`, configures `VBAR_EL1`, `CPACR_EL1`, `SP_EL1`, and calls `core_started(context)`). See [below](#kernels-for-x86-64) for x86-64.
- `hardware.frame_size() returns Integer`: frame size in bytes (784 on ARM64, 896 on x86-64).
- `hardware.enter_user(frame, stack:)`: sets `SP_EL1 = stack`, restores `frame`, and executes `eret`.
- `hardware.enable_interrupts()` / `hardware.disable_interrupts()`: `msr daifclr/daifset, #2`.
- `hardware.wait()` (`wfi`), `hardware.wait_event()` (`wfe`), `hardware.send_event()` (`sev`).

### Firmware, Hypervisor, and Syscall Traps
- `hardware.hvc(call, first:, second:, third:) returns Integer`: `hvc #0` (`x0..x3 -> x0`, e.g. PSCI).
- `hardware.smc(call, first:, second:, third:) returns Integer`: `smc #0` (`x0..x3 -> x0`).
- `hardware.function_address(name) returns Integer`: start address of a function in the same module.
- `hardware.call(code, first:, second:, third:, fourth:) returns Integer`: indirect call to raw code address taking up to four word arguments (unchecked).
- `hardware.svc(call, first:, second:, third:) returns Integer`: `svc #0` (`x8, x0..x2 -> x0`).
- `hardware.svc6(call, first:, second:, third:, fourth:, fifth:, sixth:) returns Integer`: `svc #0` (`x8, x0..x5 -> x0`).

### Barriers, Cache, and TLB Maintenance
- `hardware.barrier()` (`dsb sy`), `hardware.memory_barrier()` (`dmb ish`), `hardware.instruction_barrier()` (`isb`)
- `hardware.forget_translations()` (`tlbi vmalle1`), `hardware.forget_all_translations()` (`tlbi vmalle1is`)
- `hardware.forget_translation(address)` (`tlbi vaae1is`), `hardware.forget_asid(asid)` (`tlbi aside1is`), `hardware.forget_translation_asid(address, asid:)` (`tlbi vae1is`)
- `hardware.clean_data_cache(address)` (`dc cvau`), `hardware.flush_data_cache(address)` (`dc civac`), `hardware.invalidate_data_cache(address)` (`dc ivac`), `hardware.zero_cache_line(address)` (`dc zva`)
- `hardware.invalidate_instruction_cache()` (`ic iallu`), `hardware.invalidate_instruction_cache_at(address)` (`ic ivau`)

### System Registers (`read_system` / `write_system`)
- Read/Write: `cntv_tval_el0`, `cntv_ctl_el0`, `cntp_tval_el0`, `cntp_ctl_el0`, `daif`, `mair_el1`, `tcr_el1`, `ttbr0_el1`, `ttbr1_el1`, `sctlr_el1`, `sp_el0`, `elr_el1`, `spsr_el1`, `esr_el1`, `far_el1`, `vbar_el1`, `tpidr_el0`, `tpidrro_el0`, `tpidr_el1`, `cpacr_el1`, `contextidr_el1`, `cntkctl_el1` (controls EL0 timer/counter access; write `0` before `enter_user` if you want to restrict EL0 access).
- Read-Only (writes rejected at compile time): `cntfrq_el0`, `cntvct_el0`, `cntpct_el0`, `mpidr_el1`, `currentel`, `id_aa64mmfr0_el1`, `ctr_el0`.

## Kernels for x86-64

```sh
primer build kernel.primer --kernel --target x86_64 [-o OUTPUT] [--load-address ADDR] [--format elf|bin] [--check-encoding]
primer build app.primer --target user-x86_64 [-o OUTPUT] [--load-address ADDR] [--format elf|bin] [--check-encoding]
```

Hooks, `primer.kernel`, and most of `primer.hardware` match ARM64 so a kernel can share portable code across both architectures. Only baseline x86-64 instructions are emitted.

### Booting

Default load addresses are `0x100000` for kernels and `0x40400000` for user programs.

- `--format bin`: enters at byte 0 in 64-bit long mode, interrupts disabled, image mapped at its load address, with `rdi` saved into `hardware.boot_info()`. This is how `primer.hypervisor` boots x86-64 kernels.
- `--format elf`: bootable via QEMU PVH (`qemu-system-x86_64 -nographic -kernel kernel.elf`). Starts in 32-bit mode, identity-maps the first 4 GB, disables the legacy PIC, and transitions to long mode before calling `main`.

At startup the kernel initializes its GDT/IDT, dedicated IST stacks for double fault, NMI, and machine check, `CR0.WP`, and SSE. Page tables are left to the kernel.

### SMP

Defining `core_started(context)` enables up to 16 cores. `hardware.secondary_entry()` expects a core already in 64-bit mode with interrupts off, the kernel mapped at its load address, and `rdi` pointing to `[stack_top, context]`. It initializes a per-CPU TSS, shared GDT/IDT, `CR0.WP`, and SSE, then calls `core_started(context)`.

Bringing an AP from 16-bit real mode (via `INIT`/`SIPI` using `x2apic_command` at a trampoline page below 1 MB) into 64-bit mode is handled by the kernel. Because `hardware.forget_translation` only invalidates the local TLB (`invlpg`), the kernel must perform TLB shootdowns via IPIs before reusing freed pages.

### Traps

User-mode faults and syscalls invoke `trapped(frame, entry, syndrome, address)` where `entry` is the vector and `syndrome` is the error code:

| `entry` | Meaning |
| --- | --- |
| `128` | Syscall (`int 0x80`, emitted by `hardware.svc` / `hardware.svc6`) |
| `14` | Page fault: `address` is `CR2`; `syndrome` bits 0, 1, and 4 indicate present, write, and instruction fetch |
| `13` | General protection fault (privileged instruction or non-canonical address) |
| Other `< 32` | Other CPU exceptions (`address` is faulting `rip`) |

External interrupts (vectors `>= 32`, excluding `128`) go to `interrupted(frame)`. Kernel-mode exceptions go to `faulted`.

### Frame layout (896 bytes)

Syscall arguments occupy the first six words (`frame` through `frame + 40`), and the return value goes in `frame` (`rdi` slot / `rax` on return):

| Offset | Contents |
| --- | --- |
| `0..40` | `rdi`, `rsi`, `rdx`, `r10`, `r8`, `r9` |
| `48`, `56` | `rcx`, `r11` |
| `64` | `rax` (syscall number) |
| `72..112` | `rbx`, `rbp`, `r12`, `r13`, `r14`, `r15` |
| `120` | `mxcsr` |
| `128`, `136` | vector, error code |
| `248` | `rip` |
| `256` | `rflags` (with `cs` in upper 32 bits; `0` for user mode, `5` for kernel mode in new frames) |
| `264` | `rsp` |
| `272..527` | `xmm0`..`xmm15` |
| `528..783` | upper halves of `ymm0`..`ymm15` (if AVX is supported; zeros otherwise) |
| `784..891` | x87/MMX state (`fnsave`) |

AVX2 is supported; AVX-512 remains disabled.

### User memory

`copy_from_user` and `copy_to_user` only access addresses within `[user_start, user_end)` (both default to `0` until set by the kernel). Unmapped pages terminate the copy cleanly, and the kernel must not map its own pages inside that range. When SMAP is enabled, these helpers handle `STAC`/`CLAC`.

### x86-64-specific APIs and registers

- Port I/O: `hardware.read_port(port)`, `read_port32(port)`, `write_port(port, value:)`, `write_port32(port, value:)`.
- Not available on x86-64: `hvc`, `smc`, `forget_asid`, `forget_translation_asid`. Cache maintenance calls are present as no-ops/minimal ops where appropriate.
- System registers (`read_system` / `write_system`): `cr0`, `cr3`, `cr4`, `efer`, `pat`, `apic_base`, `fs_base`, `gs_base`, `kernel_gs_base`, `tsc_deadline`, `user_start`, `user_end`, x2APIC registers (once `apic_base` bits 10-11 are set: `x2apic_end`, `x2apic_spurious`, `x2apic_command`, `x2apic_timer`, `x2apic_timer_count`, `x2apic_timer_divide`), plus read-only `x2apic_id`, `x2apic_timer_now`, `flags`, `cr2`, `tsc`, `tsc_khz` (host-reported TSC frequency in kHz or `0`), `cpuid_7` (`EBX` of CPUID leaf 7: SMEP is bit 7, SMAP is bit 20), and `tpidrro_el0` (aliases `fs_base`, readable from user mode once `CR4.FSGSBASE` bit 16 is set).
