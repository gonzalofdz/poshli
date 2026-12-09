#!/bin/sh
#
# POSHLI - Unit tests for time.sh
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
	. "$TEST_DIR/../src/time.sh"
fi

printf '\n--- Running time.sh tests ---\n'

# Helpers local to this suite: assert status and stdout together, so a
# function that prints on failure cannot pass because only its status is
# checked.
_time_check_ok() {
	_time_expected=$1
	_time_desc=$2
	shift 2
	_time_out=$("$@" 2>/dev/null)
	_time_st=$?
	assert_status 0 "$_time_st" "$_time_desc"
	assert_eq "$_time_expected" "$_time_out" "$_time_desc (output)"
	unset _time_expected _time_desc _time_out _time_st
}

_time_check_bad() {
	_time_expected_status=$1
	_time_desc=$2
	shift 2
	_time_out=$("$@" 2>/dev/null)
	_time_st=$?
	assert_status "$_time_expected_status" "$_time_st" "$_time_desc"
	assert_eq "" "$_time_out" "$_time_desc (no stdout)"
	unset _time_expected_status _time_desc _time_out _time_st
}

# Load guard and exported module state.
[ "$_POSHLI_TIME_LOADED" = "1" ]
assert_true $? "time.sh sets its load guard"

# ------------------------------------------------------------------------------
# time_civil_to_day: fixed vectors
# ------------------------------------------------------------------------------
_time_check_ok -719162 "time_civil_to_day: 0001-01-01" time_civil_to_day 1 1 1
_time_check_ok -719103 "time_civil_to_day: 0001-03-01" time_civil_to_day 1 3 1
_time_check_ok -718008 "time_civil_to_day: 0004-02-29" time_civil_to_day 4 2 29
_time_check_ok -682945 "time_civil_to_day: 0100-02-28" time_civil_to_day 100 2 28
_time_check_ok -682944 "time_civil_to_day: 0100-03-01" time_civil_to_day 100 3 1
_time_check_ok -573372 "time_civil_to_day: 0400-02-29" time_civil_to_day 400 2 29
_time_check_ok -25509 "time_civil_to_day: 1900-02-28" time_civil_to_day 1900 2 28
_time_check_ok -25508 "time_civil_to_day: 1900-03-01" time_civil_to_day 1900 3 1
_time_check_ok 0 "time_civil_to_day: 1970-01-01" time_civil_to_day 1970 1 1
_time_check_ok 11016 "time_civil_to_day: 2000-02-29" time_civil_to_day 2000 2 29
_time_check_ok 20796 "time_civil_to_day: 2026-12-09" time_civil_to_day 2026 12 9
_time_check_ok 2932896 "time_civil_to_day: 9999-12-31" time_civil_to_day 9999 12 31

# Leading zeros and an explicit plus sign are accepted.
_time_check_ok -719162 "time_civil_to_day: leading zeros" time_civil_to_day 0001 01 01
_time_check_ok 20796 "time_civil_to_day: plus sign" time_civil_to_day +2026 +12 +09

# Extra arguments are ignored.
_time_check_ok 20796 "time_civil_to_day: extra arguments ignored" time_civil_to_day 2026 12 9 extra

# ------------------------------------------------------------------------------
# time_day_to_civil: fixed vectors and format
# ------------------------------------------------------------------------------
_time_check_ok "0001-01-01" "time_day_to_civil: -719162" time_day_to_civil -719162
_time_check_ok "0001-03-01" "time_day_to_civil: -719103" time_day_to_civil -719103
_time_check_ok "0004-02-29" "time_day_to_civil: -718008" time_day_to_civil -718008
_time_check_ok "0100-02-28" "time_day_to_civil: -682945" time_day_to_civil -682945
_time_check_ok "0400-02-29" "time_day_to_civil: -573372" time_day_to_civil -573372
_time_check_ok "1900-02-28" "time_day_to_civil: -25509" time_day_to_civil -25509
_time_check_ok "1970-01-01" "time_day_to_civil: 0" time_day_to_civil 0
_time_check_ok "2000-02-29" "time_day_to_civil: 11016" time_day_to_civil 11016
_time_check_ok "2026-12-09" "time_day_to_civil: 20796" time_day_to_civil 20796
_time_check_ok "9999-12-31" "time_day_to_civil: 2932896" time_day_to_civil 2932896
_time_check_ok "2026-12-09" "time_day_to_civil: extra arguments ignored" time_day_to_civil 20796 extra

