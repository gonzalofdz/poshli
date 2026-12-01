#!/bin/sh
#
# POSHLI - Unit tests for num.sh
#
# SPDX-License-Identifier: LGPL-3.0-only
# Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
# This file is part of POSHLI. See LICENSE for the full license text.
#

# Locate test_runner.sh and num.sh
TEST_DIR=$(cd "$(dirname "$0")" && pwd)
. "$TEST_DIR/test_runner.sh"

if [ -n "$POSHLI_TEST_BUNDLE" ]; then
	. "$TEST_DIR/../poshli.sh"
else
	. "$TEST_DIR/../src/num.sh"
fi

printf '\n--- Running num.sh tests ---\n'

# Argument count validation: predicates treat a missing argument as false (status 1);
# num_randomize is operational and reports a missing argument as invalid usage (status 2).
num_is_integer
assert_status 1 $? "num_is_integer without argument is invalid (status 1)"
num_is_natural
assert_status 1 $? "num_is_natural without argument is invalid (status 1)"
num_is_number
assert_status 1 $? "num_is_number without argument is invalid (status 1)"
num_is_hex
assert_status 1 $? "num_is_hex without argument is invalid (status 1)"
num_is_bin
assert_status 1 $? "num_is_bin without argument is invalid (status 1)"
num_is_octal
assert_status 1 $? "num_is_octal without argument is invalid (status 1)"
num_is_bool
assert_status 1 $? "num_is_bool without argument is invalid (status 1)"
num_randomize
assert_status 2 $? "num_randomize requires argument (status 2)"

# Predicates must also return status 1 without arguments under nounset.
(
	set -u
	num_is_integer
)
assert_status 1 $? "num_is_integer without argument under nounset is invalid (status 1)"
(
	set -u
	num_is_natural
)
assert_status 1 $? "num_is_natural without argument under nounset is invalid (status 1)"
(
	set -u
	num_is_number
)
assert_status 1 $? "num_is_number without argument under nounset is invalid (status 1)"
(
	set -u
	num_is_hex
)
assert_status 1 $? "num_is_hex without argument under nounset is invalid (status 1)"
(
	set -u
	num_is_bin
)
assert_status 1 $? "num_is_bin without argument under nounset is invalid (status 1)"
(
	set -u
	num_is_octal
)
assert_status 1 $? "num_is_octal without argument under nounset is invalid (status 1)"
(
	set -u
	num_is_bool
)
assert_status 1 $? "num_is_bool without argument under nounset is invalid (status 1)"

# num_is_integer tests
num_is_integer "42"; assert_true $? "num_is_integer: 42"
num_is_integer "-42"; assert_true $? "num_is_integer: -42"
num_is_integer "+42"; assert_true $? "num_is_integer: +42"
num_is_integer "0012"; assert_true $? "num_is_integer: 0012"
num_is_integer "0"; assert_true $? "num_is_integer: 0"

num_is_integer "+"; assert_status 1 $? "num_is_integer rejects: +"
num_is_integer "-"; assert_status 1 $? "num_is_integer rejects: -"
num_is_integer "12-3"; assert_status 1 $? "num_is_integer rejects: 12-3"
num_is_integer "1+2"; assert_status 1 $? "num_is_integer rejects: 1+2"
num_is_integer "12+"; assert_status 1 $? "num_is_integer rejects: 12+"
num_is_integer "+12+"; assert_status 1 $? "num_is_integer rejects: +12+"
num_is_integer "++1"; assert_status 1 $? "num_is_integer rejects: ++1"
num_is_integer "--1"; assert_status 1 $? "num_is_integer rejects: --1"
num_is_integer ""; assert_status 1 $? "num_is_integer rejects: empty string"
num_is_integer "3.14"; assert_status 1 $? "num_is_integer rejects: 3.14"
num_is_integer " "; assert_status 1 $? "num_is_integer rejects: space"
num_is_integer "abc"; assert_status 1 $? "num_is_integer rejects: abc"

# num_is_natural tests
num_is_natural "0"; assert_true $? "num_is_natural: 0"
num_is_natural "1"; assert_true $? "num_is_natural: 1"
num_is_natural "42"; assert_true $? "num_is_natural: 42"
num_is_natural "0012"; assert_true $? "num_is_natural: 0012"

