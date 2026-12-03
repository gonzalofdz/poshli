#!/bin/sh
#
# POSHLI - Unit tests for system.sh
#
# SPDX-License-Identifier: LGPL-3.0-only
# Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
# This file is part of POSHLI. See LICENSE for the full license text.
#

TEST_DIR=$(cd "$(dirname "$0")" && pwd)
. "$TEST_DIR/test_runner.sh"

if [ -n "$POSHLI_TEST_BUNDLE" ]; then
	. "$TEST_DIR/../poshli.sh"
else
	. "$TEST_DIR/../src/system.sh"
fi

printf '\n--- Running system.sh tests ---\n'

# Predicates must answer 0/1 and never leak a tool status such as 127 or 2.
system_has_command; assert_status 1 $? "system_has_command without argument is false (status 1)"
system_has_command ""; assert_status 1 $? "system_has_command with empty argument is false (status 1)"
system_has_command "-n"; assert_status 1 $? "system_has_command with a leading-hyphen argument is false (status 1)"
system_has_command "no_such_command_poshli_$$"; assert_status 1 $? "system_has_command with a missing command is false (status 1)"
system_has_command "sh"; assert_true $? "system_has_command resolves sh"
system_has_command "printf"; assert_true $? "system_has_command resolves a shell builtin"

# command -v can resolve a function defined by the caller; the predicate
# follows command -v and does not execute the command.
(
	# shellcheck disable=SC2317  # invoked indirectly by system_has_command
	_system_test_function() { :; }
	system_has_command "_system_test_function"
)
assert_true $? "system_has_command resolves a shell function"

# Predicates are silent and clean their temporaries.
_system_out=$(system_has_command "no_such_command_poshli_$$" 2>/dev/null)
_system_st=$?
assert_status 1 "$_system_st" "system_has_command missing command keeps status 1 under capture"
assert_eq "" "$_system_out" "system_has_command missing command writes no stdout"
_system_err=$(system_has_command "no_such_command_poshli_$$" 2>&1 >/dev/null)
assert_eq "" "$_system_err" "system_has_command missing command writes no stderr"
unset _system_out _system_st _system_err

# Fixtures. No mktemp is used by the library or by this suite.
TMP_FIXTURE_DIR="/tmp/poshli_test_system_$$"
while [ -e "$TMP_FIXTURE_DIR" ]; do
	TMP_FIXTURE_DIR="${TMP_FIXTURE_DIR}_x"
done
mkdir -p "$TMP_FIXTURE_DIR" || {
	printf 'poshli test_system: cannot create fixture directory %s\n' "$TMP_FIXTURE_DIR" >&2
	exit 1
}
trap 'rm -rf "$TMP_FIXTURE_DIR"; _test_cleanup_shims' 0 INT TERM HUP

ID_SHIM_DIR="$TMP_FIXTURE_DIR/id-shim"
TMP_OK="$TMP_FIXTURE_DIR/tmp ok"
TMP_PERCENT="$TMP_FIXTURE_DIR/100%ok"
TMP_NO_WRITE="$TMP_FIXTURE_DIR/no-write"
TMP_NO_EXEC="$TMP_FIXTURE_DIR/no-exec"
TMP_FILE="$TMP_FIXTURE_DIR/not-a-directory"
TMP_MISSING="$TMP_FIXTURE_DIR/does-not-exist"
TMP_LF="$TMP_FIXTURE_DIR/line
break"
TMP_CR="$TMP_FIXTURE_DIR/cr$(printf '\r')break"

mkdir -p "$ID_SHIM_DIR" "$TMP_OK" "$TMP_PERCENT" "$TMP_NO_WRITE" "$TMP_NO_EXEC"
ln -s "$TEST_DIR/shims/id" "$ID_SHIM_DIR/id" || {
	printf 'poshli test_system: cannot create id shim\n' >&2
	exit 1
}
printf 'file\n' > "$TMP_FILE"
chmod 0555 "$TMP_NO_WRITE"
chmod 0666 "$TMP_NO_EXEC"

