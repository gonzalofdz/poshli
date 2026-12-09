# AGENTS.md

Instructions for AI coding agents working on **Poshli**: a POSIX shell function library, currently version `0.10.0` (pre-stable), distributed as a single bundle (`poshli.sh`) generated from `src/`.

Human-facing docs: `README.md` (public contract), `.github/DEVELOPER.md` (working rulebook, including the Dependency Policy), `ROADMAP.md`. Read the relevant parts before changing code. If this file and those documents disagree, report it instead of guessing.

## Layout

- `src/core.sh`, `src/num.sh`, `src/str.sh`, `src/fs.sh`, `src/system.sh`, `src/encoding.sh`, `src/time.sh`: the sources of truth.
- `poshli.sh`: **generated bundle. Never edit it by hand.** Regenerate it with the project's own mechanism (`make bundle`) and confirm with `make check-bundle`.
- `tests/test_*.sh`: test suites (sources and bundle).
- `tests/shims/awk`, `tests/shims/od`, `tests/shims/wc`, `tests/shims/id`, `tests/shims/ls`: executable failure-injection shims used by the suite where the shell honours `PATH`; BusyBox applet resolution keeps equivalent function shims in `tests/test_runner.sh` for the utilities it resolves internally. The `id` shim is used by `test_system.sh` and the `ls` shim by `test_fs.sh`; when BusyBox ignores them, the forced branches are documented `[SKIP]` entries. `fs_is_world_writable` uses `command ls`, which bypasses shell functions, so it has an executable shim only.
- `tools/gen_case.py`: development-only generator of Unicode case data. Python is never a runtime dependency.

Check the `Makefile` for the current targets (`bundle`, `check-bundle`, `test`, `test-bundle`). If a target mentioned here no longer exists, tell the maintainer.

## Non-negotiable rules

1. **POSIX only at runtime.** Target shells: `dash`, BusyBox `sh`, `bash --posix`. No bashisms, no GNU-only options, no external `base64`, no Python/Perl/Node. Allowed utilities are those specified by POSIX (`awk`, `od`, `wc`, `tr`, `sed`, `grep`, `printf`, ...). Verify an option is POSIX before using it; do not assume.
2. **Do not change the public API** (function names, arguments, output format, return codes) unless the task explicitly says so. Changing an internal implementation must preserve the documented contract and the current behavior.
3. **Priorities, in order:** correctness, portability, determinism, maintainability, simplicity. A non-POSIX exception needs explicit justification and documentation (see DEVELOPER.md, Dependency Policy).
4. **Never fail silently. Fail closed.** On error, return non-zero and emit **no partial output**, unless the documented contract explicitly specifies otherwise. Capture results first and print only on success.
5. **POSIX pipelines report only the last command's status.** Do not rely on `pipefail` or change global shell options. Validate the result instead (for example, compare byte counts against an independent `wc -c`).
6. **Temporaries:** do not introduce temporary variables where plain expansions suffice. When one is necessary, name it `_poshli_<function>_<name>` and `unset` it on **every** path (success, error, write failure).
7. **Return codes:** predicates return `0` (true) or `1` (false); operational functions return `0` on success, `1` for invalid input or failure, and `2` for invalid usage (such as a missing mandatory argument). Preserve the documented and current behavior of each function; a missing argument follows its documented contract (for example `str_empty` treats it as true, and `fs_is_plain_text` keeps `2`). Do not rename or renumber functions for cosmetic uniformity, and do not change return codes without a demonstrated defect and explicit approval.
8. **Shell string limits are real limits:** arguments and variables cannot hold NUL, and `$(...)` strips trailing newlines. Document these limits; never promise what the API cannot deliver.
9. **Locale independence:** results must not depend on the locale (`LC_ALL=C` for `od`, `awk`, `wc` where relevant).

## Development window (0.10.0)

`0.7.0` was the stabilization baseline. During the `0.7.x` line the public API
was frozen by policy:

- no new public functions or modules;
- no new runtime dependencies;
- no incompatible changes to names, arguments, output formats or documented
  return codes;
- only bug fixes, security, portability, documentation and tests.

