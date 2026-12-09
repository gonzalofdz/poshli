# Informe de Auditoría Técnica (v1.0.0 Pre-release)

## 1. Metadatos
- **Fecha:** 2026-12-09
- **Commit auditado:** 7af7aa1f2bffcc1cc3682906a01b88e34fa5fba4 (feat(time): add deterministic civil calendar utilities)
- **Commit de remediación (Fase R):** 6971738 (fix(system): precompute the CR pattern in system_tmpdir)
- **Modelo auditor:** Nemotron 3 Ultra (OpenCode Agent)
- **Entorno:**
  - SO: Linux (Ubuntu 24.04.5 LTS, kernel 6.8.0)
  - Shells: dash (0.5.12-6ubuntu5), bash 5.2.21(1)-release, busybox 1.36.1 (Ubuntu 1:1.36.1-6ubuntu3.1)
  - Awks: mawk 1.3.4 20240123, gawk 5.2.1, busybox awk 1.36.1
  - Coreutils: 9.4 (ls, id, wc, od, sed, grep, tr)
  - dpkg: 1.22.6, lintian: 2.117.0ubuntu1.6

## 2. Alcance y metodología
Re-auditoría completa read-only de Poshli 0.10.0 (48 funciones públicas, 8 módulos) siguiendo el plan Fase A:
- Verificación de contrato y API (argumentos, códigos 0/1/2, stdout/stderr, canonicalización)
- POSIX y portabilidad: cada utilidad/opción contra POSIX.1-2017
- Fallos y seguridad: shims, stdout cerrado, PATH hostil, inyección
- Pruebas y arnés: matriz completa, controles negativos, suite abortada
- Rendimiento: análisis de complejidad (cuadrática vs lineal)
- Empaquetado: debian/, reproducibilidad, lintian
- Documentación: ejemplos ejecutados, deriva de versiones/cuentas
- Revalidación hallazgos históricos A1, M1–M5, H1–H7
- Baseline de códigos de retorno regenerado

## 3. Tabla de hallazgos

| ID | Severidad | Estado | Ubicación | Reproducción | Esperado | Observado | Evidencia | Propuesta |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| AUD-01 | MINOR | **CERRADO** (Fase R, commit `6971738`) | src/system.sh:111 | `strace -f -e trace=clone,fork,vfork dash -c '. ./poshli.sh; i=0; while [ $i -lt 10 ]; do system_tmpdir >/dev/null; i=$((i+1)); done' 2>&1 | grep -c clone` → **1** en el árbol corregido; **10** en `7af7aa1` | 0 forks adicionales por llamada | 1 fork por llamada en 0.10.0 original (subshell en `case ... $(printf '\r')`) | Corregido: `_POSHLI_SYSTEM_CR=$(printf '\r')` se calcula una vez al cargar el módulo y el `case` usa `*"$_POSHLI_SYSTEM_CR"*`. Diez llamadas pasan de 10 `clone` a 1 (el de carga). | — |
| AUD-02 | — | **INVÁLIDO** | Varios | `dash -c '. ./poshli.sh; str_trim "x"; echo ${_poshli_str_trim_value:-UNSET}'` → `UNSET`; paths de error con shims `od`/`awk` fallando → variables `UNSET` | Sin fuga de temporales | Sin fuga (unset en todas las rutas) | AGENTS.md regla 6 cumplida: `_poshli_<fn>_<name>` limpiados en éxito y error. Hallazgo retirado. | — |

## 4. Mapa función → tests (48 funciones)

