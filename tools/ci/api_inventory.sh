#!/bin/sh
#
#  POSHLI - public API inventory gate
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#
#  Checks the documentation against the sources. It is a CI gate, not a
#  runtime test, because it verifies repository consistency rather than
#  library behavior:
#
#	- every public function defined in src/ appears in both the API
#	  reference and the per-function dependency table of README.md;
#	- every function named in those tables exists in src/;
#	- BUNDLE_SOURCES plus TERM_BUNDLE_SOURCES list every src/*.sh module;
#	- term.sh is optional and is not part of the core bundle;
#	- every module has its load guard;
#	- core sources do not reference term_ functions or tty;
#	- POSHLI_VERSION matches README.md, tests/test_guards.sh and the
#	  upstream version in the first debian/changelog entry.
#
#  Exit status: 0 when the inventory is consistent, 1 otherwise.
#

set -u

repo_root=$(
	unset CDPATH
	cd "$(dirname "$0")/../.." && pwd
) || exit 1
cd "$repo_root" || exit 1

tmpdir=${TMPDIR:-/tmp}/poshli-api-inventory.$$
trap 'rm -rf "$tmpdir"' 0 1 2 3 15
mkdir "$tmpdir" || exit 1

failures=0
report_failure() {
	printf 'api_inventory: %s\n' "$1" >&2
	failures=$((failures + 1))
}

# Public functions are the top-level definitions whose names do not start
# with an underscore; internal helpers are deliberately out of the contract.
grep -hE '^[a-zA-Z][a-zA-Z0-9_]*\(\)[[:space:]]*\{' src/*.sh |
	sed 's/().*//' |
	LC_ALL=C sort -u > "$tmpdir/sources"

# Function names mentioned in the per-function dependency table.
awk '
	/^### Per-function dependency classification/ { inside = 1; next }
	/^## API Reference/ { inside = 0 }
	inside { print }
' README.md > "$tmpdir/dependency-section"

# Function names mentioned in the API reference, including its subsections.
awk '
	/^## API Reference/ { inside = 1; next }
	/^## Unicode Support/ { inside = 0 }
	inside { print }
' README.md > "$tmpdir/api-section"

extract_names() {
	# shellcheck disable=SC2016  # backticks are literal Markdown delimiters
	grep -o '`[^`]*`' "$1" |
		tr -d '`' |
		sed 's/[[:space:]].*//' |
		grep -E '^(num|str|fs|encoding|system|term)_[a-z0-9_]+$' |
		LC_ALL=C sort -u
}

extract_names "$tmpdir/dependency-section" > "$tmpdir/documented-dependency"
extract_names "$tmpdir/api-section" > "$tmpdir/documented-api"

while IFS= read -r name; do
	grep -qxF "$name" "$tmpdir/documented-api" ||
		report_failure "public function not in the README API reference: $name"
	grep -qxF "$name" "$tmpdir/documented-dependency" ||
		report_failure "public function not in the README dependency table: $name"
done < "$tmpdir/sources"

{
	cat "$tmpdir/documented-api"
	cat "$tmpdir/documented-dependency"
} | LC_ALL=C sort -u > "$tmpdir/documented"

while IFS= read -r name; do
	grep -qxF "$name" "$tmpdir/sources" ||
		report_failure "function documented in README but not defined in src/: $name"
done < "$tmpdir/documented"

# The core and optional bundles must together cover every src/*.sh module
# exactly once, and every entry must exist. A missing module yields an
# incomplete bundle without failing the build, so this check is the guard
# against silent omissions.
sed -n 's/^BUNDLE_SOURCES[[:space:]]*=[[:space:]]*//p' Makefile |
	tr ' ' '\n' |
	grep -v '^$' |
	LC_ALL=C sort -u > "$tmpdir/core-sources"

sed -n 's/^TERM_BUNDLE_SOURCES[[:space:]]*=[[:space:]]*//p' Makefile |
	tr ' ' '\n' |
	grep -v '^$' |
	LC_ALL=C sort -u > "$tmpdir/term-sources"

cat "$tmpdir/core-sources" "$tmpdir/term-sources" |
	LC_ALL=C sort -u > "$tmpdir/all-sources"

