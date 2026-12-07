#!/bin/sh
#
#  POSHLI - Unit tests for term.sh
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#

TEST_DIR=$(cd "$(dirname "$0")" && pwd)
. "$TEST_DIR/test_runner.sh"

TERM_TEST_SHELL="${POSHLI_TEST_SHELL:-/bin/sh}"

if [ -n "$POSHLI_TEST_BUNDLE" ]; then
	TERM_TEST_LIB="$TEST_DIR/../poshli-term.sh"
else
	TERM_TEST_LIB="$TEST_DIR/../src/term.sh"
fi
# shellcheck disable=SC1090  # the path depends on POSHLI_TEST_BUNDLE
. "$TERM_TEST_LIB"

printf '\n--- Running term.sh tests ---\n'

# Predicates: invalid descriptors are false and write nothing.
term_is_tty ""
assert_status 1 $? "term_is_tty with empty fd is false (status 1)"
term_is_tty "-1"
assert_status 1 $? "term_is_tty with negative fd is false (status 1)"
term_is_tty "abc"
assert_status 1 $? "term_is_tty with non-numeric fd is false (status 1)"
term_is_tty "10"
assert_status 1 $? "term_is_tty with two-digit fd is false (status 1)"
term_is_tty 9
assert_status 1 $? "term_is_tty with closed fd 9 is false (status 1)"

_term_out=$(term_is_tty 1 2>/dev/null)
assert_eq "" "$_term_out" "term_is_tty writes no stdout"
unset _term_out

term_is_tty
_term_st=$?
if [ -t 1 ]; then
	assert_status 0 "$_term_st" "term_is_tty default fd follows stdout"
else
	assert_status 1 "$_term_st" "term_is_tty default fd follows stdout"
fi
term_is_tty 0
_term_st=$?
if [ -t 0 ]; then
	assert_status 0 "$_term_st" "term_is_tty fd 0 follows stdin"
else
	assert_status 1 "$_term_st" "term_is_tty fd 0 follows stdin"
fi
term_is_tty 1 extra
_term_st=$?
if [ -t 1 ]; then
	assert_status 0 "$_term_st" "term_is_tty ignores extra arguments"
else
	assert_status 1 "$_term_st" "term_is_tty ignores extra arguments"
fi
unset _term_st

