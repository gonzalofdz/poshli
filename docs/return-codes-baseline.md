# Fase 0: Auditoria de codigos de retorno

**Proyecto:** Poshli  
**Fecha:** 2026-11-17  
**Entorno:** Linux, shell de auditoria `dash`  
**Bundle probado:** `poshli.sh` (sincronizado con `src/`, verificado con `make check-bundle`)  
**Objetivo:** obtener el comportamiento real de cada funcion publica en los casos clave y compararlo con README, DEVELOPER.md, CONTRIBUTING.md, comentarios de funcion y tests.

## 1. Metodologia

- Se cargo `poshli.sh` en un script limpio.
- Se ejecuto cada funcion publica con los casos: exito, argumento vacio `''`, sin argumentos, entrada invalida, ruta inexistente/no regular (para fs).
- Para funciones con salida, se silencio stdout/stderr; solo se registro el status de salida.
- Se repitio la tabla con `dash`, `bash --posix` y `busybox sh`; los resultados fueron identicos.
- Se comparo con los documentos del proyecto y los tests.

## 2. Tabla de comportamiento real (v0.5.0)

| Modulo | Funcion | Tipo README | success | empty | missing | invalid | not-exist | not-regular | notes |
| :----- | :------ | :---------- | :-----: | :---: | :-----: | :-----: | :-------: | :---------: | :---- |
| num | num_is_integer | predicate | 0 | 1 | 1 | 1 | - | - | |
| num | num_is_natural | predicate | 0 | 1 | 1 | 1 | - | - | |
| num | num_is_number | predicate | 0 | 1 | 1 | 1 | - | - | |
| num | num_is_hex | predicate | 0 | 1 | 1 | 1 | - | - | |
| num | num_is_bin | predicate | 1 | 1 | 1 | 1 | - | - | |
| num | num_is_octal | predicate | 0 | 1 | 1 | 1 | - | - | |
| num | num_is_bool | predicate | 1 | 1 | 1 | 1 | - | - | |
| num | num_to_decimal | operational | 0 | 1 | 2 | 1 | - | - | output 0..2147483647 |
| num | num_randomize | operational | 0 | 1 | 2 | 1 | - | - | output 0..limit-1 |
| fs | fs_is_file | predicate | 0 | 1 | 2 | 1 | 1 | 1 | |
| fs | fs_is_dir | predicate | 0 | 1 | 2 | 1 | 1 | 0 | |
| fs | fs_is_readable | predicate | 0 | 1 | 2 | 1 | 1 | 0 | |
| fs | fs_is_writable | predicate | 0 | 1 | 2 | 1 | 1 | 0 | |
| fs | fs_is_exec | predicate | 0 | 1 | 2 | 1 | 1 | 0 | |
| fs | num_is_empty_file | predicate | 0 | 1 | 2 | 1 | 1 | 1 | |
| fs | fs_is_plain_text | operational | 0 | 1 | 2 | 1 | 1 | 1 | tambien 1 si no legible |
| str | str_empty | predicate | 0 | 0 | 0 | 1 | - | - | vacio == true |
| str | str_starts_with | predicate | 0 | 0 | 1 | 1 | - | - | |
| str | str_ends_with | predicate | 0 | 0 | 1 | 1 | - | - | |
| str | str_contains | predicate | 0 | 0 | 1 | 1 | - | - | |
| str | str_trim | transformer | 0 | 0 | 0 | - | - | - | trata vacio como vacio |
| str | str_lower | transformer | 0 | 0 | 0 | 1 | - | - | invalid UTF-8 -> 1 |
| str | str_upper | transformer | 0 | 0 | 0 | 1 | - | - | invalid UTF-8 -> 1 |
| str | str_len | transformer | 0 | 0 | 0 | 1 | - | - | invalid UTF-8 -> 1 |
| str | str_len_bytes | transformer | 0 | 0 | 0 | - | - | - | |
| str | str_replace | transformer | 0 | 0 | 2 | - | - | - | search vacio -> identidad |
| encoding | encoding_base64_encode | operational | 0 | 0 | 2 | - | - | - | no partial output on error |
| encoding | encoding_base64_decode | operational | 0 | 0 | 2 | 1 | - | - | - | |