# ------------------------------------------------------------------------------
# time_weekday: ISO 1..7
# ------------------------------------------------------------------------------
_time_check_ok 1 "time_weekday: 0001-01-01 is Monday" time_weekday -719162
_time_check_ok 4 "time_weekday: 0001-03-01 is Thursday" time_weekday -719103
_time_check_ok 1 "time_weekday: 0100-03-01 is Monday" time_weekday -682944
_time_check_ok 3 "time_weekday: 1900-02-28 is Wednesday" time_weekday -25509
_time_check_ok 4 "time_weekday: 1970-01-01 is Thursday" time_weekday 0
_time_check_ok 2 "time_weekday: 2000-02-29 is Tuesday" time_weekday 11016
_time_check_ok 3 "time_weekday: 2026-12-09 is Wednesday" time_weekday 20796
_time_check_ok 5 "time_weekday: 9999-12-31 is Friday" time_weekday 2932896

# ------------------------------------------------------------------------------
# time_parse_hhmm
# ------------------------------------------------------------------------------
_time_check_ok 0 "time_parse_hhmm: 00:00" time_parse_hhmm 00:00
_time_check_ok 60 "time_parse_hhmm: 00:01" time_parse_hhmm 00:01
_time_check_ok 29340 "time_parse_hhmm: 08:09" time_parse_hhmm 08:09
_time_check_ok 45240 "time_parse_hhmm: 12:34" time_parse_hhmm 12:34
_time_check_ok 86340 "time_parse_hhmm: 23:59" time_parse_hhmm 23:59

_time_check_bad 1 "time_parse_hhmm: 24:00" time_parse_hhmm 24:00
_time_check_bad 1 "time_parse_hhmm: 23:60" time_parse_hhmm 23:60
_time_check_bad 1 "time_parse_hhmm: 1:00" time_parse_hhmm 1:00
_time_check_bad 1 "time_parse_hhmm: 01:0" time_parse_hhmm 01:0
_time_check_bad 1 "time_parse_hhmm: 01:00:00" time_parse_hhmm 01:00:00
_time_check_bad 1 "time_parse_hhmm: plus sign" time_parse_hhmm +01:00
_time_check_bad 1 "time_parse_hhmm: leading space" time_parse_hhmm " 01:00"
_time_check_bad 1 "time_parse_hhmm: digits without colon" time_parse_hhmm 0100
_time_check_bad 1 "time_parse_hhmm: empty" time_parse_hhmm ""
_time_check_bad 2 "time_parse_hhmm: no argument" time_parse_hhmm

# ------------------------------------------------------------------------------
# time_format_duration
# ------------------------------------------------------------------------------
_time_check_ok "00:00:00" "time_format_duration: 0" time_format_duration 0
_time_check_ok "00:00:01" "time_format_duration: 1" time_format_duration 1
_time_check_ok "00:00:59" "time_format_duration: 59" time_format_duration 59
_time_check_ok "00:01:00" "time_format_duration: 60" time_format_duration 60
_time_check_ok "00:59:59" "time_format_duration: 3599" time_format_duration 3599
_time_check_ok "01:00:00" "time_format_duration: 3600" time_format_duration 3600
_time_check_ok "01:01:01" "time_format_duration: 3661" time_format_duration 3661
_time_check_ok "23:59:59" "time_format_duration: 86399" time_format_duration 86399
_time_check_ok "24:00:00" "time_format_duration: 86400" time_format_duration 86400
_time_check_ok "596523:14:07" "time_format_duration: 2147483647" time_format_duration 2147483647
_time_check_ok "-00:00:01" "time_format_duration: -1" time_format_duration -1
_time_check_ok "-01:00:00" "time_format_duration: -3600" time_format_duration -3600
_time_check_ok "-596523:14:07" "time_format_duration: -2147483647" time_format_duration -2147483647
_time_check_ok "00:00:00" "time_format_duration: -0 is zero" time_format_duration -0
_time_check_ok "00:00:05" "time_format_duration: plus sign" time_format_duration +5
_time_check_ok "01:01:01" "time_format_duration: extra arguments ignored" time_format_duration 3661 extra