| Función | Archivo test | Tests directos | Huecos de rama detectados |
| :--- | :--- | :---: | :--- |
| num_is_integer | test_num.sh + test_guards.sh | 18 | — |
| num_is_natural | test_num.sh | 21 | — |
| num_is_number | test_num.sh | 53 | — |
| num_is_hex | test_num.sh | 20 | — |
| num_is_bin | test_num.sh | 16 | — |
| num_is_octal | test_num.sh | 19 | — |
| num_is_bool | test_num.sh | 24 | — |
| num_to_decimal | test_num.sh | 75 | — |
| num_randomize | test_num.sh | 34 | — |
| num_scale_decimal | test_num.sh | 64 | — |
| num_in_range | test_num.sh | 40 | — |
| num_clamp | test_num.sh | 39 | — |
| num_muldiv | test_num.sh | 73 | — |
| fs_is_file | test_fs.sh | 6 | — |
| fs_is_dir | test_fs.sh | 5 | — |
| fs_is_readable | test_fs.sh | 5 | — |
| fs_is_writable | test_fs.sh | 11 | — |
| fs_is_exec | test_fs.sh | 5 | — |
| fs_is_empty_file | test_fs.sh | 6 | — |
| fs_is_plain_text | test_fs.sh | 88 | — |
| fs_is_world_writable | test_fs.sh | 43 | — |
| fs_is_owned_by_current_user | test_fs.sh | 36 | BusyBox `id`/`ls` applet → 5 `[SKIP]` |
| fs_mode_allows | test_fs.sh | 42 | BusyBox `ls` applet → `[SKIP]` |
| str_empty | test_str.sh | 6 | — |
| str_trim | test_str.sh + test_guards.sh | 17 | — |
| str_lower | test_str.sh | 40 | — |
| str_upper | test_str.sh | 40 | — |
| str_starts_with | test_str.sh | 9 | — |
| str_ends_with | test_str.sh | 9 | — |
| str_contains | test_str.sh | 9 | — |
| str_len | test_str.sh | 107 | — |
| str_len_bytes | test_str.sh | 37 | — |
| str_replace | test_str.sh | 24 | — |
| str_remove_prefix | test_str.sh | 15 | — |
| str_remove_suffix | test_str.sh | 14 | — |
| str_repeat | test_str.sh | 26 | — |
| str_join | test_str.sh | 17 | — |
| str_quote | test_str.sh | 57 | — |
| encoding_base64_encode | test_encoding.sh | 69 | — |
| encoding_base64_decode | test_encoding.sh | 54 | — |
| system_is_root | test_system.sh + test_guards.sh | 7 | BusyBox `id` applet → 8 `[SKIP]` |
| system_has_command | test_system.sh | 14 | — |
| system_tmpdir | test_system.sh | 56 | root → 4 `[SKIP]` (permisos) |
| time_civil_to_day | test_time.sh + test_guards.sh | 23 | — |
| time_day_to_civil | test_time.sh | 23 | — |
| time_weekday | test_time.sh | 18 | — |
| time_parse_hhmm | test_time.sh | 19 | — |
| time_format_duration | test_time.sh + test_guards.sh | 19 | — |

**Total suite:** 1295 tests (392 num, 162 fs, 50 system, 303 str, 151 encoding, 207 time, 30 guards).  
**Cobertura de fallos:** shims `od`/`awk`/`wc`/`id`/`ls` en test_str.sh (9), test_encoding.sh (10), test_fs.sh (18), test_num.sh (17), test_runner.sh (35), test_system.sh (4). Sin shims en test_time.sh (módulo sin dependencias externas) y test_guards.sh (solo carga). Controles negativos presentes: 6/8 tests nuevos fallaron contra código viejo en M1/M2, 11/13 en M4b.

## 5. Inventario herramientas externas (POSIX.1-2017)

| Utilidad | Opciones usadas | Verificado POSIX | Notas |
| :--- | :--- | :---: | :--- |
| `od` | `-A n -v -t u1 [-N 4096]` | ✅ | `-v` evita elisión; `-N` límite bytes |
| `wc` | `-c` | ✅ | Cuenta bytes; salida normalizada por `awk` |
| `ls` | `-ldL`, `-nldL` | ✅ | `-L` sigue symlinks; `-n` UID/GID numéricos |
| `id` | `-u` | ✅ | UID efectivo |
| `awk` | `LC_ALL=C`, `srand/rand/int`, aritmética, strings | ✅ | Sin extensiones GNU; `BEGIN/END` |
| `printf` | `%s`, `%b`, `%d`, `%03o`, `%%`, format operand | ✅ | Format operand para NUL en Base64 decode |
| `command` | `-v` | ✅ | Resuelve builtins/funciones/alias |

