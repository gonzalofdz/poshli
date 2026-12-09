# shellcheck shell=sh
#
#  POSHLI - POSIX Shell Library
#  Runtime environment support module
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#

if [ -z "${_POSHLI_SYSTEM_LOADED+x}" ]; then
_POSHLI_SYSTEM_LOADED=1

#	Carriage return used by system_tmpdir to reject CR in TMPDIR. It is
#	precomputed at load time so the function does not fork a subshell on
#	every call, and so the source file itself stays free of raw CR.
_POSHLI_SYSTEM_CR=$(printf '\r')

system_is_root() {
#	Returns 0 if the effective user ID is 0 (root).
#	Returns 1 otherwise, including when id cannot be queried.
#
#	The check uses the POSIX utility id instead of the non-POSIX shell
#	variable EUID or the non-POSIX whoami command. If id is missing or
#	fails, the result is false: a failure to confirm root is never
#	reported as root.
#
#	Example of use:
#	system_is_root && echo "Running as root" || echo "Not root"
#
	_poshli_system_is_root_uid=$(command id -u 2>/dev/null) || {
		unset _poshli_system_is_root_uid
		return 1
	}
	if [ "$_poshli_system_is_root_uid" = 0 ]; then
		unset _poshli_system_is_root_uid
		return 0
	fi
	unset _poshli_system_is_root_uid
	return 1
}

system_has_command() {
#	Returns 0 if the command word is resolvable through the POSIX
#	command -v interface, and 1 otherwise. A missing argument, an empty
#	argument and an argument that starts with '-' are false.
#
#	The result follows command -v: external commands, shell builtins,
#	functions and aliases may all resolve successfully. The command is
#	never executed. Reserved words (if, while, ...) are not a supported
#	use case even when a shell reports them as resolvable.
#
#	The status of command -v is normalized: a missing command can make
#	command -v return 127 (or another non-zero status), but a predicate
#	must return exactly 1.
#
#	Example of use:
#	system_has_command awk || { printf 'awk is required\n' >&2; exit 1; }
#
	[ $# -ge 1 ] || return 1
	case $1 in
	''|-*) return 1 ;;
	esac
	command -v "$1" >/dev/null 2>&1 || return 1
	return 0
}

system_tmpdir() {
#	Prints a usable temporary directory path followed by one newline.
#	Returns 0 on success.
#
#	A non-empty TMPDIR is used only when it is an absolute path to a
#	directory with write and search permissions. An empty or unset
#	TMPDIR falls back to /tmp, which must also be a directory with write
#	and search permissions. A non-empty but invalid TMPDIR is not
#	silently replaced by /tmp: the function fails closed. Paths
#	containing LF or CR are rejected so the result remains a single
#	line. The path is not canonicalized.
#
#	This function selects and validates a base directory only. It does
#	not create files or directories, does not install traps, and does
#	not clean up anything. There is a TOCTOU window between validation
#	and use, and a TMPDIR symlink to a directory is accepted. Secure
#	creation and cleanup remain the caller's responsibility; a future
#	system_tempfile/system_tempdir_create would need an explicit mktemp
#	dependency decision.
#
#	Returns 1 with a diagnostic on stderr and no stdout when no usable
#	directory exists or when TMPDIR is invalid. A write error while
#	printing the path also returns 1; because the path is written
#	directly, partial output is possible in that case.
#
#	Example of use:
#	tmpdir=$(system_tmpdir) || exit 1
#
	if [ -n "${TMPDIR:-}" ]; then
		_poshli_system_tmpdir_path=$TMPDIR
	else
		_poshli_system_tmpdir_path=/tmp
	fi

	case $_poshli_system_tmpdir_path in
	/*) ;;
	*)
		printf 'poshli: system_tmpdir: TMPDIR must be an absolute path\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
		;;
	esac

	#	A path with LF or CR would break the one-line result and could
	#	inject text into the caller's output. The CR value is precomputed
	#	at load time; see _POSHLI_SYSTEM_CR above.
	case $_poshli_system_tmpdir_path in
	*'
'*|*"$_POSHLI_SYSTEM_CR"*)
		printf 'poshli: system_tmpdir: TMPDIR contains a line break\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
		;;
	esac

	#	Write permission alone is not enough to create entries in a
	#	directory: search (execute) permission is also required.
	if [ ! -d "$_poshli_system_tmpdir_path" ] ||
		[ ! -w "$_poshli_system_tmpdir_path" ] ||
		[ ! -x "$_poshli_system_tmpdir_path" ]; then
		printf 'poshli: system_tmpdir: no usable temporary directory\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
	fi

	if ! printf '%s\n' "$_poshli_system_tmpdir_path"; then
		printf 'poshli: system_tmpdir: could not write result\n' >&2
		unset _poshli_system_tmpdir_path
		return 1
	fi

	unset _poshli_system_tmpdir_path
	return 0
}

fi