# term_type: unavailable and invalid values are negative results.
_term_out=$( (unset TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 1 "$_term_st" "term_type with unset TERM returns 1"
assert_eq "" "$_term_out" "term_type with unset TERM writes no stdout"
_term_out=$( (TERM=""; export TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 1 "$_term_st" "term_type with empty TERM returns 1"
assert_eq "" "$_term_out" "term_type with empty TERM writes no stdout"

# term_type: valid values are preserved.
_term_out=$( (TERM=dumb; export TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 0 "$_term_st" "term_type with dumb returns 0"
assert_eq "dumb" "$_term_out" "term_type preserves dumb"
_term_out=$( (TERM=xterm-256color; export TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 0 "$_term_st" "term_type with xterm-256color returns 0"
assert_eq "xterm-256color" "$_term_out" "term_type preserves xterm-256color"
_term_out=$( (TERM='a b'; export TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 0 "$_term_st" "term_type preserves spaces"
assert_eq 'a b' "$_term_out" "term_type returns spaces"
_term_out=$( (TERM='a%b\c'; export TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 0 "$_term_st" "term_type preserves printf metacharacters"
assert_eq 'a%b\c' "$_term_out" "term_type returns printf metacharacters"

# A long value is not truncated.
_term_long=
_term_i=0
while [ "$_term_i" -lt 100 ]; do
	_term_long=${_term_long}x
	_term_i=$((_term_i + 1))
done
_term_out=$( (TERM=$_term_long; export TERM; term_type) 2>/dev/null)
_term_st=$?
assert_status 0 "$_term_st" "term_type with long TERM returns 0"
assert_eq "$_term_long" "$_term_out" "term_type preserves a long value"
unset _term_long _term_i

# term_type: LF, CR, ESC, BEL, TAB and DEL are rejected.
for _term_ctrl in \
	"$(printf 'x\ny')" \
	"$(printf 'x\ry')" \
	"$(printf 'x\033y')" \
	"$(printf 'x\007y')" \
	"$(printf 'x\011y')" \
	"$(printf 'x\177y')"
do
	_term_out=$( (TERM=$_term_ctrl; export TERM; term_type) 2>/dev/null)
	_term_st=$?
	assert_status 1 "$_term_st" "term_type rejects a control character"
	assert_eq "" "$_term_out" "term_type writes no stdout for a control character"
done
unset _term_ctrl

# term_type: a closed stdout is a write failure, not success.
_term_wf_status=$(
	(
		TERM=xterm
		export TERM
		exec 3>&1
		term_type >&-
		printf '%s' "$?" >&3
	) 3>&1 2>/dev/null
)
_test_assert_write_failure "$_term_wf_status" "term_type write failure returns 1"
unset _term_wf_status

# term_ttyname: without a terminal it is false and silent.
if [ ! -t 0 ]; then
	_term_out=$(term_ttyname 2>/dev/null)
	_term_st=$?
	assert_status 1 "$_term_st" "term_ttyname with non-tty stdin returns 1"
	assert_eq "" "$_term_out" "term_ttyname with non-tty stdin writes no stdout"
else
	_term_out=$(term_ttyname 2>/dev/null)
	_term_st=$?
	assert_status 0 "$_term_st" "term_ttyname with tty stdin returns 0"
	if [ -n "$_term_out" ]; then
		assert_eq "yes" "yes" "term_ttyname returns a non-empty name"
	else
		assert_eq "no" "yes" "term_ttyname returns a non-empty name"
	fi
fi
unset _term_out _term_st

# The functions must remain usable under set -u.
_term_out=$( (
	set -u
	unset TERM
	term_type
) 2>/dev/null)
_term_st=$?
assert_status 1 "$_term_st" "set -u: term_type with unset TERM returns 1"
( set -u; term_is_tty bad )
assert_status 1 $? "set -u: term_is_tty with invalid fd returns 1"
if [ -t 0 ]; then
	( set -u; term_ttyname >/dev/null ) 2>/dev/null
	assert_status 0 $? "set -u: term_ttyname on tty returns 0"
else
	( set -u; term_ttyname ) 2>/dev/null
	assert_status 1 $? "set -u: term_ttyname on non-tty returns 1"
fi
unset _term_out _term_st

# No global effects: options, traps, IFS, umask, directory, environment,
# file descriptors and internal temporaries must be unchanged.
(
	_term_saved_opts=$-
	_term_saved_set=$(set -o 2>/dev/null)
	_term_saved_traps=$(trap 2>/dev/null)
	_term_saved_ifs=${IFS-}
	_term_saved_umask=$(umask)
	_term_saved_pwd=$(pwd -P)
	_term_saved_term=${TERM-}
	_term_saved_columns=${COLUMNS-}
	_term_saved_lines=${LINES-}
	_term_saved_lc_all=${LC_ALL-}
	exec 3>&1

	term_is_tty 0 >/dev/null 2>&1 || :
	term_type >/dev/null 2>&1 || :
	term_ttyname >/dev/null 2>&1 || :
	term_is_tty bad >/dev/null 2>&1 || :
	term_type >/dev/null 2>&1 || :

	[ "$-" = "$_term_saved_opts" ] &&
	[ "$(set -o 2>/dev/null)" = "$_term_saved_set" ] &&
	[ "$(trap 2>/dev/null)" = "$_term_saved_traps" ] &&
	[ "${IFS-}" = "$_term_saved_ifs" ] &&
	[ "$(umask)" = "$_term_saved_umask" ] &&
	[ "$(pwd -P)" = "$_term_saved_pwd" ] &&
	[ "${TERM-}" = "$_term_saved_term" ] &&
	[ "${COLUMNS-}" = "$_term_saved_columns" ] &&
	[ "${LINES-}" = "$_term_saved_lines" ] &&
	[ "${LC_ALL-}" = "$_term_saved_lc_all" ] &&
	printf '' >&3 2>/dev/null &&
	[ -z "${_poshli_term_is_tty_fd+x}" ] &&
	[ -z "${_poshli_term_type_value+x}" ] &&
	[ -z "${_poshli_term_ttyname_name+x}" ] &&
	[ -z "${_poshli_term_has_control_chars+x}" ]
)
assert_status 0 $? "term functions leave no global effects"

# Pseudo-terminal coverage: success and failure modes of tty(1).
# script(1) is a test-only dependency; if unavailable the cases are skipped.
_term_tmp=${TMPDIR:-/tmp}/poshli_test_term_$$
while [ -e "$_term_tmp" ]; do
	_term_tmp="${_term_tmp}_x"
done
mkdir -p "$_term_tmp" || {
	printf 'poshli test_term: cannot create fixture directory %s\n' "$_term_tmp" >&2
	exit 1
}
trap 'rm -rf "$_term_tmp"' 0 HUP INT QUIT TERM
cat > "$_term_tmp/pty_probe.sh" <<'EOF'
. "$POSHLI_TERM_TEST_LIB" || exit 1
tty() {
	case ${POSHLI_TERM_TEST_TTY_MODE:-ok} in
	ok) printf '%s\n' '/dev/fake'; return 0 ;;
	notty) printf '%s\n' 'not a tty'; return 1 ;;
	fail) return 1 ;;
	missing) return 127 ;;
	empty) return 0 ;;
	newline) printf '\n'; return 0 ;;
	multi) printf '%s\n%s\n' '/dev/fake1' '/dev/fake2'; return 0 ;;
	cr) printf '/dev/fake\r\n'; return 0 ;;
	esc) printf '/dev/fake\033[2J\n'; return 0 ;;
	*) return 1 ;;
	esac
}
_stty_before=$(stty -g 2>/dev/null) || _stty_before=
term_ttyname 2>/dev/null
_st_term_st=$?
_stty_after=$(stty -g 2>/dev/null) || _stty_after=
if [ -n "$_stty_before" ] && [ "$_stty_before" != "$_stty_after" ]; then
	printf 'stty_changed=1\n'
else
	printf 'stty_changed=0\n'
fi
printf 'status=%s\n' "$_st_term_st"
exit 0
EOF

_term_script_kind=
_term_script_marker() {
	case ${1-} in
	*marker*) return 0 ;;
	*) return 1 ;;
	esac
}
if command -v script >/dev/null 2>&1; then
	_term_script_out=$(script -qec 'printf marker' /dev/null 2>/dev/null)
	if _term_script_marker "$_term_script_out"; then
		_term_script_kind=util
	else
		_term_script_out=$(script -q /dev/null sh -c 'printf marker' 2>/dev/null)
		if _term_script_marker "$_term_script_out"; then
			_term_script_kind=bsd
		else
			_term_script_out=$(script -q -c 'printf marker' /dev/null 2>/dev/null)
			if _term_script_marker "$_term_script_out"; then
				_term_script_kind=netbsd
			else
				_term_script_out=$(script -c 'printf marker' /dev/null 2>/dev/null)
				if _term_script_marker "$_term_script_out"; then
					_term_script_kind=openbsd
				fi
			fi
		fi
	fi
	unset _term_script_out
