#!/bin/sh
#
# POSHLI
#
# SPDX-License-Identifier: LGPL-3.0-only AND Unicode-DFS-2016
# Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
# This file is part of POSHLI. See LICENSE for the full license text.
#
# This bundle contains Unicode case mapping data derived from the Unicode
# Character Database, Unicode 15.0.0. Unicode data copyright (C) 1991-2022
# Unicode, Inc.; licensed under the Unicode License Agreement - Data Files and
# Software (2016) (SPDX: Unicode-DFS-2016)
# <https://spdx.org/licenses/Unicode-DFS-2016.html>.
#
[ -n "${_POSHLI_LOADED+x}" ] && return 0
_POSHLI_LOADED=1

if [ -z "${_POSHLI_CORE_LOADED+x}" ]; then
_POSHLI_CORE_LOADED=1

POSHLI_VERSION='0.10.0'
fi

if [ -z "${_POSHLI_NUM_LOADED+x}" ]; then
_POSHLI_NUM_LOADED=1

num_is_integer() {
	[ $# -ge 1 ] || return 1
	case "${1#[+-]}" in
		"" | *[!0123456789]*) return 1 ;;
	esac
}

num_is_natural() {
	[ $# -ge 1 ] || return 1
	case "$1" in
		"" | *[!0123456789]*) return 1 ;;
	esac
}

num_is_number() {
	[ $# -ge 1 ] || return 1
	case "${1#[+-]}" in
		"" | . | *[!0123456789.]* | *.*.*) return 1 ;;
	esac
}

num_is_hex() {
	[ $# -ge 1 ] || return 1
	case "${1#0[xX]}" in
		"" | *[!0123456789abcdefABCDEF]*) return 1 ;;
	esac
}

num_is_bin() {
	[ $# -ge 1 ] || return 1
	case "${1#0[bB]}" in
		"" | *[!01]*) return 1 ;;
	esac
}

num_is_octal() {
	[ $# -ge 1 ] || return 1
	case "${1#0[oO]}" in
		"" | *[!01234567]*) return 1 ;;
	esac
}

num_is_bool() {
	[ $# -ge 1 ] || return 1
	case "$1" in
		0 | 1 | [Tt][Rr][Uu][Ee] | [Ff][Aa][Ll][Ss][Ee])
			return 0
			;;
	esac
	return 1
}

num_to_decimal() {
	[ $# -ge 1 ] || return 2

	case "$1" in
	0[xX]*)
		num_is_hex "$1" || return 1
		_poshli_num_to_decimal_base=16
		_poshli_num_to_decimal_digits=${1#0[xX]}
		;;
	0[bB]*)
		num_is_bin "$1" || return 1
		_poshli_num_to_decimal_base=2
		_poshli_num_to_decimal_digits=${1#0[bB]}
		;;
	0[oO]*)
		num_is_octal "$1" || return 1
		_poshli_num_to_decimal_base=8
		_poshli_num_to_decimal_digits=${1#0[oO]}
		;;
	*)
		num_is_natural "$1" || return 1
		_poshli_num_to_decimal_base=10
		_poshli_num_to_decimal_digits=$1
		;;
	esac

	_poshli_num_to_decimal_out=$(LC_ALL=C awk -v base="$_poshli_num_to_decimal_base" -v digits="$_poshli_num_to_decimal_digits" '
		BEGIN {
			n = 0
			length_digits = length(digits)
			for (i = 1; i <= length_digits; i++) {
				d = index("0123456789abcdef", tolower(substr(digits, i, 1))) - 1
				if (d < 0 || d >= base) exit 1
				n = n * base + d
				if (n > 2147483647) exit 3
			}
			printf "%d\n", n
		}' 2>/dev/null)
	_poshli_num_to_decimal_status=$?

	if [ "$_poshli_num_to_decimal_status" -eq 3 ]; then
		printf 'poshli: num_to_decimal: value out of range (0..2147483647)\n' >&2
		unset _poshli_num_to_decimal_base _poshli_num_to_decimal_digits _poshli_num_to_decimal_out _poshli_num_to_decimal_status
		return 1
	fi
	if [ "$_poshli_num_to_decimal_status" -ne 0 ] || ! num_is_natural "$_poshli_num_to_decimal_out"; then
		printf 'poshli: num_to_decimal: could not convert value\n' >&2
		unset _poshli_num_to_decimal_base _poshli_num_to_decimal_digits _poshli_num_to_decimal_out _poshli_num_to_decimal_status
		return 1
	fi

	printf '%s\n' "$_poshli_num_to_decimal_out" || {
		unset _poshli_num_to_decimal_base _poshli_num_to_decimal_digits _poshli_num_to_decimal_out _poshli_num_to_decimal_status
		return 1
	}
	unset _poshli_num_to_decimal_base _poshli_num_to_decimal_digits _poshli_num_to_decimal_out _poshli_num_to_decimal_status
	return 0
}

num_randomize() {
	[ $# -ge 1 ] || return 2
	num_is_natural "$1" || return 1

	case "$1" in
		*[1-9]*) ;;
		*) return 1 ;;
	esac

	_poshli_num_randomize_out=$(LC_ALL=C awk -v limit="$1" '
		BEGIN {
			if (limit + 0 > 2147483647) exit 3
			srand()
			r = int(rand() * limit)
			if (r >= limit || r < 0) r = limit - 1
			printf "%d\n", r
		}' 2>/dev/null)
	_poshli_num_randomize_status=$?

	if [ "$_poshli_num_randomize_status" -eq 3 ]; then
		printf 'poshli: num_randomize: limit out of range (1..2147483647)\n' >&2
		unset _poshli_num_randomize_out _poshli_num_randomize_status
		return 1
	fi
	if [ "$_poshli_num_randomize_status" -ne 0 ] || ! num_is_natural "$_poshli_num_randomize_out"; then
		printf 'poshli: num_randomize: could not generate a random number\n' >&2
		unset _poshli_num_randomize_out _poshli_num_randomize_status
		return 1
	fi

	printf '%s\n' "$_poshli_num_randomize_out" || {
		unset _poshli_num_randomize_out _poshli_num_randomize_status
		return 1
	}
	unset _poshli_num_randomize_out _poshli_num_randomize_status
	return 0
}

num_scale_decimal() {
	[ $# -ge 2 ] || return 2
	if [ ${#1} -gt 4096 ]; then
		printf 'poshli: num_scale_decimal: value too long\n' >&2
		return 1
	fi
	if [ ${#2} -gt 64 ]; then
		printf 'poshli: num_scale_decimal: decimal places too long\n' >&2
		return 1
	fi
	num_is_number "$1" || {
		printf 'poshli: num_scale_decimal: invalid value\n' >&2
		return 1
	}
	num_is_natural "$2" || {
		printf 'poshli: num_scale_decimal: invalid decimal places\n' >&2
		return 1
	}

	case $2 in
		*[!0]*)
			_poshli_num_scale_decimal_places=${2#"${2%%[!0]*}"}
			;;
		*) _poshli_num_scale_decimal_places=0 ;;
	esac
	if [ ${#_poshli_num_scale_decimal_places} -gt 2 ] ||
		[ "$_poshli_num_scale_decimal_places" -gt 18 ]; then
		printf 'poshli: num_scale_decimal: invalid decimal places\n' >&2
		unset _poshli_num_scale_decimal_places
		return 1
	fi

	_poshli_num_scale_decimal_value=$1
	case $_poshli_num_scale_decimal_value in
		-*)
			_poshli_num_scale_decimal_sign=-
			_poshli_num_scale_decimal_value=${_poshli_num_scale_decimal_value#-}
			;;
		+*)
			_poshli_num_scale_decimal_sign=
			_poshli_num_scale_decimal_value=${_poshli_num_scale_decimal_value#+}
			;;
		*) _poshli_num_scale_decimal_sign= ;;
	esac
	case $_poshli_num_scale_decimal_value in
		*.*)
			_poshli_num_scale_decimal_integer=${_poshli_num_scale_decimal_value%%.*}
			_poshli_num_scale_decimal_fraction=${_poshli_num_scale_decimal_value#*.}
			;;
		*)
			_poshli_num_scale_decimal_integer=$_poshli_num_scale_decimal_value
			_poshli_num_scale_decimal_fraction=
			;;
	esac

	case $_poshli_num_scale_decimal_integer in
		*[!0]*)
			_poshli_num_scale_decimal_integer=${_poshli_num_scale_decimal_integer#"${_poshli_num_scale_decimal_integer%%[!0]*}"}
			;;
		*) _poshli_num_scale_decimal_integer=0 ;;
	esac

	_poshli_num_scale_decimal_keep=
	_poshli_num_scale_decimal_rest=$_poshli_num_scale_decimal_fraction
	_poshli_num_scale_decimal_i=0
	while [ "$_poshli_num_scale_decimal_i" -lt "$_poshli_num_scale_decimal_places" ] &&
		[ -n "$_poshli_num_scale_decimal_rest" ]; do
		_poshli_num_scale_decimal_keep=${_poshli_num_scale_decimal_keep}${_poshli_num_scale_decimal_rest%"${_poshli_num_scale_decimal_rest#?}"}
		_poshli_num_scale_decimal_rest=${_poshli_num_scale_decimal_rest#?}
		_poshli_num_scale_decimal_i=$((_poshli_num_scale_decimal_i + 1))
	done
	while [ "${#_poshli_num_scale_decimal_keep}" -lt "$_poshli_num_scale_decimal_places" ]; do
		_poshli_num_scale_decimal_keep=${_poshli_num_scale_decimal_keep}0
	done
	case $_poshli_num_scale_decimal_rest in
		*[!0]*)
			printf 'poshli: num_scale_decimal: value is not exactly representable\n' >&2
			unset _poshli_num_scale_decimal_places _poshli_num_scale_decimal_value \
				_poshli_num_scale_decimal_sign _poshli_num_scale_decimal_integer \
				_poshli_num_scale_decimal_fraction _poshli_num_scale_decimal_keep \
				_poshli_num_scale_decimal_rest _poshli_num_scale_decimal_i
			return 1
			;;
	esac

	_poshli_num_scale_decimal_result=${_poshli_num_scale_decimal_integer}${_poshli_num_scale_decimal_keep}
	case $_poshli_num_scale_decimal_result in
		*[!0]*)
			_poshli_num_scale_decimal_result=${_poshli_num_scale_decimal_result#"${_poshli_num_scale_decimal_result%%[!0]*}"}
			;;
		*) _poshli_num_scale_decimal_result=0 ;;
	esac
	if [ "$_poshli_num_scale_decimal_result" = 0 ]; then
		_poshli_num_scale_decimal_sign=
	else
		_poshli_num_scale_decimal_result=${_poshli_num_scale_decimal_sign}${_poshli_num_scale_decimal_result}
	fi

	printf '%s\n' "$_poshli_num_scale_decimal_result" || {
		printf 'poshli: num_scale_decimal: could not write result\n' >&2
		unset _poshli_num_scale_decimal_places _poshli_num_scale_decimal_value \
			_poshli_num_scale_decimal_sign _poshli_num_scale_decimal_integer \
			_poshli_num_scale_decimal_fraction _poshli_num_scale_decimal_keep \
			_poshli_num_scale_decimal_rest _poshli_num_scale_decimal_i \
			_poshli_num_scale_decimal_result
		return 1
	}
	unset _poshli_num_scale_decimal_places _poshli_num_scale_decimal_value \
		_poshli_num_scale_decimal_sign _poshli_num_scale_decimal_integer \
		_poshli_num_scale_decimal_fraction _poshli_num_scale_decimal_keep \
		_poshli_num_scale_decimal_rest _poshli_num_scale_decimal_i \
		_poshli_num_scale_decimal_result
	return 0
}

num_in_range() {
	[ $# -ge 3 ] || return 1
	num_is_integer "$1" || return 1
	num_is_integer "$2" || return 1
	num_is_integer "$3" || return 1

	_poshli_num_in_range_result=$(LC_ALL=C awk -v v="$1" -v lo="$2" -v hi="$3" '
		function cmp(x, y,   sx, sy, lx, ly) {
			x = x ""; y = y ""
			sx = 1; sy = 1
			if (substr(x, 1, 1) == "-") { sx = -1; x = substr(x, 2) }
			else if (substr(x, 1, 1) == "+") { x = substr(x, 2) }
			if (substr(y, 1, 1) == "-") { sy = -1; y = substr(y, 2) }
			else if (substr(y, 1, 1) == "+") { y = substr(y, 2) }
			sub(/^0+/, "", x); if (x == "") x = "0"
			sub(/^0+/, "", y); if (y == "") y = "0"
			if (x == "0") sx = 0
			if (y == "0") sy = 0
			if (sx != sy) return (sx < sy) ? -1 : 1
			if (sx == 0) return 0
			lx = length(x); ly = length(y)
			if (lx != ly) return (lx < ly) ? -sx : sx
			if (x == y) return 0
			return (x < y) ? -sx : sx
		}
		BEGIN {
			if (cmp(lo, hi) > 0) { print "OUT"; exit 0 }
			if (cmp(v, lo) < 0 || cmp(v, hi) > 0) { print "OUT"; exit 0 }
			print "IN"
		}' 2>/dev/null)
	_poshli_num_in_range_status=$?
	if [ "$_poshli_num_in_range_status" -ne 0 ]; then
		unset _poshli_num_in_range_result _poshli_num_in_range_status
		return 1
	fi
	case $_poshli_num_in_range_result in
		IN)
			unset _poshli_num_in_range_result _poshli_num_in_range_status
			return 0
			;;
		*)
			unset _poshli_num_in_range_result _poshli_num_in_range_status
			return 1
			;;
	esac
}

num_clamp() {
	[ $# -ge 3 ] || return 2
	num_is_integer "$1" || {
		printf 'poshli: num_clamp: invalid value\n' >&2
		return 1
	}
	num_is_integer "$2" || {
		printf 'poshli: num_clamp: invalid value\n' >&2
		return 1
	}
	num_is_integer "$3" || {
		printf 'poshli: num_clamp: invalid value\n' >&2
		return 1
	}

	_poshli_num_clamp_result=$(LC_ALL=C awk -v v="$1" -v lo="$2" -v hi="$3" '
		function cmp(x, y,   sx, sy, lx, ly) {
			x = x ""; y = y ""
			sx = 1; sy = 1
			if (substr(x, 1, 1) == "-") { sx = -1; x = substr(x, 2) }
			else if (substr(x, 1, 1) == "+") { x = substr(x, 2) }
			if (substr(y, 1, 1) == "-") { sy = -1; y = substr(y, 2) }
			else if (substr(y, 1, 1) == "+") { y = substr(y, 2) }
			sub(/^0+/, "", x); if (x == "") x = "0"
			sub(/^0+/, "", y); if (y == "") y = "0"
			if (x == "0") sx = 0
			if (y == "0") sy = 0
			if (sx != sy) return (sx < sy) ? -1 : 1
			if (sx == 0) return 0
			lx = length(x); ly = length(y)
			if (lx != ly) return (lx < ly) ? -sx : sx
			if (x == y) return 0
			return (x < y) ? -sx : sx
		}
		BEGIN {
			if (cmp(lo, hi) > 0) { print "INVALID"; exit 0 }
			sel = v
			if (cmp(v, lo) < 0) sel = lo
			else if (cmp(v, hi) > 0) sel = hi
			s = sel ""; sign = ""
			if (substr(s, 1, 1) == "-") { sign = "-"; s = substr(s, 2) }
			else if (substr(s, 1, 1) == "+") { s = substr(s, 2) }
			sub(/^0+/, "", s); if (s == "") s = "0"
			if (s == "0") sign = ""
			print sign s
		}' 2>/dev/null)
	_poshli_num_clamp_status=$?
	if [ "$_poshli_num_clamp_status" -ne 0 ]; then
		printf 'poshli: num_clamp: could not compare values\n' >&2
		unset _poshli_num_clamp_result _poshli_num_clamp_status
		return 1
	fi
	case $_poshli_num_clamp_result in
		INVALID)
			printf 'poshli: num_clamp: invalid bounds\n' >&2
			unset _poshli_num_clamp_result _poshli_num_clamp_status
			return 1
			;;
	esac
	if ! num_is_integer "$_poshli_num_clamp_result"; then
		printf 'poshli: num_clamp: could not compare values\n' >&2
		unset _poshli_num_clamp_result _poshli_num_clamp_status
		return 1
	fi

	printf '%s\n' "$_poshli_num_clamp_result" || {
		printf 'poshli: num_clamp: could not write result\n' >&2
		unset _poshli_num_clamp_result _poshli_num_clamp_status
		return 1
	}
	unset _poshli_num_clamp_result _poshli_num_clamp_status
	return 0
}

num_muldiv() {
	[ $# -ge 4 ] || return 2
	case $4 in
		trunc|floor|ceil|round) ;;
		*)
			printf 'poshli: num_muldiv: invalid mode\n' >&2
			return 1
			;;
	esac
	num_is_integer "$1" || {
		printf 'poshli: num_muldiv: invalid input\n' >&2
		return 1
	}
	num_is_integer "$2" || {
		printf 'poshli: num_muldiv: invalid input\n' >&2
		return 1
	}
	num_is_integer "$3" || {
		printf 'poshli: num_muldiv: invalid input\n' >&2
		return 1
	}

	_poshli_num_muldiv_out=$(LC_ALL=C awk -v a="$1" -v b="$2" -v c="$3" -v mode="$4" '
		BEGIN {
			if (a < -2147483647 || a > 2147483647) exit 3
			if (b < -2147483647 || b > 2147483647) exit 3
			if (c < 1 || c > 2147483647) exit 3
			p = a * b
			if (p > 4503599627370496 || p < -4503599627370496) exit 4
			q = int(p / c)
			r = p - q * c
			if (p >= 0) {
				if (r < 0) { q--; r += c }
				else if (r >= c) { q++; r -= c }
			} else {
				if (r > 0) { q++; r -= c }
				else if (r <= -c) { q--; r += c }
			}
			if (mode == "trunc") { }
			else if (mode == "floor") { if (p < 0 && r != 0) q-- }
			else if (mode == "ceil")  { if (p > 0 && r != 0) q++ }
			else if (mode == "round") {
				ar = (r < 0) ? -r : r
				if (2 * ar >= c) { if (p < 0) q--; else q++ }
			}
			else exit 6
			if (q > 2147483647 || q < -2147483647) exit 5
			if (q == 0) q = 0
			printf "%.0f\n", q
		}' 2>/dev/null)
	_poshli_num_muldiv_status=$?

	case $_poshli_num_muldiv_status in
		0) ;;
		3)
			printf 'poshli: num_muldiv: operand out of range\n' >&2
			unset _poshli_num_muldiv_out _poshli_num_muldiv_status
			return 1
			;;
		4)
			printf 'poshli: num_muldiv: product out of range\n' >&2
			unset _poshli_num_muldiv_out _poshli_num_muldiv_status
			return 1
			;;
		5)
			printf 'poshli: num_muldiv: result out of range\n' >&2
			unset _poshli_num_muldiv_out _poshli_num_muldiv_status
			return 1
			;;
		6)
			printf 'poshli: num_muldiv: invalid mode\n' >&2
			unset _poshli_num_muldiv_out _poshli_num_muldiv_status
			return 1
			;;
		*)
			printf 'poshli: num_muldiv: could not compute\n' >&2
			unset _poshli_num_muldiv_out _poshli_num_muldiv_status
			return 1
			;;
	esac

	if ! num_is_integer "$_poshli_num_muldiv_out"; then
		printf 'poshli: num_muldiv: could not compute\n' >&2
		unset _poshli_num_muldiv_out _poshli_num_muldiv_status
		return 1
	fi

	printf '%s\n' "$_poshli_num_muldiv_out" || {
		printf 'poshli: num_muldiv: could not write result\n' >&2
		unset _poshli_num_muldiv_out _poshli_num_muldiv_status
		return 1
	}
	unset _poshli_num_muldiv_out _poshli_num_muldiv_status
	return 0
}