num_is_natural "-42"; assert_status 1 $? "num_is_natural rejects: -42"
num_is_natural "+42"; assert_status 1 $? "num_is_natural rejects: +42"
num_is_natural "-1"; assert_status 1 $? "num_is_natural rejects: -1"
num_is_natural "+1"; assert_status 1 $? "num_is_natural rejects: +1"
num_is_natural ""; assert_status 1 $? "num_is_natural rejects: empty string"
num_is_natural "3.14"; assert_status 1 $? "num_is_natural rejects: 3.14"
num_is_natural ".5"; assert_status 1 $? "num_is_natural rejects: .5"
num_is_natural "abc"; assert_status 1 $? "num_is_natural rejects: abc"

# num_is_number tests
num_is_number "42"; assert_true $? "num_is_number: 42"
num_is_number "+42"; assert_true $? "num_is_number: +42"
num_is_number "-42"; assert_true $? "num_is_number: -42"
num_is_number "0"; assert_true $? "num_is_number: 0"
num_is_number "0012"; assert_true $? "num_is_number: 0012"
num_is_number "3.14"; assert_true $? "num_is_number: 3.14"
num_is_number "-3.14"; assert_true $? "num_is_number: -3.14"
num_is_number "+0.05"; assert_true $? "num_is_number: +0.05"
num_is_number "100.25"; assert_true $? "num_is_number: 100.25"

# A leading or trailing decimal point is accepted as a valid decimal number
num_is_number ".5"; assert_true $? "num_is_number: .5"
num_is_number "-.5"; assert_true $? "num_is_number: -.5"
num_is_number "+.5"; assert_true $? "num_is_number: +.5"
num_is_number "3."; assert_true $? "num_is_number: 3."
num_is_number "-3."; assert_true $? "num_is_number: -3."

# Scientific notation is not supported
num_is_number "1e10"; assert_status 1 $? "num_is_number rejects: 1e10"
num_is_number "1E10"; assert_status 1 $? "num_is_number rejects: 1E10"
num_is_number "1.5e2"; assert_status 1 $? "num_is_number rejects: 1.5e2"
num_is_number "1.e10"; assert_status 1 $? "num_is_number rejects: 1.e10"
num_is_number ".5E-2"; assert_status 1 $? "num_is_number rejects: .5E-2"
num_is_number "+1e+10"; assert_status 1 $? "num_is_number rejects: +1e+10"
num_is_number "-3E-5"; assert_status 1 $? "num_is_number rejects: -3E-5"
num_is_number "1.2e3"; assert_status 1 $? "num_is_number rejects: 1.2e3"
num_is_number "e10"; assert_status 1 $? "num_is_number rejects: e10"
num_is_number "1e"; assert_status 1 $? "num_is_number rejects: 1e"
num_is_number "1e+"; assert_status 1 $? "num_is_number rejects: 1e+"
num_is_number "1e-"; assert_status 1 $? "num_is_number rejects: 1e-"
num_is_number "1e2e3"; assert_status 1 $? "num_is_number rejects: multiple exponents"
num_is_number "1.2.3e4"; assert_status 1 $? "num_is_number rejects: invalid mantissa"

# Invalid formats
num_is_number "+"; assert_status 1 $? "num_is_number rejects: +"
num_is_number "-"; assert_status 1 $? "num_is_number rejects: -"
num_is_number "12-3"; assert_status 1 $? "num_is_number rejects: 12-3"
num_is_number "1+2"; assert_status 1 $? "num_is_number rejects: 1+2"
num_is_number "12+"; assert_status 1 $? "num_is_number rejects: 12+"
num_is_number "+12+"; assert_status 1 $? "num_is_number rejects: +12+"
num_is_number "++1"; assert_status 1 $? "num_is_number rejects: ++1"
num_is_number "--1"; assert_status 1 $? "num_is_number rejects: --1"
num_is_number ""; assert_status 1 $? "num_is_number rejects: empty string"
num_is_number "."; assert_status 1 $? "num_is_number rejects: ."
num_is_number "-."; assert_status 1 $? "num_is_number rejects: -."
num_is_number "+."; assert_status 1 $? "num_is_number rejects: +."
num_is_number "3.."; assert_status 1 $? "num_is_number rejects: 3.."
num_is_number "1.2.3"; assert_status 1 $? "num_is_number rejects: 1.2.3"
num_is_number "NaN"; assert_status 1 $? "num_is_number rejects: NaN"
num_is_number "Infinity"; assert_status 1 $? "num_is_number rejects: Infinity"
num_is_number " "; assert_status 1 $? "num_is_number rejects: space"
num_is_number "espacio"; assert_status 1 $? "num_is_number rejects: espacio"
num_is_number "abc"; assert_status 1 $? "num_is_number rejects: abc"

