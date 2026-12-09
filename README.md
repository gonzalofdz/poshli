# POSHLI

**POSHLI** (*POSIX Shell Library*) is a lightweight, general-purpose shell library built around portable POSIX shell syntax and widely available standard utilities. It provides reusable, ergonomic functions for automation, text processing, validation, and everyday scripting on Linux, macOS, BSD, WSL, Cygwin, and other POSIX-compatible Unix-like environments.

---

## Features

- **Portable POSIX shell**: Designed and tested against standard `/bin/sh` interpreters, including `dash` (Debian/Ubuntu default `/bin/sh`), `busybox sh`, and `bash --posix`, without relying on shell-specific extensions.
- **General purpose and portable**: Linux is the primary continuous-integration platform. macOS, BSD, WSL, and Cygwin are supported targets where the required standard utilities behave portably; they are not all continuously tested, so platform-specific behavior may vary.
- **Module-namespaced API**: Every public function carries its module prefix (`num_is_integer`, `str_trim`, `fs_is_file`, `encoding_base64_encode`), so names are predictable and collisions with user code are unlikely. See [Naming Policy](#naming-policy).
- **Self-contained bundle**: Distributed as a single file (`poshli.sh`) ready for direct inclusion or project vendoring.
- **Predictable return codes**: Boolean predicates return `0` (true) or `1` (false), and never return `2`; an absent, empty, or invalid input is treated as false when the predicate can answer the question. Operational functions return `1` when the input is invalid or the operation cannot be performed correctly, and may return `2` for invalid usage, such as a missing mandatory argument.
- **Unicode-aware helpers**: `str_len` counts Unicode code points in valid UTF-8 independently of the locale and rejects invalid UTF-8. `str_lower`/`str_upper` apply Unicode case mapping (Latin, Greek and Cyrillic guaranteed) with data generated into the library itself, so the result is identical in every locale and shell and cannot vary between conforming `awk` implementations (see [Testing](#testing) for the `awk` implementations actually verified); valid code points without a mapping (emoji, CJK, symbols) are preserved unchanged and invalid UTF-8 is rejected with status `1`.
- **Runtime preflight**: `system_is_root`, `system_has_command` and `system_tmpdir` cover effective privilege, command availability and a validated temporary-directory base. They do not report system information, manage services or create temporary files.
- **Deterministic calendar arithmetic**: `time_civil_to_day`, `time_day_to_civil`, `time_weekday`, `time_parse_hhmm` and `time_format_duration` work on the proleptic Gregorian calendar from `0001-01-01` to `9999-12-31`, without `date`, time zones, DST or locale.
- **Minimal dependencies (POSIX-first)**: Built around the POSIX shell and standard POSIX utilities (`od`, `awk`, `wc`, `id`) following the [Dependency Policy](#dependency-policy). No non-POSIX tool is needed at runtime: Base64 encoding and decoding are implemented with `od`, `wc`, `awk` and the shell `printf`, without the external `base64` command. Case mapping works over numeric code points with data generated at development time (Python is a development-only tool): the runtime needs no Unicode database, no extra tool, and no Unicode-aware `awk`.

---

## Installation

### User Installation (Default, no `sudo` required)

By default, POSHLI installs to `~/.local/lib/poshli/`:

```sh
git clone https://github.com/gonzalofdz/poshli.git
cd poshli
make install
```

### Global System Installation (Optional)

To install system-wide under `/usr/local/lib/poshli/`:

```sh
sudo make install PREFIX=/usr/local
```

### Debian Package (Optional)

The repository also provides a Debian binary package. It is not part of the Debian archive; install the local file explicitly:

```sh
sudo apt install ./poshli_0.7.0-1_all.deb
# or:
sudo dpkg -i poshli_0.7.0-1_all.deb
```

The package installs the bundle at `/usr/share/poshli/poshli.sh`.

### Uninstallation

To remove POSHLI from your system:

```sh
# For user installation:
make uninstall

# For global installation:
sudo make uninstall PREFIX=/usr/local
```

### Vendoring Mode (No installation)

You can also copy the generated `poshli.sh` file directly into your own repository:

```sh
cp poshli.sh /path/to/your/project/lib/poshli.sh
```

---

## How to Load POSHLI

In any standard POSIX shell script, source the library using the dot (`.`) command:

```sh
#!/bin/sh

# Loading from user installation:
. "$HOME/.local/lib/poshli/poshli.sh"

# Or loading from global installation:
# . "/usr/local/lib/poshli/poshli.sh"

# Or loading from the Debian package:
# . "/usr/share/poshli/poshli.sh"

# Or relative loading when vendored:
# . "./lib/poshli.sh"
```

> **Note on Namespaces**: POSHLI exports namespaced functions (`str_trim`, `fs_is_file`, `encoding_base64_encode`, ...) into the shell's global function table for maximum ease of use. The module prefixes keep collisions unlikely, but ensure your scripts do not define conflicting function names.

> **Modular sources**: The `src/` directory contains the individual modules (`core.sh`, `num.sh`, `fs.sh`, `system.sh`, `case_data.sh`, `str.sh`, `encoding.sh`). Each module is self-contained and can be sourced on its own during development (`str.sh` needs `src/case_data.sh` for `str_lower`/`str_upper`), but the supported distribution format is the generated `poshli.sh` bundle.

---

## Naming Policy

POSHLI's public API follows a consistent naming policy.

### General principle

Every public function is named `<module>_<name>`: the prefix of its module followed by a short, descriptive name.

```text
num_is_integer    num_randomize
str_trim          str_len
fs_is_file        fs_is_empty_file
encoding_base64_encode    encoding_base64_decode
```

No public function is exported without its module prefix. Generic unprefixed names (`trim`, `lower`, `is_file`) are not part of the API.

### Responsibility rule

> A function belongs to the module that represents its natural abstraction, not necessarily the module that uses it most.

For example, `str_len` is a string operation and lives in `str.sh` even when another module would consume it. Duplicated variants of the same abstraction under different prefixes (a second "repeat" or "trim" in another module) must be avoided.

### Queries and properties

Properties use direct, short names, without `get_`-style prefixes:

```text
str_len
str_len_bytes
```

### Actions

Actions read as `<module>_<verb>[_<detail>]`:

```text
str_trim
str_replace
str_remove_prefix
str_remove_suffix
str_repeat
str_join
str_quote
num_randomize
encoding_base64_encode
encoding_base64_decode
```

### Predicates

Predicates express their condition and read naturally in conditionals. Classification predicates (type or format checks) keep `is_`; state and relationship predicates use the bare condition:

```text
if num_is_integer "$PORT"; then
if fs_is_file "$CONFIG_FILE"; then
if str_empty "$LINE"; then
if str_contains "$LINE" "host"; then
if str_starts_with "$LINE" "host"; then
```

### Symmetric families

Related functions follow a predictable pattern and differ only in a small, regular suffix. New variants of an existing operation extend the family; they never introduce a one-off name.

```text
str_starts_with / str_ends_with
str_remove_prefix / str_remove_suffix
str_len         / str_len_bytes
encoding_base64_encode / encoding_base64_decode
num_is_integer, num_is_natural, num_is_number, num_is_hex, num_is_bin, num_is_octal, num_is_bool
fs_is_file, fs_is_dir, fs_is_readable, fs_is_writable, fs_is_exec, fs_is_empty_file, fs_is_plain_text
```

### History

The module-prefix convention replaced the earlier unprefixed names (`trim`, `lower`, `upper`, `is_file`, `randomize`, `base64_enc`, ...). This rename was technically a breaking change and no compatibility aliases are provided: update call sites to the prefixed names. It took place during the initial consolidation of the public API, before `1.0.0`; that consolidation shipped as `0.5.0`. See [Versioning Policy](#versioning-policy).

---

## Versioning Policy

POSHLI follows Semantic Versioning using the format:

```text
MAJOR.MINOR.PATCH
```

The current version is exposed as `POSHLI_VERSION` (see [Library Metadata](#library-metadata-core)) and is currently `0.10.0`.

### Stabilization baseline and the 0.8.0/0.9.0 phases

`0.7.0` was the project's stabilization baseline. During the `0.7.x` line the public API was **frozen by policy**:

- no new public functions or modules;
- no new runtime dependencies;
- no incompatible changes to names, arguments, output or return codes;
- only bug fixes, security fixes, portability fixes, documentation and tests.

The maintainer approved the `MINOR` phases `0.8.0` (numeric and mode-bit utilities) and `0.9.0` (ownership and general mode access). After `0.9.0`, a single development window was opened at `0.10.0` to accumulate the remaining pre-1.0.0 work. While that window is open, `POSHLI_VERSION` stays at `0.10.0` and phases do not produce releases; the next version change is the `1.0.0` release, after a full re-audit and real-world use. A new functional block still requires explicit maintainer approval.

### Pre-1.0.0 development

While `POSHLI_VERSION` is `0.y.z`, Poshli is in initial development. Under Semantic Versioning, anything MAY change at any time, and the public API is not considered stable. Incompatible changes are therefore permitted without a MAJOR version increment.

Once Poshli reaches `1.0.0`, the compatibility rules described below apply.

### PATCH — compatible fixes

```text
1.0.0 → 1.0.1
```

Used for bug fixes, corrections of incorrect behavior, internal improvements that do not break the public API incompatibly, portability fixes, and documentation fixes belonging to a maintenance release.

> A PATCH release must not break compatibility with the existing public API.

### MINOR — compatible features

```text
1.0.0 → 1.1.0
```

Used for new functionality, new public functions, new compatible modules, and extended capabilities that keep the existing API intact. For example, adding `num_clamp`, `str_repeat` or `str_width` while preserving existing names and behavior.

> A MINOR release adds new capabilities without breaking existing public APIs.

### MAJOR — incompatible changes

```text
1.0.0 → 2.0.0
```

Used for incompatible changes: removing public functions, renaming public functions without compatibility aliases, changing arguments or public behavior incompatibly, or architectural changes that break the users' code.

> If a user must modify existing code to upgrade, it is normally a MAJOR bump.

Expected progression:

```text
1.0.0 → 1.0.1  compatible fixes
      → 1.1.0  compatible features
      → 1.2.0  compatible features
      → 2.0.0  incompatible change
```

### Historical note: naming cleanup

The module-prefix renaming (see [Naming Policy](#naming-policy)) was technically a breaking change relative to the earlier names: the unprefixed names were removed and no compatibility aliases are provided, so call sites must use the prefixed names. It took place during the initial development of the public API, before `1.0.0` was reached, while `POSHLI_VERSION` was still `0.y.z`. Under the pre-1.0.0 policy described above, the change required no MAJOR increment: the API was still in development and no compatibility guarantee was in force. This is recorded as project history, **not** as an exception to Semantic Versioning. Compatibility guarantees begin at `1.0.0`: from that release onward, the increments described above define what each change must follow.

### Debian packaging

The repository includes a `debian/` directory with packaging files for the `poshli` package. Revision `0.9.0-1` was built and validated locally with `dpkg-buildpackage`, `dpkg-checkbuilddeps` and `lintian`, and published on the GitHub Release [`v0.9.0`](https://github.com/gonzalofdz/poshli/releases/tag/v0.9.0) as `poshli_0.9.0-1_all.deb` (39 850 bytes, SHA-256 `690edb1a7f82bfc609551dd80e4e4d47e46f68d83b8a2e0c6a4f7cdb05d4b20c`). The release also attaches the source package (`poshli_0.9.0-1.dsc`, `poshli_0.9.0.orig.tar.gz` and `poshli_0.9.0-1.debian.tar.xz`); its `SHA256SUMS` covers the `.deb` and the three source files. The binary package is Lintian-clean; the source `.changes` reports only the expected `newer-standards-version` warning and the documented `Build-Depends: awk` virtual-package warning. The earlier `v0.8.0`, `v0.7.0`, `v0.6.0` and `v0.5.0` releases remain available. The package version separates the upstream version from the Debian revision:

```text
0.9.0-1
```

- `0.9.0` — upstream Poshli version (`POSHLI_VERSION`).
- `-1` — first Debian packaging revision of this upstream version; it declares `awk` in `Build-Depends` and a real `awk` provider in `Depends`.

During the `0.10.0` development window, the top `debian/changelog` entry is `0.10.0-1 (UNRELEASED)`; it will be finalized with the `1.0.0` release. The `0.9.0-1` package described above remains the most recent published revision.

The packaging files specify `/usr/share/poshli/poshli.sh` as the install location. The package has **not** been uploaded to the Debian archive; it is distributed as a local/GitHub artifact.

---

## Dependency Policy

POSHLI follows a **POSIX-first** dependency policy:

> Poshli prioritizes implementations based on POSIX shell and utilities specified by POSIX. Non-POSIX dependencies must be avoided whenever a reasonable, maintainable POSIX alternative exists.

POSIX-first does **not** mean "pure shell". POSIX utilities such as `awk`, `sed`, `grep`, `tr`, `od`, `printf` or `wc` are part of the allowed model when they provide a clear advantage.

### Dependency levels

1. **POSIX shell / core**: small, clear operations implemented directly with POSIX shell when reasonable. Trivial operations must not spawn unnecessary external processes.
2. **POSIX utilities**: tools specified by POSIX when they add robustness, clarity, or capabilities that would be unnecessarily complex in pure shell. Mature tools are not reinvented merely to avoid running an external process.
3. **Optional improvements**: non-POSIX tools may be used only for a clearly justified improvement (performance, experience, or explicitly additional capabilities). They must never silently change the basic semantics of a function: the same call with the same arguments keeps the same semantics within its documented contract, whatever is installed.
4. **Explicit exceptions**: when no reasonable, maintainable POSIX alternative exists, a non-POSIX dependency is allowed when it is documented, justified, limited in scope, never fails silently, and defines what happens if it is unavailable. An exception for one feature never becomes a global dependency of the library.

### Determinism

> Optional dependencies must not silently change the semantics of an existing function.

An optional improvement may speed up an implementation, but the same input must not produce an incompatible result depending on the machine. If an additional capability requires another tool, it must be exposed or documented explicitly as such.

### Priorities

POSIX is not pursued at any cost. The architectural order of priorities is:

```text
correctness
→ portability
→ determinism
→ maintainability
→ simplicity
```

A huge, fragile, or hard-to-maintain POSIX implementation is not automatically better than a well-justified external exception.

### Current dependency status

- **Required at runtime**: a POSIX shell and the POSIX utilities `od`, `awk`, `wc`, `ls` and `id` (the test suite additionally uses `tr` and other standard tools). `id` is used by `system_is_root` and `fs_is_owned_by_current_user`; `ls` is used by `fs_is_world_writable`, `fs_is_owned_by_current_user` and `fs_mode_allows`; the rest of the library does not invoke them. `od`, `wc`, `ls` and `id` come from `coreutils` (Essential); `awk` is a virtual package provided by `mawk`, `gawk` or `original-awk`. The Debian package declares `Build-Depends: awk` and `Depends: mawk | gawk | original-awk`, so a provider is declared explicitly rather than assumed. No Python, Perl or Node.js dependency is introduced at runtime.
- **Non-POSIX exceptions (level 4)**: none at runtime. `encoding_base64_encode`/`encoding_base64_decode` are implemented with `od`, `wc`, `awk` and the shell `printf`; the external `base64` command (not specified by POSIX) is not used; see [Encoding](#4-encoding-encodingsh).
- **Development only**: Python 3 generates the case-mapping data (`tools/gen_case.py`); it is never a runtime dependency. The generated data is derived from the Unicode Character Database, Unicode 15.0.0, under the Unicode License Agreement - Data Files and Software (2016) (`Unicode-DFS-2016`).

### Per-function dependency classification

Every public function is classified with the [dependency levels](#dependency-levels) above. Shell builtins and shell constructs (`test`/`[`, `printf`, `case`, parameter expansion, `unset`) count as **level 1** (POSIX shell / core); every POSIX utility executed as an external process counts as **level 2**. All runtime dependencies are level 1 or 2: there are **no level 3 optional improvements and no level 4 exceptions at runtime**. Which `awk` implementations the code has actually been verified against is stated in [Testing](#testing); unlisted implementations are covered by design only.

| Function | Level | External dependencies | Notes |
| :--- | :--- | :--- | :--- |
| `POSHLI_VERSION` | 1 | none | Constant variable. |
| `num_is_integer`, `num_is_natural`, `num_is_number`, `num_is_hex`, `num_is_bin`, `num_is_octal`, `num_is_bool` | 1 | none | Pure POSIX shell (`case`, `test`). |
| `num_to_decimal <val>` | 2 | `awk` | Converts decimal, hexadecimal, binary and octal input to a canonical decimal integer. Indirect: the `num_is_*` validators (level 1). |
| `num_randomize <limit>` | 2 | `awk` (`srand`, `rand`, `int`) | Randomness comes from the `awk` implementation's PRNG (see the note below). Indirect: `num_is_natural` (level 1). |
| `num_scale_decimal <val> <places>` | 1 | none | Pure POSIX shell (`case`, parameter expansion). Exact string scaling; no arithmetic and no 32-bit result limit. The value is capped at 4096 characters and `places` at 64. |
| `num_in_range <val> <min> <max>` | 2 | `awk` | Exact string comparison in the C locale; no shell arithmetic. Indirect: `num_is_integer` (level 1). |
| `num_clamp <val> <min> <max>` | 2 | `awk` | Exact string comparison and selection; the output is one of the inputs. Indirect: `num_is_integer` (level 1). |
| `num_muldiv <a> <b> <c> <mode>` | 2 | `awk`, shell `printf` | Exact double-based arithmetic with documented bounds; `printf "%.0f"`. Indirect: `num_is_integer` (level 1). |
| `fs_is_file`, `fs_is_dir`, `fs_is_readable`, `fs_is_writable`, `fs_is_exec`, `fs_is_empty_file` | 1 | none | Pure POSIX shell (`test`). |
| `fs_is_plain_text` | 2 | `od`, `awk` | Also `test` (level 1). Documented byte heuristic; see [Filesystem](#2-filesystem-fssh). |
| `fs_is_world_writable <path>` | 2 | `ls` | Also `test` (level 1). Checks the others-write mode bit from the first field of `ls -ldL`; never reads file contents. |
| `fs_is_owned_by_current_user <path>` | 2 | `ls`, `id` | Also `test` (level 1). Compares the owner from `ls -nldL` with the effective UID from `id -u`. |
| `fs_mode_allows <path> <class> <perm>` | 2 | `ls` | Also `test` (level 1). Checks `r`/`w`/`x` for `user`/`group`/`other` from `ls -ldL`; `fs_is_world_writable` is the `other w` case. |
| `system_is_root` | 2 | `id` | Uses `id -u` (level 2); fails closed when `id` cannot be queried. It does not use `$EUID` or `whoami`. |
| `system_has_command` | 1 | none | Shell builtin `command -v`; resolves external commands, builtins, functions and aliases, without executing them. |
| `system_tmpdir` | 1 | none | `test` (level 1). Validates `TMPDIR` or `/tmp`; it does not create files or directories. |
| `time_civil_to_day`, `time_day_to_civil`, `time_weekday`, `time_parse_hhmm`, `time_format_duration` | 1 | none | Pure POSIX shell (`case`, parameter expansion, `printf`, integer arithmetic). No clock, `date`, time zone, DST or locale. |
| `str_empty`, `str_trim`, `str_starts_with`, `str_ends_with`, `str_contains`, `str_replace`, `str_remove_prefix`, `str_remove_suffix`, `str_repeat`, `str_join`, `str_quote` | 1 | none | Pure POSIX shell (`test`, `case`, parameter expansion, `printf`, `shift`). |
| `str_lower`, `str_upper` | 2 | `od`, `awk`, shell `printf` | Implemented by a private internal helper; the mapping data (`src/case_data.sh`) is embedded in the library, not an external dependency. |
| `str_len` | 2 | `od`, `awk` | UTF-8 validation and code-point counting over byte numbers. |
| `str_len_bytes` | 2 | `wc`, `awk` | `awk` only normalizes the `wc` output (some BSD and macOS `wc` pad counts with leading blanks); the count itself comes from `wc -c`. |
| `encoding_base64_encode` | 2 | `wc`, `od`, `awk`, shell `printf` | Also `test`, `case`, parameter expansion (level 1). |
| `encoding_base64_decode` | 2 | `awk`, shell `printf` (format operand) | Input validation is pure POSIX shell (`case`, parameter expansion). |

> **`num_randomize` randomness**: POSIX leaves the `awk` random-number generator and its default seed implementation-defined. The values are **not cryptographic**, their quality depends on the installed `awk` implementation, and consecutive calls within the same second can return the same value with implementations whose default seed has one-second resolution (observed with GNU awk and BusyBox awk). The contract is only "a random integer in `[0, limit)`" for `limit` between `1` and `2147483647`.

Developers: [DEVELOPER.md](.github/DEVELOPER.md) documents the full criteria for introducing a dependency.

---

## API Reference

### Library Metadata (`core.sh`)

| Variable | Description |
| :--- | :--- |
| `POSHLI_VERSION` | Constant string exposed by the loaded library containing the current POSHLI release version (e.g. `'0.10.0'`). |

---

### Return Code Conventions

POSHLI distinguishes boolean predicates from operational functions:

- **Predicates** answer a yes/no question and return `0` for true and `1` for false. They never return `2`. An absent, empty, or invalid input is treated as false (`1`) when the predicate can answer the question; a separate error state is not used merely because an argument is missing.
- **Operational functions** perform an action or produce output. They return `0` on success, `1` when the input is invalid or the operation cannot be performed correctly (for example, `str_lower`/`str_upper` receiving invalid UTF-8), and `2` when a missing mandatory argument is a genuinely distinct usage error.

| Code | Meaning |
| :--- | :--- |
| `0` | Success / condition met (`true`). |
| `1` | Condition not met (`false`), invalid input, or input the operation cannot handle correctly. |
| `2` | Invalid usage in an operational function (for example, a missing mandatory argument). |

---

### 1. Numbers and Types (`num.sh`)

| Function | Description |
| :--- | :--- |
| `num_is_integer <val>` | Returns 0 if `<val>` is an integer with optional sign (`42`, `-42`, `+42`, `0012`, `0`). Rejects `+`, `-`, `12-3`, `12+`, `++1`. |
| `num_is_number <val>` | Returns 0 if `<val>` is a decimal number with an optional sign and at most one decimal point (`42`, `3.14`, `-0.05`, `.5`, `3.`). Rejects scientific notation (`1e10`), multiple dots (`1.2.3`) and isolated dots (`.`). |
| `num_is_natural <val>` | Returns 0 if `<val>` is a non-negative integer without sign (`0`, `1`, `42`). Rejects negative or explicit signs (`-1`, `+1`). |
| `num_is_hex <val>` | Returns 0 if `<val>` is hexadecimal (`0xFF`, `1a`, `DEADBEEF`), with optional `0x`/`0X` prefix. |
| `num_is_bin <val>` | Returns 0 if `<val>` is binary (`10110`, `0b1010`), with optional `0b`/`0B` prefix. |
| `num_is_octal <val>` | Returns 0 if `<val>` is octal (`755`, `0o755`), with optional `0o`/`0O` prefix. |
| `num_is_bool <val>` | Returns 0 if `<val>` is a case-insensitive boolean literal: `0`, `1`, `true` or `false`. Rejects any other value. |
| `num_to_decimal <val>` | Prints the decimal value of a non-negative integer in the range `0..2147483647`. Accepts decimal digits (`42`), or hexadecimal (`0xFF`), binary (`0b1010`) and octal (`0o755`) values with an explicit prefix. Digits without a prefix are always decimal, so `0777` is 777, and bare `FF` is rejected as ambiguous. Returns 1 for invalid input (silently), an out-of-range value, an `awk` failure, or a write error (the latter three diagnose on stderr and never produce stdout); returns 2 if no argument is passed. |
| `num_randomize <limit>` | Prints a random integer from `0` to one less than `<limit>` (`num_randomize 5` prints `0`–`4`). Returns 1 if `<limit>` is not a natural number in `1..2147483647`, or if `awk` fails (diagnostic on stderr, no stdout); returns 2 if no argument is passed. |
| `num_scale_decimal <val> <places>` | Prints `<val>` multiplied by `10^<places>` as an exact canonical decimal integer. `<val>` must be accepted by `num_is_number` (`.5`, `3.`, `0.00` and leading zeros are accepted); `<places>` is a natural number in `0..18` (leading zeros accepted). Fractional digits beyond `<places>` are accepted only when they are all zero (`1.2300 2` prints `123`; `1.234 2` returns 1). The value is limited to 4096 characters and the places argument to 64 characters; longer inputs return 1 with a `value too long` or `decimal places too long` diagnostic. The result is not limited to 32 bits: using a value above `2147483647` in `$(( ))` on a 32-bit shell is the caller's responsibility. Returns 1 for an invalid value or number of places, a too-long input, an inexact value or a write error (diagnostic on stderr, no stdout); returns 2 if fewer than two arguments are passed. |
| `num_in_range <val> <min> <max>` | Returns 0 if all three are decimal integers and `<min> <= <val> <= <max>`; returns 1 otherwise, including missing or invalid arguments and `<min> > <max>`. Silent predicate. The comparison is exact for integers of any length (awk string comparison in the C locale); a failure of `awk` is reported as 1. |
| `num_clamp <val> <min> <max>` | Prints `<val>` clamped to the inclusive interval `[<min>, <max>]` in canonical form (no leading `+`, no leading zeros; zero is `0`). The three arguments must be decimal integers and the comparison is exact for any length. Returns 1 for an invalid argument or `<min> > <max>` (diagnostic on stderr, no stdout); returns 2 if fewer than three arguments are passed. |
| `num_muldiv <a> <b> <c> <mode>` | Prints the exact integer quotient of `<a> * <b>` divided by `<c>`, rounded by `<mode>`. `<a>` and `<b>` are signed integers in `-2147483647..2147483647`, `<c>` is in `1..2147483647`, `|a*b|` must be at most `2^52`, and the result must fit in `-2147483647..2147483647`. `<mode>` is mandatory: `trunc`, `floor`, `ceil` or `round` (half away from zero). Returns 1 for invalid input, an out-of-range operand, product or result, an `awk` failure or a write error (diagnostic on stderr, no stdout); returns 2 if fewer than four arguments are passed. The result is always safe for `$(( ))` in a 32-bit shell. |

*The numeric predicates return `1` when the argument is missing or invalid. `num_scale_decimal`, `num_clamp` and `num_muldiv` return `2` when their mandatory arguments are missing; `num_to_decimal` and `num_randomize` return `2` when no argument is passed. The randomness of `num_randomize` comes from the `awk` pseudo-random generator (not cryptographic; see the note in [Dependency Policy](#dependency-policy)).*

> **Numeric limits and memory**: `num_muldiv` never overflows silently; its result is limited to the portable 32-bit range. `num_scale_decimal` is exact and its output is a string, so it may exceed 32 bits; its value is capped at 4096 characters and `places` at 64, which also bounds the zero-prefix canonicalization. Neither function amplifies a small input without bound: `num_muldiv` returns at most 11 characters and `num_scale_decimal` adds at most 18 characters (the `places` cap) to the input. `num_in_range` and `num_clamp` compare strings of any length without shell arithmetic and do not create new numeric values; `num_clamp` canonicalizes the selected value in `awk`, so it stays linear in the input. No function uses a fixed-size buffer.

---

### 2. File System Checks (`fs.sh`)

| Function | Description |
| :--- | :--- |
| `fs_is_file <path>` | Returns 0 if `<path>` exists and is a regular file (`[ -f ]`). |
| `fs_is_dir <path>` | Returns 0 if `<path>` exists and is a directory (`[ -d ]`). |
| `fs_is_readable <path>` | Returns 0 if `<path>` exists and has read permissions (`[ -r ]`). |
| `fs_is_writable <path>` | Returns 0 if `<path>` exists and has write permissions (`[ -w ]`). |
| `fs_is_exec <path>` | Returns 0 if `<path>` exists and has execute permissions (`[ -x ]`). |
| `fs_is_empty_file <path>` | Returns 0 if `<path>` exists, is a regular file, and its size is 0 bytes (`[ -f ] && [ ! -s ]`). |
| `fs_is_plain_text <path>` | Returns 0 if `<path>` is a regular, readable file (symlinks are followed) and its first 4096 bytes are plain text: valid UTF-8, no NUL bytes, and no control characters other than TAB (`0x09`), LF (`0x0A`) and CR (`0x0D`) (an empty file is plain text). Returns 1 if the inspected content is not plain text (silently), or if the file does not exist, is unreadable, is not a regular file or its content cannot be read or validated (diagnostic on stderr, stdout empty); 2 if no argument is passed. |
| `fs_is_world_writable <path>` | **Operational** (like `fs_is_plain_text`). Returns 0 if `<path>` is a regular file or directory (symlinks are followed) whose mode has the others-write bit set; 1 silently if it does not; 1 with a diagnostic if the mode cannot be read or interpreted; 2 if no argument is passed. It checks mode bits only, not ACLs, read-only mounts, immutable attributes, the sticky bit or the TOCTOU window. It reads only the mode field of `ls -ldL`, never the file contents. |
| `fs_is_owned_by_current_user <path>` | **Operational**. Returns 0 if `<path>` is a regular file or directory (symlinks are followed) whose owner is the current effective UID (`id -u`); 1 silently if it is owned by another user; 1 with a diagnostic if `ls -nldL` or `id` fails or the owner field is not numeric; 2 if no argument is passed. Only ownership is checked: ACLs, mount options and the TOCTOU window are out of scope. |
| `fs_mode_allows <path> <class> <perm>` | **Operational**. Returns 0 if the regular file or directory `<path>` (symlinks are followed) grants permission `<perm>` (`r`, `w` or `x`) to `<class>` (`user`, `group` or `other`) in its mode bits; 1 silently if it does not, or if the path is missing or not a regular file/directory; 1 with a diagnostic if `ls` fails, the mode is unparsable, or `<class>`/`<perm>` is invalid; 2 if fewer than three arguments are passed. For `x`, `x`, `s` and `t` count as executable/searchable; `S` and `T` do not. Mode bits only; `fs_is_world_writable` is the `other w` case. |

*The six file-system predicates (`fs_is_file`, `fs_is_dir`, `fs_is_readable`, `fs_is_writable`, `fs_is_exec` and `fs_is_empty_file`) return `1` when the path argument is missing. `fs_is_plain_text`, `fs_is_world_writable`, `fs_is_owned_by_current_user` and `fs_mode_allows` are operational functions, not predicates: they return `2` when their mandatory arguments are missing, and `1` when the content, owner or mode cannot be evaluated.*

> **`fs_is_plain_text` contract**: the file must be regular and readable. At most the first **4096 bytes** are inspected, and they must form a valid UTF-8 sequence (validated explicitly over bytes; overlong forms, surrogates and code points above `U+10FFFF` are rejected) with no NUL bytes and no control characters other than TAB (`0x09`), LF (`0x0A`) and CR (`0x0D`). The only control characters accepted are those three: DEL (`0x7F`) and the C1 controls (`U+0080`–`U+009F`) are rejected as well. An empty file is plain text. The result is deterministic and independent of the locale and of the installed tools: it is a documented byte heuristic implemented with the POSIX utilities `od` and `awk`; `file(1)` is **not** used. Content that is not plain text returns `1` silently; failures to read or validate the content also return `1`, but print a diagnostic on stderr and never write to stdout. Tool failures are therefore distinguishable from a negative result without changing the return-code contract.
>
> **Known limitation (intentional)**: only the first 4096 bytes are inspected. Binary content appearing after that limit can go unnoticed and the file is still classified as plain text. A UTF-8 character cut by the limit is assumed to continue beyond it. Reading whole files just to close this gap is deliberately avoided.

> **`fs_is_world_writable` contract**: the path must be a regular file or a directory; symlinks are followed. A missing path, a dangling symlink or another type returns `1` silently. It answers "does the mode have the others-write bit?", not "can everyone write?": ACLs, read-only mounts and immutable attributes are not detected, and `/tmp` (`1777`) returns `0` because the sticky bit is not interpreted. `fs_is_writable` is a different check (`[ -w ]`, effective access); the two are not interchangeable. If `ls` fails or its output cannot be parsed, the function prints a diagnostic and returns `1`, so an evaluation failure is distinguishable from a negative answer through stderr. Only the first field of one `ls -ldL` line is read; the file contents are never read. `ls` is a POSIX utility and its memory safety is the tool's responsibility.
>
> **`fs_is_owned_by_current_user` contract**: the owner is the numeric owner field of one `ls -nldL` line; the current user is the effective UID from `id -u`. The function follows symlinks and returns `1` silently for a missing path, a dangling symlink or another type. It is a UID comparison, not an access check; ACLs, mount options and TOCTOU are out of scope. A failure of `ls` or `id` is diagnosed and returns `1`, so it is distinguishable from "not owned" through stderr.
>
> **`fs_mode_allows` contract**: it reads the mode field of one `ls -ldL` line and checks `r`, `w` or `x` for `user`, `group` or `other`. It is a mode-bit check, not effective access: ACLs, mounts, immutable attributes and TOCTOU are out of scope. `x` counts when the mode shows `x`, `s` or `t`; `S`/`T` (setuid/setgid/sticky without execute) do not. `fs_is_world_writable` is the `other w` case. A missing path or another type returns `1` silently; an `ls` failure or invalid output returns `1` with a diagnostic.

---

### 3. String Manipulation & Checks (`str.sh`)

| Function | Description |
| :--- | :--- |
| `str_empty [str]` | Returns 0 if `[str]` is empty (`""`) or if no argument is given. Returns 1 if `[str]` contains at least one character. |
| `str_trim [str]` | Prints `[str]` with leading and trailing spaces and tabs removed. If no argument is given, treats it as empty string. Preserves internal spacing. Returns 0 on success. |
| `str_lower [str]` | Prints `[str]` converted to lowercase with Unicode case mapping (guaranteed for ASCII, Latin, Greek and Cyrillic; every other code point with a generated mapping is converted too). Code points without a mapping (emoji, CJK, symbols, punctuation, combining marks) are preserved unchanged. Invalid UTF-8 prints nothing, writes a diagnostic to standard error, and returns `1`; the same happens if `od` cannot read the input bytes. If no argument is given, treats it as empty string and prints ``. See [Unicode Support](#unicode-support). |
| `str_upper [str]` | Prints `[str]` converted to uppercase. Same behavior as `str_lower`, including the unconditional one-to-many mappings (`str_upper "grüße"` prints `GRÜSSE`). |
| `str_starts_with <str> <prefix>` | Returns 0 if `<str>` begins with `<prefix>`, and 1 otherwise. Returns 1 if arguments are missing or insufficient. |
| `str_ends_with <str> <suffix>` | Returns 0 if `<str>` ends with `<suffix>`, and 1 otherwise. Returns 1 if arguments are missing or insufficient. |
| `str_contains <str> <substr>` | Returns 0 if `<str>` contains `<substr>`, and 1 otherwise. Returns 1 if arguments are missing or insufficient. |
| `str_len [str]` | Prints the number of Unicode code points in `[str]` (valid UTF-8). If no argument is given, treats it as empty string and prints `0`. Independent of `${#str}`, the shell, and the active locale. Combining marks and emoji components count separately; grapheme clusters are not counted. For invalid UTF-8, prints nothing, writes a diagnostic to standard error, and returns `1`. If `od` cannot read the input bytes, prints nothing, writes a diagnostic to standard error, and returns `1`. |
| `str_len_bytes [str]` | Prints the exact number of bytes in `[str]` using `wc -c`, with the count normalized through `awk` (some BSD and macOS `wc` implementations pad counts with leading blanks). If no argument is given, treats it as empty string and prints `0`. Always locale-independent. Returns 0 on success. If `wc` cannot count the bytes or `awk` cannot normalize the count, prints nothing, writes a diagnostic to standard error, and returns `1`. |
| `str_replace <search> <replace> <str>` | Prints `<str>` with all literal occurrences of `<search>` replaced with `<replace>`. Handles special characters safely. Returns `2` when arguments are insufficient. |
| `str_remove_prefix <str> <prefix>` | Prints `<str>` with the leading literal `<prefix>` removed when present, and unchanged otherwise. Matching is literal and case-sensitive (no glob metacharacters). An empty prefix leaves the string unchanged. Returns `0` on success, `1` on a write error, and `2` when fewer than two arguments are passed. |
| `str_remove_suffix <str> <suffix>` | Prints `<str>` with the trailing literal `<suffix>` removed when present, and unchanged otherwise. Same matching, empty-suffix, and return-code behavior as `str_remove_prefix`. |
| `str_repeat <str> <count>` | Prints `<str>` repeated `<count>` times. `<count>` is a decimal natural number with optional leading zeros in `0..100000`; zero and an empty string print an empty line. Counts above the limit return `1` with a diagnostic, because larger results are not practical in a POSIX shell; use `awk` or `head(1)` for large generated data. Time and memory grow with the result, not with the square of the count. Returns `2` when fewer than two arguments are passed. |
| `str_join <separator> [item...]` | Prints the items joined by the separator on one line. The separator is mandatory; zero items print an empty line. Empty items are preserved (`str_join "," "" ""` prints `,`), and items may contain newlines. Returns `0` on success, `1` on a write error, and `2` when the separator is missing. |
| `str_quote [str]` | Prints `<str>` as a single POSIX shell word: it is wrapped in single quotes and every embedded `'` is encoded as `'\''`. Evaluating the result as one word recovers the original bytes exactly, including spaces, tabs, newlines and shell metacharacters. The encoding is valid but not necessarily minimal (a leading or trailing quote can leave redundant empty quotes). With no argument it prints `''`. Returns `0` on success and `1` on a write error. It quotes data; it does not validate it. |

*The operational functions that require multiple mandatory arguments (`str_replace`, `str_remove_prefix`, `str_remove_suffix`, `str_repeat` and `str_join`) return `2` when arguments are missing. `str_quote` has an optional argument, like `str_trim`, `str_lower`, `str_upper`, `str_len` and `str_len_bytes`.*

---

### 4. Encoding (`encoding.sh`)

The external `base64` command is **not** used: it is not specified by POSIX and its decode flag varies between implementations (`-d` or `-D`). Both functions are implemented with the POSIX utilities `od`, `wc` and `awk` and the shell `printf`, with a single code path and no fallbacks such as `openssl`, Python, or `uudecode`. Because a POSIX pipeline reports the status of its last command only, `encoding_base64_encode` validates what `od` actually produced (the expected byte count from `wc -c` and the field values seen by `awk`); the Base64 result is captured first and only printed on success, so no partial Base64 output is emitted on error.

| Function | Description |
| :--- | :--- |
| `encoding_base64_encode <str>` | Prints `$1` encoded in standard Base64 as a single line. Extra arguments are ignored. Returns 0 on success; 1 if encoding fails, including `od` or `wc` unavailable or producing inconsistent output (no partial Base64 output is emitted on error), or a write error while printing the result; 2 if no argument is passed. |
| `encoding_base64_decode <str>` | Decodes strict standard Base64 (RFC 4648) from `$1` and writes decoded bytes directly to stdout. The empty string is valid and produces no output. Extra arguments are ignored. Returns 1 if the input is invalid, decoding fails, or a write error occurs while writing the decoded bytes; 2 if no argument is passed. |

`encoding_base64_decode` accepts only the standard alphabet (`A-Z a-z 0-9 + /`), correct `=` padding, and a length multiple of 4. It rejects whitespace, line breaks, base64url (`-`/`_`), missing padding, and malformed padding. When POSHLI's validation rejects the input, no output is produced.

> Base64 is an encoding, not an encryption: it provides no confidentiality.
>
> Capturing output with `$(...)` is not suitable for binary/NUL data and removes trailing newlines. Redirect decoded binary output to a file instead.
>
> The decoded bytes are written with `printf` using the escape text as the **format operand** (three-digit octal escapes, with `%` doubled). This is deliberate: the `%b` conversion of the `printf` implementation shared by FreeBSD and macOS renders its argument with `%s` and stops at the first NUL byte, so NUL could not be written through `%b`. The format-operand path writes the converted bytes with a length-aware `fwrite`, so `encoding_base64_decode` writes all 256 byte values, NUL included, on every shell whose `printf` supports the format operand escapes (verified across the supported shells and with FreeBSD's own `printf` implementation).
>
> **Performance and memory measurements (measured, indicative)**: the values below are measurements from Ubuntu 24.04.5, Linux x86_64, 12 logical CPUs (12th Gen Intel Core i5-12450H), 15 GiB RAM, dash 0.5.12-6ubuntu5, GNU awk 5.2.1 and mawk 1.3.4. Each cell is the median of five measured runs in each of two sessions; one warm-up run is discarded. The two sessions are kept separate because they show run-to-run variation; the range column covers all ten measured values. Time includes loading the pre-generated input file into the shell variable; it excludes generating the file. Output is written to `/dev/null`. On Linux, GNU time's `%M` is the peak RSS of the largest single process in the measured command's process tree (the command and its waited-for descendants); each process's maximum is considered separately, so it is neither a sum nor the peak of the tree's aggregate RSS, and it is not a per-function allocation. In these runs the largest process may be the shell holding the input or the `awk` stage. A calibration of that interpretation is stored with the raw results.
>
> **Encode** uses N bytes of input; **decode** reports N bytes of decoded output, so its Base64 input is 4/3 × N bytes. Both 1 MB and 5 MB were measured explicitly; larger sizes are not measured and are not estimated here.
>
> | Operation | Size | awk | Session 1 median (s) | Session 2 median (s) | Range, both sessions (s) | Max single-process RSS (MiB) |
> | :--- | ---: | :--- | ---: | ---: | :--- | ---: |
> | encode | 1 MB | GNU awk 5.2.1 | 0.92 | 0.89 | 0.84–1.01 | 9.9 |
> | encode | 5 MB | GNU awk 5.2.1 | 4.93 | 4.46 | 4.33–5.35 | 41.3 |
> | encode | 1 MB | mawk 1.3.4 | 0.73 | 0.62 | 0.58–0.95 | 9.8 |
> | encode | 5 MB | mawk 1.3.4 | 3.93 | 3.25 | 2.95–4.18 | 41.4 |
> | decode | 1 MB | GNU awk 5.2.1 | 0.93 | 0.85 | 0.81–1.56 | 16.7 |
> | decode | 5 MB | GNU awk 5.2.1 | 4.95 | 4.99 | 4.31–5.45 | 76.3 |
> | decode | 1 MB | mawk 1.3.4 | 0.58 | 0.67 | 0.55–1.06 | 16.6 |
> | decode | 5 MB | mawk 1.3.4 | 2.90 | 3.07 | 2.76–3.39 | 76.4 |
>
> Session 2 followed session 1 immediately; the largest median difference is mawk encode 5 MB (3.93 s vs 3.25 s), consistent with the recorded load rather than a code change. The raw CSV files, the recorded environment and the GNU time RSS calibration are under `tools/bench/results/`. The measurement script is `tools/bench/encoding.sh`; it is a development tool, not a runtime or build dependency. These figures are **indicative measurements from one environment**, not performance guarantees and not maximum input limits.
>
> **Memory**: the encoder's `awk` stage streams the input and uses constant memory; the peak is a small multiple of the input size because the result is captured before printing to keep the "no partial Base64 output is emitted on error" guarantee. The decoder captures the escape text, which is the same kind of buffer. The previous buffered implementation's figures are historical and were not re-executed in this measurement campaign; they are not mixed into the table above.

---

### 5. Runtime Environment (`system.sh`)

The module provides the small set of preflight primitives an application needs before doing its work: effective privilege, command availability and a usable temporary directory. It is deliberately **not** a system-information module: it does not report the operating system, distribution, architecture, hardware, users, services or arbitrary environment variables.

| Function | Description |
| :--- | :--- |
| `system_is_root` | Returns 0 if the effective user ID is 0 (root), and 1 otherwise, including when `id` cannot be queried. It uses the POSIX utility `id -u`; it does not use `$EUID` or `whoami`. Silent predicate. |
| `system_has_command <name>` | Returns 0 if the command word is resolvable through the POSIX `command -v` interface, and 1 otherwise. A missing argument, an empty argument and an argument starting with `-` are false. It resolves external commands, builtins, functions and aliases, and never executes the command. The status of `command -v` is normalized to exactly 0 or 1 (a missing command may make `command -v` return 127). Reserved words such as `if` or `while` are not a supported use case. Silent predicate. |
| `system_tmpdir` | Prints a usable temporary directory path on one line. A non-empty `TMPDIR` is used only when it is an absolute path to a directory with write and search permissions; an empty or unset `TMPDIR` falls back to `/tmp`, which must also be usable. A non-empty but invalid `TMPDIR` is not silently replaced by `/tmp`. Paths containing LF or CR are rejected. Returns 0 on success; returns 1 with a diagnostic on stderr and no stdout when no usable directory exists. It does not create files or directories, does not install traps and does not clean up; those remain the caller's responsibility. |

*`system_is_root` and `system_has_command` are predicates and return exactly 0 or 1. `system_tmpdir` is operational and returns 0 or 1 (it has no mandatory argument, so it does not use status 2).*

> **`system_tmpdir` limitations**: the function selects and validates a base directory only. There is a TOCTOU window between validation and use, and a `TMPDIR` symlink to a directory is accepted. It does not create a private directory and does not prevent symlink races during later file creation; callers must use a secure creation mechanism. A future temporary-file or temporary-directory creation function would require an explicit `mktemp` dependency decision and is deliberately not provided. On a write error the function returns 1, but because the path is written directly, partial stdout is possible; no atomic write is promised. The path is not canonicalized, and a relative `TMPDIR` is rejected as a security and predictability measure.
>
> **`system_is_root` limitation**: if `id` is missing or fails, the predicate returns 1 (not root). It cannot distinguish "not root" from "could not query the UID"; use `system_has_command id` when that distinction matters.

---

### 6. Time (`time.sh`)

The module provides deterministic proleptic Gregorian calendar arithmetic. It never reads the clock, never calls `date`, and has no time-zone, DST or locale behavior. The civil date range is `0001-01-01..9999-12-31`; the absolute representation is the number of days from `1970-01-01`.

| Function | Description |
| :--- | :--- |
| `time_civil_to_day <year> <month> <day>` | Prints the number of days from `1970-01-01` to the date. The year is `1..9999`, the month `1..12`, and the day must be valid for that month (proleptic Gregorian leap rule). Returns 0 on success; returns 1 for an invalid date or a write failure; returns 2 if fewer than three arguments are passed. Invalid input produces no stdout. Leading zeros and a leading `+` are accepted; each argument is limited to 16 characters. |
| `time_day_to_civil <day>` | Prints the date as `YYYY-MM-DD`. The day must be in `-719162..2932896` (`0001-01-01..9999-12-31`). Returns 0 on success; returns 1 for an invalid or out-of-range day or a write failure; returns 2 if no argument is passed. Invalid input produces no stdout. |
| `time_weekday <day>` | Prints the ISO weekday (`1`=Monday … `7`=Sunday) for the absolute day, which must be in `-719162..2932896`. Days before the epoch are handled with a normalized remainder. Returns 0 on success; returns 1 for an invalid or out-of-range day or a write failure; returns 2 if no argument is passed. Invalid input produces no stdout. |
| `time_parse_hhmm <HH:MM>` | Parses exactly two digits, a colon and two digits (`00:00`..`23:59`) and prints the seconds since midnight, in `0..86340`. It rejects `24:00`, `23:60`, `1:00`, `01:0` and `01:00:00`. Returns 0 on success; returns 1 for a malformed time or a write failure; returns 2 if no argument is passed. Invalid input produces no stdout. |
| `time_format_duration <seconds>` | Prints `[-]HH:MM:SS`. Hours are not limited to 24 and have at least two digits; zero is `00:00:00`; a negative value has a single leading `-`. The input is limited to `-2147483647..2147483647` seconds (about 68 years) so the arithmetic is safe on a 32-bit shell. Returns 0 on success; returns 1 for an invalid or out-of-range number or a write failure; returns 2 if no argument is passed. Invalid input produces no stdout. |

> **Time module limits**: all inputs are limited to 16 characters, including an optional sign; longer inputs return `1` without output. `time_parse_hhmm` expresses hours and minutes only, so its maximum is `23:59` (`86340` seconds), not `86399`. The module does not handle leap seconds, time zones, DST, "now" or localized month and day names; those would require `date` or non-deterministic input and are out of scope.

---

## Unicode Support

POSHLI distinguishes three concepts that are often all called "length":

| String | Code points (`str_len`) | Bytes (`str_len_bytes`) | Grapheme clusters (not provided) |
| :--- | ---: | ---: | ---: |
| `hello` | 5 | 5 | 5 |
| `España` | 6 | 7 | 6 |
| `áéíóú` | 5 | 10 | 5 |
| `你好` | 2 | 6 | 2 |
| `😀` | 1 | 4 | 1 |
| `e` + U+0301 | 2 | 3 | 1 |
| `👨‍👩‍👧‍👦` | 7 | 25 | 1 |

### Length semantics

- `str_len` counts **Unicode code points** in valid UTF-8. It uses `od` and `awk` to count UTF-8 leading bytes and validate the sequence, so the result is consistent across `dash`, BusyBox `sh`, and `bash --posix`, and independent of the active locale.
- `str_len_bytes` counts **bytes** exactly and is always locale-independent. The `wc -c` output is normalized with `awk`, because some BSD and macOS `wc` implementations pad the count with leading blanks.
- Neither function counts **grapheme clusters** (visual characters). A combining mark or the components of a ZWJ emoji are counted separately. POSHLI does not normalize text, so `é` (U+00E9) and `e` + U+0301 are different code-point sequences even when they render identically.
- For invalid UTF-8, `str_len` prints nothing, writes a diagnostic to standard error, and returns `1`. Use `str_len_bytes` when the data is not known to be valid UTF-8.

The transformations that do not interpret text preserve their input bytes and do not reject invalid UTF-8: `str_trim`, `str_replace`, `str_remove_prefix`, `str_remove_suffix`, `str_repeat`, `str_join` and `str_quote`. UTF-8 validation is limited to `str_len`, `str_lower` and `str_upper`.

### Case mapping (`str_lower` / `str_upper`)

`str_lower`/`str_upper` apply Unicode case mapping with POSHLI's own generated data. The result cannot vary with the shell, the locale or the `awk` implementation: the conversion never uses the locale, never uses `tolower()`/`toupper()` from `awk`, and never depends on any Unicode capability of the platform; the `awk` code uses only POSIX `awk` features. Which `awk` implementations the test suite has actually been verified against is stated in [Testing](#testing).

The input is validated and decoded from UTF-8 exactly like `str_len`, converted per code point, and re-encoded to UTF-8. All intermediate processing happens over ASCII text and numbers (`od`, POSIX `awk`, `printf`); no tool ever interprets non-ASCII text. The mapping data (`src/case_data.sh`) is generated at development time by `tools/gen_case.py` from the Unicode Character Database (Unicode 15.0.0) and compiled into the `poshli.sh` bundle, so the runtime needs no external Unicode database and no Python. The Unicode data is used under the Unicode License Agreement - Data Files and Software (2016) (`Unicode-DFS-2016`).

What is mapped:

- The Unicode **simple case mappings**, plus the **unconditional one-to-many mappings**: `str_upper "ß"` prints `SS`, `str_lower "İ"` prints `i` + U+0307, `str_upper "ﬁ"` prints `FI`, and similar. These expansions can make the result longer than the input.
- ASCII, **Latin**, **Greek** and **Cyrillic** letters are guaranteed and covered by the test suite. Every other code point with a generated mapping (Armenian, Georgian, and so on) is converted with the same rule.
- Code points **without a mapping are preserved unchanged**: emoji (`😀`, `🎉`), CJK (`你好`), symbols (`€`), punctuation, combining marks and ASCII emoticonos (`;-)`) pass through, and the ASCII letters inside the text are mapped like any other ASCII letter.
- Case mapping preserves accents exactly as they are: `str_lower "ΕΛΛΑΔΑ"` prints `ελλαδα` (U+0391 maps to U+03B1). Mapping never adds or removes diacritics and POSHLI never normalizes text.

What is not applied (documented limitations):

- **Contextual rules**. `str_lower` always maps U+03A3 to U+03C3: the contextual final sigma is never selected (unlike, for example, Python's `str.lower()`, which applies it at string level). POSHLI does not guess word boundaries.
- **Language-specific tailoring**. No Turkish/Azerbaijani dotted and dotless `i`, no Lithuanian rules, no locale tailoring at all: `str_upper "i"` returns `I` in every locale.
- **Case folding**. This is case mapping, not full case folding, and there is no normalization or grapheme-aware processing.

Invalid UTF-8 is rejected exactly like `str_len`: `str_lower`/`str_upper` print nothing, write a diagnostic to standard error, and return `1`. If `od` cannot read the input bytes, they fail in the same closed way. For arbitrary binary data, use `str_len_bytes`; case conversion is not defined for binary data.

### Dependencies

These are the requirements of the Unicode helpers; see the [Dependency Policy](#dependency-policy) for the complete dependency picture of the library.

- **Required**: a POSIX shell and the standard POSIX utilities `od`, `awk` and `wc`. `od` and `wc` are part of the POSIX-specified utilities; `awk` is a virtual package provided by `mawk`, `gawk` or `original-awk`, and every standard Debian and Ubuntu installation provides one, so the Debian package does not declare a dependency on it.
- **Unicode case mapping**: the data is generated into `src/case_data.sh` at development time by `tools/gen_case.py` (Python 3, development only) and ships inside `poshli.sh`. The runtime does not need Python, an external Unicode database, or a Unicode-aware `awk`.
- The case-mapping data embedded in `src/case_data.sh` and in the bundle is derived from the Unicode Character Database, Unicode 15.0.0, and is used under the Unicode License Agreement - Data Files and Software (2016) (`Unicode-DFS-2016`).
- No Python, Perl or Node.js dependency is introduced **at runtime**.

---

## Practical Example

```sh
#!/bin/sh
set -e

. "$HOME/.local/lib/poshli/poshli.sh"

PORT="$1"
CONFIG_FILE="$2"

# Parameter validation
if ! num_is_integer "$PORT"; then
	printf 'Error: PORT must be an integer.\n' >&2
	exit 1
fi

if ! fs_is_file "$CONFIG_FILE" || fs_is_empty_file "$CONFIG_FILE"; then
	printf 'Error: Configuration file does not exist or is empty.\n' >&2
	exit 1
fi

# String processing
RAW_LINE="   host = localhost:8080   "
CLEAN_LINE=$(str_trim "$RAW_LINE")

if str_starts_with "$CLEAN_LINE" "host"; then
	HOST=$(str_lower "$CLEAN_LINE")
	printf 'Configuration detected: %s\n' "$HOST"
fi
```

---

## Testing

POSHLI includes a self-contained automated test suite that runs under standard POSIX shells and uses only standard utilities. The number of tests adapts to the environment: locale-dependent tests run only when a UTF-8 locale is available, and permission-sensitive tests are skipped when the suite runs as root. The reported total is therefore environment-dependent; the current suite contains **1007 tests**. The case-mapping tests are environment-independent, because `str_lower`/`str_upper` never consult the locale or any Unicode behavior of the `awk` implementation and the expectations are fixed vectors:

```sh
# Run test suite against modular sources (src/):
make test

# Run test suite directly against the single-file bundle (poshli.sh):
make test-bundle

# Verify the committed bundle is synchronized with src/:
make check-bundle

# Check that README documents every public function and the version metadata:
make api-inventory

# Run checkbashisms and accept only the documented false positives:
make check-bashisms
```

> **Current validation (2026-12-09, 0.10.0 development, after `time.sh`):** the suite contains **1295 tests** (392 `num`, 162 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 207 `time`, 30 guards). The local matrix is **20 executions**: `dash`, `/bin/sh` and `bash --posix`, each with GNU awk, `mawk` and BusyBox `awk`, over sources and bundle (**18 executions, 1295/1295, no skips**), plus BusyBox 1.36.1 `sh` with its own `awk` over sources and bundle (**2 executions, 1278/1278, five documented `[SKIP]` per execution**: the `system_is_root` UID branches, the `fs_is_world_writable` `ls` branch, and the `fs_is_owned_by_current_user` `id`/`ls` and `fs_mode_allows` `ls` branches; 17 skipped assertions are not counted, because this BusyBox build resolves `id` and `ls` as applets and ignores the PATH shims). `make api-inventory` reports 48 public functions and 8 modules; `make check-bashisms`, `tools/ci/shellcheck.sh` and `make check-bundle` pass. CI evidence for this suite size is pending the next push.
>
> **Published validation (2026-12-09, 0.9.0):** the suite contained **1085 tests** (392 `num`, 162 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 27 guards). The local matrix is **20 executions**: `dash`, `/bin/sh` and `bash --posix`, each with GNU awk, `mawk` and BusyBox `awk`, over sources and bundle (**18 executions, 1085/1085, no skips**), plus BusyBox 1.36.1 `sh` with its own `awk` over sources and bundle (**2 executions, 1068/1068, five documented `[SKIP]` per execution**: the `system_is_root` UID branches, the `fs_is_world_writable` `ls` branch, and the `fs_is_owned_by_current_user` `id`/`ls` and `fs_mode_allows` `ls` branches; 17 skipped assertions are not counted, because this BusyBox build resolves `id` and `ls` as applets and ignores the PATH shims). `make api-inventory` reports 43 public functions and 7 modules; `make check-bashisms`, `tools/ci/shellcheck.sh` and `make check-bundle` pass. CI on `c82beec`: `tests` run **48236758568** green (11/11 jobs) and `portability` run **48236758761** green (5/5 jobs). macOS 15 Intel and macOS 26 arm64 passed **1083/1083** with one `[SKIP]` (`fs_mode_allows` setgid x, because `chmod` cannot set setgid on the runner filesystem); FreeBSD 15.1, OpenBSD 8.0 and NetBSD 11.1 `/bin/sh` passed **1075/1075** with six `[SKIP]` each (five root skips plus the setgid case), and OpenBSD `bash --posix` passed **1051/1051** with 30 `[SKIP]` (29 write-failure probe skips plus the setgid case). Release `0.9.0` is published on tag `v0.9.0` (annotated object `c6034323adbdb04e8d1b45e387a951b326738aa6`) pointing to `d3c0d44`; the downloaded `poshli_0.9.0-1_all.deb` matches its SHA-256 and its packaged bundle is byte-identical to `poshli.sh`, and the source `.dsc` and tarballs are attached with verified checksums.
>
> **Historical validation (2026-12-09, 0.8.0 development):** the suite contained **1022 tests** (392 `num`, 99 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 27 guards). The full suite passed with no failures in **20 executions** on Ubuntu 24.04.5: `dash` 0.5.12, `/bin/sh` (dash) and `bash` 5.2.21 `--posix`, each with GNU awk 5.2.1, `mawk` 1.3.4 and BusyBox `awk`, over sources and bundle (**18 executions, 1022/1022, no skips**), plus BusyBox 1.36.1 `sh` with its own `awk` over sources and bundle (**2 executions, 1012/1012, two documented `[SKIP]` per execution**: the forced UID branches of `system_is_root` and the `ls`-failure branches of `fs_is_world_writable`, because this BusyBox build resolves `id` and `ls` as applets and ignores the PATH shims; the ten skipped assertions are not counted). `make api-inventory` reports 41 public functions and 7 modules; `make check-bashisms`, `tools/ci/shellcheck.sh` and `make check-bundle` pass. CI on `b81589d`: `tests` run **48223045697** green (11/11 jobs) and `portability` run **48223045844** green (5/5 jobs). macOS 15 Intel and macOS 26 arm64 passed **1022/1022** with no skips; FreeBSD 15.1, OpenBSD 8.0 and NetBSD 11.1 passed **1014/1014** as root with 5 documented skips (and OpenBSD `bash --posix` **990/990** with the 29 documented write-failure skip assertions). `ksh93`, `mksh` and BWK `original-awk` were not installed locally at this suite size; the CI `ksh-mksh` jobs cover them. These are local measurements plus CI evidence, not a certification of every platform. Release `0.8.0` is published on tag `v0.8.0` (annotated object `b27716c1f5a5b2ba7b5078d4a49453487fa31daa`) pointing to `1dc984f`; the downloaded `poshli_0.8.0-1_all.deb` matches its SHA-256 and its packaged bundle is byte-identical to `poshli.sh`. The source `.dsc` and its two tarballs are attached and their checksums verify; `SHA256SUMS` covers all four release files.
>
> **0.8.0 development scope:** adds `num_scale_decimal`, `num_in_range`, `num_clamp`, `num_muldiv` and `fs_is_world_writable`. `fs_is_world_writable` is the only new external-tool use (`ls`, POSIX); it reads only the mode field of one `ls -ldL` line and never the file contents. `num_scale_decimal` and `num_muldiv` do not amplify a small input without bound; see the numeric-limits note in [Numbers and Types](#1-numbers-and-types-numsh). The independent review found a MAJOR quadratic zero-prefix canonicalization in some shells; it is fixed by canonicalizing `num_clamp` in `awk` and by bounding `num_scale_decimal`'s input lengths (4096/64) with an all-zero fast path.
>
> **Historical validation (2026-12-07, 0.7.0 release):** the suite contained **831 tests** (226 `num`, 74 `fs`, 50 `system`, 303 `str`, 151 `encoding`, 27 guards). The full suite passed with no failures in **20 executions** on Ubuntu 24.04.5: `dash` 0.5.12, `/bin/sh` (dash) and `bash` 5.2.21 `--posix`, each with GNU awk 5.2.1, `mawk` 1.3.4 and BusyBox `awk`, over sources and bundle (**18 executions, 831/831, no skips**), plus BusyBox 1.36.1 `sh` with its own `awk` over sources and bundle (**2 executions, 823/823, one documented `[SKIP]` per execution**: the forced UID branches of `system_is_root`, because this BusyBox build resolves `id` as an applet and ignores the PATH shim; the eight skipped assertions are not counted). Without a UTF-8 locale (`LC_ALL=C LANG=C`), sources passed **831/831**. A simulated-`root` run (an `id -u` shim, not a real root session) produced **825/825 with 4 documented skips** (the two `fs` permission checks plus the two `system_tmpdir` permission checks; the skipped assertions are not counted). The harness self-check with `POSHLI_TEST_PRINTF_WERR=0` records **21 skips** and **810/831**; with `=1` it runs **831/831**. `make api-inventory` reports 36 public functions and 7 modules; `make check-bashisms`, `tools/ci/shellcheck.sh` and `make check-bundle` pass. `ksh93`, `mksh` and BWK `original-awk` were not installed locally; CI covers `ksh93`/`mksh`. These are local measurements, not a certification of every platform. Release `0.7.0` CI on commit `4d7000c`: `tests` run **47731988627** green (11/11 jobs) and `portability` run **47731988686** green (5/5 jobs, 831/831 per configuration). The release asset was downloaded and verified byte for byte; Lintian is clean. Phase 6 CI on `afab95f`: `tests` run **46615708107** green (11/11 jobs) and `portability` run **46615708000** green (5/5 jobs). Final Phase 7 CI on `c160645`: `tests` run **46621607742** green (11/11 jobs) and `portability` run **46621607674** green (5/5 jobs).
>
> **`awk` implementation coverage (designed vs. verified)**: the library's `awk` code uses only POSIX `awk` features and never the locale, so its results are designed not to vary between conforming `awk` implementations. The matrix was re-executed **manually on 2026-11-21** in Ubuntu 24.04 with `dash` 0.5.12-6ubuntu5, `bash` 5.2.21-2ubuntu4 (`--posix`), GNU awk 5.2.1-2ubuntu0.1, `mawk` 1.3.4.20240123-1build1 and BusyBox 1.36.1-6ubuntu3.1. Every run executed the full suite (611 tests) with **611/611 passing and no skips**:
>
> - GNU awk 5.2.1: `dash` and `bash --posix` (sources and bundle).
> - `mawk` 1.3.4.20240123: `dash` and `bash --posix` (sources and bundle).
> - BusyBox `awk` 1.36.1: `dash` and `bash --posix` (sources and bundle).
> - BusyBox `sh` with BusyBox `awk`, `od` and `wc` (sources and bundle), plus the full-BusyBox configuration with `tr`, `cmp`, `head` and `id`.
> - `dash` with BusyBox `od` and `wc` (sources and bundle).
>
> This is **manual evidence from 2026-11-21**, and CI now also covers the `awk` dimension: an independent job runs the full suite under `dash` with GNU awk, `mawk` and BusyBox `awk` (sources and bundle), verifying the selected implementation before testing; a blocking ShellCheck job checks sources, tests and bundle against a checked-in baseline. The shell and `awk` dimensions are not always independently selectable: this BusyBox build uses its own `awk` applet from `busybox sh` regardless of `PATH`, so **BusyBox `sh` + GNU `awk` was not reproducible** and is not claimed; the verified BusyBox `sh` configuration is BusyBox `sh` + BusyBox `awk` + BusyBox `od`/`wc`. `mawk` was also used for some of the performance figures in [Encoding](#4-encoding-encodingsh).
>
> **Portability extension (2026-11-24):** after G1–G3 the suite contained **634 tests**. Local validation on Ubuntu 24.04.5 ran sources and bundle with:
>
> - **mksh 59c** (2024/02/01 +Debian) with GNU awk 5.2.1 and mawk 1.3.4: **634/634** each.
> - **BusyBox 1.35.0 static x86_64-linux-musl** (SHA-256 `6e123e7f3202a8c1e9b1f94d8941580a25135382b99e8d3e34fb858bba311348`), using its own `sh`, `awk`, `od` and `wc`: **634/634** each.
> - **ksh93u+m 1.0.8** (package `ksh` 20240113) with GNU awk and mawk: **634/634** each. ksh93 reports status `256` for a shell function used as the last command of a pipeline; the tests now use executable `awk`, `od` and `wc` shims under `tests/shims/` where `PATH` is honoured, with equivalent function shims for BusyBox applet resolution. Closed-stdout checks report through fd 3 so the test harness itself cannot hide the status. No library change was needed.
>
> The consolidated harness was re-verified on 2026-11-24: **26 executions, 634/634, no failures**.
>
> **G4 external validation (2026-11-24):** the prepared portability workflow was executed. After the fixes below, the suite contains **635 tests** and the local matrix was re-run on Ubuntu 24.04.5: **56 executions** (7 shells — `dash`, `/bin/sh`, `bash --posix` 5.2, bash 3.2.57, `ksh93u+m`, `mksh`, BusyBox `sh` — × 4 `awk` implementations — GNU awk, `mawk`, BWK `original-awk`, BusyBox `awk` — × sources and bundle): **635/635 each, no failures or skips**. Root simulation: 633/633 with the two documented permission skips; no UTF-8 locale: 628/628.
>
> The first external runs (`45387973712`, `45388035234`) exposed two platform-specific defects, both fixed:
>
> - **macOS `/bin/sh` (bash 3.2):** the shell buffers `printf` output, reports the write failure and then flushes the buffer into the next stdout redirection, so the closed-stdout write tests received the function output together with the status through the fd-3 capture. The tests now carry the observed status in the **subshell exit status**, which is immune to buffering. The original failures were triaged through GitHub test annotations (readable through the checks API, since job logs require authentication).
> - **FreeBSD `/bin/sh`:** its `printf %b` stops at the first NUL byte, so the three decoder comparisons that decode NUL failed; `encoding_base64_decode` now writes through the `printf` **format operand** (three-digit octal escapes, `%` doubled), which is NUL-safe on the FreeBSD/macOS `printf(1)` implementation. Separately, the no-argument write-failure paths returned the platform `printf` status (`2` on FreeBSD) instead of the documented `1`; they are normalized now.
>
> The final runs on commit `4cb9c14` are green: Linux CI **11/11 jobs** (`45401168785`, including the four `ksh93`/`mksh` × GNU awk/`mawk` jobs) and portability **3/3 jobs** (`45401168968`): **macOS 15** and **macOS 26** (arm64) pass sources and bundle with the system `/bin/sh` (bash 3.2) and `/bin/bash --posix` using BWK awk (635/635 per configuration, non-root, UTF-8 locale), and **FreeBSD 15.1** passes the same four configurations as root (633/633 per configuration, with the two documented permission skips). macOS is covered on arm64 only.
>
> **OpenBSD 8.0 and NetBSD 11.1 validation (2026-11-25):** both systems pass sources and bundle with `/bin/sh` and `bash --posix` on amd64, as root, with a UTF-8 locale and GNU Make 4.4.1:
>
> - **OpenBSD 8.0**: system `/bin/sh` (OpenBSD ksh; this build does not export `KSH_VERSION` to a non-interactive `sh -c`), BWK awk 20250116, GNU bash 5.3.20 `--posix`. `/bin/sh`: **633/633** per artifact (two permission skips). `bash --posix`: **620/620** per artifact (two permission skips plus the 13 write-failure tests recorded as documented `[SKIP]`, because this bash `printf` does not report a closed-stdout write error). Write-failure coverage on OpenBSD is therefore provided by the `/bin/sh` configuration.
> - **NetBSD 11.1**: system `/bin/sh` (NetBSD ash), BWK awk 20240728, GNU bash 5.3.20 `--posix`. `/bin/sh` and `bash --posix`: **633/633** per artifact, with the two documented permission skips. The write-failure probe reports errors in both shells.
> - `make check-bundle` passes on both systems. Final workflow run **`45515463251`** completed with **5/5 portability jobs green** (OpenBSD, NetBSD, FreeBSD 15.1, macOS 15 and macOS 26); the discovery run **`45514497915`** produced the same OpenBSD/NetBSD totals.
>
> Limits: OpenBSD and NetBSD are validated on **amd64 only**, with the releases pinned above and the VM running as root. The OpenBSD `bash --posix` configuration does not exercise the 13 closed-stdout write-failure tests; that dimension is covered by OpenBSD `/bin/sh`. The VM images are third-party `vmactions` images, not official distribution images.

---

## Contributing

Contributions are welcome! Please refer to the [Contributing Guidelines](.github/CONTRIBUTING.md) and review the [Code of Conduct](.github/CODE_OF_CONDUCT.md).

---

## License

SPDX-License-Identifier: `LGPL-3.0-only`

POSHLI is free software; you can redistribute it and/or modify it under the terms of the GNU Lesser General Public License as published by the Free Software Foundation, version **3 of the License only**. See [LICENSE](LICENSE) for the full license text.

### Unicode Character Database

The case-mapping data embedded in `src/case_data.sh` and in the generated `poshli.sh` bundle is derived from the Unicode Character Database, Unicode 15.0.0. It is distributed under `Unicode-DFS-2016` (Unicode License Agreement - Data Files and Software, 2016). Unicode 15.0.0 was published on 2022-09-13, when that was the license in force; the later Unicode License v3 (2023) is not retroactive and does not replace it for these data.

The full copyright and permission notice is reproduced below:

```text
UNICODE, INC. LICENSE AGREEMENT - DATA FILES AND SOFTWARE

See Terms of Use <https://www.unicode.org/copyright.html>
for definitions of Unicode Inc.’s Data Files and Software.

NOTICE TO USER: Carefully read the following legal agreement.
BY DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING UNICODE INC.'S
DATA FILES ("DATA FILES"), AND/OR SOFTWARE ("SOFTWARE"),
YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT.
IF YOU DO NOT AGREE, DO NOT DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE
THE DATA FILES OR SOFTWARE.

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2022 Unicode, Inc. All rights reserved.
Distributed under the Terms of Use in https://www.unicode.org/copyright.html.

Permission is hereby granted, free of charge, to any person obtaining
a copy of the Unicode data files and any associated documentation
(the "Data Files") or Unicode software and any associated documentation
(the "Software") to deal in the Data Files or Software
without restriction, including without limitation the rights to use,
copy, modify, merge, publish, distribute, and/or sell copies of
the Data Files or Software, and to permit persons to whom the Data Files
or Software are furnished to do so, provided that either
(a) this copyright and permission notice appear with all copies
of the Data Files or Software, or
(b) this copyright and permission notice appear in associated
Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF
ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT OF THIRD PARTY RIGHTS.
IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS
NOTICE BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL
DAMAGES, OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE,
DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR
PERFORMANCE OF THE DATA FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder
shall not be used in advertising or otherwise to promote the sale,
use or other dealings in these Data Files or Software without prior
written authorization of the copyright holder.
```

### Using POSHLI in other programs

POSHLI is a shell function library that a script loads with the POSIX dot (`.`) command, effectively combining the caller's script with the library at runtime. The GNU LGPL permits this kind of use in proprietary as well as free programs, provided you comply with the LGPL notice and source-provision requirements for the library itself.

The LGPL's terminology ("Application", "Combined Work", "linking") was written primarily for compiled and dynamically-linked libraries. Loading a shell library with `.` / `source` is not exactly dynamic linking in the technical sense, but it is the idiomatic way to combine a shell script with a reusable library. If you distribute a program that incorporates POSHLI in this way, the LGPL requires you to give recipients the means to replace POSHLI with a modified version and to provide them with POSHLI's source code and license text. How best to satisfy the "relink" requirement for a shell script is not addressed explicitly in the LGPL text; if you need certainty for a specific distribution model, consult a lawyer or `debian-legal@lists.debian.org`.

No additional restrictions are imposed on your own code beyond what the LGPL itself requires.
