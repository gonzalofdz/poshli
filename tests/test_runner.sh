#!/bin/sh
#
# POSHLI Test Runner Framework (POSIX-compliant)
#
# SPDX-License-Identifier: LGPL-3.0-only
# Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
# This file is part of POSHLI. See LICENSE for the full license text.
#

TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0

# Under GitHub Actions, emit workflow-command annotations. The check-runs
# annotations API is readable without the job log, so a failing test can be
# identified on every platform. Local runs are unchanged: GITHUB_ACTIONS is
# unset. Newlines, carriage returns and percent signs must be escaped in
# workflow commands, otherwise the message is cut at the first line break.
_test_ci_emit() {
	[ -n "${GITHUB_ACTIONS:-}" ] || return 0
	_test_ci_msg=$(printf '%s' "$2" | awk '
		NR > 1 { printf "%%0A" }
		{
			gsub(/%/, "%25")
			gsub(/\r/, "%0D")
			printf "%s", $0
		}')
	printf '::%s::%s\n' "$1" "$_test_ci_msg"
	unset _test_ci_msg
}

_test_ci_error() {
	_test_ci_emit error "$1"
}

_test_ci_notice() {
	_test_ci_emit notice "$1"
}

assert_eq() {
	_a_expected="$1"
	_a_actual="$2"
	_a_desc="$3"
	TESTS_TOTAL=$((TESTS_TOTAL + 1))

	if [ "$_a_expected" = "$_a_actual" ]; then
		TESTS_PASSED=$((TESTS_PASSED + 1))
		printf '  [PASS] %s\n' "$_a_desc"
	else
		TESTS_FAILED=$((TESTS_FAILED + 1))
		printf '  [FAIL] %s\n' "$_a_desc"
		printf '         Expected: "%s"\n' "$_a_expected"
		printf '         Actual:   "%s"\n' "$_a_actual"
		_test_ci_error "FAIL: $_a_desc | expected: [$_a_expected] | actual: [$_a_actual]"
	fi
	unset _a_expected _a_actual _a_desc
}

assert_status() {
	_s_expected="$1"
	_s_actual="$2"
	_s_desc="$3"
	TESTS_TOTAL=$((TESTS_TOTAL + 1))

	if [ "$_s_expected" -eq "$_s_actual" ]; then
		TESTS_PASSED=$((TESTS_PASSED + 1))
		printf '  [PASS] %s (status %d)\n' "$_s_desc" "$_s_actual"
	else
		TESTS_FAILED=$((TESTS_FAILED + 1))
		printf '  [FAIL] %s\n' "$_s_desc"
		printf '         Expected status: %d\n' "$_s_expected"
		printf '         Actual status:   %d\n' "$_s_actual"
		_test_ci_error "FAIL: $_s_desc | expected status: [$_s_expected] | actual status: [$_s_actual]"
	fi
	unset _s_expected _s_actual _s_desc
}

assert_true() {
	_t_status="$1"
	_t_desc="$2"
	assert_status 0 "$_t_status" "$_t_desc"
	unset _t_status _t_desc
}

assert_false() {
	_f_status="$1"
	_f_desc="$2"
	TESTS_TOTAL=$((TESTS_TOTAL + 1))

	if [ "$_f_status" -ne 0 ]; then
		TESTS_PASSED=$((TESTS_PASSED + 1))
		printf '  [PASS] %s (non-zero status %d)\n' "$_f_desc" "$_f_status"
	else
		TESTS_FAILED=$((TESTS_FAILED + 1))
		printf '  [FAIL] %s (expected failure, got 0)\n' "$_f_desc"
		_test_ci_error "FAIL: $_f_desc (expected non-zero, got 0)"
	fi
	unset _f_status _f_desc
}

# Install a controlled external shim for awk/od where the shell honours PATH.
# BusyBox resolves these utilities as applets even when PATH is overridden, so
# an equivalent function shim is defined in that case. Keeping the shims out of
# pipelines on PATH-honouring shells avoids shell-specific function statuses
# (ksh93 reports 256 for a function used as the last command of a pipeline).
_test_shim_awk() {
	POSHLI_TEST_AWK_MODE="$1"
	export POSHLI_TEST_AWK_MODE
	_test_shim_dir="${TMPDIR:-/tmp}/poshli_shim_awk_$$"
	rm -rf "$_test_shim_dir" 2>/dev/null
	if mkdir -p "$_test_shim_dir" 2>/dev/null &&
		ln -sf "$TEST_DIR/shims/awk" "$_test_shim_dir/awk" 2>/dev/null; then
		PATH="$_test_shim_dir:$PATH"
		export PATH
		case "$(command -v awk)" in
		"$_test_shim_dir/awk")
			# A shell may report the PATH entry but still execute a hashed
			# command. Probe with a mode that must fail before trusting it.
			if ! POSHLI_TEST_AWK_MODE=fail awk 'BEGIN { exit 0 }' </dev/null >/dev/null 2>&1; then
				return 0
			fi
			;;
		esac
	fi
	# In-process fallback: also the normal path for BusyBox applets, and
	# used if the external shim cannot be installed or is not resolved.
	# shellcheck disable=SC2317  # invoked indirectly by the library
	awk() {
		# Consume non-terminal stdin so a pipeline producer cannot see
		# EPIPE and add a write error to exact stderr assertions.
		if [ ! -t 0 ]; then
			cat >/dev/null 2>/dev/null || :
		fi
		case ${POSHLI_TEST_AWK_MODE:-} in
		fail) return 1 ;;
		missing) return 127 ;;
		partial) printf '%s' 'PARTIAL'; return 1 ;;
		invalid) printf '%s' 'INVALID'; return 0 ;;
		garbage) printf '%s' 'GARBAGE'; return 0 ;;
		valid-extra) printf '%s\n%s' 'VALID' 'EXTRA'; return 0 ;;
		empty) return 0 ;;
		*) return 1 ;;
		esac
	}
}