# The shim is an executable because system_is_root uses "command id -u".
# BusyBox may resolve id as an applet and ignore PATH; in that case the
# forced branches are skipped rather than reported as a failure.
_system_run_with_id_shim() {
	(
		# shellcheck disable=SC2030,SC2031  # PATH is scoped to this subshell on purpose
		PATH="$ID_SHIM_DIR:$PATH"
		POSHLI_TEST_ID_MODE=$1
		export PATH POSHLI_TEST_ID_MODE
		shift
		"$@"
	)
}

_system_is_root_with_cleanup() {
	system_is_root
	[ -z "${_poshli_system_is_root_uid+x}" ]
}

_system_is_root_under_nounset() {
	set -u
	system_is_root
}

_system_id_shim_ok=0
if _system_run_with_id_shim root id -u 2>/dev/null | grep -qx '0'; then
	_system_id_shim_ok=1
fi

if [ "$_system_id_shim_ok" -eq 1 ]; then
	_system_run_with_id_shim root system_is_root
	assert_status 0 $? "system_is_root: uid 0 is root"

	_system_run_with_id_shim user system_is_root
	assert_status 1 $? "system_is_root: non-zero uid is not root"

	_system_run_with_id_shim fail system_is_root
	assert_status 1 $? "system_is_root: id failure is false (fail closed)"

	_system_out=$(_system_run_with_id_shim root system_is_root 2>/dev/null)
	_system_st=$?
	assert_status 0 "$_system_st" "system_is_root: root branch keeps status 0 under capture"
	assert_eq "" "$_system_out" "system_is_root: root branch writes no stdout"

	_system_run_with_id_shim root _system_is_root_under_nounset
	assert_status 0 $? "system_is_root works under set -u"

	_system_run_with_id_shim root _system_is_root_with_cleanup
	assert_true $? "system_is_root: temporary is cleaned on success"

	_system_run_with_id_shim fail _system_is_root_with_cleanup
	assert_true $? "system_is_root: temporary is cleaned on failure"
else
	printf '  [SKIP] system_is_root forced uid branches [id shim is not honoured by this shell]\n'
fi

# The real environment must still answer consistently.
if [ "$(id -u 2>/dev/null)" = 0 ]; then
	system_is_root
	assert_true $? "system_is_root: real environment (uid 0)"
else
	system_is_root
	assert_false $? "system_is_root: real environment (non-root)"
fi

# system_tmpdir: fallback and valid paths.
if [ -d /tmp ] && [ -w /tmp ] && [ -x /tmp ]; then
	_system_out=$( ( unset TMPDIR; system_tmpdir ) 2>/dev/null )
	_system_st=$?
	assert_status 0 "$_system_st" "system_tmpdir: unset TMPDIR falls back to /tmp"
	assert_eq "/tmp" "$_system_out" "system_tmpdir: prints /tmp when TMPDIR is unset"

	_system_out=$(TMPDIR='' system_tmpdir 2>/dev/null)
	_system_st=$?
	assert_status 0 "$_system_st" "system_tmpdir: empty TMPDIR falls back to /tmp"
	assert_eq "/tmp" "$_system_out" "system_tmpdir: prints /tmp when TMPDIR is empty"
else
	printf '  [SKIP] system_tmpdir /tmp fallback [no usable /tmp]\n'
fi