fi

_term_pty_run() {
	# $1 mode; stdout/status of the probe are left in _term_pty_out/status
	POSHLI_TERM_TEST_TTY_MODE=$1
	POSHLI_TERM_TEST_LIB=$TERM_TEST_LIB
	export POSHLI_TERM_TEST_TTY_MODE POSHLI_TERM_TEST_LIB
	case $_term_script_kind in
	util)
		_term_pty_out=$(script -qec "$TERM_TEST_SHELL $_term_tmp/pty_probe.sh" /dev/null 2>/dev/null)
		_term_pty_status=$?
		;;
	bsd)
		# shellcheck disable=SC2086
		set -- $TERM_TEST_SHELL
		_term_pty_out=$(script -q /dev/null "$@" "$_term_tmp/pty_probe.sh" 2>/dev/null)
		_term_pty_status=$?
		;;
	openbsd)
		_term_pty_out=$(script -c "$TERM_TEST_SHELL $_term_tmp/pty_probe.sh" /dev/null 2>/dev/null)
		_term_pty_status=$?
		;;
	netbsd)
		_term_pty_out=$(script -q -c "$TERM_TEST_SHELL $_term_tmp/pty_probe.sh" /dev/null 2>/dev/null)
		_term_pty_status=$?
		;;
	*)
		_term_pty_out=
		_term_pty_status=99
		;;
	esac
	if [ -n "$_term_pty_out" ]; then
		_term_pty_out=$(printf '%s' "$_term_pty_out" | sed 's/\^D//g' | tr -d '\000-\011\013-\037\177')
	fi
	_term_pty_status=$(printf '%s\n' "$_term_pty_out" | sed -n 's/^status=//p' | tail -1)
	_term_pty_stty=$(printf '%s\n' "$_term_pty_out" | sed -n 's/^stty_changed=//p' | tail -1)
	_term_pty_name=$(printf '%s\n' "$_term_pty_out" | sed '/^status=/d; /^stty_changed=/d')
	[ -n "$_term_pty_status" ] || _term_pty_status=99
}

# OpenBSD and NetBSD script(1) do not provide a reliable command-output
# capture for these pty assertions (started/done lines, lost output and
# control bytes). The non-TTY tests still run; record the pty branch as a
# documented skip on those platforms.
case $(uname -s 2>/dev/null || :) in
OpenBSD|NetBSD) _term_script_kind= ;;
esac

if [ -n "$_term_script_kind" ]; then
	_term_pty_run ok
	assert_status 0 "$_term_pty_status" "pty: term_ttyname returns 0"
	assert_eq "/dev/fake" "$_term_pty_name" "pty: term_ttyname returns the shim name"
	assert_eq "0" "$_term_pty_stty" "pty: term_ttyname leaves stty unchanged"
	for _term_mode in notty fail missing empty newline multi cr esc; do
		_term_pty_run "$_term_mode"
		assert_status 1 "$_term_pty_status" "pty: term_ttyname rejects $_term_mode"
		assert_eq "" "$_term_pty_name" "pty: term_ttyname writes no stdout for $_term_mode"
		assert_eq "0" "$_term_pty_stty" "pty: term_ttyname leaves stty unchanged for $_term_mode"
	done
	unset _term_mode
else
	printf '  [SKIP] pty: term_ttyname [script(1) is not available]\n'
fi
unset _term_pty_out _term_pty_status _term_pty_name _term_pty_stty _term_script_kind
rm -rf "$_term_tmp"
unset _term_tmp

test_summary
