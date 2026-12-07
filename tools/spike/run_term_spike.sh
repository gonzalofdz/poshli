#!/bin/sh
# shellcheck shell=sh
#
#  POSHLI - Informational terminal spike matrix runner (development only)
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#
#  Runs tools/spike/term_info_spike.sh under every available POSIX shell
#  and across non-TTY, pseudo-terminal and failure-injection scenarios.
#
#  The candidate functions use only POSIX mechanisms. This runner is
#  development-only and may use script(1) to create a pseudo-terminal; that
#  tool is never used by the functions under test.
#
#  Usage:
#	sh tools/spike/run_term_spike.sh
#	POSHLI_TERM_SPIKE_SHELL='bash --posix' sh tools/spike/run_term_spike.sh
#

SPIKE_DIR=$(cd "$(dirname "$0")" && pwd)
SPIKE_LIB=$SPIKE_DIR/term_info_spike.sh
SHIM_DIR=$SPIKE_DIR/shims

_verify=0
case ${1-} in
'') ;;
--verify) _verify=1 ;;
--dump) _verify=0 ;;
*)
	printf 'usage: %s [--verify|--dump]\n' "$0" >&2
	exit 2
	;;
esac
_verify_tests=0
_verify_failed=0
WORK_DIR=/tmp/poshli_term_spike_$$
while [ -e "$WORK_DIR" ]; do
	WORK_DIR="${WORK_DIR}_x"
done
mkdir -p "$WORK_DIR" || {
	printf 'cannot create work directory %s\n' "$WORK_DIR" >&2
	exit 1
}
trap 'rm -rf "$WORK_DIR"' 0 HUP INT QUIT TERM

export POSHLI_TERM_SPIKE_LIB="$SPIKE_LIB"
export POSHLI_TERM_SPIKE_SHIM_DIR="$SHIM_DIR"
export POSHLI_TERM_SPIKE_LIBRARY_ONLY=1

# Detect the script(1) dialect once. The probe checks that the command
# actually ran and that its output was captured; accepting only the exit
# status is not enough, because some implementations accept the flags but
# do not behave like util-linux. Supported forms:
#   util-linux: script -qec 'command' /dev/null
#   BSD/macOS:  script -q /dev/null sh -c 'command'
#   NetBSD:     script -q -c 'command' /dev/null
#   OpenBSD:    script -c 'command' /dev/null
# If none works, TTY cases are a documented [SKIP].
_script_marker() {
	case ${1-} in
	*marker*) return 0 ;;
	*) return 1 ;;
	esac
}

_platform=$(uname -s 2>/dev/null || :)
_pty_platform_skip=0
case $_platform in
OpenBSD|NetBSD) _pty_platform_skip=1 ;;
esac

_script_kind=
if command -v script >/dev/null 2>&1; then
	_script_out=$(script -qec 'printf marker' /dev/null 2>/dev/null)
	if _script_marker "$_script_out"; then
		_script_kind=util
	else
		_script_out=$(script -q /dev/null sh -c 'printf marker' 2>/dev/null)
		if _script_marker "$_script_out"; then
			_script_kind=bsd
		else
			_script_out=$(script -q -c 'printf marker' /dev/null 2>/dev/null)
			if _script_marker "$_script_out"; then
				_script_kind=netbsd
			else
				_script_out=$(script -c 'printf marker' /dev/null 2>/dev/null)
				if _script_marker "$_script_out"; then
					_script_kind=openbsd
				fi
			fi
		fi
	fi
	unset _script_out
fi