fi

if [ -z "${_POSHLI_FS_LOADED+x}" ]; then
_POSHLI_FS_LOADED=1

fs_is_file() {
	[ $# -ge 1 ] || return 1
	[ -f "$1" ]
}

fs_is_dir() {
	[ $# -ge 1 ] || return 1
	[ -d "$1" ]
}

fs_is_readable() {
	[ $# -ge 1 ] || return 1
	[ -r "$1" ]
}

fs_is_writable() {
	[ $# -ge 1 ] || return 1
	[ -w "$1" ]
}

fs_is_exec() {
	[ $# -ge 1 ] || return 1
	[ -x "$1" ]
}

fs_is_empty_file() {
	[ $# -ge 1 ] || return 1
	[ -f "$1" ] && [ ! -s "$1" ]
}

fs_is_plain_text() {
	[ $# -ge 1 ] || return 2
	[ -f "$1" ] && [ -r "$1" ] || return 1

	case $1 in -*) set -- "./$1" ;; esac

	_poshli_fs_is_plain_text_raw=$(LC_ALL=C od -A n -v -t u1 -N 4096 "$1" 2>/dev/null)
	_poshli_fs_is_plain_text_status=$?
	if [ "$_poshli_fs_is_plain_text_status" -ne 0 ]; then
		printf 'poshli: fs_is_plain_text: could not read file\n' >&2
		unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status
		return 1
	fi

	if [ -s "$1" ] && [ -z "$_poshli_fs_is_plain_text_raw" ]; then
		printf 'poshli: fs_is_plain_text: could not read file\n' >&2
		unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status
		return 1
	fi

	_poshli_fs_is_plain_text_result=$(printf '%s\n' "$_poshli_fs_is_plain_text_raw" | LC_ALL=C awk '
		BEGIN {
			ok = 1
			need = 0
			n = 0
			nlo = 128
			nhi = 191
		}
		{
			for (i = 1; i <= NF; i++) {
				if (!ok) continue
				b = $i + 0
				n++
				if (need > 0) {
					if (b < nlo || b > nhi) { ok = 0; continue }
					cp = cp * 64 + (b - 128)
					need--
					if (need == 0) {
						if (cp >= 128 && cp <= 159) ok = 0
					} else { nlo = 128; nhi = 191 }
					continue
				}
				if (b < 128) {
					if (b == 9 || b == 10 || b == 13 || (b >= 32 && b <= 126)) continue
					ok = 0
					continue
				}
				if (b < 194) { ok = 0; continue }
				if (b < 224) { cp = b - 192; need = 1; nlo = 128; nhi = 191; continue }
				if (b == 224) { cp = 0; need = 2; nlo = 160; nhi = 191; continue }
				if (b < 237) { cp = b - 224; need = 2; nlo = 128; nhi = 191; continue }
				if (b == 237) { cp = 13; need = 2; nlo = 128; nhi = 159; continue }
				if (b < 240) { cp = b - 224; need = 2; nlo = 128; nhi = 191; continue }
				if (b == 240) { cp = 0; need = 3; nlo = 144; nhi = 191; continue }
				if (b < 244) { cp = b - 240; need = 3; nlo = 128; nhi = 191; continue }
				if (b == 244) { cp = 4; need = 3; nlo = 128; nhi = 143; continue }
				ok = 0
			}
		}
		END {
			if (ok && (need == 0 || n == 4096)) print "VALID"
			else print "INVALID"
			exit 0
		}
	' 2>/dev/null)
	_poshli_fs_is_plain_text_status=$?

	if [ "$_poshli_fs_is_plain_text_status" -ne 0 ]; then
		printf 'poshli: fs_is_plain_text: could not validate content\n' >&2
		unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
		return 1
	fi

	case $_poshli_fs_is_plain_text_result in
		VALID)
			unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
			return 0
			;;
		INVALID)
			unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
			return 1
			;;
		*)
			printf 'poshli: fs_is_plain_text: could not validate content\n' >&2
			unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
			return 1
			;;
	esac
}

fs_is_world_writable() {
	[ $# -ge 1 ] || return 2
	case $1 in -*) set -- "./$1" ;; esac
	[ -f "$1" ] || [ -d "$1" ] || return 1

	_poshli_fs_is_world_writable_out=$(LC_ALL=C command ls -ldL "$1" 2>/dev/null)
	_poshli_fs_is_world_writable_status=$?
	if [ "$_poshli_fs_is_world_writable_status" -ne 0 ]; then
		printf 'poshli: fs_is_world_writable: could not read file mode\n' >&2
		unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status
		return 1
	fi

	_poshli_fs_is_world_writable_mode=${_poshli_fs_is_world_writable_out%"${_poshli_fs_is_world_writable_out#??????????}"}
	case $_poshli_fs_is_world_writable_mode in
		[-dlbcps][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT])
			;;
		*)
			printf 'poshli: fs_is_world_writable: could not read file mode\n' >&2
			unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status \
				_poshli_fs_is_world_writable_mode
			return 1
			;;
	esac

	case $_poshli_fs_is_world_writable_mode in
		????????w*)
			unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status \
				_poshli_fs_is_world_writable_mode
			return 0
			;;
	esac

	unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status \
		_poshli_fs_is_world_writable_mode
	return 1
}

fs_is_owned_by_current_user() {
	[ $# -ge 1 ] || return 2
	case $1 in -*) set -- "./$1" ;; esac
	[ -f "$1" ] || [ -d "$1" ] || return 1

	_poshli_fs_is_owned_by_current_user_uid=$(command id -u 2>/dev/null)
	_poshli_fs_is_owned_by_current_user_status=$?
	if [ "$_poshli_fs_is_owned_by_current_user_status" -ne 0 ]; then
		printf 'poshli: fs_is_owned_by_current_user: could not read user id\n' >&2
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status
		return 1
	fi
	case $_poshli_fs_is_owned_by_current_user_uid in
		"" | *[!0123456789]*)
			printf 'poshli: fs_is_owned_by_current_user: could not read user id\n' >&2
			unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status
			return 1
			;;
	esac

	_poshli_fs_is_owned_by_current_user_line=$(LC_ALL=C command ls -nldL "$1" 2>/dev/null)
	_poshli_fs_is_owned_by_current_user_status=$?
	if [ "$_poshli_fs_is_owned_by_current_user_status" -ne 0 ]; then
		printf 'poshli: fs_is_owned_by_current_user: could not read file owner\n' >&2
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
			_poshli_fs_is_owned_by_current_user_line
		return 1
	fi
	_poshli_fs_is_owned_by_current_user_owner=$(
		printf '%s\n' "$_poshli_fs_is_owned_by_current_user_line" |
			LC_ALL=C awk 'NR == 1 { print $3 }' 2>/dev/null
	)
	_poshli_fs_is_owned_by_current_user_status=$?
	if [ "$_poshli_fs_is_owned_by_current_user_status" -ne 0 ]; then
		printf 'poshli: fs_is_owned_by_current_user: could not read file owner\n' >&2
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
			_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
		return 1
	fi
	case $_poshli_fs_is_owned_by_current_user_owner in
		"" | *[!0123456789]*)
			printf 'poshli: fs_is_owned_by_current_user: could not read file owner\n' >&2
			unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
				_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
			return 1
			;;
	esac
	if [ "$_poshli_fs_is_owned_by_current_user_owner" = \
		"$_poshli_fs_is_owned_by_current_user_uid" ]; then
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
			_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
		return 0
	fi
	unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
		_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
	return 1
}