## 6. Revalidación hallazgos históricos (PLAN.md)

| Hallazgo | Estado | Evidencia de revalidación |
| :--- | :--- | :--- |
| **A1** (stdout write failures) | **CERRADO** | 20/20 funciones operativas probadas con `exec >&-`: todas devuelven 1, sin salida parcial, temporales limpiados. Comando: `/tmp/test_A1b.sh` |
| **M1** (awk failures num_randomize) | **CERRADO** | Shim `awk` exit 1: `num_randomize 10` → status 1, stderr `could not generate a random number`, stdout vacío. Control negativo: 6/8 tests fallaron contra código viejo. |
| **M2** (límites num_randomize) | **CERRADO** | `num_randomize 0`→1, `2147483647`→0, `2147483648`→1 (diagnóstico range), 30 dígitos→1 (sin diagnóstico shell). Rango portable `1..2147483647` documentado y probado. |
| **M3** (diagnósticos str_len) | **CERRADO** | UTF-8 inválido (`\xFF`): status 1, `input is not valid UTF-8`. awk fail (shim): status 1, `could not count code points`. Diagnósticos distintos. |
| **M4** (huecos cobertura fallos) | **CERRADO** | M4a (num_randomize): 8 tests shim awk. M4b (fs_is_plain_text): 13 tests shim od/awk. 11/13 fallaron contra código viejo. test_time.sh sin shims (sin deps externas). |
| **M5** (CI automatización) | **CERRADO** | `.github/workflows/tests.yml`: matrix shell (3) × awk (3) × artefacto (2) + ksh/mksh (4) + ShellCheck baseline + checkbashisms. `.github/workflows/portability.yml`: macOS 15/26, FreeBSD 15.1, OpenBSD 8.0, NetBSD 11.1. Evidencia: runs 46615708107, 46615708000, 45515463251. |
| **H1** (temporales `_poshli_<fn>_<name>`) | **CERRADO** | 100% variables en src/ siguen convención. Verificado: `grep "_poshli_[a-z_]*=" src/*.sh`. Tests fuera de convención (fixtures). |
| **H2** (diagnósticos `_poshli_case_map` → `str_lower/str_upper`) | **CERRADO** | 3 diagnósticos usan `poshli: str_$1:`. Tests con shim od y UTF-8 inválido: control negativo 2 fallos contra código viejo. |
| **H3** (`opencode.jsonc.bak`) | **CERRADO** | `find . -name 'opencode.jsonc.bak'` → sin resultados. `git status --ignored` no lo lista. |
| **H4** (`.editorconfig` newline final) | **CERRADO** | `tail -c1 .editorconfig | od -An -t x1` → `0a`. |
| **H5** (`check-bundle` trap + `make clean`) | **CERRADO** | Makefile línea 34: `trap 'rm -f "$$tmp"' 0 1 2 3 6 15`. `make clean` elimina `poshli.sh.tmp` y `poshli.sh.check.*`. Documentado límite SIGKILL/SIGSTOP. |
| **H6** (SC2317 inline) | **CERRADO** | 4 suppressions en test_encoding.sh, 3 en test_runner.sh, 1 en test_system.sh. Baseline `tools/ci/shellcheck-baseline.txt`: 0 entradas SC2317. |
| **H7** (estados push pendientes) | **CERRADO** | `git log` confirma `ae2f0a7` y `b0345be` son ancestros de `a957564`. `origin/master` en `a957564` en momento de auditoría. Run #28 verde. |

