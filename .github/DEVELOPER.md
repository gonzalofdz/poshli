# POSHLI Developer Documentation

## 1. Welcome

Thank you for contributing to the **POSHLI** project. All contributions that align with our core principles—clarity, portability, simplicity, and ergonomics—are warmly welcomed.

---

## 2. Target Shell and Platform

- **Primary Target**: POSIX-compatible `/bin/sh` (DASH, BusyBox `sh`, `bash --posix`).
- **Standard**: Strict conformance to the POSIX Shell Command Language (IEEE Std 1003.1).
- **Test Platform**: Linux is the primary continuous-integration platform. macOS and the BSDs are supported targets where the required standard utilities behave portably, but they are not all continuously tested.
- **Portability Principle**: Prefer POSIX syntax and widely available standard utilities. Avoid shell-specific extensions and undocumented tool behavior. Dependency decisions follow the POSIX-first policy in section 4.

---

## 3. Function Design Principles

Every POSHLI function must strictly follow one of two predictable behaviors:

1. **Predicate Functions** (`num_is_*`, `fs_is_*` except `fs_is_plain_text`, `system_is_root`, `system_has_command`, `str_empty`, `str_contains`, `str_starts_with`, `str_ends_with`):
   - Silent: do not print anything to `stdout` or `stderr`.
   - Return `0` for true / condition met.
   - Return `1` for false / condition not met.
   - They never return `2`. Missing or empty/invalid input is treated as false (`1`) when the predicate can answer the question.
   - `system_has_command` must normalize any non-zero status from `command -v` (including `127` and `2`) to exactly `1`.

2. **Transformer / Producer Functions** (`str_trim`, `str_lower`, `str_upper`, `str_len`, `str_len_bytes`, `str_replace`, `str_remove_prefix`, `str_remove_suffix`, `str_repeat`, `str_join`, `str_quote`, `system_tmpdir`):
   - Print the processed result to `stdout` using `printf '%s\n'`.
   - Return `0` on success.
   - Return `1` if the input is invalid or the operation cannot be performed correctly.
   - Return `2` if required arguments are missing.

`fs_is_plain_text` is an **operational function** even though its name starts with `is_`: it reads and analyses a file, returns `1` when the content is not plain text or cannot be evaluated, and returns `2` when its mandatory path argument is missing. `system_tmpdir` is operational too: it selects and validates a directory, returns `0`/`1`, and never creates files, installs traps or cleans up.

---

## 4. Dependency Policy (POSIX-first)

The architectural policy for dependencies, portability and external tools is **POSIX-first**:

> Poshli prioritizes implementations based on POSIX shell and utilities specified by POSIX. Non-POSIX dependencies must be avoided whenever a reasonable, maintainable POSIX alternative exists.

This does **not** mean "pure shell". POSIX utilities such as `awk`, `sed`, `grep`, `tr`, `od`, `printf` or `wc` are part of the allowed model when they provide a clear advantage. The public summary lives in the *Dependency Policy* section of `README.md`; this section is the working rulebook.

### 4.1 Dependency levels

1. **POSIX shell / core**: small, clear operations implemented directly with POSIX shell when reasonable. Do not create unnecessary external processes for trivial operations.
2. **POSIX utilities**: tools specified by POSIX (`awk`, `sed`, `grep`, `tr`, `od`, `wc`, ...) when they provide greater robustness, greater clarity, or capabilities that would be unnecessarily complex in pure shell. Do not reinvent mature tools merely to avoid running an external process.
3. **Optional improvements**: non-POSIX tools may be used only when they provide a clearly justified improvement: performance, experience, or explicitly additional capabilities. They must never silently change the basic semantics of a function according to the tools installed: the same function with the same arguments must have deterministic semantics within its documented contract.
4. **Explicit exceptions**: when no reasonable, maintainable POSIX alternative exists, a non-POSIX dependency may exist when it is:
   - explicitly documented;
   - justified;
   - limited in scope;
   - never failing silently;
   - explicit about what happens when the dependency is unavailable.

   An exception must not automatically become a global dependency of the whole library when it only affects one feature. Current exceptions and pending corrections are listed in *Current dependency status* of the *Dependency Policy* section in `README.md`.

   Every public function must be classified in the *Per-function dependency classification* table of `README.md`; update that table whenever a function's external tool usage changes.

### 4.2 Criteria for introducing a dependency

Before introducing an external tool, evaluate:

1. Can the operation be done simply and robustly with POSIX shell?
2. Does an adequate POSIX utility exist?
3. Would the POSIX alternative be reasonably maintainable?
4. Does the external tool provide a real advantage in correctness, robustness, performance, or capability?
5. Does it introduce an unnecessary runtime dependency?
6. Can it affect determinism?
7. How does the feature behave when the tool is unavailable?

### 4.3 Priorities

POSIX is not pursued at any cost. The architectural order of priorities is:

```text
correctness
→ portability
→ determinism
→ maintainability
→ simplicity
```

A huge, fragile, or hard-to-maintain POSIX implementation is not automatically better than a well-justified external exception.

### 4.4 Determinism

> Optional dependencies must not silently change the semantics of an existing function.

An optional improvement may speed up an implementation, but the same input must not produce an incompatible result depending on the machine. If an additional capability requires another tool, it must be exposed or documented explicitly as such.

### 4.5 Practical rules for standard tools

- **Pragmatic POSIX**: Leverage standard POSIX utilities (`awk`, `sed`, `od`, `wc`, `tr`, `test`) when they provide a clean, tested, and reliable solution.
- **Pure Shell When Practical**: Use standard shell built-in expansions (`case`, `${#var}`, `${var#pattern}`, `${var%pattern}`) for operations that are faster, simpler, and zero-fork.
- **No Non-Standard GNU Extensions**: Do not use non-POSIX options such as `sed --posix`, `awk --posix`, or `expr length`.
- **Normalize External Output**: Standard utilities may have implementation-specific formatting. For example, BSD and macOS `wc` pad counts with leading blanks. When parsing external output, normalize it explicitly instead of assuming a clean format.
- **Never Use `echo`**: `echo` behavior with flags (like `-n`) or backslashes is non-portable across shells. Always use `printf '%s\n' "$var"` or `printf '%s' "$var"`.

---

## 5. Naming and Variables

- **Function Names**:
  - Lowercase with underscores (`snake_case`).
  - Every public function carries its module prefix (`num_`, `str_`, `fs_`, `encoding_`, `system_`, `term_`); see the Naming Policy section in `README.md`.
  - Short, intuitive, and descriptive: `num_is_integer`, `fs_is_file`, `str_trim`, `str_lower`.
  - Avoid overly verbose or hierarchical names (e.g. use `fs_is_dir`, not `poshli_fs_is_directory`).
- **Temporary Variables**:
  - The `local` keyword is **not** defined in POSIX IEEE 1003.1. Do not use `local`.
  - Library temporaries must be named `_poshli_<function>_<name>` (for example, `_poshli_str_trim_value`). This rule applies to the library sources, not to short-lived variables inside test fixtures.
  - Every temporary variable **must** be explicitly unset before the function returns using standard `unset variable` (do not use `unset -v`).
  - Prefer zero-variable pattern matching when possible.
- **Strict Quoting**:
  - Always quote variable expansions: `"$1"`, `"$@"` to prevent unintended word splitting and pathname expansion.

---

## 6. Code Formatting

- **Indentation**: Tab characters (configured to 4 spaces equivalence).
- **Line Endings**: LF (Unix-style).
- **Line Length**: Wrap code and comments at approximately 100 characters.
- **Build temporary files**: `make check-bundle` traps `EXIT`, `HUP`, `INT`, `QUIT`, `ABRT` and `TERM` to remove its `poshli.sh.check.*` file. `make check-bundle-term` uses the same pattern for `poshli-term.sh.check.*`. `SIGKILL` and `SIGSTOP` cannot be trapped; if a stale file remains, `make clean` removes it.
- **Function Declaration Syntax**:
  ```sh
  function_name() {
	[ $# -ge 1 ] || return 2
	# ...
  }
  ```

---

## 7. Testing Requirements

Every function added or modified must include unit tests in `tests/`. `system.sh` uses an executable `tests/shims/id` to force UID `0`, a non-root UID and an `id` failure. If BusyBox resolves `id` as an applet and ignores the shim, the forced branch is recorded as a documented `[SKIP]`, never as a pass. The `system_tmpdir` non-writable and non-searchable cases are also documented `[SKIP]` entries when the suite runs as root.