_write_probes() {
	cat > "$WORK_DIR/probe_dump.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_dump_unset.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
unset TERM COLUMNS LINES
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_dump_setu.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
set -u
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_env_xterm.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
TERM=xterm-256color
COLUMNS=80
LINES=24
export TERM COLUMNS LINES
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_env_invalid.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
TERM=dumb
COLUMNS=080
LINES=0
export TERM COLUMNS LINES
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_env_spaces.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
TERM='xterm with spaces'
COLUMNS=' 80'
LINES='24 '
export TERM COLUMNS LINES
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_env_long.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
TERM=long-terminal-name
COLUMNS=999999999
LINES=1234567890
export TERM COLUMNS LINES
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_fd3.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
exec 3>&1
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_writefail_ttyname.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
exec 3>&2
_spike_term_ttyname >&- 2>/dev/null
printf 'ttyname_write_status=%s\n' "$?" >&3
EOF
	cat > "$WORK_DIR/probe_shim.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
tty() {
	case ${POSHLI_TERM_SPIKE_TTY_MODE:-ok} in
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
_spike_term_dump
EOF
	cat > "$WORK_DIR/probe_path_shim.sh" <<'EOF'
. "$POSHLI_TERM_SPIKE_LIB" || exit 1
PATH="$POSHLI_TERM_SPIKE_SHIM_DIR:$PATH"
export PATH
_spike_term_dump
EOF
}

_print_file() {
	_label=$1
	_file=$2
	if [ ! -s "$_file" ]; then
		printf '%s: <empty>\n' "$_label"
		unset _label _file
		return 0
	fi
	printf '%s:\n' "$_label"
	tr -d '\r' < "$_file"
	unset _label _file
}

_show_result() {
	_label=$1
	_status=$2
	_out=$3
	_err=$4
	printf '\n### %s\n' "$_label"
	printf 'runner_status=%s\n' "$_status"
	_print_file stdout "$_out"
	_print_file stderr "$_err"
	unset _label _status _out _err
}

_check_key() {
	# $1 file, $2 key, $3 expected, $4 description
	_check_key_file=$1
	_check_key_name=$2
	_check_key_expected=$3
	_check_key_desc=$4
	_check_key_value=$(sed -n "s/^$_check_key_name=//p" "$_check_key_file" 2>/dev/null | sed -n '1p' | sed 's/\^D//g' | tr -d '\000-\011\013-\037\177')
	_verify_tests=$((_verify_tests + 1))
	if [ "$_check_key_value" = "$_check_key_expected" ]; then
		printf '  [PASS] %s\n' "$_check_key_desc"
	else
		_verify_failed=$((_verify_failed + 1))
		printf '  [FAIL] %s (got <%s>, want <%s>)\n' \
			"$_check_key_desc" "$_check_key_value" "$_check_key_expected"
	fi
	unset _check_key_file _check_key_name _check_key_expected _check_key_desc _check_key_value
}

_check_nonempty() {
	# $1 file, $2 key, $3 description
	_check_nonempty_file=$1
	_check_nonempty_name=$2
	_check_nonempty_desc=$3
	_check_nonempty_value=$(sed -n "s/^$_check_nonempty_name=//p" "$_check_nonempty_file" 2>/dev/null | sed -n '1p' | sed 's/\^D//g' | tr -d '\000-\011\013-\037\177')
	_verify_tests=$((_verify_tests + 1))
	if [ -n "$_check_nonempty_value" ]; then
		printf '  [PASS] %s\n' "$_check_nonempty_desc"
	else
		_verify_failed=$((_verify_failed + 1))
		printf '  [FAIL] %s (empty)\n' "$_check_nonempty_desc"
	fi
	unset _check_nonempty_file _check_nonempty_name _check_nonempty_desc _check_nonempty_value
}

_verify_self_tests() {
	# $1 shell spec
	_spec=$1
	_out=$WORK_DIR/selftest
	_err=$WORK_DIR/selftest-err
	# shellcheck disable=SC2086  # intentional split of the shell spec
	set -- $_spec
	(
		unset POSHLI_TERM_SPIKE_LIBRARY_ONLY
		exec "$@" "$SPIKE_LIB"
	) </dev/null >"$_out" 2>"$_err"
	_status=$?
	summary=$(sed -n 's/^--- result: \([0-9][0-9]*\) tests, \([0-9][0-9]*\) failures ---$/\1 \2/p' "$_out" | sed -n '1p')
	if [ -z "$summary" ]; then
		_verify_failed=$((_verify_failed + 1))
		printf '  [FAIL] self-test summary is missing for %s\n' "$_spec"
	else
		# shellcheck disable=SC2086  # summary is "tests failures"
		set -- $summary
		_verify_tests=$((_verify_tests + $1))
		_verify_failed=$((_verify_failed + $2))
		if [ "$2" -eq 0 ]; then
			printf '  [PASS] self-test: %s (%s tests)\n' "$_spec" "$1"
		else
			printf '  [FAIL] self-test: %s (%s failures)\n' "$_spec" "$2"
		fi
	fi
	[ "$_status" -eq 0 ] || {
		_verify_failed=$((_verify_failed + 1))
		printf '  [FAIL] self-test process exited %s for %s\n' "$_status" "$_spec"
	}
	unset _spec _out _err _status summary
}

_verify_context_c1() {
	_file=$1
	_check_key "$_file" is_tty_0 1 "C1: fd 0 is not a tty"
	_check_key "$_file" is_tty_1 1 "C1: fd 1 is not a tty"
	_check_key "$_file" is_tty_2 1 "C1: fd 2 is not a tty"
	_check_key "$_file" ttyname_status 1 "C1: ttyname returns 1"
	# Some shells set TERM to a default (for example dumb) even when the
	# caller's environment has no TERM. Verify the returned status against
	# the value actually observed in the target shell instead of assuming
	# the parent environment's TERM.
	_term_value=$(sed -n 's/^TERM=<\(.*\)>$/\1/p' "$_file" 2>/dev/null | sed -n '1p')
	if [ -n "$_term_value" ]; then
		_check_key "$_file" term_type_status 0 "C1: term_type status matches TERM"
	else
		_check_key "$_file" term_type_status 1 "C1: term_type status matches TERM"
	fi
	unset _file _term_value
}

_verify_context_c2() {
	_file=$1
	_check_key "$_file" is_tty_0 0 "C2: fd 0 is a tty"
	_check_key "$_file" is_tty_1 0 "C2: fd 1 is a tty"
	_check_key "$_file" is_tty_2 0 "C2: fd 2 is a tty"
	_check_key "$_file" ttyname_status 0 "C2: ttyname returns 0"
	_check_nonempty "$_file" ttyname "C2: ttyname is not empty"
	unset _file
}

_verify_context_c3() {
	_file=$1
	_check_key "$_file" is_tty_0 0 "C3: fd 0 is a tty"
	_check_key "$_file" is_tty_1 1 "C3: fd 1 is not a tty"
	_check_key "$_file" is_tty_2 0 "C3: fd 2 is a tty"
	_check_key "$_file" ttyname_status 0 "C3: ttyname returns 0"
	_check_nonempty "$_file" ttyname "C3: ttyname is not empty"
	unset _file
}

_verify_context_c4() {
	_file=$1
	_check_key "$_file" is_tty_0 1 "C4: fd 0 is not a tty"
	_check_key "$_file" is_tty_1 0 "C4: fd 1 is a tty"
	_check_key "$_file" is_tty_2 0 "C4: fd 2 is a tty"
	_check_key "$_file" ttyname_status 1 "C4: ttyname returns 1"
	unset _file
}

_verify_context_c5() {
	_file=$1
	_check_key "$_file" is_tty_0 0 "C5: fd 0 is a tty"
	_check_key "$_file" is_tty_1 1 "C5: fd 1 is not a tty"
	_check_key "$_file" is_tty_2 1 "C5: fd 2 is not a tty"
	_check_key "$_file" ttyname_status 0 "C5: ttyname returns 0"
	_check_nonempty "$_file" ttyname "C5: ttyname is not empty"
	unset _file
}

_verify_context_c6() {
	_file=$1
	_check_key "$_file" is_tty_3 0 "C6: fd 3 is a tty"
	_check_key "$_file" ttyname_status 0 "C6: ttyname returns 0"
	unset _file
}

_verify_shim() {
	_file=$1
	_mode=$2
	if [ "$_mode" = ok ]; then
		_check_key "$_file" ttyname_status 0 "shim ok: ttyname returns 0"
		_check_nonempty "$_file" ttyname "shim ok: ttyname is not empty"
	else
		_check_key "$_file" ttyname_status 1 "shim $_mode: ttyname returns 1"
	fi
	unset _file _mode
}

_run_plain() {
	_label=$1
	_spec=$2
	_probe=$3
	_out=$WORK_DIR/stdout
	_err=$WORK_DIR/stderr
	# shellcheck disable=SC2086  # the shell spec is intentionally split
	set -- $_spec
	"$@" "$_probe" </dev/null >"$_out" 2>"$_err"
	_status=$?
	_show_result "$_label" "$_status" "$_out" "$_err"
	unset _label _spec _probe _out _err _status
}

_run_pty() {
	_label=$1
	_cmd=$2
	_out=$WORK_DIR/stdout
	_err=$WORK_DIR/stderr
	case $_script_kind in
	util)
		script -qec "$_cmd" /dev/null </dev/null >"$_out" 2>"$_err"
		_status=$?
		;;
	bsd)
		script -q /dev/null sh -c "$_cmd" </dev/null >"$_out" 2>"$_err"
		_status=$?
		;;
	openbsd)
		script -c "$_cmd" /dev/null </dev/null >"$_out" 2>"$_err"
		_status=$?
		;;
	netbsd)
		script -q -c "$_cmd" /dev/null </dev/null >"$_out" 2>"$_err"
		_status=$?
		;;
	*)
		printf '\n### %s\n[SKIP] script(1) is not available or not usable\n' "$_label"
		unset _label _cmd _out _err
		return 0
		;;
	esac
	_show_result "$_label" "$_status" "$_out" "$_err"
	unset _label _cmd _out _err _status
}

