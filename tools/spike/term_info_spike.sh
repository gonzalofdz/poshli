#!/bin/sh
# shellcheck shell=sh
#
#  POSHLI - Informational terminal spike (development only)
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#
#  PURPOSE
#  -------
#  Evaluate three purely informational terminal queries using only POSIX
#  mechanisms:
#
#	term_is_tty [fd]   test -t fd (POSIX)
#	term_type          $TERM (POSIX environment variable)
#	term_ttyname       tty(1) over stdin (POSIX utility)
#
#  The functions capture information. They never emit control sequences,
#  colours, cursor movement, spinners or progress output.
#
#  SCOPE (deliberately NOT here)
#  -----------------------------
#  No terminal formatting, no stty size, no tput, no terminfo, no traps,
#  no background processes, no temporary files and no eval. COLUMNS, LINES
#  and /dev/tty are observed by the matrix runner but are not public
#  functions in this spike.
#
#  This file is development-only. It is not part of poshli.sh, it is not
#  loaded by the bundle and it defines no public API.
#

_spike_term_is_tty() {
#	Returns 0 when the file descriptor is associated with a terminal and
#	1 otherwise. The default descriptor is 1.
#
#	Only a single decimal digit 0-9 is accepted. An empty argument, a
#	non-numeric argument, a value outside that range or a closed
#	descriptor returns 1.
#
#	Example of use:
#	_spike_term_is_tty 0 && printf 'stdin is a terminal\n'
#
	_spike_term_is_tty_fd=${1-1}
	case $_spike_term_is_tty_fd in
	[0-9]) ;;
	*)
		unset _spike_term_is_tty_fd
		return 1
		;;
	esac
	if [ -t "$_spike_term_is_tty_fd" ]; then
		unset _spike_term_is_tty_fd
		return 0
	fi
	unset _spike_term_is_tty_fd
	return 1
}

_spike_term_has_control() {
#	Internal helper: returns 0 when the argument contains a C0 control
#	byte (0x01-0x1F) or DEL (0x7F), and 1 otherwise.
#
	_spike_term_has_control_chars=$(printf '\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017\020\021\022\023\024\025\026\027\030\031\032\033\034\035\036\037\177') || {
		unset _spike_term_has_control_chars
		return 0
	}
	case ${1-} in
	*[$_spike_term_has_control_chars]*)
		unset _spike_term_has_control_chars
		return 0
		;;
	esac
	unset _spike_term_has_control_chars
	return 1
}

_spike_term_type() {
#	Prints the value of TERM followed by one newline and returns 0.
#
#	Returns 1 with no stdout when TERM is unset, empty or contains LF or
#	CR. The value is returned verbatim: this function does not normalise
#	or interpret terminal names.
#
#	Example of use:
#	term=$(_spike_term_type) || term=unknown
#
	_spike_term_type_value=${TERM-}
	if [ -z "$_spike_term_type_value" ]; then
		unset _spike_term_type_value
		return 1
	fi
	if _spike_term_has_control "$_spike_term_type_value"; then
		unset _spike_term_type_value
		return 1
	fi
	if ! printf '%s\n' "$_spike_term_type_value"; then
		unset _spike_term_type_value
		return 1
	fi
	unset _spike_term_type_value
	return 0
}

_spike_term_ttyname() {
#	Prints the terminal name associated with standard input followed by
#	one newline and returns 0.
#
#	Returns 1 with no stdout when stdin is not a terminal. If stdin is a
#	terminal but tty(1) fails or returns an empty or multi-line result,
#	the function returns 1, writes a diagnostic to stderr and writes
#	nothing to stdout.
#
#	The name is opaque: its format depends on the implementation. This
#	function deliberately queries stdin only. Capturing the name of
#	stdout or stderr inside $(...) is not portable because command
#	substitution replaces stdout with a pipe.
#
#	Example of use:
#	name=$(_spike_term_ttyname) || name=not-a-terminal
#
	if [ ! -t 0 ]; then
		return 1
	fi
	_spike_term_ttyname_name=$(tty 2>/dev/null) || {
		unset _spike_term_ttyname_name
		printf 'poshli: term_ttyname: could not query the terminal name\n' >&2
		return 1
	}
	if [ -z "$_spike_term_ttyname_name" ]; then
		unset _spike_term_ttyname_name
		printf 'poshli: term_ttyname: tty returned an empty name\n' >&2
		return 1
	fi
	if _spike_term_has_control "$_spike_term_ttyname_name"; then
		unset _spike_term_ttyname_name
		printf 'poshli: term_ttyname: tty returned a name with control characters\n' >&2
		return 1
	fi
	if ! printf '%s\n' "$_spike_term_ttyname_name"; then
		unset _spike_term_ttyname_name
		printf 'poshli: term_ttyname: could not write the result\n' >&2
		return 1
	fi
	unset _spike_term_ttyname_name
	return 0
}