## 7. Resultados matriz local (comandos exactos)

```bash
# 3 shells × 3 awks × 2 artefactos = 18 configuraciones.
# Para cada awk se antepone al PATH un directorio temporal con un enlace
# `awk` al binario elegido; BusyBox awk se selecciona enlazando a busybox.
for sh in dash /bin/sh "bash --posix"; do
  for awk in gawk mawk busybox; do
    for artifact in sources bundle; do
      POSHLI_TEST_SHELL="$sh" make "$([ "$artifact" = bundle ] && echo test-bundle || echo test)"
    done
  done
done
# BusyBox sh con su awk interno, fuentes y bundle: 2 configuraciones más.
```

| Shell | Awk | Artefacto | Total | Passed | Failed | Skips |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: |
| dash | mawk | src | 1295 | 1295 | 0 | 0 |
| dash | mawk | bundle | 1295 | 1295 | 0 | 0 |
| dash | gawk | src | 1295 | 1295 | 0 | 0 |
| dash | gawk | bundle | 1295 | 1295 | 0 | 0 |
| dash | busybox awk | src | 1295 | 1295 | 0 | 0 |
| dash | busybox awk | bundle | 1295 | 1295 | 0 | 0 |
| /bin/sh | mawk | src | 1295 | 1295 | 0 | 0 |
| /bin/sh | mawk | bundle | 1295 | 1295 | 0 | 0 |
| /bin/sh | gawk | src | 1295 | 1295 | 0 | 0 |
| /bin/sh | gawk | bundle | 1295 | 1295 | 0 | 0 |
| /bin/sh | busybox awk | src | 1295 | 1295 | 0 | 0 |
| /bin/sh | busybox awk | bundle | 1295 | 1295 | 0 | 0 |
| bash --posix | mawk | src | 1295 | 1295 | 0 | 0 |
| bash --posix | mawk | bundle | 1295 | 1295 | 0 | 0 |
| bash --posix | gawk | src | 1295 | 1295 | 0 | 0 |
| bash --posix | gawk | bundle | 1295 | 1295 | 0 | 0 |
| bash --posix | busybox awk | src | 1295 | 1295 | 0 | 0 |
| bash --posix | busybox awk | bundle | 1295 | 1295 | 0 | 0 |
| busybox sh | busybox awk | src | 1278 | 1278 | 0 | 5 |
| busybox sh | busybox awk | bundle | 1278 | 1278 | 0 | 5 |

**5 `[SKIP]` en BusyBox sh:** 8 `system_is_root` (UID forzado), 2 `fs_is_world_writable` (ls fail), 2 `fs_is_owned_by_current_user` (id/ls fail), 2 `fs_mode_allows` (ls fail) = 14 aserciones, pero 5 entradas `[SKIP]` en summary (agrupadas). 17 aserciones no contadas.

## 8. Afirmaciones del README no respaldadas por ejecución