_shell_list=$WORK_DIR/shells
if [ -n "${POSHLI_TERM_SPIKE_SHELL-}" ]; then
	printf '%s\n' "$POSHLI_TERM_SPIKE_SHELL" > "$_shell_list"
else
	for _candidate in dash /bin/sh 'bash --posix' 'busybox sh' mksh ksh93; do
		# shellcheck disable=SC2086  # intentional split of the shell spec
		set -- $_candidate
		if command -v "$1" >/dev/null 2>&1; then
			printf '%s\n' "$_candidate" >> "$_shell_list"
		fi
	done
fi

_write_probes

printf '%s\n' '========================================'
printf '%s\n' ' POSHLI informational terminal spike'
printf '%s\n' '========================================'
printf 'script_dialect=%s\n' "${_script_kind:-none}"
printf '%s\n' 'candidate_library=tools/spike/term_info_spike.sh'
printf 'TERM=%s\n' "${TERM-<unset>}"
printf 'COLUMNS=%s\n' "${COLUMNS-<unset>}"
printf 'LINES=%s\n' "${LINES-<unset>}"

while IFS= read -r _shell_spec; do
	printf '\n\n========================================\n'
	printf ' shell: %s\n' "$_shell_spec"
	printf '========================================\n'

	_pty_skipped=0
	if [ "$_verify" -eq 1 ] && [ "$_pty_platform_skip" -eq 1 ]; then
		_pty_skipped=1
		printf '  [SKIP] pty: %s script(1) capture is not reliable\n' "$_platform"
	elif [ "$_verify" -eq 1 ] && [ -z "$_script_kind" ]; then
		_verify_failed=$((_verify_failed + 1))
		_pty_skipped=1
		printf '  [FAIL] script(1) is unavailable; TTY contexts cannot be verified\n'
	fi

	if [ "$_verify" -eq 1 ]; then
		_verify_self_tests "$_shell_spec"
	fi

	_run_plain "$_shell_spec / C1 plain dump" "$_shell_spec" "$WORK_DIR/probe_dump.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi
	_run_plain "$_shell_spec / C1 TERM/COLUMNS/LINES unset" "$_shell_spec" "$WORK_DIR/probe_dump_unset.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi
	_run_plain "$_shell_spec / C1 TERM=xterm COLUMNS=80 LINES=24" "$_shell_spec" "$WORK_DIR/probe_env_xterm.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi
	_run_plain "$_shell_spec / C1 TERM=dumb COLUMNS=080 LINES=0" "$_shell_spec" "$WORK_DIR/probe_env_invalid.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi
	_run_plain "$_shell_spec / C1 TERM/COLUMNS/LINES with spaces" "$_shell_spec" "$WORK_DIR/probe_env_spaces.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi
	_run_plain "$_shell_spec / C1 10-digit LINES" "$_shell_spec" "$WORK_DIR/probe_env_long.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi
	_run_plain "$_shell_spec / C1 set -u" "$_shell_spec" "$WORK_DIR/probe_dump_setu.sh"
	if [ "$_verify" -eq 1 ]; then
		_verify_context_c1 "$WORK_DIR/stdout"
	fi

	_run_pty "$_shell_spec / C2 stdout+stderr pty" \
		"$_shell_spec $WORK_DIR/probe_dump.sh"
	if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
		_verify_context_c2 "$WORK_DIR/stdout"
	fi
	_run_pty "$_shell_spec / C3 stdin pty, stdout file" \
		"$_shell_spec $WORK_DIR/probe_dump.sh > $WORK_DIR/c3.out"
	_print_file "c3_stdout_file" "$WORK_DIR/c3.out"
	if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
		_verify_context_c3 "$WORK_DIR/c3.out"
	fi
	_run_pty "$_shell_spec / C4 stdin pipe, stdout pty" \
		"printf x | $_shell_spec $WORK_DIR/probe_dump.sh"
	if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
		_verify_context_c4 "$WORK_DIR/stdout"
	fi
	_run_pty "$_shell_spec / C5 stdin pty, stdout+stderr file" \
		"$_shell_spec $WORK_DIR/probe_dump.sh > $WORK_DIR/c5.out 2> $WORK_DIR/c5.err"
	_print_file "c5_stdout_file" "$WORK_DIR/c5.out"
	_print_file "c5_stderr_file" "$WORK_DIR/c5.err"
	if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
		_verify_context_c5 "$WORK_DIR/c5.out"
	fi
	_run_pty "$_shell_spec / C6 fd 3 pty" \
		"$_shell_spec $WORK_DIR/probe_fd3.sh"
	if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
		_verify_context_c6 "$WORK_DIR/stdout"
	fi
	_run_pty "$_shell_spec / C2 ttyname write failure" \
		"$_shell_spec $WORK_DIR/probe_writefail_ttyname.sh"

	# Function shim: deterministic on every shell, including BusyBox builds
	# that resolve tty as an applet and ignore PATH.
	for _mode in ok notty fail missing empty newline multi cr esc; do
		POSHLI_TERM_SPIKE_TTY_MODE=$_mode
		export POSHLI_TERM_SPIKE_TTY_MODE
		_run_pty "$_shell_spec / C2 function tty shim: $_mode" \
			"$_shell_spec $WORK_DIR/probe_shim.sh"
		if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
			_verify_shim "$WORK_DIR/stdout" "$_mode"
		fi
	done
	unset POSHLI_TERM_SPIKE_TTY_MODE

	# External shim through PATH. Whether it is honoured is itself an
	# observation; BusyBox may resolve its own applet.
	POSHLI_TERM_SPIKE_TTY_MODE=ok
	export POSHLI_TERM_SPIKE_TTY_MODE
	_run_pty "$_shell_spec / C2 PATH tty shim: ok" \
		"$_shell_spec $WORK_DIR/probe_path_shim.sh"
	if [ "$_verify" -eq 1 ] && [ "$_pty_skipped" -eq 0 ]; then
		_check_key "$WORK_DIR/stdout" ttyname_status 0 "PATH shim ok: ttyname returns 0"
	fi
	POSHLI_TERM_SPIKE_TTY_MODE=fail
	export POSHLI_TERM_SPIKE_TTY_MODE
	_run_pty "$_shell_spec / C2 PATH tty shim: fail" \
		"$_shell_spec $WORK_DIR/probe_path_shim.sh"
	unset POSHLI_TERM_SPIKE_TTY_MODE

	unset _mode _shell_spec
done < "$_shell_list"

printf '\n%s\n' '========================================'
printf '%s\n' ' spike matrix finished'
printf '%s\n' '========================================'

if [ "$_verify" -eq 1 ]; then
	_verify_passed=$((_verify_tests - _verify_failed))
	printf 'Tests run: %s | Passed: %s | Failed: %s\n' \
		"$_verify_tests" "$_verify_passed" "$_verify_failed"
	unset _verify_passed
	[ "$_verify_failed" -eq 0 ]
fi
