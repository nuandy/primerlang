# Bare-Metal Kernels and OS Development

Primer builds freestanding kernels and the user programs that run in them directly to machine code — no C compiler, no linker, and no external runtime required. They are for ARM64, which most of this page is about, or for x86-64, Intel's and AMD's processors: see [Kernels for x86-64](#kernels-for-x86-64).

See [`examples/os/`](../examples/os/README.md) for a complete, runnable 2-core SMP + W^X MMU + ELF64 loader + EL0 user-space OS written entirely in Primer.

## Build Commands

### EL1 Kernel (`--kernel`)

```sh
primer build kernel.primer --kernel [-o OUTPUT] [--load-address ADDR] [--format elf|bin|image] [--check-encoding]
```

- `--load-address ADDR`: Page-aligned (4 KB) load address in hexadecimal (`0x40200000`, `0x4020_0000`, including 64-bit higher-half addresses like `0xffff000040080000`) or decimal. Defaults to `0x40080000`.
- `--format elf` (default): 64-bit ARM64 ELF executable with two 4 KB-aligned **W^X** `PT_LOAD` segments (`PF_R | PF_X` for executable code up to `code_end()`, `PF_R | PF_W` for data and stacks).
- `--format bin`: Raw flat position-independent ARM64 machine code starting at `_start`.
- `--format image`: 4 KB-padded ARM64 Linux boot protocol image (`ARM\x64` magic + `b #4096`), bootable directly by QEMU `-kernel` (passing the live Device Tree Blob pointer in `x0`), U-Boot `booti`, and Raspberry Pi firmware while preserving 2 KB `VBAR_EL1` and 4 KB page alignment.
- `--check-encoding`: Assembles the emitted listing with `clang --target=aarch64-none-elf` and verifies byte-for-byte identity with Primer's encoder.

### Freestanding EL0 User Program (`--target user-arm64`)

```sh
primer build app.primer --target user-arm64 [-o OUTPUT] [--load-address ADDR] [--format elf|bin] [--check-encoding]
```

- Emits pure EL0-safe ARM64 machine code (zero privileged EL1 instructions, runs on kernel-supplied `SP_EL0`).
- Defaults to `--load-address 0x40400000` and `--format elf` (2-segment W^X ELF64: `PF_R | PF_X` code + `PF_R | PF_W` data).
- The parts of the standard modules that need no operating system can be used, here and in a kernel: of `primer.http`, for example, requests, replies, the router and cookies, but not `http.get`. A call that comes to `network`, `files`, `clock`, `process`, `random`, `environment` or `log` is refused as the program is built, with the function of the program that comes to it.
- Saves initial `x0` into `hardware.boot_info()`. When `main` returns, invokes the optional `exited(status: Integer)` hook and falls back to `svc #0` with `x8 = 93` (exit syscall).

## Kernel & User Hooks

A freestanding program defines hooks in its main module by exact signature:

| Hook | Purpose |
| --- | --- |
| `function allocate(size: Integer) returns Integer` | Heap allocator (required if using `Text`, `List`, records, etc.) |
| `function free(address: Integer)` | Frees a block returned by `allocate` |
| `function grow(address: Integer, size: Integer) returns Integer` | Optional: makes the block at `address` one of `size` bytes where it is. Gives 1 if it did and 0 if it cannot, and then a new block is allocated and the old one copied. Without the hook, that is always so |
| `function print(text: Text)` | Destination for `console.print` |
| `function hash_secret() returns Integer` | Optional: the secret that maps and sets of more than eight keys hash by. Without it, it is drawn from the timer's counter, which someone could guess |
| `function stopped(line: Integer, message: Text)` | Runtime stop handler (overflow, out-of-bounds, etc.) |
| `function faulted(entry: Integer, syndrome: Integer, address: Integer, at: Integer)` | Unhandled exception handler (`ESR_EL1`, `FAR_EL1`, `ELR_EL1`) on a dedicated 8 KB fault stack |
| `function interrupted(frame: Integer) returns Integer` | IRQ handler (EL1 entry `5` and EL0 entry `9`); returns the frame to resume |
| `function trapped(frame: Integer, entry: Integer, syndrome: Integer, address: Integer) returns Integer` | EL0 synchronous trap handler (entry `8`: `svc` syscalls and EL0 faults); returns the frame to resume |
| `function core_started(context: Integer)` | Secondary CPU core entry point invoked via PSCI `CPU_ON` + `hardware.secondary_entry()` |
| `function exited(status: Integer)` | Optional exit handler for `--target user-arm64` programs |

## Exception Frame Layout

A frame has 784 bytes. `hardware.frame_size()` says so, and gives 896 in a kernel for x86-64, whose frames are [others](#kernels-for-x86-64).

Used by `interrupted`, `trapped`, `kernel.task_frame`, `kernel.user_frame`, and `hardware.enter_user`:

| Offset | Contents |
| --- | --- |
| `0..240` | `x0` through `x30` (8 bytes each) |
| `248` | `ELR_EL1` (program counter) |
| `256` | `SPSR_EL1` (`0` for EL0t with IRQs enabled, `5` for EL1h with IRQs enabled) |
| `264` | `SP_EL0` (EL0 user stack pointer) |
| `272..783` | `q0` through `q31` (floating-point/SIMD registers, 16 bytes each) |

`primer.kernel` provides two frame constructors:
- `kernel.task_frame(stack, size:, code:, first:, second:, third:) returns Integer`
- `kernel.user_frame(stack, size:, code:, user_stack:, first:, second:, third:) returns Integer`

## `primer.hardware` Reference

All calls require `uses hardware`.

### Memory, MMIO, and User Access
- `hardware.at(LayoutRecord, address:)` → typed volatile MMIO `hardware.Place<T>` — its fields are read and written by name, and `place.read()` and `place.write(value)` do the whole record, a field at a time. `place.address()` is where it is
- Atomic, on a 32- or 64-bit little-endian field at a multiple of its size: `place.flags.load()`, `.store(value)`, `.exchange(value)` (gives what was there), `.swap_if(was, now:) returns Boolean` (writes `now` only if `was` is there), and `.add(amount)`, `.subtract(amount)`, `.set_bits(bits)`, `.clear_bits(bits)` (each gives what was there before; `add` and `subtract` stop the program when the result does not fit the field)
- `hardware.read_byte(address)` / `read_word32(address)` / `read_word(address)`
- `hardware.write_byte(address, value:)` / `write_word32(address, value:)` / `write_word(address, value:)`
- `hardware.copy_from_user(to, from:, length:) returns Integer` — EL0-permission (`ldtrb`) fault-safe copy from user memory; returns bytes copied before any fault
- `hardware.copy_to_user(to, from:, length:) returns Integer` — EL0-permission (`sttrb`) fault-safe copy to user memory; returns bytes copied before any fault

### Boot Info, Image Layout, and Execution Control
- `hardware.boot_info() returns Integer` — initial `x0` passed at `_start` (e.g., DTB pointer)
- `hardware.image_start() returns Integer` — address of `_start`
- `hardware.code_end() returns Integer` — 4 KB-aligned end of executable code
- `hardware.image_end() returns Integer` — 4 KB-aligned end of the image
- `hardware.secondary_entry() returns Integer` — trampoline address for PSCI `CPU_ON` (expects `[stack_top, context]` in `x0`, sets up `VBAR_EL1`, `CPACR_EL1`, `SP_EL1`, and calls `core_started(context)`). For x86-64 see [below](#kernels-for-x86-64)
- `hardware.frame_size() returns Integer` — how many bytes a frame has: 784, or 896 for x86-64
- `hardware.enter_user(frame, stack:)` — sets `SP_EL1 = stack`, loads the frame, and executes `eret`
- `hardware.enable_interrupts()` / `hardware.disable_interrupts()` — `msr daifclr/daifset, #2`
- `hardware.wait()` (`wfi`), `hardware.wait_event()` (`wfe`), `hardware.send_event()` (`sev`)

### Firmware, Hypervisor, and Syscall Traps
- `hardware.hvc(call, first:, second:, third:) returns Integer` — `hvc #0` (`x0..x3 -> x0`, e.g. PSCI)
- `hardware.smc(call, first:, second:, third:) returns Integer` — `smc #0` (`x0..x3 -> x0`)
- `hardware.function_address(name) returns Integer` — where the code of a function of the same module begins, for a table of a kernel or for other code to call
- `hardware.call(code, first:, second:, third:, fourth:) returns Integer` — calls the code at an address, as a function of up to four words. Nothing checks that there is one
- `hardware.svc(call, first:, second:, third:) returns Integer` — `svc #0` (`x8, x0..x2 -> x0`)
- `hardware.svc6(call, first:, second:, third:, fourth:, fifth:, sixth:) returns Integer` — `svc #0` (`x8, x0..x5 -> x0`)

### Barriers, Cache, and TLB Maintenance
- `hardware.barrier()` (`dsb sy`), `hardware.memory_barrier()` (`dmb ish`), `hardware.instruction_barrier()` (`isb`)
- `hardware.forget_translations()` (`tlbi vmalle1`), `hardware.forget_all_translations()` (`tlbi vmalle1is`)
- `hardware.forget_translation(address)` (`tlbi vaae1is`), `hardware.forget_asid(asid)` (`tlbi aside1is`), `hardware.forget_translation_asid(address, asid:)` (`tlbi vae1is`)
- `hardware.clean_data_cache(address)` (`dc cvau`), `hardware.flush_data_cache(address)` (`dc civac`), `hardware.invalidate_data_cache(address)` (`dc ivac`), `hardware.zero_cache_line(address)` (`dc zva`)
- `hardware.invalidate_instruction_cache()` (`ic iallu`), `hardware.invalidate_instruction_cache_at(address)` (`ic ivau`)

### System Registers (`read_system` / `write_system`)
- **Read/Write**: `cntv_tval_el0`, `cntv_ctl_el0`, `cntp_tval_el0`, `cntp_ctl_el0`, `daif`, `mair_el1`, `tcr_el1`, `ttbr0_el1`, `ttbr1_el1`, `sctlr_el1`, `sp_el0`, `elr_el1`, `spsr_el1`, `esr_el1`, `far_el1`, `vbar_el1`, `tpidr_el0`, `tpidrro_el0`, `tpidr_el1`, `cpacr_el1`, `contextidr_el1`, `cntkctl_el1` (which timers and counters EL0 may use: a kernel that stops its programs with a timer writes 0 there before `enter_user`, as its value at the start is not defined)
- **Read-Only** (writes rejected at compile time): `cntfrq_el0`, `cntvct_el0`, `cntpct_el0`, `mpidr_el1`, `currentel`, `id_aa64mmfr0_el1`, `ctr_el0`

## Kernels for x86-64

```sh
primer build kernel.primer --kernel --target x86_64 [-o OUTPUT] [--load-address ADDR] [--format elf|bin] [--check-encoding]
primer build app.primer --target user-x86_64 [-o OUTPUT] [--load-address ADDR] [--format elf|bin] [--check-encoding]
```

The hooks, `primer.kernel` and most of `primer.hardware` are the same as above, so a kernel can be one source for both processors, with a module of its own for what differs. The processor it runs on has to have what every x86-64 processor has; nothing newer is used.

**How it starts.** The load address is `0x100000` unless said, and `0x40400000` for a user program.
- `--format bin` starts at its first byte, in 64-bit mode, with interrupts off and the image mapped where it was built for. `hardware.boot_info()` is what was in `rdi`. This is how a VM of `primer.hypervisor` starts one.
- `--format elf` can be booted by QEMU as well: `qemu-system-x86_64 -nographic -kernel kernel.elf`. It then starts in 32-bit mode (PVH), and before `main` it maps the first 4 GB, each address to itself, and turns off the PC's old interrupt controller.

The kernel begins with its own descriptor tables, with an exception's stack of its own for a double fault, a non-maskable interrupt and a machine check, with write protection on for the kernel too (`CR0.WP`), and with SSE on. The page tables are the kernel's to make.

**Other processors.** A kernel that has the hook `core_started(context)` can run on up to 16. `hardware.secondary_entry()` is where another one goes on once it is in 64-bit mode, with interrupts off, with the image mapped where it was built for, and with the address of two words in `rdi`: `[stack_top, context]`. It then gets a task state of its own, the same descriptor tables, `CR0.WP` and SSE, and calls `core_started(context)`. Bringing it that far is the kernel's: a processor that is started by its interrupt controller (`INIT` and `SIPI`, by `x2apic_command`) begins in 16-bit mode at a page below 1 MB, where the kernel has put the instructions for that. A processor forgets a translation only for itself (`hardware.forget_translation`): the kernel has to interrupt the others that may have it, and wait for them, before it uses the memory for something else.

**Traps.** `trapped(frame, entry, syndrome, address)` is called for what a user program does: `entry` is the vector and `syndrome` the error code.

| `entry` | |
| --- | --- |
| `128` | a system call, `int 0x80`: what `hardware.svc` and `hardware.svc6` are here |
| `14` | a page fault: `address` is what was reached for (`CR2`), and bits 0, 1 and 4 of `syndrome` say that the page was there, that it was a write, and that it was to be run |
| `13` | a privileged instruction, or an address that no address can be |
| others below 32 | the processor's other exceptions, with `address` the instruction |

For these but the page fault, `address` is where the program was. Vectors from 32 on, but for 128, come to `interrupted(frame)`. An exception in the kernel itself comes to `faulted`.

**The frame** has 896 bytes. A call's parameters are in the first six words, so `frame`, `frame + 8` and so on, and its answer goes into the first:

| Offset | Contents |
| --- | --- |
| `0..40` | `rdi`, `rsi`, `rdx`, `r10`, `r8`, `r9`: the parameters |
| `48`, `56` | `rcx`, `r11` |
| `64` | `rax`: the call's number |
| `72..112` | `rbx`, `rbp`, `r12`, `r13`, `r14`, `r15` |
| `120` | `mxcsr` |
| `128`, `136` | the vector and the error code |
| `248` | `rip` |
| `256` | `rflags`, with `cs` in the upper 32 bits (a new frame has `0` for a user program and `5` for a kernel task) |
| `264` | `rsp` |
| `272..527` | `xmm0` through `xmm15` |
| `528..783` | the upper halves of `ymm0` through `ymm15`, on a processor with AVX, which the kernel turns on; zeros on another |
| `784..891` | the registers of the old floating-point unit (x87, MMX), as `fnsave` writes them |

So a program can use whatever a processor with AVX2 has. AVX-512 stays off.

**User memory.** `copy_from_user` and `copy_to_user` reach only addresses from the register `user_start` to `user_end`, which are the kernel's own and which it sets first; before that they copy nothing. A page that is missing ends the copy there. The kernel must have no pages of its own in that range, since the copy would reach them. With SMAP on, the copy is what may reach a program's memory.

**What is there for x86-64 alone:** `hardware.read_port(port)`, `read_port32(port)`, `write_port(port, value:)` and `write_port32(port, value:)`, for a byte or for 32 bits. **What is not:** `hvc`, `smc`, `forget_asid` and `forget_translation_asid`. The operations on the data and instruction caches are there and do what x86-64 needs, which is little.

**Registers** of `read_system` and `write_system`: `cr0`, `cr3`, `cr4`, `efer`, `pat`, `apic_base`, `fs_base`, `gs_base`, `kernel_gs_base`, `tsc_deadline`, `user_start` and `user_end`, the processor's own interrupt controller once `apic_base` has its bits 10 and 11 set (x2APIC): `x2apic_end`, `x2apic_spurious`, `x2apic_command`, `x2apic_timer`, `x2apic_timer_count` and `x2apic_timer_divide`, and to read alone `x2apic_id`, `x2apic_timer_now`, `flags`, `cr2`, `tsc`, `tsc_khz` (how many thousand times a second `tsc` counts, as the host of a virtual machine says it, or `0`; VMs of `primer.hypervisor` are told), `cpuid_7`, and `tpidrro_el0`: what is in `fs_base`, which a program can read too, once the kernel has set `cr4`'s bit 16 (FSGSBASE): which of the newer protections there are (`EBX` of CPUID's leaf 7: SMEP is bit 7, SMAP bit 20).
