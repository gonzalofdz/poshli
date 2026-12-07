#!/bin/sh
#
# POSHLI - Unit tests for load guards and bundle integration
#
# SPDX-License-Identifier: LGPL-3.0-only
# Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
# This file is part of POSHLI. See LICENSE for the full license text.
#

TEST_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_DIR=$(cd "$TEST_DIR/.." && pwd)
. "$TEST_DIR/test_runner.sh"

SH_BIN="${POSHLI_TEST_SHELL:-/bin/sh}"

printf '\n--- Running test_guards.sh (using %s) ---\n' "$SH_BIN"

# Helper to run a command in an isolated subshell
run_guard_test() {
	# shellcheck disable=SC2086
	set -- $SH_BIN -c "cd '$REPO_DIR' && $1"
	"$@"
}

# ==============================================================================
# Scenario 1: Load individual modules
# ==============================================================================
run_guard_test '
	. ./src/core.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] && [ "$_POSHLI_CORE_LOADED" = "1" ] && ! command -v num_is_integer >/dev/null 2>&1
'
assert_true $? "Scenario 1: core.sh sets version and does not load other modules"

run_guard_test '
	. ./src/num.sh
	command -v num_is_integer >/dev/null 2>&1 && [ "$_POSHLI_NUM_LOADED" = "1" ] && ! command -v fs_is_file >/dev/null 2>&1
'
assert_true $? "Scenario 1: num.sh defines num_is_integer and does not load fs"

run_guard_test '
	. ./src/fs.sh
	command -v fs_is_file >/dev/null 2>&1 && [ "$_POSHLI_FS_LOADED" = "1" ] && ! command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 1: fs.sh defines fs_is_file and does not load str"

run_guard_test '
	. ./src/system.sh
	command -v system_is_root >/dev/null 2>&1 && [ "$_POSHLI_SYSTEM_LOADED" = "1" ] && ! command -v fs_is_file >/dev/null 2>&1
'
assert_true $? "Scenario 1: system.sh defines system_is_root and does not load fs"

run_guard_test '
	. ./src/case_data.sh
	[ "$_POSHLI_CASE_LOADED" = "1" ] && [ -n "$_POSHLI_CASE_LOWER" ] && [ -n "$_POSHLI_CASE_UPPER" ] && ! command -v str_lower >/dev/null 2>&1
'
assert_true $? "Scenario 1: case_data.sh defines case data and does not load str"

run_guard_test '
	. ./src/str.sh
	command -v str_trim >/dev/null 2>&1 && [ "$_POSHLI_STR_LOADED" = "1" ] && ! command -v num_is_integer >/dev/null 2>&1
'
assert_true $? "Scenario 1: str.sh defines str_trim and does not load num"

run_guard_test '
	. ./src/encoding.sh
	command -v encoding_base64_encode >/dev/null 2>&1 && [ "$_POSHLI_ENCODING_LOADED" = "1" ] && ! command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 1: encoding.sh defines encoding_base64_encode and does not load str"

run_guard_test '
	. ./src/term.sh
	command -v term_is_tty >/dev/null 2>&1 && [ "$_POSHLI_TERM_LOADED" = "1" ] && ! command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 1: term.sh defines term_is_tty and does not load core modules"

# ==============================================================================
# Scenario 2: Load bundle poshli.sh
# ==============================================================================
run_guard_test '
	. ./poshli.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] &&
	[ "$_POSHLI_LOADED" = "1" ] &&
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v system_is_root >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1 &&
	command -v encoding_base64_encode >/dev/null 2>&1 &&
	! command -v term_is_tty >/dev/null 2>&1
'
assert_true $? "Scenario 2: poshli.sh loads the core modules and does not include term.sh"

run_guard_test '
	. ./poshli-term.sh
	[ "$_POSHLI_TERM_LOADED" = "1" ] &&
	command -v term_is_tty >/dev/null 2>&1 &&
	command -v term_type >/dev/null 2>&1 &&
	command -v term_ttyname >/dev/null 2>&1 &&
	! command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 2: poshli-term.sh defines the terminal module only"

# ==============================================================================
# Scenario 3: Load module first, then bundle
# ==============================================================================
run_guard_test '
	. ./src/core.sh
	. ./poshli.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] &&
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 3: core.sh then poshli.sh does not abort and loads all functions"

run_guard_test '
	. ./src/num.sh
	. ./poshli.sh
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 3: num.sh then poshli.sh loads all functions"

run_guard_test '
	. ./src/fs.sh
	. ./poshli.sh
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 3: fs.sh then poshli.sh loads all functions"