The maintainer approved the `0.8.0` and `0.9.0` `MINOR` phases: numeric and
mode-bit utilities, then ownership and general mode access. The `0.10.0`
development window now accumulates the remaining pre-1.0.0 work under one
version: phases do not produce releases and `POSHLI_VERSION` does not change
between them. The next version change is the `1.0.0` release, after a full
re-audit and real-world use. A new functional block still needs explicit
maintainer approval; the window changes the release cadence, not the approval
rule.

## Code style

- Indent with tabs. Follow the neighboring code and the comment header of existing functions (description, `Returns:`, notes, `Example of use`).
- Public names use module prefixes: `num_`, `str_`, `fs_`, `system_`, `encoding_`, `time_`. Each module has a load guard (`_POSHLI_<MODULE>_LOADED`) and must be safe to load repeatedly and in any order.
- Comments explain *why*, especially portability traps (why `od -v`, why `\0nnn` escapes, why the byte-count check exists).

## Tests

- Use the existing helpers (`assert_eq`, `assert_status`, `assert_true`) and follow the style of the current test files. Keep all existing tests passing; do not weaken or delete them to make a change pass.
- Every behavior change needs tests. Use fixed expected values (for example the RFC 4648 vectors); an external tool may serve as a manual oracle but must never be a dependency of the suite.
- Simulate tool failures with the executable shims under `tests/shims/` through the `_test_shim_*` helpers when the shell honours `PATH`; BusyBox applet resolution uses the equivalent function shims in `tests/test_runner.sh`. The `ls` shim is executable only because `fs_is_world_writable` invokes `command ls`, which bypasses functions. A function shim must not be the last command of a pipeline (ksh93 reports `256`). For closed-stdout write failures, close stdout at the start of a subshell and report the observed status through fd 3. For each failure assert both the exact status and an empty stdout.
- Compare binary data through hex (`od`), not through `$(...)`.
- New failure tests must fail against the old code (negative control). A test that cannot fail proves nothing.
- Run the suite on every installed shell (`dash`, `busybox sh`, `bash --posix`), for both sources and bundle. Treat the `awk` implementation as a second, independent matrix: when more than one is installed (GNU awk, `mawk`, `busybox awk`), repeat at least the tests of the awk-based modules with each one. Report the shell matrix and the `awk` matrix separately. Do not drop one artifact because the other passes: sources and bundle are distinct deliverables.
- When a test must pin an exact status, use `assert_status N`; `assert_false` only proves a result different from zero, so do not use it where the contract requires exactly `1`.
- Run `shellcheck -s sh` on the source modules and the bundle when it is available. Keep `# shellcheck shell=sh` in shell files without a shebang. Use only localized, justified suppressions (for example `SC2086` where word splitting is intentional); never use global exclusions or ranges, and do not enable optional checks by default. `SC2034` on `POSHLI_VERSION` is a known, justified warning; do not silence it with a global exclusion. Never edit the generated bundle to preserve a directive: comment lines are stripped during generation.
- Static analysis complements, but does not replace, the real portability matrix. A clean ShellCheck run is not proof of portability.

## Validation tools and packaging