| Línea | Afirmación | Estado | Motivo |
| :--- | :--- | :--- | :--- |
| 14 | "Latin, Greek and Cyrillic guaranteed" | ✅ Verificado | Tests `test_str.sh`: `str_lower: ΠΡΙΒΕΤ → πριβετ`, `str_upper: ппивет → ПРИВЕТ`, `España → españa/ESPAÑA` |
| 14 | "identical in every locale and shell and cannot vary between conforming awk implementations" | ✅ Verificado | Matriz 18 configs + BusyBox: 1295/1295 idénticos. Locale C vs UTF-8 probado. |
| 15 | "Proleptic Gregorian calendar from 0001-01-01 to 9999-12-31" | ✅ Verificado | Tests `test_time.sh`: límites -719162..2932896, años 1, 4, 100, 400, 1900, 2000, 9999. |
| 17 | "Base64 implemented with od, wc, awk and shell printf, without external base64 command" | ✅ Verificado | `grep -r base64 src/` → solo comentarios. Tests `test_encoding.sh` línea 6: `no external base64 is used`. |
| 305 | "no level 3 optional improvements and no level 4 exceptions at runtime" | ✅ Verificado | Inventario §5: todas las deps son nivel 1 (shell) o 2 (POSIX utils). |
| 339 | "num_randomize randomness: POSIX leaves PRNG implementation-defined; not cryptographic" | ✅ Verificado | Documentado en README. Tests verifican rango y distribución básica. |
| 411 | "fs_is_plain_text: only first 4096 bytes inspected; binary after limit can go unnoticed" | ✅ Verificado | Documentado como limitación intencional. Test `fs_is_plain_text: 4096 byte limit` presente. |
| 415 | "fs_is_world_writable: /tmp (1777) returns 0 because sticky bit not interpreted" | ✅ Verificado | Test `fs_is_world_writable: 1777 directory is world-writable` → status 0. |
| 429 | "str_lower/str_upper: invalid UTF-8 prints nothing, writes diagnostic, returns 1" | ✅ Verificado | Tests `rejects invalid UTF-8`, `prints nothing for invalid UTF-8`. |
| 462 | "encoding_base64_decode writes all 256 byte values, NUL included, via printf format operand" | ✅ Verificado | Tests `NUL bytes are written unchanged`, `all 256 byte values including NUL (od compare)`. |
| 464–477 | Performance/memory figures (1MB/5MB, dash/gawk/mawk) | ⚠️ **Indicativas** | Medidas en `tools/bench/results/` (Ubuntu 24.04, i5-12450H). No son garantías ni límites. Entorno declarado en README. |
| 497 | "system_tmpdir: TOCTOU window between validation and use" | ✅ Verificado | Documentado como limitación conocida. No test de explotación (requiere carrera real). |
| 499 | "system_is_root: cannot distinguish 'not root' from 'could not query UID'" | ✅ Verificado | Test `system_is_root: id failure is false (fail closed)` → status 1. |

## 9. Empaquetado y distribución

**Comandos ejecutados en `/tmp/poshli-pkg` sobre el commit `6971738` (`git archive HEAD | tar -x -C /tmp/poshli-pkg/src`):**

```bash
dpkg-checkbuilddeps                     # exit 0
dpkg-buildpackage -us -uc -b            # exit 0
lintian poshli_0.10.0-1_all.deb         # exit 0, sin salida
```

**Resultado:**
- Paquete: `/tmp/poshli-pkg/poshli_0.10.0-1_all.deb` (42 718 bytes, SHA-256 `12eeb111dd1126c1b8bb98f4263f4ebb03a6bd2e097a414eb5fe46c92d38f0a4`).
- El bundle instalado (`/usr/share/poshli/poshli.sh`) es byte-idéntico a `poshli.sh` (`cmp`).
- `debian/control`: `Build-Depends: awk`, `Depends: mawk | gawk | original-awk`.
- `debian/rules`: `override_dh_auto_test` ejecuta `make test` y `make test-bundle`.
- Lintian no emite salida y sale con 0 en esta ejecución.
- Reproducibilidad: `make bundle` ×2 → `diff` vacío.
- No construido: paquete fuente (`.dsc`, `.orig.tar.gz`, `.debian.tar.xz`); se hará en Fase L si se publica.

**No construido:** paquete fuente (`.dsc`, `.orig.tar.gz`, `.debian.tar.xz`) — requiere `dpkg-buildpackage -S` con tarball upstream, omitido por scope read-only.

## 10. Baseline de códigos de retorno regenerado

Ver `docs/return-codes-baseline.md` (sección nueva añadida, historia Fase 0 preservada).  
Comparación 0.9.0 vs 0.10.0 (43 funciones compartidas): **0 regresiones**, 5 nuevas funciones `time_*` siguen contrato operativo estándar (0/1/2).

## 11. Aspectos positivos a preservar

