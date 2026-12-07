# Poshli Roadmap

Practical, living record of Poshli development: what is done, what is active, and what comes next. Keep it short and current.

> **Technical audit (2026-11-20):** a full audit of `0.5.0` at commit `a957564` found **no critical defects** and judged the architecture sound; no architectural refactor is justified. The verified strengths and the pending local findings are recorded in `PLAN.md`. The audit was a review and verification exercise, **not a certification** of compatibility with every POSIX shell or platform.

## Architectural assets to preserve

These are deliberate design choices to keep unless new evidence and tests justify a change:

- Modular sources in `src/`, distributed as a generated core `poshli.sh` bundle plus an optional `poshli-term.sh` bundle.
- POSIX-first runtime: POSIX shell plus `od`, `awk` and `wc`; no external `base64`, Python, Perl or Node.js at runtime.
- Deterministic byte-oriented UTF-8 transport (`od` numbers → POSIX `awk` → `printf` bytes), independent of the locale.
- Unicode case data generated at development time and pinned in the project.
- Fail-closed behavior and a documented return-code contract for predicates and operational functions.
- A formal dependency policy with every public function classified by level.
- Security review scope: no `eval` in the sources examined, no runtime temporary files, and leading-hyphen handling in `fs_is_plain_text` via `./`.
- Three deliberately distinct installation paths: user installation (`~/.local/lib/poshli`), local system installation (`/usr/local/lib/poshli`) and the Debian package (`/usr/share/poshli`).

## Completed

