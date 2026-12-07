# Spike: información de terminal 100 % POSIX

- **Proyecto:** Poshli
- **Fecha:** 2026-12-07
- **Estado:** ejecutado en Linux; pendiente de validación externa (macOS, BSD y Cygwin).
- **Ámbito:** funciones informativas, solo captura de datos del terminal.
- **Fuera de ámbito:** colores, secuencias ANSI, cursor, spinners, progreso, traps, background, `stty size`, `tput` y terminfo.

## 1. Objetivo

Determinar si tres consultas de terminal pueden implementarse con mecanismos POSIX y comportarse de forma consistente en distintos shells y contextos de descriptores:

- `term_is_tty [fd]`: ¿el descriptor es un terminal?
- `term_type`: valor de `TERM`.
- `term_ttyname`: nombre del terminal asociado a stdin.

## 2. Entorno ejecutado

- Ubuntu 24.04.5.
- `dash` 0.5.12.
- `/bin/sh` (dash).
- `bash` 5.2.21 con `--posix`.
- BusyBox 1.36.1 `sh`.
- `script` de util-linux 2.39.3.
- `tty` de GNU coreutils 9.4.
- `TERM=xterm-256color`, `COLUMNS` y `LINES` no definidos en el entorno del runner.

No se ejecutaron macOS, FreeBSD, OpenBSD, NetBSD ni Cygwin en esta ronda. Por tanto, la compatibilidad con esas plataformas sigue siendo **diseño, no verificación**.

## 3. Artefactos

- `tools/spike/term_info_spike.sh`: funciones candidatas y autocomprobación.
- `tools/spike/run_term_spike.sh`: matriz de shells y contextos.
- `tools/spike/shims/tty`: inyección de fallos de `tty`.
- `tools/spike/results/term-info-2026-12-07.txt`: salida cruda de la matriz.

Las funciones del spike usan solo shell POSIX y `tty`. El runner usa `script` únicamente para crear un pseudo-terminal; no forma parte del runtime candidato.

## 4. Autocomprobación

Ejecutada con `dash`, `bash --posix` y BusyBox `sh`:

- Sin TTY: **41 pruebas, 0 fallos** por shell.
- Bajo pseudo-terminal: **40 pruebas, 0 fallos** por shell.

La diferencia de una prueba corresponde a la rama de `term_ttyname`: sin TTY se comprueban estado, ausencia de stdout y control negativo; con TTY se comprueban estado y nombre no vacío.

También se ejecutaron las autocomprobaciones con `LC_ALL=C LANG=C` y con `LC_ALL=C.UTF-8 LANG=C.UTF-8`: **41/41 sin fallos** en `dash`, `bash --posix` y BusyBox `sh` en ambos locales. La matriz completa se repitió con `LC_ALL=C LANG=C`: **96 casos, 0 `[SKIP]`**, con los mismos resultados.