Leyenda:
- `success`: argumento valido.
- `empty`: argumento vacio `''`.
- `missing`: sin argumentos.
- `invalid`: argumento malformado segun el contrato de la funcion.
- `not-exist` / `not-regular`: aplicables solo a funciones de fs.

> **Nota de corrección (2026-12-09):** la instantánea original de 0.5.0 registra `success = 1` para `num_is_bin` y `num_is_bool`. El valor real es `0` (ambas devuelven 0 para una entrada válida); la tabla de 0.10.0 recoge el valor correcto. Se conserva el valor histórico y se deja constancia aquí.

## 3. Discrepancias encontradas

### D1: Predicados con argumento faltante no son uniformes

| Funcion | Status real en `missing` | Dice README | Dice DEVELOPER.md | Dice CONTRIBUTING.md | Tests |
| :------ | :----------------------: | :---------- | :---------------- | :------------------- | :---- |
| `num_is_*` | 1 | "treated as false" (1) | 2 | 2 (generico) | 1 |
| `str_starts_with/ends_with/contains` | 1 | "1 if arguments are missing" | 2 | 2 (generico) | 1 |
| `str_empty` | 0 | "no argument or empty -> true" | 2 | 2 (generico) | no test directo |
| `fs_is_*` | 2 | excepcion documentada (l. 350) | 2 | 2 (generico) | 2 |

**Observacion:** Los tests de `num` y `str` ya reflejan el criterio README (missing = false/1, salvo `str_empty` que es true por contrato). Los tests de `fs` reflejan el criterio DEVELOPER.md (missing = 2).

### D2: Inconsistencia interna en README

- Seccion *Return Code Conventions* dice: los predicados devuelven 0/1; un argumento ausente se trata como falso.
- Seccion *Filesystem* (l. 350) dice: "Unlike the boolean predicates in `num.sh` and `str.sh`, the file-system predicates still return `2` when the path argument is missing."
- Estas dos afirmaciones se contradicen: o los predicados nunca usan 2 por missing, o los de fs son una excepcion.

### D3: DEVELOPER.md contradice README y tests para predicados

- DEVELOPER.md 3.1: "Predicate Functions ... Return `2` if required arguments are missing."
- Esto solo coincide con `fs_is_*`. Los predicados de `num` y `str` (y `str_empty`) no lo hacen.

### D4: CONTRIBUTING.md asume un unico status para argumentos faltantes

- CONTRIBUTING.md 7.3: "missing argument checks (status `2`)".
- No distingue entre predicados y transformadores, lo que choca con el comportamiento real y con README.

### D5: `num_is_bin '42'` y `num_is_bool '42'` devuelven 1 (correcto)

No es una discrepancia, pero se incluye en la tabla como punto de control.

## 4. Estado de funciones operativas

Las funciones operativas (`num_randomize`, `fs_is_plain_text`, `str_replace`, `encoding_base64_*`) ya son coherentes con el contrato propuesto en D1 del PLAN.md:

- `0` en exito.
- `1` en entrada invalida o fallo de la operacion.
- `2` en uso invalido (argumento obligatorio faltante).

`str_trim/lower/upper/len/len_bytes` no tienen argumentos obligatorios; tratan el caso missing como cadena vacia y devuelven 0, lo cual esta documentado explicitamente en README y tests.

## 5. Recomendacion para las decisiones del PLAN.md

- **D1 (que significa `2`):** Opcion (a) del PLAN.md: `2` solo para uso invalido en funciones *operativas*. Los predicados deben devolver 0/1; un argumento faltante es "falso" (1), salvo excepciones documentadas como `str_empty`.
- **D2 (alcance):** Aplicar el cambio solo a `fs_is_*` para alinearlos con `num_is_*` y `str_starts_with/ends_with/contains`.
- **D3 (version):** El cambio es observable. En 0.x puede ser un PATCH si se considera correccion de inconsistencia, o un MINOR si se considera cambio de comportamiento publico. Recomendacion de agente: MINOR (`0.6.0`) por cautela.
- **D4 (excepciones):** Conservar `str_empty` tal cual (missing = true = 0) porque su contrato lo define explicitamente.

## 6. Archivos afectados si se aprueba el cambio