- ShellCheck, `checkbashisms` and `posh` are development and validation tools, never runtime or build dependencies of the library. `checkbashisms` and `posh` are optional pre-publication checks.
- `checkbashisms` runs via `make check-bashisms`, which delegates to `tools/ci/check_bashisms.sh`: it runs `checkbashisms -f -p` over the sources, the bundle, the tests and the shims, and accepts only the known false positives listed there (the no-shebang advisories for `src/`, the word `source` inside the diagnostic string, the `.` case pattern, and the numbered `trap` in `tests/run_all.sh`). Any other finding fails; `--strict` prints the raw tool output. If the tool is absent it exits 0 with a notice. The allowlist matches exact text, so a new bashism in an already-listed file still fails.
- `make api-inventory` runs `tools/ci/api_inventory.sh`: it verifies that every public function in `src/` appears in both the README API reference and dependency table, that no documented function is missing from `src/`, that `BUNDLE_SOURCES` covers every module, that every module keeps its load guard, and that `POSHLI_VERSION` matches `README.md`, `tests/test_guards.sh` and `debian/changelog`. CI runs it in the `shellcheck` job.
- CI runs the shell matrix (`dash`, BusyBox `sh`, `bash --posix`) over sources and bundle, a blocking `shellcheck -s sh` job against the checked-in baseline (`tools/ci/shellcheck.sh`, `tools/ci/shellcheck-baseline.txt`), an independent `awk` matrix job covering GNU awk, `mawk` and BusyBox `awk` under `dash`, and the G4 `ksh-mksh` matrix (`ksh93`/`mksh` × GNU awk/`mawk`) over sources and bundle. The `awk` and `ksh-mksh` jobs verify the selected implementation before running the suite. The 2026-11-21 matrix was manual evidence; CI now also exercises that dimension. The portability workflow runs macOS 15/26, FreeBSD 15.1, OpenBSD 8.0 and NetBSD 11.1 over sources and bundle with `/bin/sh` and `bash --posix`; each BSD job verifies its toolchain and `gmake check-bundle` before the four configurations.
- Do not run the full shell and `awk` matrix inside `debian/rules`, and do not add ShellCheck or `checkbashisms` to `Build-Depends`. Package validation (`dpkg-checkbuilddeps`, `dpkg-buildpackage`, `lintian`, `uscan`) is a pre-publication step.
- Keep the three installation paths distinct: user installation, local system installation and the Debian package.

## Documentation

- Update `README.md` and function comments whenever a contract or dependency changes.
- Performance and memory figures are **indicative measurements from a given environment**, never guarantees or limits. State which environment and `awk` produced them.
- `ROADMAP.md`: mark an item done only when the maintainer has approved the work, and mark only that item.
- Do not change `POSHLI_VERSION` unless asked. The project follows Semantic Versioning; `0.x` is pre-stable.

## How to work

- Work sequentially. Do not use subagents or parallel tools unless asked.
- **Do not commit or push** unless asked. Leave the working tree for review.
- Decisions already approved in a plan are closed. If you believe one is wrong, report it; do not redesign on your own.
- Keep changes isolated and reviewable. Do not refactor, touch unrelated modules or fix unrelated issues. Report out-of-scope findings in the final summary instead.
- Before replacing an implementation, record the current behavior (inputs, outputs, return codes, timings) as a baseline, and compare against it afterwards.
- Be honest about verification: state exactly which shells and `awk` implementations you ran, and what you could **not** test. Never claim BusyBox, BSD or macOS compatibility that was not actually executed.

## Workflow

- **Plan, then build.** Planning is read-only: it produces or updates `PLAN.md`, lists every open decision with a recommendation and its reasoning, and implements nothing. Building executes only phases of an approved `PLAN.md`, ticks its checkboxes as phases complete, and stops where the plan says to stop.
- **If `PLAN.md` exists, follow it.** If reality contradicts the plan, stop and report; do not improvise or silently change scope.
- **Verify before reporting.** Before declaring a task done, run the verification matrix (shells and `awk` implementations) and include the real results in the final report.
- **Independent review.** Every change gets a review by a different model than the one that wrote it, with the explicit goal of finding problems, before any commit.
- **Commits.** Only when asked. Conventional Commits in English (`feat:`, `fix:`, `docs:`, `chore:`), one logical change per commit. A change to `poshli.sh` goes in the same commit as the `src/` change that produced it. Push only when asked. Never force-push.

## Final report

End every task with: what changed and why; tests run and their real results; shells and tool implementations used; scenarios simulated; known limitations; any discrepancy between code, tests and documentation; and the output of `git status` and `git diff --stat`.

## Known limits

