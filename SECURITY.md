# Security

## Reporting a vulnerability

Please report it privately, through **Report a vulnerability** on the repository's
[Security tab](https://github.com/nuandy/primerlang/security/advisories/new), and not in a public issue.
Say what is affected, and how to show it if you can: a program, a file or the commands to run. The fix
is made in a private advisory, and the report is made public with the release that has it, with credit
to you if you want it.

Primer is at v0.1, and only the latest release is supported.

## What counts

Primer makes promises that other languages do not, and a way around any of them is a vulnerability:

- **Effects and scopes.** A function does only what its `uses` line declares, and a scope such as
  `uses files under "data/"` or `uses network to "example.com"` holds at run time, also when a path
  or a host is made from outside input.
- **Memory safety.** A program without `foreign` C code cannot read or write memory it does not own.
- **Secrets.** A secret record cannot be placed in text, compared with `==` or copied, and its memory
  is filled with zeros when it is given back, as the reference's "Secrets" says.
- **The cryptography and TLS** in the standard library, which are written in Primer.
- **Untrusted input** read by the standard library: HTTP, JSON, CSV, URLs, archives, certificates,
  packages, and recordings given to `primer replay`.

## What has been checked

Before v0.1, the runtime, the checks of scopes, the standard library's readers of outside data,
packages, the store, the language server and the cryptography were reviewed in four rounds. Every
finding was fixed, with a test that shows the attack no longer works, or, where no change to the code
was right, answered with a rule in the reference.

The cryptography is written in Primer, with no OpenSSL. It passes the Wycheproof test vectors for every
algorithm that has them, about 9,700 in all, and the published vectors of its standards. Primer's TLS 1.3 client and server were tried against
OpenSSL's, and its ML-KEM-768 and ML-DSA-65 against OpenSSL's, both ways. ML-KEM-1024 passes the 80
vectors of NIST's ACVP for it, and ML-DSA-87 gives what those vectors give: 25 key pairs, 4 signatures,
and 3 signatures that must be refused. A test runs the code that handles keys under Valgrind with the key
marked as unknown, so that a branch or a memory access that depends on a secret is found.

One part is not written in Primer: in a program for a Mac with Apple's processors, the compression of
SHA-256, which HMAC and HKDF put keys through, is done by the processor's own instructions for it, written
in the compiler (`sha256_blocks` in `compiler/arm64.primer`). No branch and no memory access in it depends
on what the bytes are, only on how many there are, and it gives the same hashes in the tests, but the test
under Valgrind on Linux does not reach it.

None of this is a proof. The cryptography has not had an outside audit.
