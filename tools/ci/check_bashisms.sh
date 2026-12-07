#!/bin/sh
#
#  POSHLI - checkbashisms gate
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#
#  Runs checkbashisms over the sources, the bundle, the tests and the shims,
#  and accepts only the known false positives documented in AGENTS.md:
#
#	- the no-shebang advisory for the src/ modules;
#	- the "." case pattern in src/num.sh and poshli.sh;
#	- the word "source" inside a diagnostic string in src/str.sh and
#	  poshli.sh;
#	- the numeric trap specification in tests/run_all.sh.
#
#  Any other finding fails the gate. Pass --strict to see the raw output and
#  the raw exit status instead. If checkbashisms is not installed, the gate
#  exits 0 with a notice: it is an optional pre-publication check, never a
#  build dependency.
#

set -u

repo_root=$(
	unset CDPATH
	cd "$(dirname "$0")/../.." && pwd
) || exit 1
cd "$repo_root" || exit 1

strict=0
if [ "${1:-}" = "--strict" ]; then
	strict=1
fi

if ! command -v checkbashisms >/dev/null 2>&1; then
	printf 'checkbashisms is not installed (devscripts package); skipping check.\n' >&2
	exit 0
fi

tmpdir=${TMPDIR:-/tmp}/poshli-checkbashisms.$$
trap 'rm -rf "$tmpdir"' 0 1 2 3 15
mkdir "$tmpdir" || exit 1

# checkbashisms writes its findings to standard error, so both streams are
# captured together; the exit status, not the stream, distinguishes a finding
# from a tool failure.
checkbashisms -f -p src/*.sh poshli.sh poshli-term.sh tests/*.sh tests/shims/awk tests/shims/od tests/shims/wc tests/shims/id \
	> "$tmpdir/raw" 2>&1
status=$?

if [ "$strict" -eq 1 ]; then
	cat "$tmpdir/raw"
	exit "$status"
fi

# checkbashisms uses 0 for clean and 1 for findings. Anything else is a tool
# or usage failure and must not be hidden by the allowlist.
if [ "$status" -gt 1 ]; then
	printf 'checkbashisms could not run correctly (status %s).\n' "$status" >&2
	cat "$tmpdir/raw" >&2
	exit 1
fi

# Every current finding is two lines: a header and the offending code or the
# continuation line. The filter prints only findings that are not on the
# allowlist, preserving them verbatim for diagnosis. The allowlist matches
# the exact text, not a file alone, so a new bashism in the same file fails.
awk '
	function accepted(header, body) {
		if (header ~ /^script src\/[a-z_]+\.sh does not appear to have a #! interpreter line;$/ &&
			body == "you may get strange results")
			return 1
		if (header ~ /^possible bashism in (src\/num\.sh|poshli\.sh) line [0-9]+ \(sourced script with arguments\):$/ &&
			body == "\t\t\"\" | . | *[!0123456789.]* | *.*.*) return 1 ;;")
			return 1
		if (header ~ /^possible bashism in (src\/str\.sh|poshli\.sh) line [0-9]+ \(should be '"'"'\.'"'"', not '"'"'source'"'"'\):$/ &&
			body == "\t\tprintf '"'"'%s\\n'"'"' \"poshli: str_$1: case mapping data not loaded (source src/case_data.sh)\" >&2")
			return 1
		if (header ~ /^possible bashism in tests\/run_all\.sh line [0-9]+ \(trap with signal numbers\):$/ &&
			body == "trap '"'"'rm -f \"$SUITE_LOG\"'"'"' 0 1 2 3 14 15")
			return 1
		return 0
	}
	{
		if ($0 ~ /^script .* does not appear to have a #! interpreter line;$/ ||
			$0 ~ /^possible bashism in /) {
			header = $0
			if ((getline body) > 0) {
				if (!accepted(header, body)) {
					print header
					print body
					unknown++
				}
			} else {
				print header
				unknown++
			}
			next
		}
		print
		unknown++
	}
	END { exit (unknown > 0 ? 1 : 0) }
' "$tmpdir/raw" > "$tmpdir/unexpected"

if [ -s "$tmpdir/unexpected" ]; then
	printf 'Unexpected checkbashisms findings (not on the allowlist):\n' >&2
	cat "$tmpdir/unexpected" >&2
	printf '\nReview each finding; use --strict for the raw output.\n' >&2
	exit 1
fi

printf 'checkbashisms findings match the allowlist.\n'
