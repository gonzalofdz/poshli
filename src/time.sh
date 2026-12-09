# shellcheck shell=sh
#
#  POSHLI - POSIX Shell Library
#  Time module: deterministic proleptic Gregorian calendar arithmetic
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#

if [ -z "${_POSHLI_TIME_LOADED+x}" ]; then
_POSHLI_TIME_LOADED=1

_poshli_time_is_integer() {
#	Returns 0 if "$1" is a decimal integer with an optional sign.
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
#	Prints the canonical decimal form of a validated integer: no leading
#	zero, no leading "+", and zero without sign.
#
#	Returns 1 when the input is longer than 16 characters. The bound keeps
#	the zero-stripping loop bounded, so a hostile argument cannot trigger
#	quadratic work in shells that copy the string on every expansion.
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
#	Returns 0 if "$1" is a leap year in the proleptic Gregorian calendar.
	[ $(( $1 % 4 )) -eq 0 ] || return 1
	if [ $(( $1 % 100 )) -ne 0 ]; then
		return 0
	fi
	[ $(( $1 % 400 )) -eq 0 ]
}

time_civil_to_day() {
#	Prints the number of days from 1970-01-01 to the civil date
#	"$1-$2-$3" in the proleptic Gregorian calendar.
#
#	Returns 0 on success, 1 for an invalid date or a write failure, and 2
#	when fewer than three arguments are passed. Invalid input produces no
#	stdout.
#
#	The result is always in -719162..2932896 (0001-01-01..9999-12-31),
#	which is safe in $(( )) on a 32-bit shell. Arguments may carry leading
#	zeros and a leading "+"; no argument may exceed 16 characters.
#
#	Example of use:
#		d=$(time_civil_to_day 2026 12 9) || exit 1
#		printf '%s\n' "$d"   # 20796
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
#	Prints the civil date for "$1", the number of days from 1970-01-01, as
#	YYYY-MM-DD in the proleptic Gregorian calendar.
#
#	Returns 0 on success, 1 for an out-of-range or invalid day or a write
#	failure, and 2 when no argument is passed. Invalid input produces no
#	stdout.
#
#	The accepted range is -719162..2932896 (0001-01-01..9999-12-31). The
#	output always uses four digits for the year and two for the month and
#	day, so it sorts lexicographically in the same order as the dates.
#
#	Example of use:
#		time_day_to_civil 20796   # 2026-12-09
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
#	Prints the ISO weekday for "$1", the number of days from 1970-01-01:
#	1 = Monday, ..., 7 = Sunday.
#
#	Returns 0 on success, 1 for an out-of-range or invalid day or a write
#	failure, and 2 when no argument is passed. Invalid input produces no
#	stdout.
#
#	The accepted range is the same as time_day_to_civil. The calculation
#	normalizes the remainder so that days before the epoch are correct in
#	shells where a negative dividend gives a negative remainder.
#
#	Example of use:
#		time_weekday 20796   # 3 (Wednesday)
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
#	Parses a strict HH:MM time and prints the number of seconds since
#	midnight, in 0..86340 (23:59 is the largest accepted time).
#
#	Returns 0 on success, 1 for a malformed time or a write failure, and 2
#	when no argument is passed. Invalid input produces no stdout.
#
#	The format is exactly two digits, a colon, and two digits: hours
#	00..23 and minutes 00..59. Values such as 24:00, 23:60, 1:00, 01:0 and
#	01:00:00 are rejected.
#
#	Example of use:
#		time_parse_hhmm 12:34   # 45240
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
#	Formats "$1" seconds as [-]HH:MM:SS.
#
#	Returns 0 on success, 1 for an out-of-range or invalid number or a
#	write failure, and 2 when no argument is passed. Invalid input
#	produces no stdout.
#
#	The input is limited to -2147483647..2147483647 seconds (about 68
#	years) so the arithmetic stays safe on a 32-bit shell. Hours are not
#	limited to 24 and have at least two digits. Zero is 00:00:00, and a
#	negative value carries a single leading "-".
#
#	Example of use:
#		time_format_duration 3661   # 01:01:01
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