Se cubren: descriptores inválidos, descriptor cerrado, valor por defecto, ausencia de stdout en predicados, `set -u`, `TERM` ausente/vacío/`dumb`/`xterm-256color`/con espacios/con `%` y `\`/con LF/CR/ESC/BEL/TAB/DEL/valor largo y `tty` sin terminal. El fallo de escritura se mantiene como observación del dump y se verifica en `tests/test_term.sh` con el detector del harness.

## 5. Matriz de contextos

La matriz completa contiene **96 casos** (4 shells × 24 casos) y **0 `[SKIP]`**: `script` estaba disponible. En modo `--verify`, la autocomprobación más las aserciones de la matriz producen **432 pruebas, 0 fallos** en Linux. Los contextos:

| Contexto | stdin | stdout | stderr | Resultado de `term_is_tty` |
| :--- | :--- | :--- | :--- | :--- |
| C1 | no TTY | no TTY | no TTY | 0/1/2 = 1 |
| C2 | TTY | TTY | TTY | 0/1/2 = 0 |
| C3 | TTY | fichero | TTY | 0 = 0, 1 = 1, 2 = 0 |
| C4 | pipe | TTY | TTY | 0 = 1, 1 = 0, 2 = 0 |
| C5 | TTY | fichero | fichero | 0 = 0, 1 = 1, 2 = 1 |
| C6 | TTY | TTY | TTY, fd 3 → TTY | 0/1/2/3 = 0 |

`term_is_tty` siguió el estado real de cada descriptor en los cuatro shells. En C6, `term_is_tty 3` devolvió `0` tras `exec 3>&1`.

## 6. Resultado por función

### 6.1. `term_is_tty [fd]`

| Caso | Resultado |
| :--- | :--- |
| fd 0–9 válido | Sigue `test -t` |
| Sin argumento | Sigue fd 1 |
| fd vacío, `-1`, `abc`, `10` | `1` |
| Argumentos extra | Se ignoran; se usa el primer fd |
| Bajo `set -u` | Sin errores |

Consistente en `dash`, `/bin/sh`, `bash --posix` y BusyBox `sh`.

### 6.2. `term_type`

| Caso | Resultado |
| :--- | :--- |
| `TERM` ausente | `1`, sin stdout |
| `TERM=""` | `1`, sin stdout |
| `TERM=dumb` | `0`, imprime `dumb` |
| `TERM=xterm-256color` | `0`, imprime el valor |
| `TERM='xterm with spaces'` | `0`, conserva el valor |
| `TERM` con LF o CR | `1`, sin stdout |

El valor se devuelve crudo, sin normalización.

### 6.3. `term_ttyname`

| Caso | Resultado |
| :--- | :--- |
| stdin TTY (C2, C3, C5, C6) | `0`, nombre `/dev/pts/0` en Linux |
| stdin no TTY (C1, C4) | `1`, sin stdout |
| `tty` con `not a tty`, fallo, estado 127, salida vacía, solo newline, multilínea, CR o ESC | `1`, sin stdout y diagnóstico por stderr |
| `tty` con nombre válido | `0`, imprime el nombre |
| stdout cerrado al imprimir el nombre | `1`, sin éxito silencioso |

El diagnóstico se observa en el flujo combinado del pty cuando la salida estándar y la de error comparten terminal. En ejecución no pty, stderr se mantiene separado.

## 7. Inyección de fallos

Se probaron dos mecanismos:

1. **Función shim** dentro del shell de destino: funciona en los cuatro shells, incluido BusyBox.
2. **Shim externo por `PATH`**: funciona en `dash`, `/bin/sh` y `bash --posix`; BusyBox resuelve su propio applet `tty` e ignora el shim de `PATH`.

Con el shim de función, los modos `notty`, `fail`, `missing`, `empty`, `newline`, `multi`, `cr` y `esc` devolvieron `1` con stdout vacío; `ok` devolvió `/dev/fake`. El shim externo se conserva para los shells que respetan `PATH`.

El fallo de escritura se cubre en `tests/test_term.sh` con el detector del harness: `term_type` y `term_ttyname` devuelven `1` cuando el shell informa del error. El spike conserva el caso en el dump como observación, pero no lo usa como aserción portable porque algunos `printf` no informan del fallo.

## 8. Observaciones sobre COLUMNS, LINES y /dev/tty

No se exponen como funciones; solo se registraron:

- `COLUMNS` y `LINES` estaban ausentes en el entorno del runner.
- Cuando se fijaron a `80`/`24`, la validación propuesta los aceptó.
- `COLUMNS=080`, `LINES=0`, valores con espacios y `LINES` de 10 dígitos fueron rechazados.
- `COLUMNS=999999999` fue aceptado.
- `tty </dev/tty` funcionó bajo pty y falló sin terminal controlador. En no TTY, el fallo de apertura de `/dev/tty` devolvió estado 2; es una observación, no un contrato de la API.
- BusyBox devolvió `/dev/tty` como nombre del terminal controlador en algunos contextos, mientras `dash`/`bash` devolvieron `/dev/pts/0`. Refuerza que el nombre debe tratarse como opaco.

## 9. Conclusión

Las tres funciones candidatas son viables con POSIX puro:

- `term_is_tty`: alta confianza; `test -t` es POSIX y se comportó igual en los cuatro shells.
- `term_type`: alta confianza; es una lectura directa de `TERM`, con validación de una línea.
- `term_ttyname`: viable, con el límite documentado de que consulta stdin y de que el nombre es opaco.

La recomendación original del spike fue mantener las tres para una fase de implementación posterior, sin crear API pública en ese momento, y condicionar la publicación a:

1. validación en macOS, al menos un BSD y Cygwin;
2. un consumidor real que justifique el módulo;
3. decisión sobre el bundle opcional `poshli-term.sh` y la versión MINOR.

No se encontró ninguna razón para usar `stty size`, `tput` o terminfo en este alcance.

## 9.1. Implementación posterior

Tras la revisión del spike se implementó el módulo opcional:

- `src/term.sh` y `poshli-term.sh`, con `term_is_tty`, `term_type` y `term_ttyname`.
- Los controles C0 y DEL se rechazan en `TERM` y en el nombre de terminal.
- `poshli.sh` no incluye ni referencia el módulo; el inventario de API verifica la separación.
- `tests/test_term.sh` cubre las tres funciones, incluidos pty, shims y ausencia de efectos globales.
- `term-spike.yml` queda como workflow no bloqueante para Linux, macOS, BSD y Cygwin.

La API pública existe ya en el árbol de trabajo, pero la versión sigue siendo `0.6.0` y no se ha preparado release. El workflow `term-spike` del commit `4711d84` está verde (run **47726559655**, 7/7 jobs): Linux 648/648 por locale, Cygwin 432/432, macOS 324/324 por arquitectura, FreeBSD 216/216 y OpenBSD/NetBSD 152/152 con 2 skips pty documentados cada uno.

## 10. Validación externa pendiente

En macOS, FreeBSD, OpenBSD, NetBSD o Cygwin:

```sh
sh tools/spike/run_term_spike.sh --verify > /tmp/term-info-$(uname -s).txt 2>&1
```

El runner detecta la sintaxis de `script`: util-linux (`-qec`), BSD/macOS (`-q /dev/null`), NetBSD (`-q -c`) y OpenBSD (`-c`). La detección exige que el comando se ejecute y que su salida se capture; un `script` que acepta las opciones pero no ejecuta el comando se trata como no disponible. En OpenBSD y NetBSD la captura de pty de `script(1)` no es fiable para estos contextos (líneas started/done, salida perdida y bytes de control), así que el workflow y `tests/test_term.sh` registran la rama pty como `[SKIP]` documentado en esas plataformas; las pruebas sin TTY siguen ejecutándose. Si `script` no está disponible o no funciona, los casos TTY se registran como `[SKIP]` y no se deben interpretar como éxito.

## 11. Comandos ejecutados

```sh
sh tools/spike/term_info_spike.sh
script -qec 'dash tools/spike/term_info_spike.sh' /dev/null
sh tools/spike/run_term_spike.sh --verify
sh tools/spike/run_term_spike.sh > tools/spike/results/term-info-2026-12-07.txt 2>&1
shellcheck -s sh tools/spike/term_info_spike.sh tools/spike/run_term_spike.sh tools/spike/shims/tty
checkbashisms -f -p tools/spike/term_info_spike.sh tools/spike/run_term_spike.sh tools/spike/shims/tty
```

ShellCheck y checkbashisms terminaron con estado `0`.

## 12. Límites conservados

- No se ejecutó macOS, BSD ni Cygwin; no se afirma compatibilidad verificada allí.
- `term_ttyname` solo consulta stdin; no se intenta consultar stdout/stderr por nombre.
- El tamaño real del terminal no se captura: POSIX no ofrece una API de shell para ello.
- El shim externo no se usa en BusyBox; el shim de función es el mecanismo determinista allí.
- La salida de `script` mezcla stdout y stderr en el pty; las aserciones de stderr separado solo aplican a contextos no pty.