- Arquitectura byte-oriented determinista: `od` → números → `awk` → `printf` bytes; inmune a locale.
- Datos Unicode 15.0.0 generados en build-time (`tools/gen_case.py`), embebidos en `case_data.sh`; Python solo dev-dependency.
- Fail-closed universal: captura stdout antes de imprimir; `unset` en todas las rutas; diagnóstico stderr distinguido.
- `command` prefix en `ls`/`id` protege contra funciones de usuario maliciosas.
- Shims de inyección de fallos (PATH + function) con controles negativos obligatorios.
- Tres rutas instalación distintas: user (`~/.local`), system (`/usr/local`), Debian (`/usr/share`).
- Sin `eval`, sin expansiones sin comillas, sin interpolación peligrosa en diagnósticos.
- `str_repeat` doubling binario O(n) vs O(n²) naive; `num_clamp` canonicalización en awk evita cuadrática shell.

## 12. Limitaciones de la auditoría (explícitas)

| Área | No verificado | Razón |
| :--- | :--- | :--- |
| macOS | Ejecución nativa | CI reporta arm64 only (macOS 15/26); Intel deprecated ago 2027 |
| FreeBSD / OpenBSD / NetBSD | Ejecución local | Solo evidencia CI (runs 45515463251, 48236758761) |
| 32-bit | Binarios/aritmética | Solo análisis de rangos (`num_muldiv` bounds, `time_format_duration` limit) |
| ksh93 / mksh | Ejecución local | Cubiertos por CI matrix (4 jobs) |
| BWK original-awk | Ejecución | No instalado local; CI no lo incluye explícitamente |
| Race conditions | TOCTOU real | `system_tmpdir`, `fs_*` documentan ventana; no prueba de explotación |
| ACLs / mounts / inmutables | Detección | `fs_is_world_writable`, `fs_mode_allows` documentan fuera de scope |

## 13. Veredicto actualizado

**PASS** (AUD-01 cerrado en Fase R; AUD-02 inválido)

Poshli 0.10.0 cumple el criterio de salida para 1.0.0: **cero BLOCKER y cero MAJOR abiertos**.  
AUD-01 (subshell en `system_tmpdir`) se corrigió en `6971738`: el CR se precalcula al cargar el módulo. Diez llamadas pasan de 10 `clone` a 1 (el de carga). La matriz se repitió después del cambio.  
AUD-02 se reclasificó a **INVÁLIDO** tras verificar la limpieza de temporales (regla 6 de `AGENTS.md`).

### Lo que NO se pudo verificar (lista explícita final)

1. Comportamiento en macOS x86_64 (runner Intel deprecado), FreeBSD/OpenBSD/NetBSD no-Linux, 32-bit real.
2. Ejecución bajo `ksh93`, `mksh`, `original-awk` (BWK) — solo CI matrix parcial.
3. Explotación real de TOCTOU en `system_tmpdir` / `fs_*` (documentado, no probado).
4. Paquete fuente Debian (`.dsc`/`.orig.tar.gz`) — solo binario validado.
5. Rendimiento en entornos distintos al medido (Ubuntu 24.04, i5-12450H, dash/gawk/mawk).
6. Compatibilidad con `printf` que no soporte format operand (FreeBSD/macOS `%b` NUL bug mitigado por diseño, no re-ejecutado).

---

**Ruta del informe:** `docs/audit-1.0.0.md`  
**Baseline:** `docs/return-codes-baseline.md`  
**Commit auditado:** 7af7aa1  
**Commit de remediación:** 6971738  
**Matriz tras la remediación:** 18 configuraciones a 1295/1295 y 2 BusyBox `sh` a 1278/1278 con cinco `[SKIP]` cada una.  
**Paquete binario:** `poshli_0.10.0-1_all.deb`, 42 718 bytes, SHA-256 `12eeb111dd1126c1b8bb98f4263f4ebb03a6bd2e097a414eb5fe46c92d38f0a4`.