_spike_term_observe_positive_decimal() {
#	Observation helper for the matrix runner. It applies the proposed
#	positive-decimal shape to COLUMNS and LINES without exposing a public
#	function. Returns 0 for 1-9 digits without a leading zero.
#
	_spike_term_observe_value=${1-}
	case $_spike_term_observe_value in
	''|*[!0-9]*)
		unset _spike_term_observe_value
		return 1
		;;
	0*)
		unset _spike_term_observe_value
		return 1
		;;
	esac
	if [ "${#_spike_term_observe_value}" -gt 9 ]; then
		unset _spike_term_observe_value
		return 1
	fi
	unset _spike_term_observe_value
	return 0
}

_spike_term_dump() {
#	Development probe used by run_term_spike.sh. It prints the result of
#	each candidate plus the raw environment values relevant to the spike.
#	This is not public API and is not part of poshli.sh.
#
	printf 'TERM=<%s>\n' "${TERM-}"
	printf 'COLUMNS=<%s>\n' "${COLUMNS-}"
	printf 'LINES=<%s>\n' "${LINES-}"

	_spike_term_dump_fd=0
	while [ "$_spike_term_dump_fd" -le 3 ]; do
		_spike_term_is_tty "$_spike_term_dump_fd"
		printf 'is_tty_%s=%s\n' "$_spike_term_dump_fd" "$?"
		_spike_term_dump_fd=$((_spike_term_dump_fd + 1))
	done
	unset _spike_term_dump_fd

	_spike_term_dump_value=$(_spike_term_type 2>/dev/null)
	_spike_term_dump_status=$?
	printf 'term_type_status=%s\n' "$_spike_term_dump_status"
	printf 'term_type=<%s>\n' "$_spike_term_dump_value"
	unset _spike_term_dump_value _spike_term_dump_status

	_spike_term_dump_value=$(_spike_term_ttyname)
	_spike_term_dump_status=$?
	printf 'ttyname_status=%s\n' "$_spike_term_dump_status"
	printf 'ttyname=<%s>\n' "$_spike_term_dump_value"
	unset _spike_term_dump_value _spike_term_dump_status

	_spike_term_observe_positive_decimal "${COLUMNS-}"
	printf 'columns_valid=%s\n' "$?"
	_spike_term_observe_positive_decimal "${LINES-}"
	printf 'lines_valid=%s\n' "$?"

	_spike_term_dump_value=$( (tty </dev/tty) 2>/dev/null )
	_spike_term_dump_status=$?
	printf 'controlling_tty_status=%s\n' "$_spike_term_dump_status"
	printf 'controlling_tty=<%s>\n' "$_spike_term_dump_value"
	unset _spike_term_dump_value _spike_term_dump_status

	return 0
}

# --- minimal self-test harness -------------------------------------------

_spike_term_tests=0
_spike_term_failed=0

_spike_term_assert_eq() {
	_spike_term_tests=$((_spike_term_tests + 1))
	if [ "$2" = "$3" ]; then
		printf 'ok   %s\n' "$1"
	else
		_spike_term_failed=$((_spike_term_failed + 1))
		printf 'FAIL %s\n' "$1"
		printf '     got:  <%s>\n' "$2"
		printf '     want: <%s>\n' "$3"
	fi
}

_spike_term_assert_status() {
	_spike_term_tests=$((_spike_term_tests + 1))
	if [ "$2" -eq "$3" ]; then
		printf 'ok   %s (status %s)\n' "$1" "$3"
	else
		_spike_term_failed=$((_spike_term_failed + 1))
		printf 'FAIL %s\n' "$1"
		printf '     got status:  %s\n' "$3"
		printf '     want status: %s\n' "$2"
	fi
}

_spike_term_naive_ttyname() {
#	Negative control: a deliberately incorrect implementation that returns
#	success without checking whether stdin is a terminal.
#
	tty >/dev/null 2>&1
	return 0
}