# num_is_hex tests
num_is_hex "0"; assert_true $? "num_is_hex: 0"
num_is_hex "1a"; assert_true $? "num_is_hex: 1a"
num_is_hex "DEADBEEF"; assert_true $? "num_is_hex: DEADBEEF"
num_is_hex "0xFF"; assert_true $? "num_is_hex: 0xFF"
num_is_hex "0XFF"; assert_true $? "num_is_hex: 0XFF"
num_is_hex "0x10"; assert_true $? "num_is_hex: 0x10"
num_is_hex "abc"; assert_true $? "num_is_hex: abc"
num_is_hex "0b101"; assert_true $? "num_is_hex: 0b101"

num_is_hex ""; assert_status 1 $? "num_is_hex rejects: empty string"
num_is_hex "0x"; assert_status 1 $? "num_is_hex rejects: 0x"
num_is_hex "0X"; assert_status 1 $? "num_is_hex rejects: 0X"
num_is_hex "12G"; assert_status 1 $? "num_is_hex rejects: 12G"
num_is_hex "xyz"; assert_status 1 $? "num_is_hex rejects: xyz"
num_is_hex "0x0x1"; assert_status 1 $? "num_is_hex rejects: 0x0x1"

# num_is_bin tests
num_is_bin "0"; assert_true $? "num_is_bin: 0"
num_is_bin "1"; assert_true $? "num_is_bin: 1"
num_is_bin "10110"; assert_true $? "num_is_bin: 10110"
num_is_bin "0b1010"; assert_true $? "num_is_bin: 0b1010"
num_is_bin "0B1"; assert_true $? "num_is_bin: 0B1"

num_is_bin ""; assert_status 1 $? "num_is_bin rejects: empty string"
num_is_bin "0b"; assert_status 1 $? "num_is_bin rejects: 0b"
num_is_bin "0B"; assert_status 1 $? "num_is_bin rejects: 0B"
num_is_bin "102"; assert_status 1 $? "num_is_bin rejects: 102"
num_is_bin "abc"; assert_status 1 $? "num_is_bin rejects: abc"
num_is_bin "0b0b1"; assert_status 1 $? "num_is_bin rejects: 0b0b1"

# num_is_octal tests
num_is_octal "0"; assert_true $? "num_is_octal: 0"
num_is_octal "7"; assert_true $? "num_is_octal: 7"
num_is_octal "755"; assert_true $? "num_is_octal: 755"
num_is_octal "0777"; assert_true $? "num_is_octal: 0777"
num_is_octal "0o755"; assert_true $? "num_is_octal: 0o755"
num_is_octal "0O755"; assert_true $? "num_is_octal: 0O755"

num_is_octal ""; assert_status 1 $? "num_is_octal rejects: empty string"
num_is_octal "0o"; assert_status 1 $? "num_is_octal rejects: 0o"
num_is_octal "0O"; assert_status 1 $? "num_is_octal rejects: 0O"
num_is_octal "8"; assert_status 1 $? "num_is_octal rejects: 8"
num_is_octal "09"; assert_status 1 $? "num_is_octal rejects: 09"
num_is_octal "0o8"; assert_status 1 $? "num_is_octal rejects: 0o8"
num_is_octal "0o0o1"; assert_status 1 $? "num_is_octal rejects: 0o0o1"

# Non-ASCII digits are never accepted, regardless of locale or shell
num_is_integer "١٢"; assert_status 1 $? "num_is_integer rejects: Arabic-Indic digits"
num_is_natural "١٢"; assert_status 1 $? "num_is_natural rejects: Arabic-Indic digits"
num_is_number "١٢.٥"; assert_status 1 $? "num_is_number rejects: Arabic-Indic digits"
num_is_hex "١a"; assert_status 1 $? "num_is_hex rejects: Arabic-Indic digit"
num_is_octal "١"; assert_status 1 $? "num_is_octal rejects: Arabic-Indic digit"
num_is_integer "１２"; assert_status 1 $? "num_is_integer rejects: fullwidth digits"

# num_is_bool tests
num_is_bool "0"; assert_true $? "num_is_bool: 0"
num_is_bool "1"; assert_true $? "num_is_bool: 1"