for file in src/*.sh; do
	printf '%s\n' "$file"
done | LC_ALL=C sort -u > "$tmpdir/source-files"

while IFS= read -r module; do
	grep -qxF "$module" "$tmpdir/all-sources" ||
		report_failure "$module is missing from BUNDLE_SOURCES or TERM_BUNDLE_SOURCES"
done < "$tmpdir/source-files"

while IFS= read -r module; do
	[ -f "$module" ] ||
		report_failure "bundle sources reference a missing module: $module"
done < "$tmpdir/all-sources"

grep -qxF 'src/term.sh' "$tmpdir/core-sources" &&
	report_failure 'src/term.sh must not be part of BUNDLE_SOURCES'
grep -qxF 'src/term.sh' "$tmpdir/term-sources" ||
	report_failure 'src/term.sh is missing from TERM_BUNDLE_SOURCES'

while IFS= read -r module; do
	[ "$module" = 'src/term.sh' ] ||
		report_failure "TERM_BUNDLE_SOURCES contains a non-terminal module: $module"
done < "$tmpdir/term-sources"

# The core sources and the core bundle must not acquire a terminal
# dependency. This is the boundary that keeps the optional module optional.
for module in src/core.sh src/num.sh src/fs.sh src/system.sh src/case_data.sh src/str.sh src/encoding.sh; do
	if grep -nE '(^|[^[:alnum:]_])tty([^[:alnum:]_]|$)|term_[a-z0-9_]+' "$module"; then
		report_failure "core module references the terminal module or tty: $module"
	fi
done
if grep -nE '(^|[^[:alnum:]_])tty([^[:alnum:]_]|$)|term_[a-z0-9_]+' poshli.sh; then
	report_failure "poshli.sh references the terminal module or tty"
fi

# The optional terminal module is capture-only. It must not acquire terminal
# formatting, global shell changes or non-POSIX terminal dependencies.
for module in src/term.sh poshli-term.sh; do
	[ -f "$module" ] || continue
	if awk '/^[[:space:]]*#/ { next } { print }' "$module" |
		grep -qE '(^|[^[:alnum:]_])(tput|stty|infocmp|terminfo|clear|trap|exec)([^[:alnum:]_]|$)|(^|[^[:alnum:]_])set[[:space:]]+[-+]'; then
		report_failure "terminal module contains a formatting/global-effect dependency: $module"
	fi
done

# Each module guards itself so that repeated or partial loading is safe.
# case_data.sh uses the CASE guard rather than its file name.
for module in core num fs system case_data str encoding term; do
	case "$module" in
	case_data) guard=CASE ;;
	*) guard=$(printf '%s' "$module" | tr '[:lower:]' '[:upper:]') ;;
	esac
	file="src/$module.sh"
	[ -f "$file" ] || {
		report_failure "missing module file: $file"
		continue
	}
	grep -qF "_POSHLI_${guard}_LOADED=1" "$file" ||
		report_failure "missing load guard assignment in $file"
	grep -qF "_POSHLI_${guard}_LOADED+x" "$file" ||
		report_failure "missing load guard test in $file"
done

# Version coherence. The Debian revision is not part of POSHLI_VERSION, so
# only the upstream part of the first changelog entry is compared.
version=$(sed -n "s/^POSHLI_VERSION='\([^']*\)'$/\1/p" src/core.sh)
if [ -z "$version" ]; then
	report_failure "cannot read POSHLI_VERSION from src/core.sh"
else
	grep -F 'POSHLI_VERSION' README.md | grep -qF "'$version'" ||
		report_failure "README.md does not cite POSHLI_VERSION '$version'"
	grep -qF "= \"$version\"" tests/test_guards.sh ||
		report_failure "tests/test_guards.sh does not check POSHLI_VERSION '$version'"
	changelog_version=$(sed -n '1s/^poshli (\([^)]*\)).*/\1/p' debian/changelog)
	changelog_upstream=${changelog_version%-*}
	if [ -z "$changelog_version" ]; then
		report_failure "cannot read the first version from debian/changelog"
	elif [ "$changelog_upstream" != "$version" ]; then
		report_failure "debian/changelog upstream version '$changelog_upstream' differs from POSHLI_VERSION '$version'"
	fi
fi

if [ "$failures" -ne 0 ]; then
	printf 'API inventory found %s inconsistency(ies).\n' "$failures" >&2
	exit 1
fi

printf 'API inventory is consistent (%s public functions, %s modules, version %s).\n' \
	"$(wc -l < "$tmpdir/sources" | tr -d ' ')" \
	"$(wc -l < "$tmpdir/source-files" | tr -d ' ')" \
	"${version:-unknown}"