fs_mode_allows() {
	[ $# -ge 3 ] || return 2
	case $2 in
		user|group|other) ;;
		*)
			printf 'poshli: fs_mode_allows: invalid class\n' >&2
			return 1
			;;
	esac
	case $3 in
		r|w|x) ;;
		*)
			printf 'poshli: fs_mode_allows: invalid permission\n' >&2
			return 1
			;;
	esac
	case $1 in -*) set -- "./$1" "$2" "$3" ;; esac
	[ -f "$1" ] || [ -d "$1" ] || return 1

	_poshli_fs_mode_allows_line=$(LC_ALL=C command ls -ldL "$1" 2>/dev/null)
	_poshli_fs_mode_allows_status=$?
	if [ "$_poshli_fs_mode_allows_status" -ne 0 ]; then
		printf 'poshli: fs_mode_allows: could not read file mode\n' >&2
		unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status
		return 1
	fi
	_poshli_fs_mode_allows_mode=${_poshli_fs_mode_allows_line%"${_poshli_fs_mode_allows_line#??????????}"}
	case $_poshli_fs_mode_allows_mode in
		[-dlbcps][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT])
			;;
		*)
			printf 'poshli: fs_mode_allows: could not read file mode\n' >&2
			unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status \
				_poshli_fs_mode_allows_mode
			return 1
			;;
	esac

	case $2:$3:$_poshli_fs_mode_allows_mode in
		user:r:?r*|user:w:??w*|user:x:???[xst]*|\
		group:r:????r*|group:w:?????w*|group:x:??????[xst]*|\
		other:r:???????r*|other:w:????????w*|other:x:?????????[xst]*)
			unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status \
				_poshli_fs_mode_allows_mode
			return 0
			;;
	esac
	unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status \
		_poshli_fs_mode_allows_mode
	return 1
}
fi

if [ -z "${_POSHLI_SYSTEM_LOADED+x}" ]; then
_POSHLI_SYSTEM_LOADED=1

_POSHLI_SYSTEM_CR=$(printf '\r')

system_is_root() {
	_poshli_system_is_root_uid=$(command id -u 2>/dev/null) || {
		unset _poshli_system_is_root_uid
		return 1
	}
	if [ "$_poshli_system_is_root_uid" = 0 ]; then
		unset _poshli_system_is_root_uid
		return 0
	fi
	unset _poshli_system_is_root_uid
	return 1
}

system_has_command() {
	[ $# -ge 1 ] || return 1
	case $1 in
	''|-*) return 1 ;;
	esac
	command -v "$1" >/dev/null 2>&1 || return 1
	return 0
}