_test_shim_od() {
	POSHLI_TEST_OD_MODE="$1"
	export POSHLI_TEST_OD_MODE
	_test_shim_dir="${TMPDIR:-/tmp}/poshli_shim_od_$$"
	rm -rf "$_test_shim_dir" 2>/dev/null
	if mkdir -p "$_test_shim_dir" 2>/dev/null &&
		ln -sf "$TEST_DIR/shims/od" "$_test_shim_dir/od" 2>/dev/null; then
		PATH="$_test_shim_dir:$PATH"
		export PATH
		case "$(command -v od)" in
		"$_test_shim_dir/od")
			if ! POSHLI_TEST_OD_MODE=fail od -A n -t u1 </dev/null >/dev/null 2>&1; then
				return 0
			fi
			;;
		esac
	fi
	# shellcheck disable=SC2317  # invoked indirectly by the library
	od() {
		# Consume non-terminal stdin only when this shim is the pipeline
		# consumer. The -N option identifies the file-operand invocation
		# (fs_is_plain_text); then stdin belongs to the caller.
		_test_od_read_stdin=1
		for _test_od_arg do
			case $_test_od_arg in
			-N|-N*) _test_od_read_stdin=0 ;;
			esac
		done
		if [ "$_test_od_read_stdin" -eq 1 ] && [ ! -t 0 ]; then
			cat >/dev/null 2>/dev/null || :
		fi
		unset _test_od_read_stdin _test_od_arg
		case ${POSHLI_TEST_OD_MODE:-} in
		fail) return 1 ;;
		missing) return 127 ;;
		partial) printf '%s' '97 98'; return 1 ;;
		empty) return 0 ;;
		truncated) printf '%s' '97 98'; return 0 ;;
		outofrange) printf '%s\n' '97 98 300'; return 0 ;;
		nonnumeric) printf '%s\n' '97 98 x'; return 0 ;;
		extra) printf '%s\n' '97 98 99 100'; return 0 ;;
		*) return 1 ;;
		esac
	}
}

_test_shim_wc() {
	POSHLI_TEST_WC_MODE="$1"
	export POSHLI_TEST_WC_MODE
	_test_shim_dir="${TMPDIR:-/tmp}/poshli_shim_wc_$$"
	rm -rf "$_test_shim_dir" 2>/dev/null
	if mkdir -p "$_test_shim_dir" 2>/dev/null &&
		ln -sf "$TEST_DIR/shims/wc" "$_test_shim_dir/wc" 2>/dev/null; then
		PATH="$_test_shim_dir:$PATH"
		export PATH
		case "$(command -v wc)" in
		"$_test_shim_dir/wc")
			if ! POSHLI_TEST_WC_MODE=fail wc -c </dev/null >/dev/null 2>&1; then
				return 0
			fi
			;;
		esac
	fi
	# shellcheck disable=SC2317  # invoked indirectly by the library
	wc() {
		# Consume non-terminal stdin so a pipeline producer cannot see
		# EPIPE and add a write error to exact stderr assertions.
		if [ ! -t 0 ]; then
			cat >/dev/null 2>/dev/null || :
		fi
		case ${POSHLI_TEST_WC_MODE:-} in
		missing) return 127 ;;
		wrong) printf '%s\n' '3'; return 0 ;;
		*) return 1 ;;
		esac
	}
}

