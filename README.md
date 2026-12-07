# POSHLI

**POSHLI** (*POSIX Shell Library*) is a lightweight, general-purpose shell library built around portable POSIX shell syntax and widely available standard utilities. It provides reusable, ergonomic functions for automation, text processing, validation, and everyday scripting on Linux, macOS, BSD, WSL, Cygwin, and other POSIX-compatible Unix-like environments.

---

## Features

- **Portable POSIX shell**: Designed and tested against standard `/bin/sh` interpreters, including `dash` (Debian/Ubuntu default `/bin/sh`), `busybox sh`, and `bash --posix`, without relying on shell-specific extensions.
- **General purpose and portable**: Linux is the primary continuous-integration platform. macOS, BSD, WSL, and Cygwin are supported targets where the required standard utilities behave portably; they are not all continuously tested, so platform-specific behavior may vary.
- **Module-namespaced API**: Every public function carries its module prefix (`num_is_integer`, `str_trim`, `fs_is_file`, `encoding_base64_encode`), so names are predictable and collisions with user code are unlikely. See [Naming Policy](#naming-policy).
- **Self-contained core bundle**: Distributed as a single file (`poshli.sh`) ready for direct inclusion or project vendoring. An optional terminal-information bundle (`poshli-term.sh`) is distributed separately and is never loaded by the core.
- **Predictable return codes**: Boolean predicates return `0` (true) or `1` (false), and never return `2`; an absent, empty, or invalid input is treated as false when the predicate can answer the question. Operational functions return `1` when the input is invalid or the operation cannot be performed correctly, and may return `2` for invalid usage, such as a missing mandatory argument.
- **Unicode-aware helpers**: `str_len` counts Unicode code points in valid UTF-8 independently of the locale and rejects invalid UTF-8. `str_lower`/`str_upper` apply Unicode case mapping (Latin, Greek and Cyrillic guaranteed) with data generated into the library itself, so the result is identical in every locale and shell and cannot vary between conforming `awk` implementations (see [Testing](#testing) for the `awk` implementations actually verified); valid code points without a mapping (emoji, CJK, symbols) are preserved unchanged and invalid UTF-8 is rejected with status `1`.
- **Runtime preflight**: `system_is_root`, `system_has_command` and `system_tmpdir` cover effective privilege, command availability and a validated temporary-directory base. They do not report system information, manage services or create temporary files.
- **Minimal dependencies (POSIX-first)**: Built around the POSIX shell and standard POSIX utilities (`od`, `awk`, `wc`, `id`) following the [Dependency Policy](#dependency-policy). No non-POSIX tool is needed at runtime: Base64 encoding and decoding are implemented with `od`, `wc`, `awk` and the shell `printf`, without the external `base64` command. Case mapping works over numeric code points with data generated at development time (Python is a development-only tool): the runtime needs no Unicode database, no extra tool, and no Unicode-aware `awk`.

---

## Installation

### User Installation (Default, no `sudo` required)

By default, POSHLI installs the core bundle and the optional terminal bundle to `~/.local/lib/poshli/`:

```sh
git clone https://github.com/gonzalofdz/poshli.git
cd poshli
make install
```

Use `make install-core` to install only the core `poshli.sh`.

### Global System Installation (Optional)

To install system-wide under `/usr/local/lib/poshli/`:

```sh
sudo make install PREFIX=/usr/local
```

### Debian Package (Optional)

The repository also provides a Debian binary package. It is not part of the Debian archive; install the local file explicitly:

```sh
sudo apt install ./poshli_0.6.0-1_all.deb
# or:
sudo dpkg -i poshli_0.6.0-1_all.deb
```

The package installs the core bundle at `/usr/share/poshli/poshli.sh` and the optional terminal bundle at `/usr/share/poshli/poshli-term.sh`.

### Uninstallation

To remove POSHLI from your system:

```sh
# For user installation:
make uninstall

# For global installation:
sudo make uninstall PREFIX=/usr/local
```

### Vendoring Mode (No installation)

You can also copy the generated `poshli.sh` file directly into your own repository. If you use the optional terminal module, copy `poshli-term.sh` next to it:

```sh
cp poshli.sh /path/to/your/project/lib/poshli.sh
cp poshli-term.sh /path/to/your/project/lib/poshli-term.sh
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

# Optional terminal information module (separate bundle, not part of poshli.sh):
# . "$HOME/.local/lib/poshli/poshli-term.sh"
```

> **Optional module**: `poshli-term.sh` is not loaded by `poshli.sh` and is not required by the core. Load it explicitly only when you need terminal information. It does not emit colours, cursor movement, spinners or progress output.

> **Note on Namespaces**: POSHLI exports namespaced functions (`str_trim`, `fs_is_file`, `encoding_base64_encode`, ...) into the shell's global function table for maximum ease of use. The module prefixes keep collisions unlikely, but ensure your scripts do not define conflicting function names.

> **Modular sources**: The `src/` directory contains the individual modules (`core.sh`, `num.sh`, `fs.sh`, `system.sh`, `term.sh`, `case_data.sh`, `str.sh`, `encoding.sh`). Each module is self-contained and can be sourced on its own during development (`str.sh` needs `src/case_data.sh` for `str_lower`/`str_upper`), but the supported distribution format is the generated `poshli.sh` bundle. `src/term.sh` is distributed separately as the optional `poshli-term.sh`.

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

The current version is exposed as `POSHLI_VERSION` (see [Library Metadata](#library-metadata-coresh)) and is currently `0.6.0`.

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

Used for new functionality, new public functions, new compatible modules, and extended capabilities that keep the existing API intact. For example, adding `num_clamp`, `str_repeat`, `str_width` or `term.sh` while preserving existing names and behavior.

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

The repository includes a `debian/` directory with packaging files for the `poshli` package. Revision `0.6.0-1` was built and validated locally on 2026-12-01 against the tagged tree with `dpkg-buildpackage`, `dpkg-checkbuilddeps` and `lintian`, and published on the GitHub Release [`v0.6.0`](https://github.com/gonzalofdz/poshli/releases/tag/v0.6.0) as `poshli_0.6.0-1_all.deb` (SHA-256 `11bbd81809d43f9b1d04df7912e9d601bcbe133fe4b8445b11bb26827de307d6`). The earlier published GitHub Release `v0.5.0` carries the `0.5.0-1` binary. The package version separates the upstream version from the Debian revision:

```text
0.6.0-1
```

- `0.6.0` — upstream Poshli version (`POSHLI_VERSION`).
- `-1` — first Debian packaging revision of this upstream version; it declares `awk` in `Build-Depends` and a real `awk` provider in `Depends`.

The published `0.6.0-1` package installs `/usr/share/poshli/poshli.sh`. The working-tree packaging for the next release also installs `/usr/share/poshli/poshli-term.sh` for the optional terminal module. The package has **not** been uploaded to the Debian archive; it is distributed as a local/GitHub artifact.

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

- **Required at runtime**: a POSIX shell and the POSIX utilities `od`, `awk`, `wc` and `id` (the test suite additionally uses `tr` and other standard tools). `id` is used only by `system_is_root`; the rest of the core library does not invoke it. The optional terminal module additionally uses the POSIX utility `tty`; it does not use `tput`, `stty` or terminfo. `od`, `wc`, `id` and `tty` come from `coreutils` on Linux (Essential); `awk` is a virtual package provided by `mawk`, `gawk` or `original-awk`. The Debian package declares `Build-Depends: awk` and `Depends: mawk | gawk | original-awk`, so a provider is declared explicitly rather than assumed. No Python, Perl or Node.js dependency is introduced at runtime.
- **Non-POSIX exceptions (level 4)**: none at runtime. `encoding_base64_encode`/`encoding_base64_decode` are implemented with `od`, `wc`, `awk` and the shell `printf`; the external `base64` command (not specified by POSIX) is not used; see [Encoding](#4-encoding-encodingsh). The optional terminal module does not use `tput`, `stty`, `infocmp`, terminfo or any other non-POSIX terminal interface.
- **Development only**: Python 3 generates the case-mapping data (`tools/gen_case.py`); it is never a runtime dependency. The generated data is derived from the Unicode Character Database, Unicode 15.0.0, under the Unicode License Agreement - Data Files and Software (2016) (`Unicode-DFS-2016`).

### Per-function dependency classification

Every public function is classified with the [dependency levels](#dependency-levels) above. Shell builtins and shell constructs (`test`/`[`, `printf`, `case`, parameter expansion, `unset`) count as **level 1** (POSIX shell / core); every POSIX utility executed as an external process counts as **level 2**. All runtime dependencies are level 1 or 2: there are **no level 3 optional improvements and no level 4 exceptions at runtime**. Which `awk` implementations the code has actually been verified against is stated in [Testing](#testing); unlisted implementations are covered by design only.

| Function | Level | External dependencies | Notes |
| :--- | :--- | :--- | :--- |
| `POSHLI_VERSION` | 1 | none | Constant variable. |
| `num_is_integer`, `num_is_natural`, `num_is_number`, `num_is_hex`, `num_is_bin`, `num_is_octal`, `num_is_bool` | 1 | none | Pure POSIX shell (`case`, `test`). |
| `num_to_decimal <val>` | 2 | `awk` | Converts decimal, hexadecimal, binary and octal input to a canonical decimal integer. Indirect: the `num_is_*` validators (level 1). |
| `num_randomize <limit>` | 2 | `awk` (`srand`, `rand`, `int`) | Randomness comes from the `awk` implementation's PRNG (see the note below). Indirect: `num_is_natural` (level 1). |
| `fs_is_file`, `fs_is_dir`, `fs_is_readable`, `fs_is_writable`, `fs_is_exec`, `fs_is_empty_file` | 1 | none | Pure POSIX shell (`test`). |
| `fs_is_plain_text` | 2 | `od`, `awk` | Also `test` (level 1). Documented byte heuristic; see [Filesystem](#2-filesystem-fssh). |
| `system_is_root` | 2 | `id` | Uses `id -u` (level 2); fails closed when `id` cannot be queried. It does not use `$EUID` or `whoami`. |
| `system_has_command` | 1 | none | Shell builtin `command -v`; resolves external commands, builtins, functions and aliases, without executing them. |
| `system_tmpdir` | 1 | none | `test` (level 1). Validates `TMPDIR` or `/tmp`; it does not create files or directories. |
| `term_is_tty [fd]` | 1 | none | Shell `test -t`; accepts fd 0-9, default 1. Optional module only. |
| `term_type` | 1 | none | Reads `TERM`; rejects empty values and C0/DEL controls. Optional module only. |
| `term_ttyname` | 2 | `tty` | Uses the POSIX utility `tty` over stdin; the name is opaque. Optional module only. |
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
| `POSHLI_VERSION` | Constant string exposed by the loaded library containing the current POSHLI release version (e.g. `'0.6.0'`). |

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

*The numeric predicates return `1` when the argument is missing or invalid. `num_to_decimal` and `num_randomize` return `2` when no argument is passed. The randomness of `num_randomize` comes from the `awk` pseudo-random generator (not cryptographic; see the note in [Dependency Policy](#dependency-policy)).*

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

*The six file-system predicates (`fs_is_file`, `fs_is_dir`, `fs_is_readable`, `fs_is_writable`, `fs_is_exec` and `fs_is_empty_file`) return `1` when the path argument is missing. `fs_is_plain_text` is an operational function, not a predicate: it returns `2` when its mandatory path argument is missing, and `1` when the content is not plain text or the file cannot be evaluated.*

> **`fs_is_plain_text` contract**: the file must be regular and readable. At most the first **4096 bytes** are inspected, and they must form a valid UTF-8 sequence (validated explicitly over bytes; overlong forms, surrogates and code points above `U+10FFFF` are rejected) with no NUL bytes and no control characters other than TAB (`0x09`), LF (`0x0A`) and CR (`0x0D`). The only control characters accepted are those three: DEL (`0x7F`) and the C1 controls (`U+0080`–`U+009F`) are rejected as well. An empty file is plain text. The result is deterministic and independent of the locale and of the installed tools: it is a documented byte heuristic implemented with the POSIX utilities `od` and `awk`; `file(1)` is **not** used. Content that is not plain text returns `1` silently; failures to read or validate the content also return `1`, but print a diagnostic on stderr and never write to stdout. Tool failures are therefore distinguishable from a negative result without changing the return-code contract.
>
> **Known limitation (intentional)**: only the first 4096 bytes are inspected. Binary content appearing after that limit can go unnoticed and the file is still classified as plain text. A UTF-8 character cut by the limit is assumed to continue beyond it. Reading whole files just to close this gap is deliberately avoided.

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

### 6. Terminal Information (`term.sh`, optional bundle)

The terminal module is **optional and separate** from the core bundle. `poshli.sh` does not load it, and the core does not depend on it. Load `poshli-term.sh` explicitly when you need to inspect the terminal. The module only captures information: it does not emit colours, escape sequences, cursor movement, spinners or progress output, and it does not modify traps, shell options, file descriptors or terminal settings.

| Function | Description |
| :--- | :--- |
| `term_is_tty [fd]` | Returns 0 if the file descriptor is associated with a terminal, and 1 otherwise. `fd` is optional and defaults to 1; only a single digit 0-9 is accepted. Silent predicate. |
| `term_type` | Prints the value of `TERM` followed by one newline. Returns 1 with no stdout when `TERM` is unset, empty, or contains a C0 control byte (including LF, CR, TAB and ESC) or DEL. The value is opaque and is not interpreted. |
| `term_ttyname` | Prints the name of the terminal associated with standard input, followed by one newline. Returns 1 with no stdout when stdin is not a terminal. If `tty` fails, returns an empty or multi-line result, or returns a name containing a control byte, it returns 1 with a diagnostic on stderr and no stdout. The name is opaque. |

*`term_is_tty` is a predicate and returns exactly 0 or 1. `term_type` and `term_ttyname` are informational getters and return 0 or 1; they have no mandatory argument, so they do not use status 2. Extra arguments are ignored.*

Load the optional bundle explicitly; it is not part of `poshli.sh`:

```sh
. "$HOME/.local/lib/poshli/poshli-term.sh"   # user installation
# . "/usr/local/lib/poshli/poshli-term.sh"   # system installation
# . "/usr/share/poshli/poshli-term.sh"       # Debian package
```

Typical use:

```sh
if term_is_tty 1; then
	printf 'stdout is a terminal\n'
else
	printf 'stdout is redirected\n'
fi

term=$(term_type) || term=unknown
printf 'TERM=%s\n' "$term"

name=$(term_ttyname) || name=not-a-terminal
printf 'stdin terminal: %s\n' "$name"
```

Return-code details:

- **`term_is_tty`** returns `0` only when the descriptor is open and associated with a terminal. A missing, empty, non-numeric or multi-digit argument returns `1`; a closed descriptor also returns `1`. The predicate writes nothing to stdout or stderr.
- **`term_type`** returns `0` and prints `TERM` verbatim when it is non-empty and contains no C0 control bytes or DEL. It returns `1` with no stdout when `TERM` is unset, empty or rejected. A write failure returns `1` with a diagnostic on stderr.
- **`term_ttyname`** returns `0` and prints the opaque terminal name when stdin is a terminal and `tty(1)` succeeds. It returns `1` with no stdout when stdin is not a terminal, when `tty` fails, when the result is empty or multi-line, when the result contains a control byte, or when the result cannot be written. Tool and write failures are diagnosed on stderr; the "not a terminal" case is silent.

> **Terminal limits**: the module does not measure the real terminal width or height; POSIX offers no shell-level API for that. `COLUMNS` and `LINES` are preferences, not measurements, and are deliberately not exposed as functions. The module does not query colours, capabilities, cursor position, terminal speed or terminfo, and it does not use `tput`, `stty` or `infocmp`. `term_ttyname` queries stdin only: capturing the name of stdout or stderr inside `$(...)` is not portable because command substitution replaces stdout with a pipe.
>
> **No global effects**: the functions do not install traps, change shell options, modify `IFS`, `umask`, `PWD`, `TERM`, `COLUMNS` or `LINES`, close or renumber file descriptors, or change terminal settings. Internal temporaries are unset on success and failure.
>
> **Control characters**: `term_type` and `term_ttyname` reject C0 controls (`0x01`-`0x1F`) and DEL (`0x7F`). This prevents a value that a caller later prints from injecting escape sequences or changing the terminal state.
>
> **Portability**: `test -t` and `tty(1)` are POSIX. The module does not depend on `tput`, `stty` or terminfo, so differences in terminal databases cannot change its behaviour. The terminal name is opaque and may differ between Linux, BSD, macOS and Cygwin; callers must not assume a particular path format. The optional bundle is covered by `tests/test_term.sh` and by the separate `term-spike` workflow.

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

POSHLI includes a self-contained automated test suite that runs under standard POSIX shells and uses only standard utilities. The number of tests adapts to the environment: locale-dependent tests run only when a UTF-8 locale is available, and permission-sensitive tests are skipped when the suite runs as root. The reported total is therefore environment-dependent; the current suite contains 905 tests. The case-mapping tests are environment-independent, because `str_lower`/`str_upper` never consult the locale or any Unicode behavior of the `awk` implementation and the expectations are fixed vectors:

```sh
# Run test suite against modular sources (src/):
make test

# Run test suite directly against the generated bundles:
make test-bundle

# Verify the committed bundles are synchronized with their sources:
make check-bundle
make check-bundle-term

# Check that README documents every public function and the version metadata:
make api-inventory

# Run checkbashisms and accept only the documented false positives:
make check-bashisms
```

> **Current validation (2026-12-07, 0.6.0 working tree):** the suite contains **905 tests** (226 `num`, 74 `fs`, 50 `system`, 69 `term`, 303 `str`, 151 `encoding`, 32 guards). The full suite passed with no failures in **20 executions** on Ubuntu 24.04.5: `dash` 0.5.12, `/bin/sh` (dash) and `bash` 5.2.21 `--posix`, each with GNU awk 5.2.1, `mawk` 1.3.4 and BusyBox `awk`, over sources and bundle (**18 executions, 905/905, no skips**), plus BusyBox 1.36.1 `sh` with its own `awk` over sources and bundle (**2 executions, 897/897, one documented `[SKIP]` per execution**: the forced UID branches of `system_is_root`, because this BusyBox build resolves `id` as an applet and ignores the PATH shim; the eight skipped assertions are not counted). Without a UTF-8 locale (`LC_ALL=C LANG=C`), sources and bundle passed **905/905**. `make api-inventory` reports 39 public functions and 8 modules; `make check-bashisms`, `tools/ci/shellcheck.sh`, `make check-bundle` and `make check-bundle-term` pass. The optional terminal module is exercised by `tests/test_term.sh`, including pty success and failure paths when `script(1)` is available. `ksh93`, `mksh` and BWK `original-awk` were not installed locally; CI covers `ksh93`/`mksh`. These are local measurements, not a certification of every platform. CI on commit `4711d84`: `tests` run **47726559600** green (11/11 jobs), `portability` run **47726559506** green (5/5 jobs, **905/905** per configuration), and the new `term-spike` run **47726559655** green (7/7 jobs). The term-spike totals are Linux **648/648** in each locale, Cygwin **432/432**, macOS **324/324** on each architecture, FreeBSD **216/216**, and OpenBSD/NetBSD **152/152 with 2 documented pty skips each** because their `script(1)` does not provide a reliable command-output capture for those contexts. Phase 6 CI on `afab95f`: `tests` run **46615708107** green (11/11 jobs) and `portability` run **46615708000** green (5/5 jobs). Final Phase 7 CI on `c160645`: `tests` run **46621607742** green (11/11 jobs) and `portability` run **46621607674** green (5/5 jobs).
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
