#!/bin/sh
#
#  POSHLI - encoding performance benchmark (development only)
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#
#  Usage:
#	tools/bench/encoding.sh <shell> <awk-binary> <session> [size-bytes...]
#
#  Example:
#	tools/bench/encoding.sh dash /usr/bin/gawk 1 1000000 5000000
#	tools/bench/encoding.sh dash /usr/bin/mawk 2 1000000 5000000
#
#  The first size is encoded and decoded; the timed wrapper loads the input
#  file into a shell variable before calling the function. Times therefore
#  include loading the already-generated input, not generating it. The output
#  is CSV on stdout:
#
#	session,shell,awk,operation,size_bytes,run,elapsed_s,maxrss_kb
#
#  This is a development tool. It is not part of the runtime, the bundle, the
#  test suite or CI, and it is not a build dependency.
#

set -u

if [ "$#" -lt 3 ]; then
	printf 'usage: %s <shell> <awk-binary> <session> [size-bytes...]\n' "$0" >&2
	exit 2
fi

shell=$1
awk_binary=$2
session=$3
shift 3
if [ "$#" -eq 0 ]; then
	set -- 1000000 5000000
fi

repo_root=$(
	unset CDPATH
	cd "$(dirname "$0")/../.." && pwd
) || exit 1
lib=$repo_root/poshli.sh
[ -f "$lib" ] || {
	printf 'benchmark: library not found: %s\n' "$lib" >&2
	exit 1
}

shell_path=$(command -v "$shell") || {
	printf 'benchmark: shell not found: %s\n' "$shell" >&2
	exit 1
}
awk_path=$(command -v "$awk_binary") || {
	printf 'benchmark: awk not found: %s\n' "$awk_binary" >&2
	exit 1
}
[ -x /usr/bin/time ] || {
	printf 'benchmark: /usr/bin/time (GNU time) is required\n' >&2
	exit 1
}

case $shell_path in
*/*) shell_label=${shell_path##*/} ;;
*) shell_label=$shell_path ;;
esac
case $awk_path in
*/*) awk_label=${awk_path##*/} ;;
*) awk_label=$awk_path ;;
esac

tmp=${TMPDIR:-/tmp}/poshli_bench_$$
while [ -e "$tmp" ]; do
	tmp="${tmp}_x"
done
mkdir -p "$tmp/awk-bin" || exit 1
trap 'rm -rf "$tmp"' 0 HUP INT QUIT TERM

ln -s "$awk_path" "$tmp/awk-bin/awk" || exit 1
PATH="$tmp/awk-bin:$PATH"
export PATH LC_ALL=C

case $(command -v awk) in
"$tmp/awk-bin/awk") ;;
*)
	printf 'benchmark: selected awk was not resolved from PATH\n' >&2
	exit 1
	;;
esac

cat > "$tmp/worker.sh" <<'EOF'
#!/bin/sh
op=$1
input=$2
output=$3
[ -n "${POSHLI_BENCH_LIB:-}" ] || exit 2
. "$POSHLI_BENCH_LIB" || exit 1
data=$(cat "$input") || exit 1
case $op in
encode) encoding_base64_encode "$data" > "$output" ;;
decode) encoding_base64_decode "$data" > "$output" ;;
*) exit 2 ;;
esac
EOF
chmod 700 "$tmp/worker.sh"

POSHLI_BENCH_LIB=$lib
export POSHLI_BENCH_LIB

generate_plain() {
	_size=$1
	_file=$2
	LC_ALL=C awk -v n="$_size" 'BEGIN { for (i = 0; i < n; i++) printf "A" }' > "$_file" || return 1
	_actual=$(wc -c < "$_file") || return 1
	_actual=$(printf '%s' "$_actual" | tr -d ' ')
	[ "$_actual" -eq "$_size" ]
}

generate_base64() {
	_plain=$1
	_b64=$2
	_size=$3
	"$shell_path" "$tmp/worker.sh" encode "$_plain" "$_b64" || return 1
	_actual=$(wc -c < "$_b64") || return 1
	_actual=$(printf '%s' "$_actual" | tr -d ' ')
	_expected=$(( (_size + 2) / 3 ))
	_expected=$(( _expected * 4 ))
	[ "$_actual" -eq "$_expected" ]
}

verify_roundtrip() {
	_plain=$1
	_b64=$2
	_decoded=$3
	"$shell_path" "$tmp/worker.sh" decode "$_b64" "$_decoded" || return 1
	cmp -s "$_plain" "$_decoded"
}

run_case() {
	_op=$1
	_input=$2
	_size=$3

	# Discard one warm-up run for each operation and size.
	/usr/bin/time -o "$tmp/time" -f '%e %M' \
		"$shell_path" "$tmp/worker.sh" "$_op" "$_input" /dev/null \
		> "$tmp/stdout" 2> "$tmp/stderr" || {
		printf 'benchmark: warm-up failed for %s %s bytes\n' "$_op" "$_size" >&2
		cat "$tmp/stderr" >&2
		exit 1
	}
	if [ -s "$tmp/stderr" ]; then
		printf 'benchmark: warm-up wrote to stderr for %s %s bytes\n' "$_op" "$_size" >&2
		cat "$tmp/stderr" >&2
		exit 1
	fi

	_run=1
	while [ "$_run" -le 5 ]; do
		/usr/bin/time -o "$tmp/time" -f '%e %M' \
			"$shell_path" "$tmp/worker.sh" "$_op" "$_input" /dev/null \
			> "$tmp/stdout" 2> "$tmp/stderr" || {
			printf 'benchmark: measurement failed for %s %s bytes run %s\n' \
				"$_op" "$_size" "$_run" >&2
			cat "$tmp/stderr" >&2
			exit 1
		}
		if [ -s "$tmp/stderr" ]; then
			printf 'benchmark: measurement wrote to stderr for %s %s bytes run %s\n' \
				"$_op" "$_size" "$_run" >&2
			cat "$tmp/stderr" >&2
			exit 1
		fi
		read -r _elapsed _rss < "$tmp/time" || {
			printf 'benchmark: cannot read GNU time output\n' >&2
			exit 1
		}
		printf '%s,%s,%s,%s,%s,%s,%s,%s\n' \
			"$session" "$shell_label" "$awk_label" "$_op" "$_size" \
			"$_run" "$_elapsed" "$_rss"
		_run=$((_run + 1))
	done
}

printf 'session,shell,awk,operation,size_bytes,run,elapsed_s,maxrss_kb\n'
for size do
	plain=$tmp/plain.$size
	b64=$tmp/base64.$size
	decoded=$tmp/decoded.$size
	generate_plain "$size" "$plain" || {
		printf 'benchmark: cannot generate plaintext %s bytes\n' "$size" >&2
		exit 1
	}
	generate_base64 "$plain" "$b64" "$size" || {
		printf 'benchmark: cannot generate Base64 %s bytes\n' "$size" >&2
		exit 1
	}
	verify_roundtrip "$plain" "$b64" "$decoded" || {
		printf 'benchmark: roundtrip failed for %s bytes\n' "$size" >&2
		exit 1
	}
	run_case encode "$plain" "$size"
	run_case decode "$b64" "$size"
done
