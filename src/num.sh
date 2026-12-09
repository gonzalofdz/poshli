# shellcheck shell=sh
#
#  POSHLI - POSIX Shell Library
#  Numeric validations module
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#

if [ -z "${_POSHLI_NUM_LOADED+x}" ]; then
_POSHLI_NUM_LOADED=1

num_is_integer() {
#	Returns 0 if the argument is a decimal integer with an optional sign.
#
#	Example of use:
#	num_is_integer "42" && echo "Valid integer" || echo "Invalid integer"
#
	[ $# -ge 1 ] || return 1
	case "${1#[+-]}" in
		"" | *[!0123456789]*) return 1 ;;
	esac
}

num_is_natural() {
#	Returns 0 if the argument is a natural number (including 0).
#
#	Example of use:
#	num_is_natural "42" && echo "Valid natural number" || echo "Invalid natural number"
#
	[ $# -ge 1 ] || return 1
	case "$1" in
		"" | *[!0123456789]*) return 1 ;;
	esac
}

num_is_number() {
#	Returns 0 if the argument is a decimal number with an optional sign and at most one decimal point.
#	Both a leading point (".5") and a trailing point ("3.") are accepted; an isolated point (".") is rejected.
#	Scientific notation is not supported.
#
#	Example of use:
#	num_is_number "3.14" && echo "Valid number" || echo "Invalid number"
#
	[ $# -ge 1 ] || return 1
	case "${1#[+-]}" in
		"" | . | *[!0123456789.]* | *.*.*) return 1 ;;
	esac
}

num_is_hex() {
#	Returns 0 if the argument is a hexadecimal number, optionally prefixed with 0x or 0X.
#
#	Example of use:
#	num_is_hex "0xFF" && echo "Valid hexadecimal" || echo "Invalid hexadecimal"
#
	[ $# -ge 1 ] || return 1
	case "${1#0[xX]}" in
		"" | *[!0123456789abcdefABCDEF]*) return 1 ;;
	esac
}

num_is_bin() {
#	Returns 0 if the argument is a binary number, optionally prefixed with 0b or 0B.
#
#	Example of use:
#	num_is_bin "0b1010" && echo "Valid binary" || echo "Invalid binary"
#
	[ $# -ge 1 ] || return 1
	case "${1#0[bB]}" in
		"" | *[!01]*) return 1 ;;
	esac
}

num_is_octal() {
#	Returns 0 if the argument is an octal number, optionally prefixed with 0o or 0O.
#
#	Example of use:
#	num_is_octal "0o755" && echo "Valid octal" || echo "Invalid octal"
#
	[ $# -ge 1 ] || return 1
	case "${1#0[oO]}" in
		"" | *[!01234567]*) return 1 ;;
	esac
}

num_is_bool() {
#	Returns 0 if the argument is 0, 1, true or false (case-insensitive).
#
#	Example of use:
#	num_is_bool "true" && echo "Valid boolean" || echo "Invalid boolean"
#
	[ $# -ge 1 ] || return 1
	case "$1" in
		0 | 1 | [Tt][Rr][Uu][Ee] | [Ff][Aa][Ll][Ss][Ee])
			return 0
			;;
	esac
	return 1
}