_time_check_bad 1 "time_format_duration: 2147483648" time_format_duration 2147483648
_time_check_bad 1 "time_format_duration: -2147483648" time_format_duration -2147483648
_time_check_bad 1 "time_format_duration: non-integer" time_format_duration 1.5
_time_check_bad 1 "time_format_duration: empty" time_format_duration ""
_time_check_bad 1 "time_format_duration: 17 characters" time_format_duration 00000000000000001
_time_check_bad 2 "time_format_duration: no argument" time_format_duration

# ------------------------------------------------------------------------------
# Invalid civil dates
# ------------------------------------------------------------------------------
_time_check_bad 1 "time_civil_to_day: year 0" time_civil_to_day 0 1 1
_time_check_bad 1 "time_civil_to_day: year 10000" time_civil_to_day 10000 1 1
_time_check_bad 1 "time_civil_to_day: month 0" time_civil_to_day 2026 0 1
_time_check_bad 1 "time_civil_to_day: month 13" time_civil_to_day 2026 13 1
_time_check_bad 1 "time_civil_to_day: day 0" time_civil_to_day 2026 1 0
_time_check_bad 1 "time_civil_to_day: day 32" time_civil_to_day 2026 1 32
_time_check_bad 1 "time_civil_to_day: 2023-02-29" time_civil_to_day 2023 2 29
_time_check_bad 1 "time_civil_to_day: 1900-02-29" time_civil_to_day 1900 2 29
_time_check_bad 1 "time_civil_to_day: 2026-04-31" time_civil_to_day 2026 4 31
_time_check_bad 1 "time_civil_to_day: negative year" time_civil_to_day -2026 12 9
_time_check_bad 1 "time_civil_to_day: non-integer year" time_civil_to_day 20x6 12 9
_time_check_bad 1 "time_civil_to_day: empty day" time_civil_to_day 2026 12 ""
_time_check_bad 1 "time_civil_to_day: 17-character year" time_civil_to_day 00000000000000001 1 1
_time_check_bad 2 "time_civil_to_day: no arguments" time_civil_to_day
_time_check_bad 2 "time_civil_to_day: one argument" time_civil_to_day 2026
_time_check_bad 2 "time_civil_to_day: two arguments" time_civil_to_day 2026 12

# ------------------------------------------------------------------------------
# Invalid absolute days
# ------------------------------------------------------------------------------
_time_check_bad 1 "time_day_to_civil: below the range" time_day_to_civil -719163
_time_check_bad 1 "time_day_to_civil: above the range" time_day_to_civil 2932897
_time_check_bad 1 "time_day_to_civil: non-integer" time_day_to_civil 20x
_time_check_bad 1 "time_day_to_civil: empty" time_day_to_civil ""
_time_check_bad 2 "time_day_to_civil: no argument" time_day_to_civil
_time_check_bad 1 "time_weekday: below the range" time_weekday -719163
_time_check_bad 1 "time_weekday: above the range" time_weekday 2932897
_time_check_bad 1 "time_weekday: non-integer" time_weekday 20x
_time_check_bad 1 "time_weekday: empty" time_weekday ""
_time_check_bad 2 "time_weekday: no argument" time_weekday