# Install a controlled external shim for ls. fs_is_world_writable uses
# "command ls", which bypasses shell functions, so only the executable shim
# can work. BusyBox may resolve ls as an applet and ignore PATH; the caller
# records a documented [SKIP] in that case.
_test_shim_ls() {
	POSHLI_TEST_LS_MODE="$1"
	export POSHLI_TEST_LS_MODE
	_test_shim_dir="${TMPDIR:-/tmp}/poshli_shim_ls_$$"
	rm -rf "$_test_shim_dir" 2>/dev/null
	if mkdir -p "$_test_shim_dir" 2>/dev/null &&
		ln -sf "$TEST_DIR/shims/ls" "$_test_shim_dir/ls" 2>/dev/null; then
		PATH="$_test_shim_dir:$PATH"
		export PATH
		case "$(command -v ls)" in
		"$_test_shim_dir/ls")
			# Probe with a mode that must fail before trusting PATH.
			if ! POSHLI_TEST_LS_MODE=fail command ls -ldL . >/dev/null 2>&1; then
				return 0
			fi
			;;
		esac
	fi
	# No function fallback: "command ls" bypasses shell functions.
	return 1
}

# Install a controlled external shim for id. The system.sh suite has its own
# dedicated shim directory because it needs several ids in one process; this
# helper is for suites that only need a forced failure or a forced UID.
_test_shim_id() {
	POSHLI_TEST_ID_MODE="$1"
	export POSHLI_TEST_ID_MODE
	_test_shim_dir="${TMPDIR:-/tmp}/poshli_shim_id_$$"
	rm -rf "$_test_shim_dir" 2>/dev/null
	if mkdir -p "$_test_shim_dir" 2>/dev/null &&
		ln -sf "$TEST_DIR/shims/id" "$_test_shim_dir/id" 2>/dev/null; then
		PATH="$_test_shim_dir:$PATH"
		export PATH
		case "$(command -v id)" in
		"$_test_shim_dir/id")
			if ! POSHLI_TEST_ID_MODE=fail command id -u >/dev/null 2>&1; then
				return 0
			fi
			;;
		esac
	fi
	# No function fallback: command id bypasses shell functions.
	return 1
}

_test_cleanup_shims() {
	rm -rf "${TMPDIR:-/tmp}/poshli_shim_awk_$$" "${TMPDIR:-/tmp}/poshli_shim_od_$$" "${TMPDIR:-/tmp}/poshli_shim_wc_$$" "${TMPDIR:-/tmp}/poshli_shim_ls_$$" "${TMPDIR:-/tmp}/poshli_shim_id_$$"
}

trap '_test_cleanup_shims' 0 INT TERM HUP

# The closed-stdout write-failure tests can only observe anything when the
# shell's printf reports write errors. POSIX requires the printf utility to
# exit non-zero on a write error, but some shells (notably FreeBSD /bin/sh)
# silently ignore it and return 0. The probe closes stdout inside a subshell
# and carries the printf status in the subshell exit status. The exit status
# is used instead of an fd-3/stdout capture on purpose: macOS bash buffers the
# printf output, returns a failure and flushes the buffer into the next
# stdout redirection, which contaminates an fd-3 capture. The failing printf is guarded with "||" so the probe also works when
# a suite runs under "set -e": without that guard the subshell would exit
# before reporting and the probe would misclassify the shell. A non-zero
# printf status (not only 1) is enough, because the library maps any failure
# to its documented status 1. POSHLI_TEST_PRINTF_WERR=1/0 forces the result;
# the harness self-check uses it to exercise the skip branch.
_test_write_fail_probe() {
	case ${POSHLI_TEST_PRINTF_WERR:-} in
	1) return 0 ;;
	0) return 1 ;;
	esac
	_test_wfail_st=0
	( exec 1>&-
		printf x 2>/dev/null || exit 1
		exit 0
	) || _test_wfail_st=$?
	if [ -n "${GITHUB_ACTIONS:-}" ] && [ -z "${_test_wfail_announced:-}" ]; then
		_test_ci_notice "write-failure probe status: [$_test_wfail_st]"
		_test_wfail_announced=1
	fi
	[ "$_test_wfail_st" != 0 ] || {
		unset _test_wfail_st
		return 1
	}
	unset _test_wfail_st
	return 0
}

# Assert a closed-stdout write failure, or record a documented skip when the
# shell's printf cannot report write errors (see _test_write_fail_probe).
# A skip prints one line and does not count as a test, like the existing root
# and locale skips.
_test_assert_write_failure() {
	_test_wfail_actual=$1
	_test_wfail_desc=$2
	if _test_write_fail_probe; then
		assert_status 1 "$_test_wfail_actual" "$_test_wfail_desc"
	else
		printf '  [SKIP] %s [shell printf does not report write errors]\n' "$_test_wfail_desc"
	fi
	unset _test_wfail_actual _test_wfail_desc
}

test_summary() {
	_test_cleanup_shims
	printf '\n========================================\n'
	printf 'Tests run: %d | Passed: %d | Failed: %d\n' \
		"$TESTS_TOTAL" "$TESTS_PASSED" "$TESTS_FAILED"
	printf '========================================\n'

	if [ "$TESTS_FAILED" -eq 0 ]; then
		printf 'ALL TESTS PASSED\n'
		return 0
	else
		printf 'SOME TESTS FAILED\n'
		return 1
	fi
}