num_is_bool "true"; assert_true $? "num_is_bool: true"
num_is_bool "TRUE"; assert_true $? "num_is_bool: TRUE"
num_is_bool "True"; assert_true $? "num_is_bool: True"
num_is_bool "tRuE"; assert_true $? "num_is_bool: tRuE"

num_is_bool "false"; assert_true $? "num_is_bool: false"
num_is_bool "FALSE"; assert_true $? "num_is_bool: FALSE"
num_is_bool "False"; assert_true $? "num_is_bool: False"
num_is_bool "fAlSe"; assert_true $? "num_is_bool: fAlSe"

num_is_bool ""; assert_status 1 $? "num_is_bool rejects: empty string"
num_is_bool "yes"; assert_status 1 $? "num_is_bool rejects: yes"
num_is_bool "no"; assert_status 1 $? "num_is_bool rejects: no"
num_is_bool "on"; assert_status 1 $? "num_is_bool rejects: on"
num_is_bool "off"; assert_status 1 $? "num_is_bool rejects: off"
num_is_bool "y"; assert_status 1 $? "num_is_bool rejects: y"
num_is_bool "n"; assert_status 1 $? "num_is_bool rejects: n"
num_is_bool "2"; assert_status 1 $? "num_is_bool rejects: 2"
num_is_bool "-1"; assert_status 1 $? "num_is_bool rejects: -1"

# num_randomize tests
num_randomize 0; assert_status 1 $? "num_randomize rejects limit 0 (status 1)"
num_randomize -1; assert_status 1 $? "num_randomize rejects negative limit (status 1)"
num_randomize abc; assert_status 1 $? "num_randomize rejects non-natural limit (status 1)"
num_randomize 1.5; assert_status 1 $? "num_randomize rejects decimal limit (status 1)"
num_randomize ""; assert_status 1 $? "num_randomize rejects empty limit (status 1)"

# Valid limit: prints a natural number below the limit
res=$(num_randomize 5); assert_true $? "num_randomize 5 succeeds"
num_is_natural "$res"; assert_true $? "num_randomize 5 prints a natural number"
[ "$res" -lt 5 ]; assert_true $? "num_randomize 5 result is below the limit"

# Result always stays within [0, limit) over repeated calls
_i=0
_rand_ok=0
while [ "$_i" -lt 20 ]; do
	_r=$(num_randomize 10)
	num_is_natural "$_r" && [ "$_r" -lt 10 ] && _rand_ok=$((_rand_ok + 1))
	_i=$((_i + 1))
done
assert_eq 20 "$_rand_ok" "num_randomize: 20 results all within [0, 10)"
unset _i _rand_ok _r

# Limit 1 can only produce 0
_i=0
_rand_one=0
while [ "$_i" -lt 10 ]; do
	_r=$(num_randomize 1)
	[ "$_r" = "0" ] && _rand_one=$((_rand_one + 1))
	_i=$((_i + 1))
done
assert_eq 10 "$_rand_one" "num_randomize: limit 1 always returns 0"
unset _i _rand_one _r