1. Normal valid cases.
2. Edge cases (empty strings `""`, spaces, special characters, leading hyphens `-n`).
3. Argument validation checks: predicates expect status `1` when a mandatory argument is missing; operational functions expect status `2` for invalid usage.
4. Both `make test` (modular sources) and `make test-bundle` (generated bundles) must pass with 100% success.
5. Failure-injection tests that need a controlled external command must use the executable shims under `tests/shims/` (controlled by `POSHLI_TEST_AWK_MODE`/`POSHLI_TEST_OD_MODE`/`POSHLI_TEST_WC_MODE`/`POSHLI_TEST_ID_MODE`) when the shell honours `PATH`. Where the shell resolves the utility as an applet (BusyBox), use the equivalent function shims in `tests/test_runner.sh` or `tests/test_term.sh` when they exist; for `id`, record a documented `[SKIP]` if the shim is not honoured. `term_ttyname` checks `[ -t 0 ]` first, so its controlled failure injection uses a function shim under a pty created with `script(1)`; if `script` is unavailable, or on OpenBSD/NetBSD where `script(1)` does not provide a reliable command-output capture for these contexts, those pty cases are a documented `[SKIP]`. The external and function shims consume a non-terminal stdin before returning when they are the pipeline consumer, so a producer cannot fail with a broken pipe and pollute exact stderr assertions; the `od` shim does not consume stdin when it receives a file operand (identified by `-N`), and terminal stdin is left untouched so the shim-selection probes do not block. The `awk` probe redirects stdin from `/dev/null`, and both `tests/run_all.sh` and `tools/ci/portability_run.sh` run test commands with stdin `/dev/null` so no test can consume the run script that vmactions feeds to the remote `sh`. ksh93 reports status `256` for shell functions used as the last command of a pipeline, so a function shim must not be used there. Write-failure tests close stdout at the start of a subshell and carry the observed status in the subshell exit status: macOS bash buffers the printf output, returns a failure and flushes the buffer into the next stdout redirection, so an fd-3/stdout capture is contaminated and cannot be used. They are gated by `_test_write_fail_probe`: POSIX requires `printf` to exit non-zero on a write error, but a shell printf that silently returns 0 would make the assertion unobservable, so the harness records a documented `[SKIP]` in that case instead (FreeBSD `/bin/sh` reports 2 for a closed stdout, so its tests run). The probe is written so it also works under `set -e`; `POSHLI_TEST_PRINTF_WERR=1/0` forces its result for the harness self-check. Under GitHub Actions the assertions emit workflow-command error annotations, so a failing test is visible through the check-runs annotations API even when the job log is not readable. Temporary shim directories are removed by `_test_cleanup_shims` or by the owning suite's fixture trap at suite exit.

Portability CI: Linux `ksh93`/`mksh` runs as four jobs with GNU awk and `mawk` selected explicitly. macOS uses `macos-15-intel` (x86_64) and `macos-26` (arm64); the Intel label is available until August 2027. FreeBSD 15.1, OpenBSD 8.0 and NetBSD 11.1 run through `.github/workflows/portability.yml` on manual dispatch, weekly, and on pushes to `master` that touch portable code (`src/`, `tests/`, `tools/ci/`, `poshli.sh`, `Makefile`). The two macOS labels use independent runner pools and run in parallel; each job verifies its architecture with `uname -m` before the toolchain checks. The workflow verifies the toolchain identity, and `tools/ci/portability_run.sh` fails a configuration that aborts before the `Tests run:` summary and publishes the per-configuration totals to the job summary; under GitHub Actions it also emits the aggregate totals as a notice annotation, so the evidence remains readable without authenticated access to the job log. External failures must be triaged before claiming platform support.

Repository consistency gates (not runtime behavior, so they are not part of the test suite):

- `make api-inventory` (`tools/ci/api_inventory.sh`) checks that every public function in `src/` is documented in both README tables, that every documented function exists, that `BUNDLE_SOURCES` and `TERM_BUNDLE_SOURCES` cover all modules, that `src/term.sh` is not part of the core bundle, that the core sources do not reference `term_` or `tty`, that each module has a load guard, and that `POSHLI_VERSION` matches README, `tests/test_guards.sh` and the upstream part of `debian/changelog`. It runs in the `shellcheck` CI job.
- `make check-bashisms` (`tools/ci/check_bashisms.sh`) runs `checkbashisms -f -p` and accepts only the exact known false positives: the no-shebang advisory for `src/`, the `source` word inside the diagnostic string in `src/str.sh` and `poshli.sh`, the `.` case pattern in `src/num.sh` and `poshli.sh`, and the numeric `trap` in `tests/run_all.sh`. Any other finding fails. `--strict` prints the raw output. If `checkbashisms` is not installed, the gate exits 0 with a notice; it is never a build dependency.

---

## 8. Architecture and Module Layout