# ------------------------------------------------------------------------------
# Round trips over complete years (aggregate assertions keep the output small)
# ------------------------------------------------------------------------------
_time_round_trip() {
	_time_rt_year=$1
	_time_rt_day=$(time_civil_to_day "$_time_rt_year" 1 1) || { printf '1\n'; return; }
	_time_rt_last=$(time_civil_to_day "$_time_rt_year" 12 31) || { printf '1\n'; return; }
	_time_rt_fail=0
	while [ "$_time_rt_day" -le "$_time_rt_last" ]; do
		_time_rt_civil=$(time_day_to_civil "$_time_rt_day") || { _time_rt_fail=1; break; }
		_time_rt_rest=${_time_rt_civil#*-}
		_time_rt_m=${_time_rt_rest%%-*}
		_time_rt_d=${_time_rt_rest#*-}
		_time_rt_back=$(time_civil_to_day "${_time_rt_civil%%-*}" "$_time_rt_m" "$_time_rt_d") || { _time_rt_fail=1; break; }
		[ "$_time_rt_back" = "$_time_rt_day" ] || { _time_rt_fail=1; break; }
		_time_rt_day=$((_time_rt_day + 1))
	done
	printf '%s\n' "$_time_rt_fail"
}
assert_eq 0 "$(_time_round_trip 2024)" "time: round trip over the leap year 2024"
assert_eq 0 "$(_time_round_trip 1)" "time: round trip over the year 0001"

# The largest year boundary must also round-trip.
_time_check_ok "9999-12-31" "time: largest day round trip" time_day_to_civil "$(time_civil_to_day 9999 12 31)"

# ------------------------------------------------------------------------------
# set -u and locale independence
# ------------------------------------------------------------------------------
( set -u
	time_civil_to_day 2026 12 9 >/dev/null &&
	time_day_to_civil 20796 >/dev/null &&
	time_weekday 20796 >/dev/null &&
	time_parse_hhmm 12:34 >/dev/null &&
	time_format_duration 3661 >/dev/null
)
assert_true $? "time functions work under set -u"

( LC_ALL=C; export LC_ALL
	[ "$(time_civil_to_day 2026 12 9)" = 20796 ] &&
	[ "$(time_day_to_civil 20796)" = "2026-12-09" ] &&
	[ "$(time_weekday 20796)" = 3 ]
)
assert_true $? "time functions are locale-independent"

# Successful calls are silent on stderr.
_time_err=$(time_civil_to_day 2026 12 9 2>&1 >/dev/null)
assert_eq "" "$_time_err" "time_civil_to_day: success writes nothing to stderr"
unset _time_err

# ------------------------------------------------------------------------------
# Closed-stdout write failures
# ------------------------------------------------------------------------------
_time_wfail=0
( exec 1>&-
	time_civil_to_day 2026 12 9 2>/dev/null
	exit $?
) || _time_wfail=$?
_test_assert_write_failure "$_time_wfail" "time_civil_to_day: write failure returns 1"

_time_wfail=0
( exec 1>&-
	time_day_to_civil 20796 2>/dev/null
	exit $?
) || _time_wfail=$?
_test_assert_write_failure "$_time_wfail" "time_day_to_civil: write failure returns 1"

_time_wfail=0
( exec 1>&-
	time_weekday 20796 2>/dev/null
	exit $?
) || _time_wfail=$?
_test_assert_write_failure "$_time_wfail" "time_weekday: write failure returns 1"

_time_wfail=0
( exec 1>&-
	time_parse_hhmm 12:34 2>/dev/null
	exit $?
) || _time_wfail=$?
_test_assert_write_failure "$_time_wfail" "time_parse_hhmm: write failure returns 1"

_time_wfail=0
( exec 1>&-
	time_format_duration 3661 2>/dev/null
	exit $?
) || _time_wfail=$?
_test_assert_write_failure "$_time_wfail" "time_format_duration: write failure returns 1"
unset _time_wfail

test_summary