- `encoding_base64_encode` cannot receive NUL (shell arguments cannot hold it); `encoding_base64_decode` can write all 256 byte values (redirect to a file for binary data).
- `str_repeat` accepts counts in `0..100000`. Larger results are deliberately rejected: a POSIX shell loop is not the right tool for generating large data, and the result size is still `count × length(str)`, so callers must consider memory as well as the count.
- `system_tmpdir` only selects and validates a base directory. It does not create files or directories, does not install traps, and has a TOCTOU window between validation and use; a `TMPDIR` symlink to a directory is accepted. Secure creation and cleanup remain the caller's responsibility. `system_is_root` uses the POSIX `id` utility and returns false when it cannot query the UID.
- `num_muldiv` is exact only within its documented bounds: operands `±2147483647`, `|a*b| <= 2^52`, result `±2147483647`. Values outside are rejected with status `1`; it never overflows silently. Its result is always safe for `$(( ))` in a 32-bit shell.
- `num_scale_decimal` returns an exact string without a 32-bit result limit; a result above `2147483647` is not safe in `$(( ))` on a 32-bit shell. `places` is limited to `0..18`, so the output is at most the input plus 18 characters.
- `num_in_range` and `num_clamp` use `awk` string comparison and are exact for any length, but fork one `awk` per call. `num_clamp` returns one of its inputs.
- `fs_is_world_writable` checks the others-write mode bit only, through `command ls -ldL`. It does not detect ACLs, read-only mounts or immutable attributes, has a TOCTOU window, and reports an `ls` failure with a diagnostic and status `1`. `ls` is the only new external tool in `0.8.0`; its memory safety is the tool's responsibility.
- `fs_is_owned_by_current_user` compares the numeric owner field of `ls -nldL` with the effective UID from `id -u`. It follows symlinks and returns `1` silently for a missing path, a dangling symlink or another type. ACLs, mount options and TOCTOU are out of scope; an `ls`/`id` failure is diagnosed as `1`.
- `fs_mode_allows` checks mode bits for `user`/`group`/`other` and `r`/`w`/`x`. For `x`, `x`, `s` and `t` count; `S`/`T` do not. ACLs, mounts and TOCTOU are out of scope. `fs_is_world_writable` is the `other w` case.
- `ls` and `id` remain POSIX utilities; their memory safety is the tools' responsibility. BusyBox builds that resolve them as applets may ignore the PATH shims, so those forced test branches are documented `[SKIP]` entries.

## Current coverage (snapshot as of 0.10.0 development; update when it changes)