- `src/fs.sh`: cambiar `return 2` por `return 1` en `fs_is_file`, `fs_is_dir`, `fs_is_readable`, `fs_is_writable`, `fs_is_exec`, `fs_is_empty_file`.
- `tests/test_fs.sh`: cambiar asserts de status 2 a status 1 para argumento faltante.
- `README.md`: eliminar o reformular la nota de excepcion de la l. 350; ajustar descripciones de `fs_is_*` si mencionan `2` por missing.
- `.github/DEVELOPER.md`: ajustar seccion 3 para distinguir predicados (0/1) de transformadores/productoras (0/1/2).
- `.github/CONTRIBUTING.md`: matizar "missing argument checks" segun el tipo de funcion.
- `poshli.sh`: regenerar con `make bundle` tras cambiar `src/fs.sh`.
- `POSHLI_VERSION`: decidir en D3 (no tocar hasta aprobacion).

## 7. No se detectaron discrepancias adicionales

- `encoding_base64_*` cumplen su contrato documentado.
- Las funciones de `str.sh` cumplen su contrato, salvo la tension ya conocida sobre predicados vs. transformadores.
- Los resultados fueron identicos en `dash`, `bash --posix` y `busybox sh`.

## 8. Erratas historicas (nota anadida posteriormente)

Este documento es una instantanea historica de la Fase 0 y no se reescribe. Se anotan las siguientes erratas conocidas:

- `num_is_bin` y `num_is_bool`: el resultado correcto del caso de exito es `0`, no `1` (la tabla de la seccion 2 los muestra como `1`).
- `num_is_empty_file` es un error tipografico; la funcion correcta es `fs_is_empty_file`.
- La recomendacion de version `0.6.0` de la seccion 5 queda superada por la decision D3 aprobada: se mantiene `0.5.0`.

## 9. Addendum: nuevas funciones de `str.sh` (2026-11-28)

Esta seccion amplia la instantanea historica sin reescribir las anteriores.

| Modulo | Funcion | Tipo README | success | empty | missing | invalid | notes |
| :----- | :------ | :---------- | :-----: | :---: | :-----: | :-----: | :---- |
| str | str_remove_prefix | transformer | 0 | 0 | 2 | - | prefijo literal; ausente -> identidad |
| str | str_remove_suffix | transformer | 0 | 0 | 2 | - | sufijo literal; ausente -> identidad |
| str | str_repeat | transformer | 0 | 0 | 2 | 1 | count 0..100000; fuera de rango -> 1 con diagnostico |
| str | str_join | transformer | 0 | 0 | 2 | - | sin items -> linea vacia |
| str | str_quote | transformer | 0 | 0 | 0 | - | argumento opcional; sin argumento -> `''` |

`str_quote` no devuelve `2`: su argumento es opcional, como en `str_trim`, `str_lower`, `str_upper`, `str_len` y `str_len_bytes`.

Estado (2026-11-28): Fase 6 completada y commiteada en `66d0d7a` (documentacion en `afab95f`). Las nuevas funciones estan cubiertas por **777/777** pruebas en `make test` y `make test-bundle`, y por la matriz local de **20 ejecuciones, 777/777**. CI sobre `afab95f`: `tests` run `46615708107` (11/11 jobs) y `portability` run `46615708000` (5/5 jobs). El bundle esta sincronizado.

> Nota de version (Fase 7, 2026-12-01): la decision D7-2 aprueba `0.6.0` para la release que incorpora estas seis funciones publicas. La frase historica de la seccion 8 sobre mantener `0.5.0` sigue describiendo la decision D3 del plan anterior; no se reescribe. La release `0.6.0-1` esta publicada en <https://github.com/gonzalofdz/poshli/releases/tag/v0.6.0> con SHA-256 `11bbd81809d43f9b1d04df7912e9d601bcbe133fe4b8445b11bb26827de307d6`.

---

# Baseline de Códigos de Retorno (v0.10.0)

**Proyecto:** Poshli
**Fecha:** 2026-12-09
**Entorno:** Linux, dash, bash --posix, busybox sh
**Versión:** 0.10.0 (HEAD: 7af7aa1)

## 1. Metodología