_spike_term_selftest() {
	printf '%s\n' '--- term_info_spike: informational terminal queries ---'

	# term_is_tty: invalid descriptors always return 1.
	_spike_term_is_tty ""
	_spike_term_assert_status 'is_tty: empty fd is false' 1 "$?"
	_spike_term_is_tty "-1"
	_spike_term_assert_status 'is_tty: negative fd is false' 1 "$?"
	_spike_term_is_tty "abc"
	_spike_term_assert_status 'is_tty: non-numeric fd is false' 1 "$?"
	_spike_term_is_tty "10"
	_spike_term_assert_status 'is_tty: two-digit fd is false' 1 "$?"

	# term_is_tty: no argument follows fd 1.
	_spike_term_is_tty
	_spike_term_noarg_status=$?
	if [ -t 1 ]; then
		_spike_term_assert_status 'is_tty: default fd follows stdout' 0 "$_spike_term_noarg_status"
	else
		_spike_term_assert_status 'is_tty: default fd follows stdout' 1 "$_spike_term_noarg_status"
	fi
	unset _spike_term_noarg_status

	# term_is_tty: fd 0 follows the actual stdin.
	_spike_term_is_tty 0
	_spike_term_fd0_status=$?
	if [ -t 0 ]; then
		_spike_term_assert_status 'is_tty: fd 0 follows stdin' 0 "$_spike_term_fd0_status"
	else
		_spike_term_assert_status 'is_tty: fd 0 follows stdin' 1 "$_spike_term_fd0_status"
	fi
	unset _spike_term_fd0_status

	# term_is_tty: a predicate writes nothing to stdout.
	_spike_term_out=$(_spike_term_is_tty 1 2>/dev/null)
	_spike_term_assert_eq 'is_tty: writes no stdout' "" "$_spike_term_out"
	unset _spike_term_out

	# term_is_tty: a closed descriptor is false.
	( exec 9>&-; _spike_term_is_tty 9 )
	_spike_term_assert_status 'is_tty: closed fd 9 is false' 1 "$?"

	# term_is_tty: extra arguments are ignored; fd 1 is used.
	_spike_term_is_tty 1 extra
	_spike_term_extra_status=$?
	if [ -t 1 ]; then
		_spike_term_assert_status 'is_tty: extra argument is ignored' 0 "$_spike_term_extra_status"
	else
		_spike_term_assert_status 'is_tty: extra argument is ignored' 1 "$_spike_term_extra_status"
	fi
	unset _spike_term_extra_status

	# term_type: unavailable values are a negative result with no output.
	_spike_term_out=$( (unset TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: unset TERM returns 1' 1 "$_spike_term_st"
	_spike_term_assert_eq 'type: unset TERM writes no stdout' "" "$_spike_term_out"
	_spike_term_out=$( (TERM=""; export TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: empty TERM returns 1' 1 "$_spike_term_st"
	_spike_term_assert_eq 'type: empty TERM writes no stdout' "" "$_spike_term_out"

	# term_type: valid values are returned verbatim.
	_spike_term_out=$( (TERM=dumb; export TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: dumb returns 0' 0 "$_spike_term_st"
	_spike_term_assert_eq 'type: dumb is preserved' "dumb" "$_spike_term_out"
	_spike_term_out=$( (TERM=xterm-256color; export TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: xterm-256color returns 0' 0 "$_spike_term_st"
	_spike_term_assert_eq 'type: xterm-256color is preserved' "xterm-256color" "$_spike_term_out"
	_spike_term_out=$( (TERM='a b'; export TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: spaces are preserved' 0 "$_spike_term_st"
	_spike_term_assert_eq 'type: spaces are returned' 'a b' "$_spike_term_out"
	_spike_term_out=$( (TERM='a%b\c'; export TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: printf metacharacters are preserved' 0 "$_spike_term_st"
	_spike_term_assert_eq 'type: printf metacharacters are returned' 'a%b\c' "$_spike_term_out"

	# A long value is returned verbatim; it is not truncated.
	_spike_term_long=
	_spike_term_i=0
	while [ "$_spike_term_i" -lt 100 ]; do
		_spike_term_long=${_spike_term_long}x
		_spike_term_i=$((_spike_term_i + 1))
	done
	_spike_term_out=$( (TERM=$_spike_term_long; export TERM; _spike_term_type) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: long TERM returns 0' 0 "$_spike_term_st"
	_spike_term_assert_eq 'type: long TERM is preserved' "$_spike_term_long" "$_spike_term_out"
	unset _spike_term_long _spike_term_i

	# term_type: LF and CR are rejected.
	_spike_term_out=$( (
		TERM=$(printf 'x\ny')
		export TERM
		_spike_term_type
	) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: LF in TERM returns 1' 1 "$_spike_term_st"
	_spike_term_assert_eq 'type: LF in TERM writes no stdout' "" "$_spike_term_out"
	_spike_term_out=$( (
		TERM=$(printf 'x\ry')
		export TERM
		_spike_term_type
	) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'type: CR in TERM returns 1' 1 "$_spike_term_st"
	_spike_term_assert_eq 'type: CR in TERM writes no stdout' "" "$_spike_term_out"
	for _spike_term_ctrl in \
		"$(printf 'x\033y')" \
		"$(printf 'x\007y')" \
		"$(printf 'x\011y')" \
		"$(printf 'x\177y')"
	do
		_spike_term_out=$( (
			TERM=$_spike_term_ctrl
			export TERM
			_spike_term_type
		) 2>/dev/null)
		_spike_term_st=$?
		_spike_term_assert_status 'type: other control in TERM returns 1' 1 "$_spike_term_st"
		_spike_term_assert_eq 'type: other control in TERM writes no stdout' "" "$_spike_term_out"
	done
	unset _spike_term_ctrl
	unset _spike_term_out _spike_term_st

	# A write failure must return 1, not be hidden by unset. The status is
	# carried through fd 3 because stdout is deliberately closed.
	_spike_term_write_status=$(
		(
			TERM=xterm
			export TERM
			exec 3>&1
			_spike_term_type >&-
			printf '%s' "$?" >&3
		) 3>&1 2>/dev/null
	)
	_spike_term_assert_eq 'type: write failure returns 1' "1" "$_spike_term_write_status"
	unset _spike_term_write_status

	# term_ttyname: without a terminal it is a negative result with no output.
	if [ ! -t 0 ]; then
		_spike_term_out=$(_spike_term_ttyname 2>/dev/null)
		_spike_term_st=$?
		_spike_term_assert_status 'ttyname: non-tty stdin returns 1' 1 "$_spike_term_st"
		_spike_term_assert_eq 'ttyname: non-tty stdin writes no stdout' "" "$_spike_term_out"

		# Negative control: the naive implementation returns 0 on the same
		# input, so the test above can distinguish the two behaviours.
		_spike_term_naive_ttyname
		_spike_term_assert_status 'negative control: naive ttyname returns 0 on non-tty stdin' 0 "$?"
	else
		_spike_term_out=$(_spike_term_ttyname 2>/dev/null)
		_spike_term_st=$?
		_spike_term_assert_status 'ttyname: tty stdin returns 0' 0 "$_spike_term_st"
		if [ -n "$_spike_term_out" ]; then
			_spike_term_assert_eq 'ttyname: tty name is non-empty' "yes" "yes"
		else
			_spike_term_assert_eq 'ttyname: tty name is non-empty' "no" "yes"
		fi
	fi
	unset _spike_term_out _spike_term_st

	# The functions must remain usable under set -u.
	_spike_term_out=$( (
		set -u
		unset TERM
		_spike_term_type
	) 2>/dev/null)
	_spike_term_st=$?
	_spike_term_assert_status 'set -u: unset TERM returns 1' 1 "$_spike_term_st"
	( set -u; _spike_term_is_tty "bad" )
	_spike_term_assert_status 'set -u: invalid fd returns 1' 1 "$?"
	if [ -t 0 ]; then
		( set -u; _spike_term_ttyname >/dev/null ) 2>/dev/null
		_spike_term_assert_status 'set -u: ttyname on tty returns 0' 0 "$?"
	else
		( set -u; _spike_term_ttyname ) 2>/dev/null
		_spike_term_assert_status 'set -u: ttyname on non-tty returns 1' 1 "$?"
	fi
	unset _spike_term_out _spike_term_st

	printf '\n%s\n' "--- result: $_spike_term_tests tests, $_spike_term_failed failures ---"
	[ "$_spike_term_failed" -eq 0 ]
}

# Source-only mode lets run_term_spike.sh load the functions in a target
# shell without running the self-test.
if [ "${POSHLI_TERM_SPIKE_LIBRARY_ONLY:-0}" != 1 ]; then
	_spike_term_selftest
fi