system_tmpdir() {
	if [ -n "${TMPDIR:-}" ]; then
		_poshli_system_tmpdir_path=$TMPDIR
	else
		_poshli_system_tmpdir_path=/tmp
	fi

	case $_poshli_system_tmpdir_path in
	/*) ;;
	*)
		printf 'poshli: system_tmpdir: TMPDIR must be an absolute path\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
		;;
	esac

	case $_poshli_system_tmpdir_path in
	*'
'*|*"$_POSHLI_SYSTEM_CR"*)
		printf 'poshli: system_tmpdir: TMPDIR contains a line break\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
		;;
	esac

	if [ ! -d "$_poshli_system_tmpdir_path" ] ||
		[ ! -w "$_poshli_system_tmpdir_path" ] ||
		[ ! -x "$_poshli_system_tmpdir_path" ]; then
		printf 'poshli: system_tmpdir: no usable temporary directory\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
	fi

	if ! printf '%s\n' "$_poshli_system_tmpdir_path"; then
		printf 'poshli: system_tmpdir: could not write result\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
	fi

	unset _poshli_system_tmpdir_path
	return 0
}

fi

if [ -z "${_POSHLI_CASE_LOADED+x}" ]; then
_POSHLI_CASE_LOADED=1

_POSHLI_CASE_LOWER='D 0041 005A 32
D 00C0 00D6 32
D 00D8 00DE 32
D 0189 018A 205
D 01B1 01B2 217
D 0388 038A 37
D 038E 038F 63
D 0391 03A1 32
D 03A3 03AB 32
D 03FD 03FF -130
D 0400 040F 80
D 0410 042F 32
D 0531 0556 48
D 10A0 10C5 7264
D 13A0 13EF 38864
D 13F0 13F5 8
D 1C90 1CBA -3008
D 1CBD 1CBF -3008
D 1F08 1F0F -8
D 1F18 1F1D -8
D 1F28 1F2F -8
D 1F38 1F3F -8
D 1F48 1F4D -8
D 1F68 1F6F -8
D 1F88 1F8F -8
D 1F98 1F9F -8
D 1FA8 1FAF -8
D 1FB8 1FB9 -8
D 1FBA 1FBB -74
D 1FC8 1FCB -86
D 1FD8 1FD9 -8
D 1FDA 1FDB -100
D 1FE8 1FE9 -8
D 1FEA 1FEB -112
D 1FF8 1FF9 -128
D 1FFA 1FFB -126
D 2160 216F 16
D 24B6 24CF 26
D 2C00 2C2F 48
D 2C7E 2C7F -10815
D FF21 FF3A 32
D 10400 10427 40
D 104B0 104D3 40
D 10570 1057A 39
D 1057C 1058A 39
D 1058C 10592 39
D 10594 10595 39
D 10C80 10CB2 64
D 118A0 118BF 32
D 16E40 16E5F 32
D 1E900 1E921 34
E 0100 0101
E 0102 0103
E 0104 0105
E 0106 0107
E 0108 0109
E 010A 010B
E 010C 010D
E 010E 010F
E 0110 0111
E 0112 0113
E 0114 0115
E 0116 0117
E 0118 0119
E 011A 011B
E 011C 011D
E 011E 011F
E 0120 0121
E 0122 0123
E 0124 0125
E 0126 0127
E 0128 0129
E 012A 012B
E 012C 012D
E 012E 012F
E 0132 0133
E 0134 0135
E 0136 0137
E 0139 013A
E 013B 013C
E 013D 013E
E 013F 0140
E 0141 0142
E 0143 0144
E 0145 0146
E 0147 0148
E 014A 014B
E 014C 014D
E 014E 014F
E 0150 0151
E 0152 0153
E 0154 0155
E 0156 0157
E 0158 0159
E 015A 015B
E 015C 015D
E 015E 015F
E 0160 0161
E 0162 0163
E 0164 0165
E 0166 0167
E 0168 0169
E 016A 016B
E 016C 016D
E 016E 016F
E 0170 0171
E 0172 0173
E 0174 0175
E 0176 0177
E 0178 00FF
E 0179 017A
E 017B 017C
E 017D 017E
E 0181 0253
E 0182 0183
E 0184 0185
E 0186 0254
E 0187 0188
E 018B 018C
E 018E 01DD
E 018F 0259
E 0190 025B
E 0191 0192
E 0193 0260
E 0194 0263
E 0196 0269
E 0197 0268
E 0198 0199
E 019C 026F
E 019D 0272
E 019F 0275
E 01A0 01A1
E 01A2 01A3
E 01A4 01A5
E 01A6 0280
E 01A7 01A8
E 01A9 0283
E 01AC 01AD
E 01AE 0288
E 01AF 01B0
E 01B3 01B4
E 01B5 01B6
E 01B7 0292
E 01B8 01B9
E 01BC 01BD
E 01C4 01C6
E 01C5 01C6
E 01C7 01C9
E 01C8 01C9
E 01CA 01CC
E 01CB 01CC
E 01CD 01CE
E 01CF 01D0
E 01D1 01D2
E 01D3 01D4
E 01D5 01D6
E 01D7 01D8
E 01D9 01DA
E 01DB 01DC
E 01DE 01DF
E 01E0 01E1
E 01E2 01E3
E 01E4 01E5
E 01E6 01E7
E 01E8 01E9
E 01EA 01EB
E 01EC 01ED
E 01EE 01EF
E 01F1 01F3
E 01F2 01F3
E 01F4 01F5
E 01F6 0195
E 01F7 01BF
E 01F8 01F9
E 01FA 01FB
E 01FC 01FD
E 01FE 01FF
E 0200 0201
E 0202 0203
E 0204 0205
E 0206 0207
E 0208 0209
E 020A 020B
E 020C 020D
E 020E 020F
E 0210 0211
E 0212 0213
E 0214 0215
E 0216 0217
E 0218 0219
E 021A 021B
E 021C 021D
E 021E 021F
E 0220 019E
E 0222 0223
E 0224 0225
E 0226 0227
E 0228 0229
E 022A 022B
E 022C 022D
E 022E 022F
E 0230 0231
E 0232 0233
E 023A 2C65
E 023B 023C
E 023D 019A
E 023E 2C66
E 0241 0242
E 0243 0180
E 0244 0289
E 0245 028C
E 0246 0247
E 0248 0249
E 024A 024B
E 024C 024D
E 024E 024F
E 0370 0371
E 0372 0373
E 0376 0377
E 037F 03F3
E 0386 03AC
E 038C 03CC
E 03CF 03D7
E 03D8 03D9
E 03DA 03DB
E 03DC 03DD
E 03DE 03DF
E 03E0 03E1
E 03E2 03E3
E 03E4 03E5
E 03E6 03E7
E 03E8 03E9
E 03EA 03EB
E 03EC 03ED
E 03EE 03EF
E 03F4 03B8
E 03F7 03F8
E 03F9 03F2
E 03FA 03FB
E 0460 0461
E 0462 0463
E 0464 0465
E 0466 0467
E 0468 0469
E 046A 046B
E 046C 046D
E 046E 046F
E 0470 0471
E 0472 0473
E 0474 0475
E 0476 0477
E 0478 0479
E 047A 047B
E 047C 047D
E 047E 047F
E 0480 0481
E 048A 048B
E 048C 048D
E 048E 048F
E 0490 0491
E 0492 0493
E 0494 0495
E 0496 0497
E 0498 0499
E 049A 049B
E 049C 049D
E 049E 049F
E 04A0 04A1
E 04A2 04A3
E 04A4 04A5
E 04A6 04A7
E 04A8 04A9
E 04AA 04AB
E 04AC 04AD
E 04AE 04AF
E 04B0 04B1
E 04B2 04B3
E 04B4 04B5
E 04B6 04B7
E 04B8 04B9
E 04BA 04BB
E 04BC 04BD
E 04BE 04BF
E 04C0 04CF
E 04C1 04C2
E 04C3 04C4
E 04C5 04C6
E 04C7 04C8
E 04C9 04CA
E 04CB 04CC
E 04CD 04CE
E 04D0 04D1
E 04D2 04D3
E 04D4 04D5
E 04D6 04D7
E 04D8 04D9
E 04DA 04DB
E 04DC 04DD
E 04DE 04DF
E 04E0 04E1
E 04E2 04E3
E 04E4 04E5
E 04E6 04E7
E 04E8 04E9
E 04EA 04EB
E 04EC 04ED
E 04EE 04EF
E 04F0 04F1
E 04F2 04F3
E 04F4 04F5
E 04F6 04F7
E 04F8 04F9
E 04FA 04FB
E 04FC 04FD
E 04FE 04FF
E 0500 0501
E 0502 0503
E 0504 0505
E 0506 0507
E 0508 0509
E 050A 050B
E 050C 050D
E 050E 050F
E 0510 0511
E 0512 0513
E 0514 0515
E 0516 0517
E 0518 0519
E 051A 051B
E 051C 051D
E 051E 051F
E 0520 0521
E 0522 0523
E 0524 0525
E 0526 0527
E 0528 0529
E 052A 052B
E 052C 052D
E 052E 052F
E 10C7 2D27
E 10CD 2D2D
E 1E00 1E01
E 1E02 1E03
E 1E04 1E05
E 1E06 1E07
E 1E08 1E09
E 1E0A 1E0B
E 1E0C 1E0D
E 1E0E 1E0F
E 1E10 1E11
E 1E12 1E13
E 1E14 1E15
E 1E16 1E17
E 1E18 1E19
E 1E1A 1E1B
E 1E1C 1E1D
E 1E1E 1E1F
E 1E20 1E21
E 1E22 1E23
E 1E24 1E25
E 1E26 1E27
E 1E28 1E29
E 1E2A 1E2B
E 1E2C 1E2D
E 1E2E 1E2F
E 1E30 1E31
E 1E32 1E33
E 1E34 1E35
E 1E36 1E37
E 1E38 1E39
E 1E3A 1E3B
E 1E3C 1E3D
E 1E3E 1E3F
E 1E40 1E41
E 1E42 1E43
E 1E44 1E45
E 1E46 1E47
E 1E48 1E49
E 1E4A 1E4B
E 1E4C 1E4D
E 1E4E 1E4F
E 1E50 1E51
E 1E52 1E53
E 1E54 1E55
E 1E56 1E57
E 1E58 1E59
E 1E5A 1E5B
E 1E5C 1E5D
E 1E5E 1E5F
E 1E60 1E61
E 1E62 1E63
E 1E64 1E65
E 1E66 1E67
E 1E68 1E69
E 1E6A 1E6B
E 1E6C 1E6D
E 1E6E 1E6F
E 1E70 1E71
E 1E72 1E73
E 1E74 1E75
E 1E76 1E77
E 1E78 1E79
E 1E7A 1E7B
E 1E7C 1E7D
E 1E7E 1E7F
E 1E80 1E81
E 1E82 1E83
E 1E84 1E85
E 1E86 1E87
E 1E88 1E89
E 1E8A 1E8B
E 1E8C 1E8D
E 1E8E 1E8F
E 1E90 1E91
E 1E92 1E93
E 1E94 1E95
E 1E9E 00DF
E 1EA0 1EA1
E 1EA2 1EA3
E 1EA4 1EA5
E 1EA6 1EA7
E 1EA8 1EA9
E 1EAA 1EAB
E 1EAC 1EAD
E 1EAE 1EAF
E 1EB0 1EB1
E 1EB2 1EB3
E 1EB4 1EB5
E 1EB6 1EB7
E 1EB8 1EB9
E 1EBA 1EBB
E 1EBC 1EBD
E 1EBE 1EBF
E 1EC0 1EC1
E 1EC2 1EC3
E 1EC4 1EC5
E 1EC6 1EC7
E 1EC8 1EC9
E 1ECA 1ECB
E 1ECC 1ECD
E 1ECE 1ECF
E 1ED0 1ED1
E 1ED2 1ED3
E 1ED4 1ED5
E 1ED6 1ED7
E 1ED8 1ED9
E 1EDA 1EDB
E 1EDC 1EDD
E 1EDE 1EDF
E 1EE0 1EE1
E 1EE2 1EE3
E 1EE4 1EE5
E 1EE6 1EE7
E 1EE8 1EE9
E 1EEA 1EEB
E 1EEC 1EED
E 1EEE 1EEF
E 1EF0 1EF1
E 1EF2 1EF3
E 1EF4 1EF5
E 1EF6 1EF7
E 1EF8 1EF9
E 1EFA 1EFB
E 1EFC 1EFD
E 1EFE 1EFF
E 1F59 1F51
E 1F5B 1F53
E 1F5D 1F55
E 1F5F 1F57
E 1FBC 1FB3
E 1FCC 1FC3
E 1FEC 1FE5
E 1FFC 1FF3
E 2126 03C9
E 212A 006B
E 212B 00E5
E 2132 214E
E 2183 2184
E 2C60 2C61
E 2C62 026B
E 2C63 1D7D
E 2C64 027D
E 2C67 2C68
E 2C69 2C6A
E 2C6B 2C6C
E 2C6D 0251
E 2C6E 0271
E 2C6F 0250
E 2C70 0252
E 2C72 2C73
E 2C75 2C76
E 2C80 2C81
E 2C82 2C83
E 2C84 2C85
E 2C86 2C87
E 2C88 2C89
E 2C8A 2C8B
E 2C8C 2C8D
E 2C8E 2C8F
E 2C90 2C91
E 2C92 2C93
E 2C94 2C95
E 2C96 2C97
E 2C98 2C99
E 2C9A 2C9B
E 2C9C 2C9D
E 2C9E 2C9F
E 2CA0 2CA1
E 2CA2 2CA3
E 2CA4 2CA5
E 2CA6 2CA7
E 2CA8 2CA9
E 2CAA 2CAB
E 2CAC 2CAD
E 2CAE 2CAF
E 2CB0 2CB1
E 2CB2 2CB3
E 2CB4 2CB5
E 2CB6 2CB7
E 2CB8 2CB9
E 2CBA 2CBB
E 2CBC 2CBD
E 2CBE 2CBF
E 2CC0 2CC1
E 2CC2 2CC3
E 2CC4 2CC5
E 2CC6 2CC7
E 2CC8 2CC9
E 2CCA 2CCB
E 2CCC 2CCD
E 2CCE 2CCF
E 2CD0 2CD1
E 2CD2 2CD3
E 2CD4 2CD5
E 2CD6 2CD7
E 2CD8 2CD9
E 2CDA 2CDB
E 2CDC 2CDD
E 2CDE 2CDF
E 2CE0 2CE1
E 2CE2 2CE3
E 2CEB 2CEC
E 2CED 2CEE
E 2CF2 2CF3
E A640 A641
E A642 A643
E A644 A645
E A646 A647
E A648 A649
E A64A A64B
E A64C A64D
E A64E A64F
E A650 A651
E A652 A653
E A654 A655
E A656 A657
E A658 A659
E A65A A65B
E A65C A65D
E A65E A65F
E A660 A661
E A662 A663
E A664 A665
E A666 A667
E A668 A669
E A66A A66B
E A66C A66D
E A680 A681
E A682 A683
E A684 A685
E A686 A687
E A688 A689
E A68A A68B
E A68C A68D
E A68E A68F
E A690 A691
E A692 A693
E A694 A695
E A696 A697
E A698 A699
E A69A A69B
E A722 A723
E A724 A725
E A726 A727
E A728 A729
E A72A A72B
E A72C A72D
E A72E A72F
E A732 A733
E A734 A735
E A736 A737
E A738 A739
E A73A A73B
E A73C A73D
E A73E A73F
E A740 A741
E A742 A743
E A744 A745
E A746 A747
E A748 A749
E A74A A74B
E A74C A74D
E A74E A74F
E A750 A751
E A752 A753
E A754 A755
E A756 A757
E A758 A759
E A75A A75B
E A75C A75D
E A75E A75F
E A760 A761
E A762 A763
E A764 A765
E A766 A767
E A768 A769
E A76A A76B
E A76C A76D
E A76E A76F
E A779 A77A
E A77B A77C
E A77D 1D79
E A77E A77F
E A780 A781
E A782 A783
E A784 A785
E A786 A787
E A78B A78C
E A78D 0265
E A790 A791
E A792 A793
E A796 A797
E A798 A799
E A79A A79B
E A79C A79D
E A79E A79F
E A7A0 A7A1
E A7A2 A7A3
E A7A4 A7A5
E A7A6 A7A7
E A7A8 A7A9
E A7AA 0266
E A7AB 025C
E A7AC 0261
E A7AD 026C
E A7AE 026A
E A7B0 029E
E A7B1 0287
E A7B2 029D
E A7B3 AB53
E A7B4 A7B5
E A7B6 A7B7
E A7B8 A7B9
E A7BA A7BB
E A7BC A7BD
E A7BE A7BF
E A7C0 A7C1
E A7C2 A7C3
E A7C4 A794
E A7C5 0282
E A7C6 1D8E
E A7C7 A7C8
E A7C9 A7CA
E A7D0 A7D1
E A7D6 A7D7
E A7D8 A7D9
E A7F5 A7F6
X 0130 0069 0307'
_POSHLI_CASE_UPPER='D 0061 007A -32
D 00E0 00F6 -32
D 00F8 00FE -32
D 023F 0240 10815
D 0256 0257 -205
D 028A 028B -217
D 037B 037D 130
D 03AD 03AF -37
D 03B1 03C1 -32
D 03C3 03CB -32
D 03CD 03CE -63
D 0430 044F -32
D 0450 045F -80
D 0561 0586 -48
D 10D0 10FA 3008
D 10FD 10FF 3008
D 13F8 13FD -8
D 1C83 1C84 -6242
D 1F00 1F07 8
D 1F10 1F15 8
D 1F20 1F27 8
D 1F30 1F37 8
D 1F40 1F45 8
D 1F60 1F67 8
D 1F70 1F71 74
D 1F72 1F75 86
D 1F76 1F77 100
D 1F78 1F79 128
D 1F7A 1F7B 112
D 1F7C 1F7D 126
D 1FB0 1FB1 8
D 1FD0 1FD1 8
D 1FE0 1FE1 8
D 2170 217F -16
D 24D0 24E9 -26
D 2C30 2C5F -48
D 2D00 2D25 -7264
D AB70 ABBF -38864
D FF41 FF5A -32
D 10428 1044F -40
D 104D8 104FB -40
D 10597 105A1 -39
D 105A3 105B1 -39
D 105B3 105B9 -39
D 105BB 105BC -39
D 10CC0 10CF2 -64
D 118C0 118DF -32
D 16E60 16E7F -32
D 1E922 1E943 -34
E 00B5 039C
E 00FF 0178
E 0101 0100
E 0103 0102
E 0105 0104
E 0107 0106
E 0109 0108
E 010B 010A
E 010D 010C
E 010F 010E
E 0111 0110
E 0113 0112
E 0115 0114
E 0117 0116
E 0119 0118
E 011B 011A
E 011D 011C
E 011F 011E
E 0121 0120
E 0123 0122
E 0125 0124
E 0127 0126
E 0129 0128
E 012B 012A
E 012D 012C
E 012F 012E
E 0131 0049
E 0133 0132
E 0135 0134
E 0137 0136
E 013A 0139
E 013C 013B
E 013E 013D
E 0140 013F
E 0142 0141
E 0144 0143
E 0146 0145
E 0148 0147
E 014B 014A
E 014D 014C
E 014F 014E
E 0151 0150
E 0153 0152
E 0155 0154
E 0157 0156
E 0159 0158
E 015B 015A
E 015D 015C
E 015F 015E
E 0161 0160
E 0163 0162
E 0165 0164
E 0167 0166
E 0169 0168
E 016B 016A
E 016D 016C
E 016F 016E
E 0171 0170
E 0173 0172
E 0175 0174
E 0177 0176
E 017A 0179
E 017C 017B
E 017E 017D
E 017F 0053
E 0180 0243
E 0183 0182
E 0185 0184
E 0188 0187
E 018C 018B
E 0192 0191
E 0195 01F6
E 0199 0198
E 019A 023D
E 019E 0220
E 01A1 01A0
E 01A3 01A2
E 01A5 01A4
E 01A8 01A7
E 01AD 01AC
E 01B0 01AF
E 01B4 01B3
E 01B6 01B5
E 01B9 01B8
E 01BD 01BC
E 01BF 01F7
E 01C5 01C4
E 01C6 01C4
E 01C8 01C7
E 01C9 01C7
E 01CB 01CA
E 01CC 01CA
E 01CE 01CD
E 01D0 01CF
E 01D2 01D1
E 01D4 01D3
E 01D6 01D5
E 01D8 01D7
E 01DA 01D9
E 01DC 01DB
E 01DD 018E
E 01DF 01DE
E 01E1 01E0
E 01E3 01E2
E 01E5 01E4
E 01E7 01E6
E 01E9 01E8
E 01EB 01EA
E 01ED 01EC
E 01EF 01EE
E 01F2 01F1
E 01F3 01F1
E 01F5 01F4
E 01F9 01F8
E 01FB 01FA
E 01FD 01FC
E 01FF 01FE
E 0201 0200
E 0203 0202
E 0205 0204
E 0207 0206
E 0209 0208
E 020B 020A
E 020D 020C
E 020F 020E
E 0211 0210
E 0213 0212
E 0215 0214
E 0217 0216
E 0219 0218
E 021B 021A
E 021D 021C
E 021F 021E
E 0223 0222
E 0225 0224
E 0227 0226
E 0229 0228
E 022B 022A
E 022D 022C
E 022F 022E
E 0231 0230
E 0233 0232
E 023C 023B
E 0242 0241
E 0247 0246
E 0249 0248
E 024B 024A
E 024D 024C
E 024F 024E
E 0250 2C6F
E 0251 2C6D
E 0252 2C70
E 0253 0181
E 0254 0186
E 0259 018F
E 025B 0190
E 025C A7AB
E 0260 0193
E 0261 A7AC
E 0263 0194
E 0265 A78D
E 0266 A7AA
E 0268 0197
E 0269 0196
E 026A A7AE
E 026B 2C62
E 026C A7AD
E 026F 019C
E 0271 2C6E
E 0272 019D
E 0275 019F
E 027D 2C64
E 0280 01A6
E 0282 A7C5
E 0283 01A9
E 0287 A7B1
E 0288 01AE
E 0289 0244
E 028C 0245
E 0292 01B7
E 029D A7B2
E 029E A7B0
E 0345 0399
E 0371 0370
E 0373 0372
E 0377 0376
E 03AC 0386
E 03C2 03A3
E 03CC 038C
E 03D0 0392
E 03D1 0398
E 03D5 03A6
E 03D6 03A0
E 03D7 03CF
E 03D9 03D8
E 03DB 03DA
E 03DD 03DC
E 03DF 03DE
E 03E1 03E0
E 03E3 03E2
E 03E5 03E4
E 03E7 03E6
E 03E9 03E8
E 03EB 03EA
E 03ED 03EC
E 03EF 03EE
E 03F0 039A
E 03F1 03A1
E 03F2 03F9
E 03F3 037F
E 03F5 0395
E 03F8 03F7
E 03FB 03FA
E 0461 0460
E 0463 0462
E 0465 0464
E 0467 0466
E 0469 0468
E 046B 046A
E 046D 046C
E 046F 046E
E 0471 0470
E 0473 0472
E 0475 0474
E 0477 0476
E 0479 0478
E 047B 047A
E 047D 047C
E 047F 047E
E 0481 0480
E 048B 048A
E 048D 048C
E 048F 048E
E 0491 0490
E 0493 0492
E 0495 0494
E 0497 0496
E 0499 0498
E 049B 049A
E 049D 049C
E 049F 049E
E 04A1 04A0
E 04A3 04A2
E 04A5 04A4
E 04A7 04A6
E 04A9 04A8
E 04AB 04AA
E 04AD 04AC
E 04AF 04AE
E 04B1 04B0
E 04B3 04B2
E 04B5 04B4
E 04B7 04B6
E 04B9 04B8
E 04BB 04BA
E 04BD 04BC
E 04BF 04BE
E 04C2 04C1
E 04C4 04C3
E 04C6 04C5
E 04C8 04C7
E 04CA 04C9
E 04CC 04CB
E 04CE 04CD
E 04CF 04C0
E 04D1 04D0
E 04D3 04D2
E 04D5 04D4
E 04D7 04D6
E 04D9 04D8
E 04DB 04DA
E 04DD 04DC
E 04DF 04DE
E 04E1 04E0
E 04E3 04E2
E 04E5 04E4
E 04E7 04E6
E 04E9 04E8
E 04EB 04EA
E 04ED 04EC
E 04EF 04EE
E 04F1 04F0
E 04F3 04F2
E 04F5 04F4
E 04F7 04F6
E 04F9 04F8
E 04FB 04FA
E 04FD 04FC
E 04FF 04FE
E 0501 0500
E 0503 0502
E 0505 0504
E 0507 0506
E 0509 0508
E 050B 050A
E 050D 050C
E 050F 050E
E 0511 0510
E 0513 0512
E 0515 0514
E 0517 0516
E 0519 0518
E 051B 051A
E 051D 051C
E 051F 051E
E 0521 0520
E 0523 0522
E 0525 0524
E 0527 0526
E 0529 0528
E 052B 052A
E 052D 052C
E 052F 052E
E 1C80 0412
E 1C81 0414
E 1C82 041E
E 1C85 0422
E 1C86 042A
E 1C87 0462
E 1C88 A64A
E 1D79 A77D
E 1D7D 2C63
E 1D8E A7C6
E 1E01 1E00
E 1E03 1E02
E 1E05 1E04
E 1E07 1E06
E 1E09 1E08
E 1E0B 1E0A
E 1E0D 1E0C
E 1E0F 1E0E
E 1E11 1E10
E 1E13 1E12
E 1E15 1E14
E 1E17 1E16
E 1E19 1E18
E 1E1B 1E1A
E 1E1D 1E1C
E 1E1F 1E1E
E 1E21 1E20
E 1E23 1E22
E 1E25 1E24
E 1E27 1E26
E 1E29 1E28
E 1E2B 1E2A
E 1E2D 1E2C
E 1E2F 1E2E
E 1E31 1E30
E 1E33 1E32
E 1E35 1E34
E 1E37 1E36
E 1E39 1E38
E 1E3B 1E3A
E 1E3D 1E3C
E 1E3F 1E3E
E 1E41 1E40
E 1E43 1E42
E 1E45 1E44
E 1E47 1E46
E 1E49 1E48
E 1E4B 1E4A
E 1E4D 1E4C
E 1E4F 1E4E
E 1E51 1E50
E 1E53 1E52
E 1E55 1E54
E 1E57 1E56
E 1E59 1E58
E 1E5B 1E5A
E 1E5D 1E5C
E 1E5F 1E5E
E 1E61 1E60
E 1E63 1E62
E 1E65 1E64
E 1E67 1E66
E 1E69 1E68
E 1E6B 1E6A
E 1E6D 1E6C
E 1E6F 1E6E
E 1E71 1E70
E 1E73 1E72
E 1E75 1E74
E 1E77 1E76
E 1E79 1E78
E 1E7B 1E7A
E 1E7D 1E7C
E 1E7F 1E7E
E 1E81 1E80
E 1E83 1E82
E 1E85 1E84
E 1E87 1E86
E 1E89 1E88
E 1E8B 1E8A
E 1E8D 1E8C
E 1E8F 1E8E
E 1E91 1E90
E 1E93 1E92
E 1E95 1E94
E 1E9B 1E60
E 1EA1 1EA0
E 1EA3 1EA2
E 1EA5 1EA4
E 1EA7 1EA6
E 1EA9 1EA8
E 1EAB 1EAA
E 1EAD 1EAC
E 1EAF 1EAE
E 1EB1 1EB0
E 1EB3 1EB2
E 1EB5 1EB4
E 1EB7 1EB6
E 1EB9 1EB8
E 1EBB 1EBA
E 1EBD 1EBC
E 1EBF 1EBE
E 1EC1 1EC0
E 1EC3 1EC2
E 1EC5 1EC4
E 1EC7 1EC6
E 1EC9 1EC8
E 1ECB 1ECA
E 1ECD 1ECC
E 1ECF 1ECE
E 1ED1 1ED0
E 1ED3 1ED2
E 1ED5 1ED4
E 1ED7 1ED6
E 1ED9 1ED8
E 1EDB 1EDA
E 1EDD 1EDC
E 1EDF 1EDE
E 1EE1 1EE0
E 1EE3 1EE2
E 1EE5 1EE4
E 1EE7 1EE6
E 1EE9 1EE8
E 1EEB 1EEA
E 1EED 1EEC
E 1EEF 1EEE
E 1EF1 1EF0
E 1EF3 1EF2
E 1EF5 1EF4
E 1EF7 1EF6
E 1EF9 1EF8
E 1EFB 1EFA
E 1EFD 1EFC
E 1EFF 1EFE
E 1F51 1F59
E 1F53 1F5B
E 1F55 1F5D
E 1F57 1F5F
E 1FBE 0399
E 1FE5 1FEC
E 214E 2132
E 2184 2183
E 2C61 2C60
E 2C65 023A
E 2C66 023E
E 2C68 2C67
E 2C6A 2C69
E 2C6C 2C6B
E 2C73 2C72
E 2C76 2C75
E 2C81 2C80
E 2C83 2C82
E 2C85 2C84
E 2C87 2C86
E 2C89 2C88
E 2C8B 2C8A
E 2C8D 2C8C
E 2C8F 2C8E
E 2C91 2C90
E 2C93 2C92
E 2C95 2C94
E 2C97 2C96
E 2C99 2C98
E 2C9B 2C9A
E 2C9D 2C9C
E 2C9F 2C9E
E 2CA1 2CA0
E 2CA3 2CA2
E 2CA5 2CA4
E 2CA7 2CA6
E 2CA9 2CA8
E 2CAB 2CAA
E 2CAD 2CAC
E 2CAF 2CAE
E 2CB1 2CB0
E 2CB3 2CB2
E 2CB5 2CB4
E 2CB7 2CB6
E 2CB9 2CB8
E 2CBB 2CBA
E 2CBD 2CBC
E 2CBF 2CBE
E 2CC1 2CC0
E 2CC3 2CC2
E 2CC5 2CC4
E 2CC7 2CC6
E 2CC9 2CC8
E 2CCB 2CCA
E 2CCD 2CCC
E 2CCF 2CCE
E 2CD1 2CD0
E 2CD3 2CD2
E 2CD5 2CD4
E 2CD7 2CD6
E 2CD9 2CD8
E 2CDB 2CDA
E 2CDD 2CDC
E 2CDF 2CDE
E 2CE1 2CE0
E 2CE3 2CE2
E 2CEC 2CEB
E 2CEE 2CED
E 2CF3 2CF2
E 2D27 10C7
E 2D2D 10CD
E A641 A640
E A643 A642
E A645 A644
E A647 A646
E A649 A648
E A64B A64A
E A64D A64C
E A64F A64E
E A651 A650
E A653 A652
E A655 A654
E A657 A656
E A659 A658
E A65B A65A
E A65D A65C
E A65F A65E
E A661 A660
E A663 A662
E A665 A664
E A667 A666
E A669 A668
E A66B A66A
E A66D A66C
E A681 A680
E A683 A682
E A685 A684
E A687 A686
E A689 A688
E A68B A68A
E A68D A68C
E A68F A68E
E A691 A690
E A693 A692
E A695 A694
E A697 A696
E A699 A698
E A69B A69A
E A723 A722
E A725 A724
E A727 A726
E A729 A728
E A72B A72A
E A72D A72C
E A72F A72E
E A733 A732
E A735 A734
E A737 A736
E A739 A738
E A73B A73A
E A73D A73C
E A73F A73E
E A741 A740
E A743 A742
E A745 A744
E A747 A746
E A749 A748
E A74B A74A
E A74D A74C
E A74F A74E
E A751 A750
E A753 A752
E A755 A754
E A757 A756
E A759 A758
E A75B A75A
E A75D A75C
E A75F A75E
E A761 A760
E A763 A762
E A765 A764
E A767 A766
E A769 A768
E A76B A76A
E A76D A76C
E A76F A76E
E A77A A779
E A77C A77B
E A77F A77E
E A781 A780
E A783 A782
E A785 A784
E A787 A786
E A78C A78B
E A791 A790
E A793 A792
E A794 A7C4
E A797 A796
E A799 A798
E A79B A79A
E A79D A79C
E A79F A79E
E A7A1 A7A0
E A7A3 A7A2
E A7A5 A7A4
E A7A7 A7A6
E A7A9 A7A8
E A7B5 A7B4
E A7B7 A7B6
E A7B9 A7B8
E A7BB A7BA
E A7BD A7BC
E A7BF A7BE
E A7C1 A7C0
E A7C3 A7C2
E A7C8 A7C7
E A7CA A7C9
E A7D1 A7D0
E A7D7 A7D6
E A7D9 A7D8
E A7F6 A7F5
E AB53 A7B3
X 00DF 0053 0053
X 0149 02BC 004E
X 01F0 004A 030C
X 0390 0399 0308 0301
X 03B0 03A5 0308 0301
X 0587 0535 0552
X 1E96 0048 0331
X 1E97 0054 0308
X 1E98 0057 030A
X 1E99 0059 030A
X 1E9A 0041 02BE
X 1F50 03A5 0313
X 1F52 03A5 0313 0300
X 1F54 03A5 0313 0301
X 1F56 03A5 0313 0342
X 1F80 1F08 0399
X 1F81 1F09 0399
X 1F82 1F0A 0399
X 1F83 1F0B 0399
X 1F84 1F0C 0399
X 1F85 1F0D 0399
X 1F86 1F0E 0399
X 1F87 1F0F 0399
X 1F88 1F08 0399
X 1F89 1F09 0399
X 1F8A 1F0A 0399
X 1F8B 1F0B 0399
X 1F8C 1F0C 0399
X 1F8D 1F0D 0399
X 1F8E 1F0E 0399
X 1F8F 1F0F 0399
X 1F90 1F28 0399
X 1F91 1F29 0399
X 1F92 1F2A 0399
X 1F93 1F2B 0399
X 1F94 1F2C 0399
X 1F95 1F2D 0399
X 1F96 1F2E 0399
X 1F97 1F2F 0399
X 1F98 1F28 0399
X 1F99 1F29 0399
X 1F9A 1F2A 0399
X 1F9B 1F2B 0399
X 1F9C 1F2C 0399
X 1F9D 1F2D 0399
X 1F9E 1F2E 0399
X 1F9F 1F2F 0399
X 1FA0 1F68 0399
X 1FA1 1F69 0399
X 1FA2 1F6A 0399
X 1FA3 1F6B 0399
X 1FA4 1F6C 0399
X 1FA5 1F6D 0399
X 1FA6 1F6E 0399
X 1FA7 1F6F 0399
X 1FA8 1F68 0399
X 1FA9 1F69 0399
X 1FAA 1F6A 0399
X 1FAB 1F6B 0399
X 1FAC 1F6C 0399
X 1FAD 1F6D 0399
X 1FAE 1F6E 0399
X 1FAF 1F6F 0399
X 1FB2 1FBA 0399
X 1FB3 0391 0399
X 1FB4 0386 0399
X 1FB6 0391 0342
X 1FB7 0391 0342 0399
X 1FBC 0391 0399
X 1FC2 1FCA 0399
X 1FC3 0397 0399
X 1FC4 0389 0399
X 1FC6 0397 0342
X 1FC7 0397 0342 0399
X 1FCC 0397 0399
X 1FD2 0399 0308 0300
X 1FD3 0399 0308 0301
X 1FD6 0399 0342
X 1FD7 0399 0308 0342
X 1FE2 03A5 0308 0300
X 1FE3 03A5 0308 0301
X 1FE4 03A1 0313
X 1FE6 03A5 0342
X 1FE7 03A5 0308 0342
X 1FF2 1FFA 0399
X 1FF3 03A9 0399
X 1FF4 038F 0399
X 1FF6 03A9 0342
X 1FF7 03A9 0342 0399
X 1FFC 03A9 0399
X FB00 0046 0046
X FB01 0046 0049
X FB02 0046 004C
X FB03 0046 0046 0049
X FB04 0046 0046 004C
X FB05 0053 0054
X FB06 0053 0054
X FB13 0544 0546
X FB14 0544 0535
X FB15 0544 053B
X FB16 054E 0546
X FB17 0544 053D'
fi

if [ -z "${_POSHLI_STR_LOADED+x}" ]; then
_POSHLI_STR_LOADED=1


str_empty() {
	[ $# -eq 0 ] || [ -z "$1" ]
}

str_trim() {
	if [ $# -eq 0 ]; then
		printf '%s\n' "" || return 1
		return 0
	fi
	_poshli_str_trim_value=$1
	_poshli_str_trim_value=${_poshli_str_trim_value#"${_poshli_str_trim_value%%[! 	]*}"}
	_poshli_str_trim_value=${_poshli_str_trim_value%"${_poshli_str_trim_value##*[! 	]}"}
	printf '%s\n' "$_poshli_str_trim_value" || {
		unset _poshli_str_trim_value
		return 1
	}
	unset _poshli_str_trim_value
}

_poshli_str_case_map() {
	if [ -z "${_POSHLI_CASE_LOADED+x}" ]; then
		printf '%s\n' "poshli: str_$1: case mapping data not loaded (source src/case_data.sh)" >&2
		return 1
	fi
	case "$1" in
	lower) _poshli_str_case_map_table="$_POSHLI_CASE_LOWER" ;;
	upper) _poshli_str_case_map_table="$_POSHLI_CASE_UPPER" ;;
	*)
		unset _poshli_str_case_map_table
		return 2
		;;
	esac
	_poshli_str_case_map_od=$(printf '%s' "$2" | LC_ALL=C od -A n -v -t u1) || {
		unset _poshli_str_case_map_table _poshli_str_case_map_od
		printf '%s\n' "poshli: str_$1: could not read input bytes" >&2
		return 1
	}
	_poshli_str_case_map_out=$(
		{
			printf '%s\n' "$_poshli_str_case_map_table"
			printf '!\n'
			printf '%s\n' "$_poshli_str_case_map_od"
		} | LC_ALL=C awk '
			function hex2dec(s,   i, n, c) {
				n = 0
				for (i = 1; i <= length(s); i++) {
					c = substr(s, i, 1)
					n = n * 16 + index("0123456789ABCDEF", c) - 1
				}
				return n
			}
			function esc(x) {
				return oct[x]
			}
			function enc(c) {
				if (c < 128)
					return esc(c)
				if (c < 2048)
					return esc(192 + int(c / 64)) esc(128 + (c % 64))
				if (c < 65536)
					return esc(224 + int(c / 4096)) esc(128 + (int(c / 64) % 64)) esc(128 + (c % 64))
				return esc(240 + int(c / 262144)) esc(128 + (int(c / 4096) % 64)) esc(128 + (int(c / 64) % 64)) esc(128 + (c % 64))
			}
			function mapcp(c) {
				if (c in xmap)
					return xmap[c]
				if (c in map)
					return enc(map[c])
				return enc(c)
			}
			BEGIN {
				for (i = 0; i < 256; i++)
					oct[i] = "\\0" sprintf("%d%d%d", int(i / 64), int(i / 8) % 8, i % 8)
				phase = 0
				ok = 1
				need = 0
				nbuf = 0
			}
			{
				if (phase == 0) {
					if ($0 == "!") {
						for (i = 1; i <= nr; i++)
							for (c = dlo[i]; c <= dhi[i]; c++)
								map[c] = c + ddel[i]
						for (c in ex)
							map[c] = ex[c]
						phase = 1
						next
					}
					if (NF == 0) { next }
					if ($1 == "D") {
						nr++
						dlo[nr] = hex2dec($2)
						dhi[nr] = hex2dec($3)
						ddel[nr] = $4 + 0
						next
					}
					if ($1 == "E") {
						ex[hex2dec($2)] = hex2dec($3)
						next
					}
					if ($1 == "X") {
						s = ""
						for (i = 3; i <= NF; i++)
							s = s enc(hex2dec($i))
						xmap[hex2dec($2)] = s
						next
					}
					ok = 0
					exit 1
				}
				rec = ""
				for (i = 1; i <= NF; i++) {
					b = $i + 0
					if (need > 0) {
						if (b < nlo || b > nhi) { ok = 0; exit 1 }
						cp = cp * 64 + (b - 128)
						need--
						if (need == 0)
							rec = rec mapcp(cp)
						else { nlo = 128; nhi = 191 }
						continue
					}
					if (b < 128) { rec = rec mapcp(b); continue }
					if (b < 194) { ok = 0; exit 1 }
					if (b < 224) { cp = b - 192; need = 1; nlo = 128; nhi = 191; continue }
					if (b == 224) { cp = 0; need = 2; nlo = 160; nhi = 191; continue }
					if (b < 237) { cp = b - 224; need = 2; nlo = 128; nhi = 191; continue }
					if (b == 237) { cp = 13; need = 2; nlo = 128; nhi = 159; continue }
					if (b < 240) { cp = b - 224; need = 2; nlo = 128; nhi = 191; continue }
					if (b == 240) { cp = 0; need = 3; nlo = 144; nhi = 191; continue }
					if (b < 244) { cp = b - 240; need = 3; nlo = 128; nhi = 191; continue }
					if (b == 244) { cp = 4; need = 3; nlo = 128; nhi = 143; continue }
					ok = 0
					exit 1
				}
				nbuf++
				buf[nbuf] = rec
			}
			END {
				if (ok && need == 0) {
					for (i = 1; i <= nbuf; i++)
						printf "%s", buf[i]
				} else
					exit 1
			}
		'
	) || {
		unset _poshli_str_case_map_table _poshli_str_case_map_out _poshli_str_case_map_od
		printf '%s\n' "poshli: str_$1: input is not valid UTF-8" >&2
		return 1
	}
	printf '%b\n' "$_poshli_str_case_map_out" || {
		unset _poshli_str_case_map_table _poshli_str_case_map_out _poshli_str_case_map_od
		return 1
	}
	unset _poshli_str_case_map_table _poshli_str_case_map_out _poshli_str_case_map_od
}

str_lower() {
	if [ $# -eq 0 ]; then
		printf '%s\n' "" || return 1
		return 0
	fi
	_poshli_str_case_map lower "$1"
}

str_upper() {
	if [ $# -eq 0 ]; then
		printf '%s\n' "" || return 1
		return 0
	fi
	_poshli_str_case_map upper "$1"
}

str_starts_with() {
	[ $# -ge 2 ] || return 1
	case "$1" in
		"$2"*) return 0 ;;
		*) return 1 ;;
	esac
}

str_ends_with() {
	[ $# -ge 2 ] || return 1
	case "$1" in
		*"$2") return 0 ;;
		*) return 1 ;;
	esac
}

str_contains() {
	[ $# -ge 2 ] || return 1
	case "$1" in
		*"$2"*) return 0 ;;
		*) return 1 ;;
	esac
}

str_len() {
	if [ $# -eq 0 ]; then
		printf '0\n' || return 1
		return 0
	fi
	_poshli_str_len_od=$(printf '%s' "$1" | LC_ALL=C od -A n -v -t u1) || {
		unset _poshli_str_len_od
		printf '%s\n' "poshli: str_len: could not read input bytes" >&2
		return 1
	}
	_poshli_str_len_out=$(printf '%s\n' "$_poshli_str_len_od" | LC_ALL=C awk '
		BEGIN {
			n = 0
			need = 0
			ok = 1
			lo = 128
			hi = 191
		}
		{
			for (i = 1; i <= NF; i++) {
				b = $i + 0
				if (need > 0) {
					if (b < lo || b > hi) {
						ok = 0
						exit
					}
					need--
					lo = 128
					hi = 191
					continue
				}
				if (b < 128) {
					n++
					continue
				}
				if (b >= 194 && b <= 223) {
					n++
					need = 1
					continue
				}
				if (b == 224) {
					n++
					need = 2
					lo = 160
					hi = 191
					continue
				}
				if (b >= 225 && b <= 236) {
					n++
					need = 2
					continue
				}
				if (b == 237) {
					n++
					need = 2
					lo = 128
					hi = 159
					continue
				}
				if (b >= 238 && b <= 239) {
					n++
					need = 2
					continue
				}
				if (b == 240) {
					n++
					need = 3
					lo = 144
					hi = 191
					continue
				}
				if (b >= 241 && b <= 243) {
					n++
					need = 3
					continue
				}
				if (b == 244) {
					n++
					need = 3
					lo = 128
					hi = 143
					continue
				}
				ok = 0
				exit
			}
		}
		END {
			if (ok && need == 0)
				print n
			else
				print "INVALID"
		}
	') || {
		unset _poshli_str_len_od _poshli_str_len_out
		printf '%s\n' "poshli: str_len: could not count code points" >&2
		return 1
	}
	case "$_poshli_str_len_out" in
	INVALID)
		unset _poshli_str_len_od _poshli_str_len_out
		printf '%s\n' "poshli: str_len: input is not valid UTF-8" >&2
		return 1
		;;
	esac
	printf '%s\n' "$_poshli_str_len_out" || {
		unset _poshli_str_len_od _poshli_str_len_out
		return 1
	}
	unset _poshli_str_len_od _poshli_str_len_out
	return 0
}

str_len_bytes() {
	if [ $# -eq 0 ]; then
		printf '0\n' || return 1
		return 0
	fi
	_poshli_str_len_bytes_count=$(printf '%s' "$1" | LC_ALL=C wc -c) || {
		unset _poshli_str_len_bytes_count
		printf '%s\n' "poshli: str_len_bytes: could not count bytes" >&2
		return 1
	}
	if [ -z "$_poshli_str_len_bytes_count" ]; then
		unset _poshli_str_len_bytes_count
		printf '%s\n' "poshli: str_len_bytes: could not count bytes" >&2
		return 1
	fi
	_poshli_str_len_bytes_result=$(printf '%s' "$_poshli_str_len_bytes_count" | LC_ALL=C awk '{print $1}') || {
		unset _poshli_str_len_bytes_count _poshli_str_len_bytes_result
		printf '%s\n' "poshli: str_len_bytes: could not normalize byte count" >&2
		return 1
	}
	printf '%s\n' "$_poshli_str_len_bytes_result" || {
		unset _poshli_str_len_bytes_count _poshli_str_len_bytes_result
		return 1
	}
	unset _poshli_str_len_bytes_count _poshli_str_len_bytes_result
}

str_replace() {
	[ $# -ge 3 ] || return 2
	[ -n "$1" ] || {
		printf '%s\n' "$3" || return 1
		return 0
	}
	_poshli_str_replace_search="$1"
	_poshli_str_replace_replacement="$2"
	_poshli_str_replace_str="$3"
	_poshli_str_replace_out=""

	while case "$_poshli_str_replace_str" in *"${_poshli_str_replace_search}"*) true ;; *) false ;; esac; do
		_poshli_str_replace_prefix="${_poshli_str_replace_str%%"${_poshli_str_replace_search}"*}"
		_poshli_str_replace_out="${_poshli_str_replace_out}${_poshli_str_replace_prefix}${_poshli_str_replace_replacement}"
		_poshli_str_replace_rest="${_poshli_str_replace_str#"${_poshli_str_replace_prefix}""${_poshli_str_replace_search}"}"
		_poshli_str_replace_str="$_poshli_str_replace_rest"
	done
	_poshli_str_replace_out="${_poshli_str_replace_out}${_poshli_str_replace_str}"
	printf '%s\n' "$_poshli_str_replace_out" || {
		unset _poshli_str_replace_search _poshli_str_replace_replacement _poshli_str_replace_str _poshli_str_replace_out _poshli_str_replace_prefix _poshli_str_replace_rest
		return 1
	}
	unset _poshli_str_replace_search _poshli_str_replace_replacement _poshli_str_replace_str _poshli_str_replace_out _poshli_str_replace_prefix _poshli_str_replace_rest
}

str_remove_prefix() {
	[ $# -ge 2 ] || return 2
	printf '%s\n' "${1#"$2"}" || return 1
}

str_remove_suffix() {
	[ $# -ge 2 ] || return 2
	printf '%s\n' "${1%"$2"}" || return 1
}

str_repeat() {
	[ $# -ge 2 ] || return 2
	case "$2" in
	'' | *[!0123456789]*) return 1 ;;
	esac
	_poshli_str_repeat_count=$2
	_poshli_str_repeat_count=${_poshli_str_repeat_count#"${_poshli_str_repeat_count%%[!0]*}"}
	[ -n "$_poshli_str_repeat_count" ] || _poshli_str_repeat_count=0
	case "$_poshli_str_repeat_count" in
	???????*)
		printf 'poshli: str_repeat: count out of range (0..100000)\n' >&2
		unset _poshli_str_repeat_count
		return 1
		;;
	esac
	if [ "$_poshli_str_repeat_count" -gt 100000 ]; then
		printf 'poshli: str_repeat: count out of range (0..100000)\n' >&2
		unset _poshli_str_repeat_count
		return 1
	fi
	_poshli_str_repeat_chunk=$1
	_poshli_str_repeat_out=''
	while [ "$_poshli_str_repeat_count" -gt 0 ]; do
		if [ $((_poshli_str_repeat_count % 2)) -eq 1 ]; then
			_poshli_str_repeat_out=${_poshli_str_repeat_out}${_poshli_str_repeat_chunk}
		fi
		_poshli_str_repeat_count=$((_poshli_str_repeat_count / 2))
		if [ "$_poshli_str_repeat_count" -gt 0 ]; then
			_poshli_str_repeat_chunk=${_poshli_str_repeat_chunk}${_poshli_str_repeat_chunk}
		fi
	done
	printf '%s\n' "$_poshli_str_repeat_out" || {
		unset _poshli_str_repeat_count _poshli_str_repeat_chunk _poshli_str_repeat_out
		return 1
	}
	unset _poshli_str_repeat_count _poshli_str_repeat_chunk _poshli_str_repeat_out
}

str_join() {
	[ $# -ge 1 ] || return 2
	_poshli_str_join_sep=$1
	shift
	_poshli_str_join_out=''
	_poshli_str_join_first=1
	for _poshli_str_join_item in "$@"; do
		if [ "$_poshli_str_join_first" -eq 1 ]; then
			_poshli_str_join_out=$_poshli_str_join_item
			_poshli_str_join_first=0
		else
			_poshli_str_join_out=${_poshli_str_join_out}${_poshli_str_join_sep}${_poshli_str_join_item}
		fi
	done
	printf '%s\n' "$_poshli_str_join_out" || {
		unset _poshli_str_join_sep _poshli_str_join_out _poshli_str_join_first _poshli_str_join_item
		return 1
	}
	unset _poshli_str_join_sep _poshli_str_join_out _poshli_str_join_first _poshli_str_join_item
}

str_quote() {
	if [ $# -eq 0 ]; then
		printf "''\n" || return 1
		return 0
	fi
	_poshli_str_quote_rest=$1
	_poshli_str_quote_out="'"
	while case "$_poshli_str_quote_rest" in *"'"*) true ;; *) false ;; esac; do
		_poshli_str_quote_prefix=${_poshli_str_quote_rest%%"'"*}
		_poshli_str_quote_out="${_poshli_str_quote_out}${_poshli_str_quote_prefix}'\\''"
		_poshli_str_quote_rest=${_poshli_str_quote_rest#"${_poshli_str_quote_prefix}"\'}
	done
	_poshli_str_quote_out="${_poshli_str_quote_out}${_poshli_str_quote_rest}'"
	printf '%s\n' "$_poshli_str_quote_out" || {
		unset _poshli_str_quote_rest _poshli_str_quote_out _poshli_str_quote_prefix
		return 1
	}
	unset _poshli_str_quote_rest _poshli_str_quote_out _poshli_str_quote_prefix
}
fi

if [ -z "${_POSHLI_ENCODING_LOADED+x}" ]; then
_POSHLI_ENCODING_LOADED=1

encoding_base64_encode() {
	[ $# -ge 1 ] || return 2
	[ -n "$1" ] || return 0

	_poshli_encoding_base64_encode_want=$(printf '%s' "$1" | LC_ALL=C wc -c) || {
		unset _poshli_encoding_base64_encode_want
		return 1
	}

	_poshli_encoding_base64_encode_out=$(printf '%s' "$1" | LC_ALL=C od -A n -v -t u1 | LC_ALL=C awk -v want="$_poshli_encoding_base64_encode_want" '
		BEGIN {
			alph = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
			seen = 0
			n = 0
		}
		{
			for (i = 1; i <= NF; i++) {
				if ($i !~ /^[0-9]+$/ || $i + 0 > 255) bad = 1
				seen++
				n++
				b[n] = $i + 0
				if (n == 3) {
					printf "%s%s%s%s", substr(alph, int(b[1] / 4) + 1, 1), substr(alph, (b[1] % 4) * 16 + int(b[2] / 16) + 1, 1), substr(alph, (b[2] % 16) * 4 + int(b[3] / 64) + 1, 1), substr(alph, (b[3] % 64) + 1, 1)
					n = 0
				}
			}
		}
		END {
			if (bad || seen != want + 0) exit 1
			if (n == 1) {
				printf "%s%s==", substr(alph, int(b[1] / 4) + 1, 1), substr(alph, (b[1] % 4) * 16 + 1, 1)
			} else if (n == 2) {
				printf "%s%s%s=", substr(alph, int(b[1] / 4) + 1, 1), substr(alph, (b[1] % 4) * 16 + int(b[2] / 16) + 1, 1), substr(alph, (b[2] % 16) * 4 + 1, 1)
			}
		}
	') || {
		unset _poshli_encoding_base64_encode_want _poshli_encoding_base64_encode_out
		return 1
	}
	unset _poshli_encoding_base64_encode_want
	printf '%s' "$_poshli_encoding_base64_encode_out" || {
		unset _poshli_encoding_base64_encode_out
		return 1
	}
	unset _poshli_encoding_base64_encode_out
	return 0
}

encoding_base64_decode() {
	[ $# -ge 1 ] || return 2

	[ -n "$1" ] || return 0

	case $1 in
		*[!ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]*)
			return 1
			;;
	esac
	[ $(( ${#1} % 4 )) -eq 0 ] || return 1
	case $1 in
		*[!AQgw]==) return 1 ;;
		*==)
			_poshli_encoding_base64_decode_prefix=${1%??}
			;;
		*[!AEIMQUYcgkosw048]=) return 1 ;;
		*=)
			_poshli_encoding_base64_decode_prefix=${1%?}
			;;
		*)
			_poshli_encoding_base64_decode_prefix=$1
			;;
	esac
	case $_poshli_encoding_base64_decode_prefix in
		*=*)
			unset _poshli_encoding_base64_decode_prefix
			return 1
			;;
	esac
	unset _poshli_encoding_base64_decode_prefix

	_poshli_encoding_base64_decode_esc=$(printf '%s' "$1" | LC_ALL=C awk '
		BEGIN {
			alph = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		}
		{ s = s $0 }
		END {
			len = length(s)
			for (i = 1; i <= len; i += 4) {
				c3 = substr(s, i + 2, 1)
				c4 = substr(s, i + 3, 1)
				v1 = index(alph, substr(s, i, 1)) - 1
				v2 = index(alph, substr(s, i + 1, 1)) - 1
				v3 = 0
				emit(v1 * 4 + int(v2 / 16))
				if (c3 != "=") {
					v3 = index(alph, c3) - 1
					emit((v2 % 16) * 16 + int(v3 / 4))
				}
				if (c4 != "=") {
					v4 = index(alph, c4) - 1
					emit((v3 % 4) * 64 + v4)
				}
			}
		}
		function emit(b) {
			if (b == 37)
				printf "%%%%"
			else
				printf "\\%03o", b
		}
	') || {
		unset _poshli_encoding_base64_decode_esc
		return 1
	}
	printf "$_poshli_encoding_base64_decode_esc" || {
		unset _poshli_encoding_base64_decode_esc
		return 1
	}
	unset _poshli_encoding_base64_decode_esc
	return 0
}
fi

if [ -z "${_POSHLI_TIME_LOADED+x}" ]; then
_POSHLI_TIME_LOADED=1

_poshli_time_is_integer() {
	case $1 in
		''|+|-) return 1 ;;
		[+-]*)
			case ${1#?} in
				''|*[!0-9]*) return 1 ;;
			esac
			;;
		*)
			case $1 in
				*[!0-9]*) return 1 ;;
			esac
			;;
	esac
	return 0
}

_poshli_time_canonical() {
	[ "${#1}" -le 16 ] || return 1
	case $1 in
		-*) _poshli_time_canonical_sign=-; _poshli_time_canonical_digits=${1#-} ;;
		+*) _poshli_time_canonical_sign=; _poshli_time_canonical_digits=${1#+} ;;
		*) _poshli_time_canonical_sign=; _poshli_time_canonical_digits=$1 ;;
	esac
	while :; do
		case $_poshli_time_canonical_digits in
			0?*) _poshli_time_canonical_digits=${_poshli_time_canonical_digits#0} ;;
			*) break ;;
		esac
	done
	[ -n "$_poshli_time_canonical_digits" ] || _poshli_time_canonical_digits=0
	[ "$_poshli_time_canonical_digits" = 0 ] && _poshli_time_canonical_sign=
	printf '%s%s\n' "$_poshli_time_canonical_sign" "$_poshli_time_canonical_digits" || {
		unset _poshli_time_canonical_sign _poshli_time_canonical_digits
		return 1
	}
	unset _poshli_time_canonical_sign _poshli_time_canonical_digits
}

_poshli_time_is_leap() {
	[ $(( $1 % 4 )) -eq 0 ] || return 1
	if [ $(( $1 % 100 )) -ne 0 ]; then
		return 0
	fi
	[ $(( $1 % 400 )) -eq 0 ]
}

time_civil_to_day() {
	[ $# -ge 3 ] || return 2
	(
		_poshli_time_is_integer "$1" || exit 1
		_poshli_time_is_integer "$2" || exit 1
		_poshli_time_is_integer "$3" || exit 1
		set -- "$(_poshli_time_canonical "$1")" \
			"$(_poshli_time_canonical "$2")" \
			"$(_poshli_time_canonical "$3")"
		[ -n "$1" ] && [ "${#1}" -le 4 ] && [ "$1" -ge 1 ] && [ "$1" -le 9999 ] || exit 1
		[ -n "$2" ] && [ "${#2}" -le 2 ] && [ "$2" -ge 1 ] && [ "$2" -le 12 ] || exit 1
		[ -n "$3" ] && [ "${#3}" -le 2 ] || exit 1

		_poshli_time_civil_to_day_leap=0
		_poshli_time_is_leap "$1" && _poshli_time_civil_to_day_leap=1
		case $2 in
			1)  _poshli_time_civil_to_day_before=0;   _poshli_time_civil_to_day_max=31 ;;
			2)
				_poshli_time_civil_to_day_before=31
				if [ "$_poshli_time_civil_to_day_leap" -eq 1 ]; then
					_poshli_time_civil_to_day_max=29
				else
					_poshli_time_civil_to_day_max=28
				fi
				;;
			3)  _poshli_time_civil_to_day_before=59;  _poshli_time_civil_to_day_max=31 ;;
			4)  _poshli_time_civil_to_day_before=90;  _poshli_time_civil_to_day_max=30 ;;
			5)  _poshli_time_civil_to_day_before=120; _poshli_time_civil_to_day_max=31 ;;
			6)  _poshli_time_civil_to_day_before=151; _poshli_time_civil_to_day_max=30 ;;
			7)  _poshli_time_civil_to_day_before=181; _poshli_time_civil_to_day_max=31 ;;
			8)  _poshli_time_civil_to_day_before=212; _poshli_time_civil_to_day_max=31 ;;
			9)  _poshli_time_civil_to_day_before=243; _poshli_time_civil_to_day_max=30 ;;
			10) _poshli_time_civil_to_day_before=273; _poshli_time_civil_to_day_max=31 ;;
			11) _poshli_time_civil_to_day_before=304; _poshli_time_civil_to_day_max=30 ;;
			12) _poshli_time_civil_to_day_before=334; _poshli_time_civil_to_day_max=31 ;;
			*) exit 1 ;;
		esac
		[ "$3" -ge 1 ] && [ "$3" -le "$_poshli_time_civil_to_day_max" ] || exit 1
		if [ "$2" -gt 2 ] && [ "$_poshli_time_civil_to_day_leap" -eq 1 ]; then
			_poshli_time_civil_to_day_before=$((_poshli_time_civil_to_day_before + 1))
		fi
		printf '%s\n' "$((365 * ($1 - 1) + ($1 - 1) / 4 - ($1 - 1) / 100 + ($1 - 1) / 400 + _poshli_time_civil_to_day_before + $3 - 719163))" || exit 1
	)
}

time_day_to_civil() {
	[ $# -ge 1 ] || return 2
	(
		_poshli_time_is_integer "$1" || exit 1
		set -- "$(_poshli_time_canonical "$1")"
		[ -n "$1" ] || exit 1
		case $1 in
			-*)
				_poshli_time_day_to_civil_mag=${1#-}
				[ "${#_poshli_time_day_to_civil_mag}" -le 6 ] || exit 1
				_poshli_time_day_to_civil_day=$(( -_poshli_time_day_to_civil_mag ))
				;;
			*)
				[ "${#1}" -le 7 ] || exit 1
				_poshli_time_day_to_civil_day=$1
				;;
		esac
		[ "$_poshli_time_day_to_civil_day" -ge -719162 ] || exit 1
		[ "$_poshli_time_day_to_civil_day" -le 2932896 ] || exit 1

		_poshli_time_day_to_civil_rd=$((_poshli_time_day_to_civil_day + 719163))
		_poshli_time_day_to_civil_lo=1
		_poshli_time_day_to_civil_hi=9999
		while [ "$_poshli_time_day_to_civil_lo" -lt "$_poshli_time_day_to_civil_hi" ]; do
			_poshli_time_day_to_civil_mid=$(( (_poshli_time_day_to_civil_lo + _poshli_time_day_to_civil_hi + 1) / 2 ))
			_poshli_time_day_to_civil_dby=$((365 * (_poshli_time_day_to_civil_mid - 1) + (_poshli_time_day_to_civil_mid - 1) / 4 - (_poshli_time_day_to_civil_mid - 1) / 100 + (_poshli_time_day_to_civil_mid - 1) / 400))
			if [ "$_poshli_time_day_to_civil_dby" -lt "$_poshli_time_day_to_civil_rd" ]; then
				_poshli_time_day_to_civil_lo=$_poshli_time_day_to_civil_mid
			else
				_poshli_time_day_to_civil_hi=$((_poshli_time_day_to_civil_mid - 1))
			fi
		done
		_poshli_time_day_to_civil_year=$_poshli_time_day_to_civil_lo
		_poshli_time_day_to_civil_dby=$((365 * (_poshli_time_day_to_civil_year - 1) + (_poshli_time_day_to_civil_year - 1) / 4 - (_poshli_time_day_to_civil_year - 1) / 100 + (_poshli_time_day_to_civil_year - 1) / 400))
		_poshli_time_day_to_civil_doy=$((_poshli_time_day_to_civil_rd - _poshli_time_day_to_civil_dby))
		_poshli_time_day_to_civil_month=1
		_poshli_time_day_to_civil_leap=0
		_poshli_time_is_leap "$_poshli_time_day_to_civil_year" &&
			_poshli_time_day_to_civil_leap=1
		while :; do
			case $_poshli_time_day_to_civil_month in
				1|3|5|7|8|10|12) _poshli_time_day_to_civil_max=31 ;;
				4|6|9|11) _poshli_time_day_to_civil_max=30 ;;
				2)
					if [ "$_poshli_time_day_to_civil_leap" -eq 1 ]; then
						_poshli_time_day_to_civil_max=29
					else
						_poshli_time_day_to_civil_max=28
					fi
					;;
			esac
			[ "$_poshli_time_day_to_civil_doy" -le "$_poshli_time_day_to_civil_max" ] && break
			_poshli_time_day_to_civil_doy=$((_poshli_time_day_to_civil_doy - _poshli_time_day_to_civil_max))
			_poshli_time_day_to_civil_month=$((_poshli_time_day_to_civil_month + 1))
		done
		printf '%04d-%02d-%02d\n' \
			"$_poshli_time_day_to_civil_year" \
			"$_poshli_time_day_to_civil_month" \
			"$_poshli_time_day_to_civil_doy" || exit 1
	)
}

time_weekday() {
	[ $# -ge 1 ] || return 2
	(
		_poshli_time_is_integer "$1" || exit 1
		set -- "$(_poshli_time_canonical "$1")"
		[ -n "$1" ] || exit 1
		case $1 in
			-*)
				_poshli_time_weekday_mag=${1#-}
				[ "${#_poshli_time_weekday_mag}" -le 6 ] || exit 1
				_poshli_time_weekday_day=$(( -_poshli_time_weekday_mag ))
				;;
			*)
				[ "${#1}" -le 7 ] || exit 1
				_poshli_time_weekday_day=$1
				;;
		esac
		[ "$_poshli_time_weekday_day" -ge -719162 ] || exit 1
		[ "$_poshli_time_weekday_day" -le 2932896 ] || exit 1
		printf '%s\n' "$(( ((_poshli_time_weekday_day + 3) % 7 + 7) % 7 + 1 ))" || exit 1
	)
}

time_parse_hhmm() {
	[ $# -ge 1 ] || return 2
	(
		case $1 in
			[0-9][0-9]:[0-9][0-9]) ;;
			*) exit 1 ;;
		esac
		_poshli_time_parse_hhmm_hh=${1%:*}
		_poshli_time_parse_hhmm_mm=${1#*:}
		_poshli_time_parse_hhmm_hh=${_poshli_time_parse_hhmm_hh#0}
		_poshli_time_parse_hhmm_mm=${_poshli_time_parse_hhmm_mm#0}
		[ -n "$_poshli_time_parse_hhmm_hh" ] || _poshli_time_parse_hhmm_hh=0
		[ -n "$_poshli_time_parse_hhmm_mm" ] || _poshli_time_parse_hhmm_mm=0
		[ "$_poshli_time_parse_hhmm_hh" -le 23 ] || exit 1
		[ "$_poshli_time_parse_hhmm_mm" -le 59 ] || exit 1
		printf '%s\n' "$((_poshli_time_parse_hhmm_hh * 3600 + _poshli_time_parse_hhmm_mm * 60))" || exit 1
	)
}

time_format_duration() {
	[ $# -ge 1 ] || return 2
	(
		_poshli_time_is_integer "$1" || exit 1
		set -- "$(_poshli_time_canonical "$1")"
		[ -n "$1" ] || exit 1
		case $1 in
			-*) _poshli_time_format_duration_mag=${1#-} ;;
			*) _poshli_time_format_duration_mag=$1 ;;
		esac
		[ "${#_poshli_time_format_duration_mag}" -le 10 ] || exit 1
		if [ "${#_poshli_time_format_duration_mag}" -eq 10 ]; then
			_poshli_time_format_duration_first=${_poshli_time_format_duration_mag%?????????}
			_poshli_time_format_duration_rest=${_poshli_time_format_duration_mag#?}
			case $_poshli_time_format_duration_first in
				1) : ;;
				2) [ "$_poshli_time_format_duration_rest" -le 147483647 ] || exit 1 ;;
				*) exit 1 ;;
			esac
		fi
		_poshli_time_format_duration_abs=$_poshli_time_format_duration_mag
		_poshli_time_format_duration_h=$((_poshli_time_format_duration_abs / 3600))
		_poshli_time_format_duration_rem=$((_poshli_time_format_duration_abs % 3600))
		_poshli_time_format_duration_m=$((_poshli_time_format_duration_rem / 60))
		_poshli_time_format_duration_s=$((_poshli_time_format_duration_rem % 60))
		case $1 in
			-*) _poshli_time_format_duration_sign=- ;;
			*) _poshli_time_format_duration_sign= ;;
		esac
		printf '%s%02d:%02d:%02d\n' \
			"$_poshli_time_format_duration_sign" \
			"$_poshli_time_format_duration_h" \
			"$_poshli_time_format_duration_m" \
			"$_poshli_time_format_duration_s" || exit 1
	)
}

fi