Se ha ejecutado una batería de pruebas sobre el bundle `poshli.sh` para verificar el comportamiento de las 48 funciones públicas ante diversos escenarios de entrada. Los resultados han sido idénticos en los tres shells de referencia (`dash`, `bash --posix`, `busybox sh`).

## 2. Tabla de comportamiento real (v0.10.0)

| Módulo | Función | Tipo | success | empty | missing | invalid | not-exist | not-regular |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **num** | `num_is_integer` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_is_natural` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_is_number` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_is_hex` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_is_bin` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_is_octal` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_is_bool` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_to_decimal` | operational | 0 | 1 | 2 | 1 | - | - |
| | `num_randomize` | operational | 0 | 1 | 2 | 1 | - | - |
| | `num_scale_decimal` | operational | 0 | 1 | 2 | 1 | - | - |
| | `num_in_range` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `num_clamp` | operational | 0 | 1 | 2 | 1 | - | - |
| | `num_muldiv` | operational | 0 | 1 | 2 | 1 | - | - |
| **fs** | `fs_is_file` | predicate | 0 | 1 | 1 | 1 | 1 | 1 |
| | `fs_is_dir` | predicate | 0 | 1 | 1 | 1 | 1 | 1 |
| | `fs_is_readable` | predicate | 0 | 1 | 1 | 1 | 1 | - |
| | `fs_is_writable` | predicate | 0 | 1 | 1 | 1 | 1 | - |
| | `fs_is_exec` | predicate | 0 | 1 | 1 | 1 | 1 | - |
| | `fs_is_empty_file` | predicate | 0 | 1 | 1 | 1 | 1 | 1 |
| | `fs_is_plain_text` | operational | 0 | 1 | 2 | 1 | 1 | 1 |
| | `fs_is_world_writable` | operational | 0 | 1 | 2 | 1 | 1 | - |
| | `fs_is_owned_by_current_user` | operational | 0 | 1 | 2 | 1 | 1 | - |
| | `fs_mode_allows` | operational | 0 | 1 | 2 | 1 | 1 | - |
| **str** | `str_empty` | predicate | 0 | 0 | 0 | - | - | - |
| | `str_starts_with` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `str_ends_with` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `str_contains` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `str_trim` | operational | 0 | 0 | 0 | - | - | - |
| | `str_lower` | operational | 0 | 0 | 0 | 1 | - | - |
| | `str_upper` | operational | 0 | 0 | 0 | 1 | - | - |
| | `str_len` | operational | 0 | 0 | 0 | 1 | - | - |
| | `str_len_bytes` | operational | 0 | 0 | 0 | - | - | - |
| | `str_replace` | operational | 0 | 0 | 2 | - | - | - |
| | `str_remove_prefix` | operational | 0 | 0 | 2 | - | - | - |
| | `str_remove_suffix` | operational | 0 | 0 | 2 | - | - | - |
| | `str_repeat` | operational | 0 | 0 | 2 | 1 | - | - |
| | `str_join` | operational | 0 | 0 | 2 | - | - | - |
| | `str_quote` | operational | 0 | 0 | 0 | - | - | - |
| **encoding** | `encoding_base64_encode` | operational | 0 | 0 | 2 | - | - | - |
| | `encoding_base64_decode` | operational | 0 | 0 | 2 | 1 | - | - |
| **system** | `system_is_root` | predicate | 0 | - | 0 | - | - | - |
| | `system_has_command` | predicate | 0 | 1 | 1 | 1 | - | - |
| | `system_tmpdir` | operational | 0 | - | 0 | - | - | - |
| **time** | `time_civil_to_day` | operational | 0 | 1 | 2 | 1 | - | - |
| | `time_day_to_civil` | operational | 0 | 1 | 2 | 1 | - | - |
| | `time_weekday` | operational | 0 | 1 | 2 | 1 | - | - |
| | `time_parse_hhmm` | operational | 0 | 1 | 2 | 1 | - | - |
| | `time_format_duration` | operational | 0 | 1 | 2 | 1 | - | - |

## 3. Comparación con v0.9.0

No se han detectado regresiones ni cambios de comportamiento en las 43 funciones compartidas con la versión 0.9.0. Las 5 nuevas funciones del módulo `time` siguen el contrato estándar de funciones operativas de Poshli.
