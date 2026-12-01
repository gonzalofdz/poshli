# shellcheck shell=sh
#
#  POSHLI - POSIX Shell Library
#  String manipulation and predicates module
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#

if [ -z "${_POSHLI_STR_LOADED+x}" ]; then
_POSHLI_STR_LOADED=1

# Case mapping in str_lower/str_upper converts numeric code points with our own
# generated Unicode data (see src/case_data.sh and tools/gen_case.py), so
# the result is the same in every locale, shell and awk implementation.
# UTF-8 is validated, decoded, mapped and re-encoded through ASCII and
# numbers only (od, awk, printf): no tool ever interprets non-ASCII text.

str_empty() {
#	Returns 0 if no argument is given or the argument is empty.
#
#	Example of use:
#	str_empty "$STR" && echo "String is empty" || echo "String is not empty"
#
	[ $# -eq 0 ] || [ -z "$1" ]
}

str_trim() {
#	Prints the argument with leading and trailing spaces and tabs removed.
#
#	Example of use:
#	TRIMMED=$(str_trim "  hello  ")
#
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
#	Prints the second argument converted to lower or upper case, as
#	selected by the first argument.
#
#	The mapping covers the Unicode simple case mappings plus the
#	unconditional one-to-many mappings (for example U+00DF uppercases
#	to SS): ASCII, Latin, Greek and Cyrillic letters are guaranteed
#	and tested, and any other code point with a generated mapping is
#	converted too. Code points without a mapping (emoji, CJK, symbols,
#	punctuation, combining marks) are preserved unchanged. Invalid
#	UTF-8 prints nothing, writes a diagnostic to standard error and
#	returns 1, exactly like str_len. If od cannot read the input bytes,
#	the function fails in the same closed way. Contextual and
#	language-specific rules are not applied: U+03A3 always lowercases to
#	U+03C3 (no contextual final sigma) and str_upper "i" is I in every
#	locale.
#
#	The conversion is performed over numeric code points with our own
#	generated data (src/case_data.sh), so the result is identical in
#	every locale, shell and awk implementation.
#
#	Example of use:
#	LOWER=$(_poshli_str_case_map lower "HELLO")
#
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
	#	The mapping table travels on standard input behind a "!"
	#	line, never as an argument (no ARG_MAX exposure), followed by
	#	the input as decimal byte numbers from od. awk only sees
	#	ASCII: numbers, table records and octal escape text. The
	#	whole result is buffered and printed only on success, so a
	#	failed call prints nothing.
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
				# code point -> UTF-8 bytes as octal escapes
				if (c < 128)
					return esc(c)
				if (c < 2048)
					return esc(192 + int(c / 64)) esc(128 + (c % 64))
				if (c < 65536)
					return esc(224 + int(c / 4096)) esc(128 + (int(c / 64) % 64)) esc(128 + (c % 64))
				return esc(240 + int(c / 262144)) esc(128 + (int(c / 4096) % 64)) esc(128 + (int(c / 64) % 64)) esc(128 + (c % 64))
			}
			function mapcp(c) {
				# mapped code point(s) as octal escapes
				if (c in xmap)
					return xmap[c]
				if (c in map)
					return enc(map[c])
				return enc(c)
			}
			BEGIN {
				# precomputed "\0nnn" octal escape for every byte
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
				# One buffer slot per od line keeps appending
				# linear; the slots are printed in order at END.
				rec = ""
				for (i = 1; i <= NF; i++) {
					b = $i + 0
					if (need > 0) {
						# continuation byte; nlo/nhi exclude
						# overlongs, surrogates and > U+10FFFF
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
#	Prints the argument converted to lowercase.
#
#	Applies Unicode case mapping with the generated POSHLI data:
#	ASCII, Latin, Greek and Cyrillic letters are mapped (any other
#	code point with a generated mapping is converted too), code
#	points without a mapping (emoji, CJK, symbols, punctuation,
#	combining marks) are preserved unchanged, and invalid UTF-8
#	prints nothing, writes a diagnostic to standard error and
#	returns 1. If od cannot read the input bytes, it fails in the
#	same closed way. The result is identical in every locale, shell
#	and awk implementation. See Unicode Support in README.md.
#
#	Example of use:
#	LOWER=$(str_lower "HELLO")
#
	if [ $# -eq 0 ]; then
		printf '%s\n' "" || return 1
		return 0
	fi
	_poshli_str_case_map lower "$1"
}

str_upper() {
#	Prints the argument converted to uppercase.
#
#	Same behavior as str_lower: Unicode case mapping with the generated
#	POSHLI data, including the unconditional one-to-many mappings
#	(for example U+00DF expands to SS and the result can be longer
#	than the input). Code points without a mapping are preserved
#	unchanged, and invalid UTF-8 prints nothing, writes a diagnostic
#	to standard error and returns 1. If od cannot read the input
#	bytes, it fails in the same closed way. See Unicode Support in
#	README.md.
#
#	Example of use:
#	UPPER=$(str_upper "hello")
#
	if [ $# -eq 0 ]; then
		printf '%s\n' "" || return 1
		return 0
	fi
	_poshli_str_case_map upper "$1"
}

str_starts_with() {
#	Returns 0 if the first argument begins with the second argument.
#
#	Example of use:
#	str_starts_with "https://example.com" "https" && echo "URL uses HTTPS" || echo "URL does not use HTTPS"
#
	[ $# -ge 2 ] || return 1
	case "$1" in
		"$2"*) return 0 ;;
		*) return 1 ;;
	esac
}

str_ends_with() {
#	Returns 0 if the first argument ends with the second argument.
#
#	Example of use:
#	str_ends_with "script.sh" ".sh" && echo "Shell script" || echo "Not a shell script"
#
	[ $# -ge 2 ] || return 1
	case "$1" in
		*"$2") return 0 ;;
		*) return 1 ;;
	esac
}

str_contains() {
#	Returns 0 if the first argument contains the second argument.
#
#	Example of use:
#	str_contains "hello world" "world" && echo "Substring found" || echo "Substring not found"
#
	[ $# -ge 2 ] || return 1
	case "$1" in
		*"$2"*) return 0 ;;
		*) return 1 ;;
	esac
}

str_len() {
#	Prints the number of Unicode code points in the argument.
#
#	The argument must be valid UTF-8. Invalid input produces no count, a
#	diagnostic on standard error, and status 1. If od cannot read the
#	input bytes or awk cannot complete the count, the same closed failure
#	occurs with the corresponding diagnostic.
#
#	Example of use:
#	LEN=$(str_len "España")
#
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
#	Prints the exact number of bytes in the argument.
#
#	The count comes from wc -c and is normalized through awk,
#	because some BSD and macOS wc implementations pad counts
#	with leading blanks. Both are POSIX utilities. If wc cannot count
#	the bytes or awk cannot normalize the output, the function prints
#	nothing, writes a diagnostic to standard error, and returns 1.
#
#	Example of use:
#	BYTES=$(str_len_bytes "España")
#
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
#	Prints the third argument with every occurrence of the first replaced by the second.
#
#	Example of use:
#	RESULT=$(str_replace "foo" "bar" "foo baz")
#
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
#	Prints the first argument with the leading second argument removed
#	when it is present, and unchanged otherwise.
#
#	The match is literal and case-sensitive: characters such as * and ?
#	in the prefix are not pattern metacharacters. An empty prefix leaves
#	the string unchanged. The function preserves every byte it receives
#	and does not validate UTF-8.
#
#	Returns:
#		0 on success
#		1 if the result cannot be written
#		2 if fewer than two arguments are passed
#
#	Example of use:
#	REST=$(str_remove_prefix "https://example.com" "https://")
#
	[ $# -ge 2 ] || return 2
	printf '%s\n' "${1#"$2"}" || return 1
}

str_remove_suffix() {
#	Prints the first argument with the trailing second argument removed
#	when it is present, and unchanged otherwise.
#
#	The match is literal and case-sensitive: characters such as * and ?
#	in the suffix are not pattern metacharacters. An empty suffix leaves
#	the string unchanged. The function preserves every byte it receives
#	and does not validate UTF-8.
#
#	Returns:
#		0 on success
#		1 if the result cannot be written
#		2 if fewer than two arguments are passed
#
#	Example of use:
#	BASE=$(str_remove_suffix "archive.tar.gz" ".gz")
#
	[ $# -ge 2 ] || return 2
	printf '%s\n' "${1%"$2"}" || return 1
}

str_repeat() {
#	Prints the first argument repeated as many times as the second
#	argument requests.
#
#	The count is a decimal natural number with optional leading zeros,
#	in the range 0..100000. Zero and an empty string both print an
#	empty line. A count above the limit returns 1 with a diagnostic,
#	because larger results are not practical in a POSIX shell loop;
#	use awk or head(1) to generate large data.
#
#	The implementation uses binary doubling: the time and the memory
#	grow with the size of the result, not with the square of the count.
#	A simple append loop would make large counts unusable. The count is
#	normalized before any arithmetic because some shells interpret
#	leading-zero numbers as octal in $((...)). Every byte of the
#	argument is preserved; the function does not validate UTF-8.
#
#	Returns:
#		0 on success
#		1 if the count is invalid or out of range, or the result cannot
#		  be written (no partial output for a count error)
#		2 if fewer than two arguments are passed
#
#	Example of use:
#	RULE=$(str_repeat "-" 40)
#
	[ $# -ge 2 ] || return 2
	case "$2" in
	'' | *[!0123456789]*) return 1 ;;
	esac
	_poshli_str_repeat_count=$2
	_poshli_str_repeat_count=${_poshli_str_repeat_count#"${_poshli_str_repeat_count%%[!0]*}"}
	[ -n "$_poshli_str_repeat_count" ] || _poshli_str_repeat_count=0
	#	A seven-digit count is always above the limit, and rejecting it
	#	before the numeric test avoids overflow on long inputs.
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
#	Prints the arguments after the first joined by the first argument.
#
#	The first argument is the separator; every remaining argument is an
#	item. With no items the function prints an empty line. Empty items
#	are preserved, so str_join "," "" "" prints a single comma. The
#	function preserves every byte it receives and does not validate
#	UTF-8; items may contain newlines.
#
#	Returns:
#		0 on success
#		1 if the result cannot be written
#		2 if no separator is passed
#
#	Example of use:
#	LIST=$(str_join ", " "one" "two" "three")
#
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
#	Prints the argument as a single POSIX shell word.
#
#	The result is wrapped in single quotes and every embedded single
#	quote is encoded as '\''. It is a valid shell word, but not
#	necessarily the shortest encoding: a quote at the beginning or the
#	end can leave redundant empty quotes. Evaluating the result as one
#	word recovers the original bytes exactly, including spaces, tabs,
#	newlines and shell metacharacters. The function preserves every
#	byte it receives and does not validate UTF-8. NUL cannot appear in
#	a shell argument.
#
#	This function only quotes data; it does not validate it and does not
#	make arbitrary text safe to run in any context other than as one
#	shell word.
#
#	Returns:
#		0 on success, including the empty string and the no-argument case
#		1 if the result cannot be written
#
#	Example of use:
#	SAFE=$(str_quote "$USER_INPUT")
#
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