_system_out=$(TMPDIR="$TMP_OK" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 0 "$_system_st" "system_tmpdir: absolute writable directory"
assert_eq "$TMP_OK" "$_system_out" "system_tmpdir: prints TMPDIR unchanged"

_system_out=$(TMPDIR="$TMP_OK/" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 0 "$_system_st" "system_tmpdir: trailing slash is accepted"
assert_eq "$TMP_OK/" "$_system_out" "system_tmpdir: trailing slash is preserved"

_system_out=$(TMPDIR="$TMP_PERCENT" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 0 "$_system_st" "system_tmpdir: directory name with percent sign"
assert_eq "$TMP_PERCENT" "$_system_out" "system_tmpdir: percent sign is printed literally"

_system_out=$(TMPDIR="$TMP_OK" system_tmpdir ignored 2>/dev/null)
_system_st=$?
assert_status 0 "$_system_st" "system_tmpdir: extra arguments are ignored"
assert_eq "$TMP_OK" "$_system_out" "system_tmpdir: extra arguments do not change output"

_system_err=$(TMPDIR="$TMP_OK" system_tmpdir 2>&1 >/dev/null)
assert_eq "" "$_system_err" "system_tmpdir: success writes nothing to stderr"

( TMPDIR="$TMP_OK"; system_tmpdir >/dev/null; [ -z "${_poshli_system_tmpdir_path+x}" ] )
assert_true $? "system_tmpdir: temporary is cleaned on success"

# system_tmpdir: invalid TMPDIR values fail closed with no stdout.
_system_out=$(TMPDIR=relative system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 1 "$_system_st" "system_tmpdir: relative TMPDIR fails (status 1)"
assert_eq "" "$_system_out" "system_tmpdir: relative TMPDIR writes no stdout"

_system_err=$(TMPDIR=relative system_tmpdir 2>&1 >/dev/null)
case $_system_err in
	*"system_tmpdir"*) _system_st=0 ;;
	*) _system_st=1 ;;
esac
assert_status 0 "$_system_st" "system_tmpdir: relative TMPDIR diagnoses on stderr"

_system_out=$(TMPDIR="$TMP_MISSING" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 1 "$_system_st" "system_tmpdir: missing TMPDIR fails (status 1)"
assert_eq "" "$_system_out" "system_tmpdir: missing TMPDIR writes no stdout"

_system_out=$(TMPDIR="$TMP_FILE" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 1 "$_system_st" "system_tmpdir: non-directory TMPDIR fails (status 1)"
assert_eq "" "$_system_out" "system_tmpdir: non-directory TMPDIR writes no stdout"

_system_out=$(TMPDIR="$TMP_LF" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 1 "$_system_st" "system_tmpdir: TMPDIR with LF fails (status 1)"
assert_eq "" "$_system_out" "system_tmpdir: TMPDIR with LF writes no stdout"

_system_out=$(TMPDIR="$TMP_CR" system_tmpdir 2>/dev/null)
_system_st=$?
assert_status 1 "$_system_st" "system_tmpdir: TMPDIR with CR fails (status 1)"
assert_eq "" "$_system_out" "system_tmpdir: TMPDIR with CR writes no stdout"

( TMPDIR=relative; system_tmpdir >/dev/null 2>&1; [ -z "${_poshli_system_tmpdir_path+x}" ] )
assert_true $? "system_tmpdir: temporary is cleaned on failure"

# Root can bypass the permission bits, so the negative permission cases are
# documented skips under a real or simulated root.
if [ "$(id -u 2>/dev/null)" = 0 ]; then
	printf '  [SKIP] system_tmpdir: non-writable TMPDIR [skipped when run as root]\n'
	printf '  [SKIP] system_tmpdir: non-searchable TMPDIR [skipped when run as root]\n'
else
	_system_out=$(TMPDIR="$TMP_NO_WRITE" system_tmpdir 2>/dev/null)
	_system_st=$?
	assert_status 1 "$_system_st" "system_tmpdir: non-writable TMPDIR fails (status 1)"
	assert_eq "" "$_system_out" "system_tmpdir: non-writable TMPDIR writes no stdout"

	_system_out=$(TMPDIR="$TMP_NO_EXEC" system_tmpdir 2>/dev/null)
	_system_st=$?
	assert_status 1 "$_system_st" "system_tmpdir: non-searchable TMPDIR fails (status 1)"
	assert_eq "" "$_system_out" "system_tmpdir: non-searchable TMPDIR writes no stdout"
fi

# A closed stdout must be reported as status 1. The path may be partially
# written before the failure, so the contract explicitly does not promise
# empty stdout here; the temporary must still be removed.
_system_wfail=0
( exec 1>&-
	TMPDIR="$TMP_OK" system_tmpdir 2>/dev/null
	_st=$?
	[ -z "${_poshli_system_tmpdir_path+x}" ] || _st=9
	exit "$_st" ) || _system_wfail=$?
_test_assert_write_failure "$_system_wfail" "system_tmpdir: write failure returns 1 and cleans temporaries"
unset _system_wfail

unset ID_SHIM_DIR TMP_OK TMP_PERCENT TMP_NO_WRITE TMP_NO_EXEC TMP_FILE TMP_MISSING TMP_LF TMP_CR
unset _system_id_shim_ok

test_summary