run_guard_test '
	. ./src/system.sh
	. ./poshli.sh
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v system_is_root >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 3: system.sh then poshli.sh loads all functions"

run_guard_test '
	. ./src/str.sh
	. ./poshli.sh
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 3: str.sh then poshli.sh loads all functions"

run_guard_test '
	. ./src/core.sh
	. ./src/num.sh
	. ./poshli.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] &&
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 3: multiple modules (core + num) then poshli.sh loads all functions"

# ==============================================================================
# Scenario 4: Load bundle first, then module
# ==============================================================================
run_guard_test '
	. ./poshli.sh
	. ./src/core.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] && command -v num_is_integer >/dev/null 2>&1
'
assert_true $? "Scenario 4: poshli.sh then core.sh is safe and keeps all functions"

run_guard_test '
	. ./poshli.sh
	. ./src/num.sh
	command -v num_is_integer >/dev/null 2>&1 && command -v fs_is_file >/dev/null 2>&1
'
assert_true $? "Scenario 4: poshli.sh then num.sh is safe and keeps all functions"

run_guard_test '
	. ./poshli.sh
	. ./src/fs.sh
	command -v fs_is_file >/dev/null 2>&1 && command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 4: poshli.sh then fs.sh is safe and keeps all functions"

run_guard_test '
	. ./poshli.sh
	. ./src/system.sh
	command -v system_is_root >/dev/null 2>&1 && command -v fs_is_file >/dev/null 2>&1
'
assert_true $? "Scenario 4: poshli.sh then system.sh is safe and keeps all functions"

run_guard_test '
	. ./poshli.sh
	. ./src/str.sh
	command -v str_trim >/dev/null 2>&1 && command -v num_is_integer >/dev/null 2>&1
'
assert_true $? "Scenario 4: poshli.sh then str.sh is safe and keeps all functions"

# ==============================================================================
# Scenario 5: Repeated loading in any combination
# ==============================================================================
run_guard_test '
	. ./src/core.sh
	. ./src/core.sh
	[ "$POSHLI_VERSION" = "0.6.0" ]
'
assert_true $? "Scenario 5: core.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./src/num.sh
	. ./src/num.sh
	command -v num_is_integer >/dev/null 2>&1
'
assert_true $? "Scenario 5: num.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./src/fs.sh
	. ./src/fs.sh
	command -v fs_is_file >/dev/null 2>&1
'
assert_true $? "Scenario 5: fs.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./src/system.sh
	. ./src/system.sh
	command -v system_is_root >/dev/null 2>&1
'
assert_true $? "Scenario 5: system.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./src/case_data.sh
	. ./src/case_data.sh
	[ "$_POSHLI_CASE_LOADED" = "1" ] && [ -n "$_POSHLI_CASE_LOWER" ]
'
assert_true $? "Scenario 5: case_data.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./src/str.sh
	. ./src/str.sh
	command -v str_trim >/dev/null 2>&1
'
assert_true $? "Scenario 5: str.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./poshli.sh
	. ./poshli.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] && command -v num_is_integer >/dev/null 2>&1
'
assert_true $? "Scenario 5: poshli.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./src/term.sh
	. ./src/term.sh
	command -v term_is_tty >/dev/null 2>&1
'
assert_true $? "Scenario 5: term.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./poshli-term.sh
	. ./poshli-term.sh
	command -v term_is_tty >/dev/null 2>&1
'
assert_true $? "Scenario 5: poshli-term.sh loaded repeatedly is idempotent"

run_guard_test '
	. ./poshli.sh
	. ./poshli-term.sh
	. ./src/core.sh
	. ./src/term.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] &&
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v term_is_tty >/dev/null 2>&1
'
assert_true $? "Scenario 5: core and optional bundles coexist safely"

run_guard_test '
	. ./src/core.sh
	. ./src/core.sh
	. ./src/num.sh
	. ./poshli.sh
	. ./poshli.sh
	. ./src/fs.sh
	. ./src/system.sh
	. ./src/str.sh
	. ./src/term.sh
	. ./poshli-term.sh
	[ "$POSHLI_VERSION" = "0.6.0" ] &&
	command -v num_is_integer >/dev/null 2>&1 &&
	command -v fs_is_file >/dev/null 2>&1 &&
	command -v system_is_root >/dev/null 2>&1 &&
	command -v str_trim >/dev/null 2>&1 &&
	command -v term_is_tty >/dev/null 2>&1
'
assert_true $? "Scenario 5: complex arbitrary loading sequence succeeds"

test_summary