num_to_decimal() {
#	Prints the decimal value of a non-negative integer written in decimal,
#	hexadecimal (0x/0X prefix), binary (0b/0B prefix) or octal (0o/0O
#	prefix).
#
#	Non-decimal forms require their prefix: bare "FF" is rejected because
#	it is ambiguous, and "0777" is decimal 777, not octal. Digits without
#	a prefix are always decimal. The accepted range is 0..2147483647.
#
#	Returns:
#		0 on success
#		1 if the input is invalid (silently), the value is out of range,
#		  awk fails, or the result cannot be written (diagnostic on
#		  stderr and no partial output for the latter three)
#		2 if no argument is passed
#
#	Example of use:
#	DEC=$(num_to_decimal "0xFF")
#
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

	#	The digits were validated above, so awk only has to accumulate
	#	them (no bitwise operators: POSIX awk has none). The result is
	#	captured before printing, so a failing awk never emits partial
	#	output. The upper bound keeps the result inside the same portable
	#	range as num_randomize and avoids printf "%d" overflow in awk
	#	implementations that use a 32-bit integer conversion.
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
#	Prints a random integer from 0 to one less than the given limit.
#	The limit must be a natural number in the portable range
#	1..2147483647.
#
#	Returns 1 if the limit is zero, out of range, or if awk cannot
#	generate the number; 2 if no argument is passed. Fails closed:
#	no partial output is printed when awk fails.
#
#	Example of use:
#	RANDNUM=$(num_randomize 5)
#
	[ $# -ge 1 ] || return 2
	num_is_natural "$1" || return 1

	#	Reject zero without a numeric comparison: [ ] can overflow
	#	on large values in some shells (M2).
	case "$1" in
		*[1-9]*) ;;
		*) return 1 ;;
	esac

	#	awk validates the portable upper bound and keeps the result
	#	strictly below the limit. Capture stdout first so a failing
	#	awk cannot leak partial output (M1).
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
#	Prints the exact integer value of a decimal number scaled by a power
#	of ten: the value of "$1" multiplied by 10^"$2".
#
#	"$1" must be accepted by num_is_number (optional sign, at most one
#	decimal point; ".5", "3.", "0.00" and leading zeros are accepted).
#	"$2" is a natural number of decimal places in 0..18. Leading zeros
#	are accepted ("0002" is 2; "00019" is 19 and is rejected).
#
#	The conversion is exact: fractional digits beyond "$2" are accepted
#	only when they are all zero ("1.2300" with 2 is 123; "1.2030" with 2
#	is an error). The result is a canonical decimal integer: no leading
#	"+", no leading zeros, and zero is always "0" (never "-0").
#
#	The result is not limited to the portable 32-bit range. It is a
#	string; using it in $(( )) on a 32-bit shell can overflow, and that
#	is the caller's responsibility. The at most 18 extra digits keep the
#	output proportional to the input, so a small input cannot cause a
#	large allocation.
#
#	The input is bounded to keep zero-prefix canonicalization from
#	becoming a CPU denial path: the value is limited to 4096 characters
#	and the number of decimal places to 64 characters. Longer inputs are
#	rejected with a diagnostic. An all-zero string within the limit is
#	handled without the zero-prefix strip, so it is O(1); the limit
#	bounds the strip for every other input.
#
#	Returns:
#		0 on success
#		1 if the value or the number of decimal places is invalid, if
#		  the value is not exactly representable, or if the result
#		  cannot be written (diagnostic on stderr and no partial output)
#		2 if fewer than two arguments are passed
#
#	Example of use:
#	SCALED=$(num_scale_decimal "72.5" 2)   # 7250
#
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

	#	Canonicalize the number of decimal places. The all-zero case is
	#	handled without the strip: the strip is quadratic in some shells
	#	when the zero prefix is long. The 64-character input limit bounds
	#	the remaining strip.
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

	#	Split the value into sign, integer part and fraction. num_is_number
	#	has already rejected empty, "." and multiple-dot forms.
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

	#	Canonicalize the integer part. The all-zero (and empty) case is 0;
	#	the 4096-character input limit bounds the zero-prefix strip.
	case $_poshli_num_scale_decimal_integer in
		*[!0]*)
			_poshli_num_scale_decimal_integer=${_poshli_num_scale_decimal_integer#"${_poshli_num_scale_decimal_integer%%[!0]*}"}
			;;
		*) _poshli_num_scale_decimal_integer=0 ;;
	esac

	#	Keep the first "$places" fractional digits and check that every
	#	digit beyond them is zero. The loop runs at most 18 times, but
	#	the check over the remaining digits is a single pattern match.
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
#	Returns 0 if "$1", "$2" and "$3" are decimal integers and
#	"$2" <= "$1" <= "$3"; returns 1 otherwise, including missing or
#	invalid arguments and "$2" > "$3".
#
#	The comparison is exact for decimal integers of any length. It does
#	not use shell arithmetic, so it cannot overflow; awk compares the
#	values as strings with the C locale. A failure of awk is reported as
#	1: the predicate cannot be affirmed.
#
#	Example of use:
#	num_in_range "$soc" 0 100 && echo "valid"
#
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
#	Prints "$1" clamped to the inclusive interval ["$2", "$3"]: "$2" if
#	"$1" < "$2", "$3" if "$1" > "$3", and "$1" otherwise. The printed
#	value is canonical (no leading "+", no leading zeros, zero is "0").
#
#	The three arguments must be decimal integers. The comparison is exact
#	for any length (awk string comparison) and does not use shell
#	arithmetic. The output is one of the inputs, so the caller controls
#	its magnitude.
#
#	Returns:
#		0 on success
#		1 if an argument is invalid, if "$2" > "$3", or if awk or the
#		  write fails (diagnostic on stderr and no partial output)
#		2 if fewer than three arguments are passed
#
#	Example of use:
#	LEVEL=$(num_clamp "$level" 0 100)
#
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
			# Canonicalize the selected value in awk. The shell strip
			# would be quadratic for a long zero prefix in some shells.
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
#	Prints trunc((a * b) / c) or the same quotient rounded with an
#	explicit policy. It is exact for the documented ranges and never
#	overflows silently: an out-of-range input or result returns 1.
#
#	"$1" and "$2" are signed decimal integers in -2147483647..2147483647;
#	"$3" is in 1..2147483647; the product |a*b| must be <= 2^52; the
#	result must be in -2147483647..2147483647. "$4" is one of trunc,
#	floor, ceil or round (mandatory; case-sensitive).
#
#	trunc rounds toward zero, floor toward -infinity, ceil toward
#	+infinity, and round uses half away from zero (ties move away from
#	zero). The result is always a canonical decimal integer that fits in
#	the portable 32-bit shell arithmetic range.
#
#	Returns:
#		0 on success
#		1 for invalid input, an out-of-range operand, product or result,
#		  a failed awk, or a write error (diagnostic on stderr and no
#		  partial output)
#		2 if fewer than four arguments are passed
#
#	Example of use:
#	MWH=$(num_muldiv 150000 900 3600 floor)   # 37500
#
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