- `src/` contains the modular source files (`core.sh`, `num.sh`, `fs.sh`, `system.sh`, `case_data.sh`, `str.sh`, `encoding.sh`, `term.sh`). Each module is self-contained and uses a load guard so it can be sourced independently and repeatedly. `term.sh` is optional and is not part of the core bundle.
- `src/system.sh` is the **runtime environment support** module: effective privilege, command availability and a validated temporary-directory base. It is not a system-information module. It does not report the OS, distribution, architecture, hardware or services, does not provide generic environment access, and does not create temporary files. Those exclusions are deliberate: they would require platform branches, `eval`, `mktemp` or service-management exceptions.
- `src/case_data.sh` is generated data (Unicode case mapping) produced by `tools/gen_case.py`; regenerate it with `make case-data`, never edit it by hand. The data is pinned to Unicode 15.0.0: the generator refuses to run if the Python interpreter embeds a different Unicode version, so the data never changes silently. Following a new Unicode version is a deliberate act (update the pin in `tools/gen_case.py` and regenerate).
- Internal helpers use the `_poshli_str_` prefix (for example `_poshli_str_case_map`) and are never part of the public API. They must not appear in the user-facing API reference or in `README.md`; their names belong to the sources, tests and this internal documentation.
- `poshli.sh` is the generated Core bundle. It is produced by the Makefile from the module list in `BUNDLE_SOURCES`; never edit it by hand.
- `poshli-term.sh` is the generated optional terminal bundle. It is produced from `TERM_BUNDLE_SOURCES`; never edit it by hand. Loading `poshli.sh` does not load it.
- `src/term.sh` is the **terminal information** module: TTY detection, the `TERM` value and the name of the terminal associated with stdin. It does not emit colours, cursor movement, spinners or progress output, does not use `tput`, `stty` or terminfo, and does not install traps or change shell options.
- Bundles are concatenations, not loaders. Do not introduce relative-path sourcing (`. ./src/num.sh`): it depends on the current working directory and breaks installation and vendoring. POSIX shell also lacks a portable way to resolve the directory of a sourced file.
- New core modules belong in `src/` and are added to `BUNDLE_SOURCES`. Modules with terminal assumptions or extra runtime utilities belong in `src/` with their own `*_BUNDLE_SOURCES` and an optional bundle; `term.sh` is the reference implementation.
- Specialized modules with extra dependencies (for example cryptography or networking) should be distributed as separate optional bundles, not added to the Core bundle.
- Each generated bundle must use a unique top-level load guard so that loading more than one bundle is safe.
- Keep the public API stable. Adding functions is fine; changing or removing existing functions requires a compatibility review.

---

## 9. `tools/spike/` (Development Verification Only)

- `tools/spike/` holds the historical UTF-8 round-trip spike (`run_spike.sh`, `roundtrip_spike.sh`) and the informational terminal spike (`term_info_spike.sh`, `run_term_spike.sh`, `shims/tty`, `results/`).
- The UTF-8 spike is a development/verification tool: **not part of the runtime**, **not public API**, and not wired into `make test` or `make test-bundle`. It is run manually and independently.
- The terminal spike is the compatibility probe for the optional `term.sh` module. It has a `--verify` mode and is wired into the separate `term-spike` GitHub Actions workflow (Linux, macOS, FreeBSD, OpenBSD, NetBSD and a non-blocking Cygwin job). It is not part of the runtime or the public API; the release suite is `tests/test_term.sh`.
- Its purpose is to verify the byte-exact UTF-8 round-trip and its portability across the supported shells (dash, BusyBox `sh`, `bash --posix`), locales, and the BusyBox `od`/`awk` applets.
- Run the full matrix:

  ```sh
  tools/spike/run_spike.sh
  ```

  or a single shell: `dash tools/spike/roundtrip_spike.sh` (also `busybox sh ...` or `bash --posix ...`).

- `tools/bench/encoding.sh` is the development-only benchmark for `encoding_base64_encode`/`encoding_base64_decode`. It uses GNU `/usr/bin/time` (`%e`, `%M`), pre-generates the input files, loads them into a shell variable, discards one warm-up run, and emits raw CSV for five runs per cell. Raw sessions, environment and RSS calibration live under `tools/bench/results/`. It is not part of the runtime, the bundle, the test suite or CI, and `/usr/bin/time` is not a build dependency.

---

## 10. License

All POSHLI source, test and tool files are licensed under `LGPL-3.0-only`. See `LICENSE` in the repository root for the full license text. The generated Unicode case-mapping data is additionally attributed to the Unicode Character Database under `Unicode-DFS-2016` (Unicode License Agreement - Data Files and Software, 2016); see `src/case_data.sh`, `tools/gen_case.py` and `debian/copyright`.