# Failure injection: awk is replaced by a shell function inside a subshell.
(
	_test_shim_awk fail
	_out=$(num_randomize 5 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_randomize: failing awk returns 1 with empty stdout"

(
	_test_shim_awk missing
	_out=$(num_randomize 5 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_randomize: missing awk (127) returns 1 with empty stdout"

(
	_test_shim_awk partial
	_out=$(num_randomize 5 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_randomize: failing awk leaks no partial stdout"

(
	_test_shim_awk fail
	_err=$(num_randomize 5 2>&1 >/dev/null)
	case "$_err" in
		*"could not generate a random number"*) exit 0 ;;
		*) exit 1 ;;
	esac
)
assert_true $? "num_randomize: awk failure uses the tool diagnostic"

# Portable range: 2^31-1 is the maximum accepted; one more is rejected.
(
	_out=$(num_randomize 2147483647 2>/dev/null)
	_st=$?
	[ "$_st" -eq 0 ] && num_is_natural "$_out" && [ "$_out" -lt 2147483647 ]
)
assert_true $? "num_randomize: maximum portable limit is accepted"

(
	_out=$(num_randomize 2147483648 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_randomize: limit above the portable maximum is rejected"

(
	_err=$(num_randomize 2147483648 2>&1 >/dev/null)
	[ "$_err" = "poshli: num_randomize: limit out of range (1..2147483647)" ]
)
assert_true $? "num_randomize: out-of-range limit uses the range diagnostic"

(
	_err=$(num_randomize 999999999999999999999999999999 2>&1 >/dev/null)
	[ "$_err" = "poshli: num_randomize: limit out of range (1..2147483647)" ]
)
assert_true $? "num_randomize: huge limit does not leak a shell diagnostic"

unset _out _st _err

# num_to_decimal: missing argument is invalid usage (status 2); an empty
# argument is an invalid value (status 1).
num_to_decimal
assert_status 2 $? "num_to_decimal without argument is invalid usage (status 2)"
(
	set -u
	num_to_decimal
)
assert_status 2 $? "num_to_decimal without argument under nounset is invalid usage (status 2)"

# Valid decimal, hexadecimal, binary and octal forms.
_dec=$(num_to_decimal "0"); assert_eq "0" "$_dec" "num_to_decimal: 0"
_dec=$(num_to_decimal "42"); assert_eq "42" "$_dec" "num_to_decimal: 42"
_dec=$(num_to_decimal "0012"); assert_eq "12" "$_dec" "num_to_decimal: leading zeros are normalized"
_dec=$(num_to_decimal "0x0"); assert_eq "0" "$_dec" "num_to_decimal: 0x0"
_dec=$(num_to_decimal "0x10"); assert_eq "16" "$_dec" "num_to_decimal: 0x10"
_dec=$(num_to_decimal "0xFF"); assert_eq "255" "$_dec" "num_to_decimal: 0xFF"
_dec=$(num_to_decimal "0Xff"); assert_eq "255" "$_dec" "num_to_decimal: 0Xff"
_dec=$(num_to_decimal "0xFFFFFF"); assert_eq "16777215" "$_dec" "num_to_decimal: 0xFFFFFF"
_dec=$(num_to_decimal "0b0"); assert_eq "0" "$_dec" "num_to_decimal: 0b0"
_dec=$(num_to_decimal "0b1010"); assert_eq "10" "$_dec" "num_to_decimal: 0b1010"
_dec=$(num_to_decimal "0B11111111"); assert_eq "255" "$_dec" "num_to_decimal: 0B11111111"
_dec=$(num_to_decimal "0o0"); assert_eq "0" "$_dec" "num_to_decimal: 0o0"
_dec=$(num_to_decimal "0o755"); assert_eq "493" "$_dec" "num_to_decimal: 0o755"
_dec=$(num_to_decimal "0O777"); assert_eq "511" "$_dec" "num_to_decimal: 0O777"

# Prefixes take precedence over other interpretations: 0b101 is binary 5,
# 0o10 is octal 8, and a bare 0777 is decimal 777.
_dec=$(num_to_decimal "0b101"); assert_eq "5" "$_dec" "num_to_decimal: 0b prefix wins over hexadecimal digits"
_dec=$(num_to_decimal "0o10"); assert_eq "8" "$_dec" "num_to_decimal: 0o prefix wins over decimal digits"
_dec=$(num_to_decimal "0777"); assert_eq "777" "$_dec" "num_to_decimal: 0777 is decimal, not octal"

# Extra arguments are ignored, like in other operational functions.
_dec=$(num_to_decimal "0xFF" "ignored"); assert_eq "255" "$_dec" "num_to_decimal: extra arguments are ignored"
num_to_decimal "0xFF" >/dev/null; assert_status 0 $? "num_to_decimal: success status is 0"

# Portable maximum in every supported base.
_dec=$(num_to_decimal "2147483647"); assert_eq "2147483647" "$_dec" "num_to_decimal: decimal maximum"
_dec=$(num_to_decimal "0x7FFFFFFF"); assert_eq "2147483647" "$_dec" "num_to_decimal: hexadecimal maximum"
_dec=$(num_to_decimal "0b1111111111111111111111111111111"); assert_eq "2147483647" "$_dec" "num_to_decimal: binary maximum"
_dec=$(num_to_decimal "0o17777777777"); assert_eq "2147483647" "$_dec" "num_to_decimal: octal maximum"

# Invalid values.
num_to_decimal ""; assert_status 1 $? "num_to_decimal rejects: empty string"
num_to_decimal "+1"; assert_status 1 $? "num_to_decimal rejects: explicit plus sign"
num_to_decimal "-1"; assert_status 1 $? "num_to_decimal rejects: negative value"
num_to_decimal ".5"; assert_status 1 $? "num_to_decimal rejects: leading decimal point"
num_to_decimal "3.14"; assert_status 1 $? "num_to_decimal rejects: decimal point"
num_to_decimal "1e3"; assert_status 1 $? "num_to_decimal rejects: scientific notation"
num_to_decimal "FF"; assert_status 1 $? "num_to_decimal rejects: unprefixed hexadecimal"
num_to_decimal "0x"; assert_status 1 $? "num_to_decimal rejects: empty hexadecimal"
num_to_decimal "0b"; assert_status 1 $? "num_to_decimal rejects: empty binary"
num_to_decimal "0o"; assert_status 1 $? "num_to_decimal rejects: empty octal"
num_to_decimal "0xG"; assert_status 1 $? "num_to_decimal rejects: invalid hexadecimal digit"
num_to_decimal "0b2"; assert_status 1 $? "num_to_decimal rejects: invalid binary digit"
num_to_decimal "0o8"; assert_status 1 $? "num_to_decimal rejects: invalid octal digit"
num_to_decimal " 42"; assert_status 1 $? "num_to_decimal rejects: leading space"
num_to_decimal "42 "; assert_status 1 $? "num_to_decimal rejects: trailing space"

# Out-of-range values in every base, with no output and a stable diagnostic.
(
	_out=$(num_to_decimal "2147483648" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: decimal maximum + 1 returns 1 with empty stdout"
(
	_out=$(num_to_decimal "0x80000000" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: hexadecimal maximum + 1 returns 1 with empty stdout"
(
	_out=$(num_to_decimal "0b10000000000000000000000000000000" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: binary maximum + 1 returns 1 with empty stdout"
(
	_out=$(num_to_decimal "0o20000000000" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: octal maximum + 1 returns 1 with empty stdout"

_err=$(num_to_decimal "2147483648" 2>&1 >/dev/null)
assert_eq "poshli: num_to_decimal: value out of range (0..2147483647)" "$_err" \
	"num_to_decimal: out-of-range value uses the range diagnostic"
_err=$(num_to_decimal "9999999999999999999999999999999999999999" 2>&1 >/dev/null)
assert_eq "poshli: num_to_decimal: value out of range (0..2147483647)" "$_err" \
	"num_to_decimal: huge value does not leak a shell diagnostic"

# Invalid input prints nothing to stdout or stderr.
(
	_out=$(num_to_decimal "FF" 2>&1)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: invalid value is silent and prints no stdout"

# Failure injection: awk is replaced by a shell function inside a subshell.
(
	_test_shim_awk fail
	_out=$(num_to_decimal "0xFF" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: failing awk returns 1 with empty stdout"

(
	_test_shim_awk missing
	_out=$(num_to_decimal "0xFF" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: missing awk (127) returns 1 with empty stdout"

(
	_test_shim_awk partial
	_out=$(num_to_decimal "0xFF" 2>/dev/null)
	_st=$?
	[ "$_st" -eq 1 ] && [ -z "$_out" ]
)
assert_true $? "num_to_decimal: failing awk leaks no partial stdout"

(
	_test_shim_awk fail
	_err=$(num_to_decimal "0xFF" 2>&1 >/dev/null)
	case "$_err" in
		*"could not convert value"*) exit 0 ;;
		*) exit 1 ;;
	esac
)
assert_true $? "num_to_decimal: awk failure uses the tool diagnostic"

# Write failure: printf must report the closed stdout and the function must
# return 1 with every temporary removed.
_dec_wfail=0
( exec 1>&-
	num_to_decimal "0xFF" 2>/dev/null
	_st=$?
	[ -z "${_poshli_num_to_decimal_base+x}${_poshli_num_to_decimal_digits+x}${_poshli_num_to_decimal_out+x}${_poshli_num_to_decimal_status+x}" ] || _st=9
	exit "$_st" ) || _dec_wfail=$?
_test_assert_write_failure "$_dec_wfail" "num_to_decimal: write failure returns 1 and cleans temporaries"

# Temporaries are cleaned on the success path as well, and success writes
# nothing to stderr.
(
	num_to_decimal "0xFF" >/dev/null &&
	[ -z "${_poshli_num_to_decimal_base+x}${_poshli_num_to_decimal_digits+x}${_poshli_num_to_decimal_out+x}${_poshli_num_to_decimal_status+x}" ]
)
assert_true $? "num_to_decimal: temporaries are cleaned on success"
_err=$(num_to_decimal "0xFF" 2>&1 >/dev/null)
assert_eq "" "$_err" "num_to_decimal: success writes nothing to stderr"

unset _dec _dec_wfail

test_summary