- [x] Public API standardized with module prefixes (`num_`, `str_`, `fs_`, `encoding_`); unprefixed legacy names removed.
- [x] API naming policy documented (README *Naming Policy*, DEVELOPER.md conventions).
- [x] Semantic Versioning policy documented (README *Versioning Policy*; `0.5.0` consolidation baseline).
- [x] Unicode case conversion (`str_lower`/`str_upper`) with development-time generated, embedded case data (Unicode 15.0.0, pinned; `tools/gen_case.py` is development-only).
- [x] Automated test suite for sources and bundle (`make test`, `make test-bundle`, `make check-bundle`) across `dash`, `busybox sh` and `bash --posix` in CI.
- [x] Initial audit of dependencies and external tools (runtime vs development, documentation claims vs real usage).
- [x] POSIX-first architectural audit (levels: shell/POSIX core, POSIX utilities, explicit exceptions).
- [x] Dependency, determinism and POSIX compatibility analysis (`fs_is_plain_text`, `encoding.sh`, case mapping, return codes).
- [x] Adopt the POSIX-first dependency policy formally (levels: shell/POSIX core, POSIX utilities, optional improvements, explicit exceptions; README *Dependency Policy*, DEVELOPER.md).
- [x] Make `fs_is_plain_text` POSIX and deterministic (documented byte heuristic with POSIX utilities instead of `file(1)`; defined semantics and behavior).
- [x] Replace the Base64 backend with a POSIX-only implementation (`od` + `wc` + `awk` + `printf`), using a single code path with no external fallback.
- [x] Document the dependency separation clearly (per-function dependency classification in README *Dependency Policy*, mapping every public function to the policy levels: the pure POSIX shell functions are identified as level 1, `num_randomize` is classified as POSIX `awk`, and `str_len_bytes` is corrected to `wc` plus `awk` output normalization; there are no level 3 optional improvements and no level 4 exceptions at runtime).
- [x] SPDX license headers and Unicode Character Database attribution (Unicode 15.0.0, Unicode-DFS-2016) across sources, tests, tools and documentation; added the license section to README and DEVELOPER.md.
- [x] Initial `debian/` packaging files added, built and validated (`dpkg-checkbuilddeps`, `dpkg-buildpackage -us -uc -F` with `DEB_BUILD_OPTIONS=nocheck`, `lintian --profile debian`), tagged `v0.5.0` at `da77bf7`, and published on GitHub with 7 verified assets (2026-11-23).
- [x] Fail-closed behaviour in `str_len`, `str_lower` and `str_upper` when `od` cannot read the input bytes, with tests simulating `od`/`wc` failures.
- [x] Return-code audit (PLAN.md Fase 0) executed against the bundle in `dash`, `bash --posix` and `busybox sh`; baseline saved in `docs/return-codes-baseline.md`.
- [x] Return-code normalization (PLAN.md Fases 1–4): the six `fs_is_*` predicates return `1` when the path argument is missing (D2); README, DEVELOPER.md, CONTRIBUTING.md and tests are aligned; `fs_is_plain_text` remains operational and keeps `2`. Verification re-ran the 136-case Fase 0 audit in the five original configurations, with 11 justified differences (6 from D2, 5 from `b0345be`). Caveat: 17 cells of the reduced baseline have no direct case in the recovered audit script, so its 118-cell coverage is not complete.
- [x] Publish the pending local commits and confirm GitHub Actions CI: `ae2f0a7` and `b0345be` are ancestors of `a957564`, `origin/master` is at `a957564`, and run #28 on that commit succeeded.
- [x] Full technical audit (2026-11-20, GLM 5.3, PLAN mode) against `0.5.0` at `a957564`: no critical defects, sound architecture, 583/583 tests passing in each of 10 documented configurations (the suite size at that commit), 55/55 spike tests per configuration, and a synchronized bundle. Historical evidence for that commit, not a permanent certification. Pending findings are recorded in `PLAN.md` (A1, M1–M5, H1–H7).
- [x] Quality and distribution validation review (2026-11-21): adopted `shellcheck -s sh` as the routine static check, `# shellcheck shell=sh` in shell files without a shebang, and localized justified suppressions only (for example the intentional `SC2086` word splitting in the test runners); no global exclusions and no blanket optional checks. `SC2034` on `POSHLI_VERSION` is a known, justified warning, and static checks complement but do not replace the real portability matrix. `checkbashisms` and `posh` are optional pre-publication tools, never build dependencies. The return-code contract and the documented `fs_is_plain_text` `2` are kept as they are. Decisions recorded in `AGENTS.md` and `.opencode/commands/verify.md`; the CI integration of both checks is recorded in the CI entry below.
- [x] Reproducibility check of the compatibility matrix (2026-11-21, Ubuntu 24.04): the full suite was re-run manually against sources and bundle with `dash` 0.5.12, `bash` 5.2.21 `--posix`, GNU awk 5.2.1, `mawk` 1.3.4.20240123 and BusyBox 1.36.1; **611/611 tests per configuration, no failures or skips**. This verifies GNU awk, `mawk` and BusyBox `awk` under both `dash` and `bash --posix` (sources and bundle), closes D-1, and aligns `README.md` and `AGENTS.md`. The suite grew from 583 to 611 tests with the regression tests added in `dce826d`. Manual evidence from 2026-11-21; the `awk` dimension is now also covered by CI (see the CI integration entry below).
- [x] CI integration (2026-11-21): added a blocking `shellcheck -s sh` job with a checked-in baseline (`tools/ci/shellcheck.sh`, `tools/ci/shellcheck-baseline.txt`, ShellCheck 0.9.0 pinned in the workflow) and an independent `awk` matrix job (GNU awk, `mawk`, BusyBox `awk` under `dash`, sources and bundle) that verifies the selected implementation before running the suite. Verified in GitHub Actions run #30 (all jobs green).
- [x] M3: separate invalid UTF-8 from tool failures in `str_len` diagnostics, preserving its return contract. Implemented with the reserved `INVALID` sentinel and a distinct `awk` failure diagnostic (`could not count code points`), with regression tests across the shell and `awk` matrix; the bundle was regenerated and synchronized.
- [x] A1: handle stdout write failures in `str_trim`, `_poshli_case_map` (`str_lower`/`str_upper`), `str_len`, `str_len_bytes` and `str_replace`. Functions fail closed when stdout write fails (status 1, no partial output, temporary variables cleaned up); verified with regression tests in `tests/test_str.sh` across the matrix.
- [x] Added `make check-bashisms` (optional pre-publication check): `checkbashisms -f -p` over `src/*.sh`, `poshli.sh` and `tests/*.sh`, skipping with exit 0 when the tool is absent. First run (checkbashisms 2.23.7ubuntu0.2): 0 real bashisms, 2 distinct false positives documented in `AGENTS.md` (the `source` word inside a diagnostic string, and the `.` case pattern, each reported in the source and again in the bundle), plus expected no-shebang advisories for the `src/` modules.
- [x] Evaluated `posh` 0.14.1 as an additional validation shell and **discarded it**: it runs the `num`/`fs` suites correctly but hangs (infinite loop) on `str_replace` with glob metacharacters (`.`, `[a]`, `?`, `*`) because `posh` mishandles quoted wildcards in `case`/`%%`/`#` patterns — a `posh` non-conformance, not a Poshli defect. No actionable value over the existing shells plus ShellCheck/checkbashisms.
- [x] Debian packaging: `Standards-Version` reviewed and updated to 4.7.4.1, according to `debian/control`.
- [x] Verified publication of POSHLI 0.5.0 (2026-11-23): annotated tag `v0.5.0` → `da77bf7`; CI run #32 green; GitHub Release published with the 6 Debian artifacts and `SHA256SUMS` (7 assets, `sha256sum -c` 6/6 OK, byte-for-byte match); Lintian reported only the two expected warnings (`initial-upload-closes-no-bugs`, `newer-standards-version`); draft release `v1.0.0` was left untouched at that time (removed later in G5).
- [x] M1: normalize `awk` failures in `num_randomize` to status `1`, with clear stderr diagnostics and no partial stdout; reproduced in `dash`, `bash --posix` and BusyBox `sh` before the fix and covered by shim tests.
- [x] M2: establish and document the portable limit range `1..2147483647`; zero is rejected without a shell numeric comparison, and out-of-range values return `1` without leaking shell diagnostics. The maximum reflects the `printf "%d"` overflow observed in BusyBox `awk` at `2147483648`.
- [x] M4a: add failure-injection and boundary tests for `num_randomize` (immediate failure, status `127`, partial output, maximum, maximum + 1 and a huge limit); the negative control failed 6 tests against the old code. M4 remains open for `fs_is_plain_text` (M4b).
- [x] M4b: make `fs_is_plain_text` fail closed on `od`/`awk` failures, distinguish tool failures from negative results via stderr, and validate the exact `VALID`/`INVALID` sentinel; added 13 shim tests (11 failed against the old code) and closed M4.
- [x] H1: normalize library temporaries to `_poshli_<function>_<name>` in `str.sh` and `encoding.sh`; align `DEVELOPER.md` and keep test fixtures out of the convention.
- [x] H2: make `_poshli_case_map` diagnostics use the public `str_lower`/`str_upper` names; added two tests with a negative control (2 failures against the old code). The helper is now `_poshli_str_case_map` (Fase 6).
- [x] H3: verify that `opencode.jsonc.bak` no longer exists; no ignore rule or deletion was needed.
- [x] H4: add the missing final newline to `.editorconfig` (verified `0a`).
- [x] H5: extend the `check-bundle` trap to `0 1 2 3 6 15` and make `make clean` remove `poshli.sh.check.*`; document the untrappable `SIGKILL`/`SIGSTOP` limitation.
- [x] H6/SC2317: use inline ShellCheck suppressions in all four test files, remove the file-level suppression, and regenerate the baseline with 0 `SC2317` entries.
- [x] H7: verify there are no current stale "pending push" claims; historical references in `PLAN.md` remain accurate.
- [x] G4 local portability validation (2026-11-24): the suite grew to **635 tests** and passed under mksh 59c, BusyBox, ksh93u+m and the rest of the local matrix (**56 executions, 635/635, no failures**). Linux CI defines four jobs for `ksh93`/`mksh` × GNU awk/`mawk`; runs `45387973712`/`45388035234` exposed two platform defects (macOS `printf` buffering contaminating the fd-3 capture; FreeBSD `%b` stopping at the first NUL and leaking the platform write-error status in the no-argument paths). Both are fixed. Evidence: Linux `tests` run **45401168785** (11/11 jobs) and `portability` run **45401168968** (3/3 jobs: macOS 15/26 arm64 and FreeBSD 15.1) are green on commit `4cb9c14`. macOS is covered on arm64 only; FreeBSD runs as root (633/633, two documented permission skips); OpenBSD and NetBSD remain unverified.
- [x] G6 OpenBSD/NetBSD portability (2026-11-25): added `vmactions/openbsd-vm@v1.4.9` (OpenBSD 8.0) and `vmactions/netbsd-vm@v1.5.3` (NetBSD 11.1) to `.github/workflows/portability.yml`, with toolchain identity verification, `gmake check-bundle`, and four configurations per system (sources/bundle × `/bin/sh`/`bash --posix`). Portability run `45515463251` (commit `ecddf75`): **5/5 jobs green**. OpenBSD: 633/633 with `/bin/sh` (2 permission skips) and 620/620 with `bash --posix` (2 permission + 13 write-failure probe skips). NetBSD: 633/633 with both shells (2 permission skips). No library defect; the OpenBSD shell probe was corrected to not require `KSH_VERSION` in a non-interactive `sh -c`. Evidence and limits recorded in `PLAN.md` Anexo H, `README.md`, `AGENTS.md` and `.github/DEVELOPER.md`.
- [x] G5 distribution and dependency closure (2026-11-24): Debian revision `0.5.0-2` declares `Build-Depends: awk` and `Depends: mawk | gawk | original-awk`; binary build with tests passed 634/634, `dpkg-checkbuilddeps` and Lintian are clean. README documents the dependency, local Debian installation and `/usr/share/poshli/poshli.sh`. The local and remote `v1.0.0` tag and its draft release were removed; `v0.5.0` and its published release remain intact, and `uscan` no longer reports `v1.0.0`. The `0.5.0-2` binary was not published; `0.5.0-1` remains the release asset.
- [x] Audit `src/num.sh` for generic utilities (2026-11-25): the module was already appropriately factored, so the predicate `case` patterns and the fail-closed capture pattern are kept as they are. The audit approved one new utility, `num_to_decimal`, which converts prefixed hexadecimal, binary and octal input (and decimal) to a canonical decimal integer in `0..2147483647`, reusing the existing validators and `awk`, with no partial output on error. The other candidates (range/clamp/min/max helpers, reverse base conversion, random ranges and a public positive predicate) were deliberately deferred or rejected until a real consumer justifies their contract.
- [x] Audit and extend `src/str.sh` (2026-11-28): added `str_remove_prefix`, `str_remove_suffix`, `str_repeat` (count `0..100000`, binary doubling), `str_join` and `str_quote`; renamed the shared internal case-mapping helper to `_poshli_str_case_map` and kept it out of the public documentation. The UTF-8 machinery, the existing public contracts and the dependency model are unchanged; the new functions are pure POSIX shell (level 1).
- [x] **Fase 6 — module utility audits and implementations (2026-11-28).**
  - [x] `src/num.sh` audit completed; `num_to_decimal` incorporated and validated: decimal, hexadecimal, binary and octal input, range `0..2147483647`, fail-closed diagnostics and `awk` failure tests.
  - [x] `src/str.sh` audit completed; `str_remove_prefix`, `str_remove_suffix`, `str_repeat`, `str_join` and `str_quote` incorporated and validated. `str_repeat` is capped at `0..100000` and uses binary doubling; the shared case-mapping helper is now `_poshli_str_case_map` and stays internal.
  - [x] Current suite: **777/777** in `make test` and **777/777** in `make test-bundle`; `poshli.sh` is synchronized (`make check-bundle`).
  - [x] Local validation matrix executed: **20 executions, 777/777, no failures or skips** (`dash`, `/bin/sh`, `bash --posix` × GNU awk, `mawk`, BusyBox `awk` × sources/bundle, plus BusyBox `sh` with its own `awk`).
  - [x] Committed as `66d0d7a` (`feat: add phase 6 numeric and string utilities`) and `afab95f` (`docs: record phase 6 contracts and validation`). CI on `afab95f`: `tests` run **46615708107** green (11/11 jobs) and `portability` run **46615708000** green (5/5 jobs).
  - **Pending validation (availability gaps, not failures):** `ksh93`, `mksh` and BWK `original-awk` are not installed in this local environment; the `ksh93`/`mksh` dimension is covered by CI. macOS, FreeBSD, OpenBSD and NetBSD were not re-run locally at this suite size; CI covers the pinned external configurations.