- **Coverage snapshot (2026-12-09, 0.10.0 development, after `time.sh`):** the suite contains **1295 tests** (392 `num`, 162 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 207 `time`, 30 guards). Local matrix: **18 executions, 1295/1295, no skips** (3 shells × 3 `awk` × sources/bundle), plus **2 BusyBox 1.36.1 `sh` executions at 1278/1278 with five documented `[SKIP]` each** (the same `id`/`ls` applet limitations as the previous snapshot; 17 skipped assertions are not counted). `make check-bundle`, `make api-inventory` (48 public functions, 8 modules), `make check-bashisms` and ShellCheck pass. CI evidence for this suite size is pending the next push.
- **Coverage snapshot (at window opening, 0.10.0; suite unchanged from 0.9.0):** the suite contains **1085 tests** (392 `num`, 162 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 27 guards). Local matrix: **18 executions, 1085/1085, no skips** (3 shells × 3 `awk` × sources/bundle), plus **2 BusyBox 1.36.1 `sh` executions at 1068/1068 with five documented `[SKIP]` each** (the `system_is_root` UID branches, the `fs_is_world_writable` `ls` branch, the `fs_is_owned_by_current_user` `id`/`ls` branches and the `fs_mode_allows` `ls` branch; 17 skipped assertions are not counted, because this BusyBox build resolves `id` and `ls` as applets and ignores the PATH shims). `make check-bundle`, `make api-inventory` (43 public functions, 7 modules), `make check-bashisms` and ShellCheck pass. CI on `c82beec`: `tests` run **48236758568** green (11/11 jobs) and `portability` run **48236758761** green (5/5 jobs); macOS 15 Intel/26 arm64 **1083/1083** with one setgid `[SKIP]`, FreeBSD/OpenBSD/NetBSD `/bin/sh` **1075/1075** with six `[SKIP]` (five root plus setgid), and OpenBSD `bash --posix` **1051/1051** with 30 `[SKIP]` (29 write-failure plus setgid). Release `0.9.0` is published on tag `v0.9.0` (annotated object `c6034323adbdb04e8d1b45e387a951b326738aa6`) pointing to `d3c0d44`; `poshli_0.9.0-1_all.deb` (39 850 bytes, SHA-256 `690edb1a7f82bfc609551dd80e4e4d47e46f68d83b8a2e0c6a4f7cdb05d4b20c`) and the source `.dsc`/tarballs were downloaded and verified. The historical evidence below remains valid for its own suite sizes, not for the current one.
- **Coverage snapshot (2026-12-09, 0.8.0 development):** the suite contains **1022 tests** (392 `num`, 99 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 27 guards). Local matrix on Ubuntu 24.04.5: 3 shells (`dash` 0.5.12, `/bin/sh`, `bash` 5.2.21 `--posix`) × 3 `awk` implementations (GNU awk 5.2.1, `mawk` 1.3.4, BusyBox `awk`) × sources and bundle: **18 executions, 1022/1022, no skips**. BusyBox 1.36.1 `sh` with its own `awk`, sources and bundle: **2 executions, 1012/1012, two documented `[SKIP]` per execution** (the eight forced UID assertions of `system_is_root` and the two `ls`-failure assertions of `fs_is_world_writable`; this BusyBox build resolves `id` and `ls` as applets and ignores the PATH shims). No executed configuration failed. CI on `b81589d`: `tests` run **48223045697** green (11/11 jobs) and `portability` run **48223045844** green (5/5 jobs); macOS 15 Intel/26 arm64 **1022/1022** with no skips, FreeBSD/OpenBSD/NetBSD **1014/1014** as root with 5 documented skips, and OpenBSD `bash --posix` **990/990** with the 29 documented write-failure skips. `make check-bundle`, `make api-inventory` (41 public functions, 7 modules), `make check-bashisms` and ShellCheck pass. `ksh93`, `mksh` and BWK `original-awk` were not installed locally at this size; the CI `ksh-mksh` jobs cover them. `POSHLI_VERSION` is `0.8.0`. An independent review found and the fix addressed a MAJOR quadratic zero-prefix canonicalization; `num_clamp` now canonicalizes in `awk` and `num_scale_decimal` caps its inputs at 4096/64 characters with an all-zero fast path. Release `0.8.0` is published on tag `v0.8.0` (annotated object `b27716c1f5a5b2ba7b5078d4a49453487fa31daa`) pointing to `1dc984f`; `poshli_0.8.0-1_all.deb` (37 846 bytes, SHA-256 `ab1b40d9fdf7bba37f5b24256c7599025a6e5510518da6834d503a48575d6ca9`) was downloaded and verified, and the release also attaches the source package (`poshli_0.8.0-1.dsc`, `poshli_0.8.0.orig.tar.gz`, `poshli_0.8.0-1.debian.tar.xz`) with verified checksums. The historical evidence below remains valid for its own suite sizes, not for the current one.
- **Coverage snapshot (2026-12-07, 0.7.0 release):** the suite contains **831 tests** (226 `num`, 74 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 27 guards). Local matrix on Ubuntu 24.04.5: 3 shells (`dash` 0.5.12, `/bin/sh`, `bash` 5.2.21 `--posix`) × 3 `awk` implementations (GNU awk 5.2.1, `mawk` 1.3.4, BusyBox `awk`) × sources and bundle: **18 executions, 831/831, no skips**. BusyBox 1.36.1 `sh` with its own `awk`, sources and bundle: **2 executions, 823/823, one documented `[SKIP]` per execution** (the eight forced UID assertions of `system_is_root`; this BusyBox build resolves `id` as an applet and ignores the PATH shim). No executed configuration failed. Without a UTF-8 locale (`LC_ALL=C LANG=C`), sources are **831/831**. A simulated-`root` run (an `id -u` shim, not a real root session) is **825/825 with 4 documented skips** (the two `fs` permission checks plus the two `system_tmpdir` permission checks; skipped assertions are not counted). The harness self-check with `POSHLI_TEST_PRINTF_WERR=0` records **21 skips / 810/831**; with `=1` it runs **831/831**. `ksh93`, `mksh` and BWK `original-awk` were not installed in this run; no executed configuration failed, so these are availability gaps, not validation failures. Release `0.7.0` is published on tag `v0.7.0` (object `2178bc2640263df76336424d6e13c5ddc151fd6d`) pointing to `4d7000c`; CI on that commit: `tests` run **47731988627** (11/11) and `portability` run **47731988686** (5/5, 831/831 per configuration). The packaged `poshli_0.7.0-1_all.deb` (33 340 bytes, SHA-256 `51e0c88e59b8e19b1fbc73c07d8c20cab7a27ea9430e1b569bb079118ca4fd47`) was downloaded and verified. The historical evidence for older suite sizes remains valid for those sizes, not for the current one.
- **Phase 6 CI evidence (commit `afab95f`):** `tests` run **46615708107** green (11/11 jobs, including `ksh93`/`mksh` × GNU awk/`mawk`) and `portability` run **46615708000** green (5/5 jobs: macOS 15/26 arm64, FreeBSD 15.1, OpenBSD 8.0 and NetBSD 11.1). This is CI evidence for the 777-test suite, not a local re-execution of the external platforms.
- **Phase 7 local validation (2026-12-01, 0.6.0):** the 20-execution matrix is **777/777** with no skips; without a UTF-8 locale, sources and bundle are **777/777**; the simulated-`root` run is **775/777** with the two documented permission skips (an `id -u` shim, not a real root session); the harness self-check records **20 skips / 757/777** with `POSHLI_TEST_PRINTF_WERR=0` and **777/777** with `=1`. `api_inventory.sh`, `check_bashisms.sh`, ShellCheck and `make check-bundle` pass. Debian `0.6.0-1` builds with tests, `dpkg-checkbuilddeps` and Lintian are clean, and the packaged bundle is byte-identical to `poshli.sh`. Final CI on `c160645`: `tests` run **46621607742** green (11/11 jobs) and `portability` run **46621607674** green (5/5 jobs).
- CI evidence on commit `4cb9c14`: Linux `tests` run **45401168785** is green (11/11 jobs, including the four `ksh93`/`mksh` × GNU awk/`mawk` jobs); `portability` run **45401168968** is green: macOS 15 and macOS 26 (arm64) with the system `/bin/sh` (bash 3.2) and `/bin/bash --posix` using BWK awk, sources and bundle (635/635 per configuration, non-root, UTF-8 locale); FreeBSD 15.1 with the system `/bin/sh` and `bash --posix` using one true awk (633/633 per configuration as root, with the two documented permission skips). The earlier external runs `45387973712` and `45388035234` failed and are the documented diagnosis source.
- **OpenBSD/NetBSD evidence (2026-11-25, commit `ecddf75`):** portability run **`45515463251`** is green with **5/5 jobs**; the discovery run `45514497915` on `41f5e87` produced the same OpenBSD/NetBSD totals. OpenBSD 8.0 amd64 (system `/bin/sh`, BWK awk 20250116, GNU bash 5.3.20 `--posix`, GNU Make 4.4.1, UTF-8 locale, root): sources and bundle **633/633** with `/bin/sh` (2 permission skips); **620/620** with `bash --posix` (2 permission + 13 write-failure probe skips, because that bash `printf` does not report closed-stdout write errors). NetBSD 11.1 amd64 (system `/bin/sh` ash, BWK awk 20240728, GNU bash 5.3.20 `--posix`, GNU Make 4.4.1, UTF-8 locale, root): sources and bundle **633/633** with both `/bin/sh` and `bash --posix` (2 permission skips). `make check-bundle` passes on both. No library defect was found; the only correction was the OpenBSD shell probe, which must not require `KSH_VERSION` for a non-interactive `sh -c`.
- Known gaps: macOS is validated on arm64 only; FreeBSD, OpenBSD and NetBSD run as root in their VMs; OpenBSD `bash --posix` does not exercise the 13 closed-stdout write-failure tests (the OpenBSD `/bin/sh` configuration does); OpenBSD and NetBSD are validated on amd64 only; 32-bit builds and other BusyBox variants are not covered.
- Platform note: FreeBSD `/bin/sh` `printf %b` stops at the first NUL and its write-error status can be `2`; `encoding_base64_decode` writes through the `printf` format operand (NUL-safe), and the no-argument write-failure paths normalize the status to `1`. The harness probes whether the shell's `printf` reports write errors and records a documented `[SKIP]` if it cannot.
- The authoritative statement is the *Testing* section of `README.md`; keep both in sync.