## Current

- [x] **Fase 7 — consolidation and release preparation (2026-12-01).** Phase 6 is committed and green in CI. Fase 7 adds the `api_inventory.sh` and `check_bashisms.sh` gates (wired into the `shellcheck` CI job and `make`), aligns the audit decisions and documentation with the implemented state, prepares version `0.6.0` and validates the Debian package. Commits: `5483dbe` (gates), `b0720f2` (status reconciliation), `0081d73` (release `0.6.0`), `c160645` (CI reliability: serialized macOS matrix). Local final validation: **20 executions, 777/777**, no UTF-8 locale **777/777**, simulated root **775/777** with the two documented permission skips, harness self-check **20 skips / 757/777** (`POSHLI_TEST_PRINTF_WERR=0`) and **777/777** (`=1`); Debian `0.6.0-1` builds with tests and Lintian is clean. CI on `c160645`: `tests` run **46621607742** green (11/11 jobs) and `portability` run **46621607674** green (5/5 jobs). A transient `awk-matrix (busybox)` failure on `fd614e4` did not reproduce in five local repeats or in the next CI run; the macOS matrix is now serialized to avoid runner contention. `term.sh` is deferred to Phase 8 with explicit entry conditions.
- [x] **POSHLI 0.6.0 published (2026-12-01).** Annotated tag `v0.6.0` (object `5b846b98bdae5d7bf6e5c50ecdf9b45965ad30b6`) points to `8c64b0d`; GitHub Release [`v0.6.0`](https://github.com/gonzalofdz/poshli/releases/tag/v0.6.0) (id `464595511`) is published with `poshli_0.6.0-1_all.deb` (30 794 bytes, SHA-256 `11bbd81809d43f9b1d04df7912e9d601bcbe133fe4b8445b11bb26827de307d6`). The downloaded asset is byte-identical to the validated package. Release notes record the six new functions, the Phase 7 quality gates and the validation/CI evidence.
- [x] Post-release CI hardening (2026-12-01, master only; library unchanged): the failure-injection shims now probe that the selected `awk`/`od`/`wc` actually behaves as the external shim before trusting `PATH`, and otherwise use the function shim. This removes the intermittent mksh shim-selection failures observed after publication; the tagged release remains `8c64b0d`.
- [x] **Phase 8 — minimal `system.sh` runtime support (2026-12-03).** Added the core module `src/system.sh` with `system_is_root`, `system_has_command` and `system_tmpdir`; it covers privilege, command availability and a validated temporary-directory base only. It does not report system information, manage services, access generic environment variables or create temporary files. The bundle is synchronized, the API inventory reports 36 public functions and 7 modules, and the suite contains **831 tests**. Local matrix: **18 executions at 831/831** (three shells × three `awk` implementations × sources/bundle, no skips) and **2 BusyBox `sh` executions at 823/823 with one documented `[SKIP]` each** (the forced UID branch, because BusyBox ignores the `id` PATH shim). No UTF-8 locale (sources, `dash`): **831/831**; simulated root (sources, `dash`): **825/825 with 4 documented skips**; harness self-check (sources, `dash`): **21 skips / 810/831** with `POSHLI_TEST_PRINTF_WERR=0`. `api_inventory`, `checkbashisms`, ShellCheck and `make check-bundle` pass. `POSHLI_VERSION` remains `0.6.0`; no release was prepared or published. Phase 8 is closed; the informational terminal module was delivered later (next entry), while CLI feedback remains deferred.
- [x] **Informational terminal module (2026-12-07).** Added the optional `src/term.sh` and `poshli-term.sh` with `term_is_tty`, `term_type` and `term_ttyname`. Scope is capture-only: no colours, cursor movement, spinners, progress, traps, background processes or terminal state changes. `poshli.sh` does not include it; the core has no `term_`/`tty` references. Added `tests/test_term.sh` (69 tests, including pty success/failure through `script(1)`), `make bundle-term`/`check-bundle-term`, API-inventory boundary checks, and a separate non-blocking `term-spike` workflow for Linux, macOS, FreeBSD, OpenBSD, NetBSD and Cygwin. Local suite: **905 tests**, **20 executions at 18×905/905 and 2×897/897 with one documented `[SKIP]` each**; C locale **905/905**. CI on `4711d84`: `tests` run **47726559600** green (11/11), `portability` run **47726559506** green (5/5, 905/905 each) and `term-spike` run **47726559655** green (7/7). OpenBSD and NetBSD record 2 documented pty skips each because their `script(1)` capture is not reliable.

## Next

No functional block is approved. The informational terminal module is complete; CLI feedback and formatting remain deferred until a real consumer exists and the entry conditions in *Deferred* are met.

## Deferred

**`term.sh` CLI feedback and formatting components — deferred, with entry conditions.** The informational module (`term_is_tty`, `term_type`, `term_ttyname`) is complete and optional. Do not add formatting, colours, cursor movement, spinners or progress until a real consumer exists and the design below is approved.

- [ ] **Entry conditions for terminal feedback components:**
  - a concrete consumer in the repository that requires terminal feedback;
  - deterministic modes (`auto`/`always`/`never`) and documented precedence for `TERM`, `NO_COLOR` and `[ -t 1 ]`;
  - a portable test strategy for the TTY branch (pty via Linux `script`, with documented BSD/macOS differences) plus forced non-TTY coverage;
  - no global traps installed by the library; a documented lifecycle for spinners and cleanup;
  - distribution as a separate optional bundle, never in the Core bundle;
  - explicit terminal-dependency classification in the README dependency table.
- [x] Implement the informational `term.sh` module as an optional bundle (`term_is_tty`, `term_type`, `term_ttyname`).
- [ ] Design the formatting/feedback API (only after the entry conditions are met).
- [ ] Add simple CLI feedback components: spinners, animated indicators, progress, line updates, basic success/error/warning states.

## Later

- [x] Debian packaging: `debian/copyright` includes the `Unicode-DFS-2016` copyright and permission notice with the correct attribution (© 1991-2022 Unicode, Inc.); it points to the Unicode Terms of Use for the definitions of Data Files and Software. Verified that Unicode 15.0.0 was published on 2022-09-13 under DFS-2016; the later Unicode License v3 (2023) is not retroactive and does not replace it for these data.
- [x] Debian packaging: validation on the definitive release tag (`v0.5.0` = `da77bf7`) and publication (GitHub Release, 2026-11-23, 7 assets with verified checksums).

> **Note (0.5.0 packaging):** `initial-upload-closes-no-bugs` is expected because Poshli 0.5.0 is not intended for the official Debian archive. Do not open an ITP or add an override for this tag.

- [x] Distribution requirements and dependencies reviewed (2026-11-24): `coreutils`/`dash` are Essential; `awk` is declared via `Build-Depends: awk` and `Depends: mawk | gawk | original-awk`; LGPL-3.0-only and Unicode-DFS-2016 verified.
- [x] `debian/rules` remains limited to bundle synchronization plus `make test`/`test-bundle`; it does not run the full shell/`awk` matrix, ShellCheck or checkbashisms, and none of those tools was added to `Build-Depends`.
- [x] Refresh performance and memory figures (2026-12-04): two sessions of encode/decode at 1 MB and 5 MB with dash + GNU awk 5.2.1 and mawk 1.3.4; medians, ranges and GNU time peak RSS documented in README and raw results under `tools/bench/results/`. Figures remain indicative, not guarantees or limits.
- [ ] Evaluate more advanced terminal functionality.
- [ ] Evaluate whether a TUI layer makes sense.

## Roadmap maintenance

1. Before starting a new phase, review `ROADMAP.md` and the relevant sections of `PLAN.md`.
2. When completing a task:
	- run the corresponding tests;
	- review the changes;
	- commit when appropriate;
	- update the roadmap status.
3. Keep `Current` focused only on active work.
4. Do not add unnecessary speculative tasks.
5. Do not mark an audit finding resolved without the reproduction and verification evidence required by `PLAN.md`.
6. Keep the distinction between “designed for” and “verified on” explicit.
