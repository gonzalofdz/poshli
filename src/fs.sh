# shellcheck shell=sh
#
#  POSHLI - POSIX Shell Library
#  File system checks module
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#

if [ -z "${_POSHLI_FS_LOADED+x}" ]; then
_POSHLI_FS_LOADED=1

fs_is_file() {
#	Returns 0 if the path exists and is a regular file.
#	Returns 1 otherwise, including when no argument is passed.
#
#	Example of use:
#	fs_is_file "$HOME/.profile" && echo "File exists" || echo "File does not exist"
#
	[ $# -ge 1 ] || return 1
	[ -f "$1" ]
}

fs_is_dir() {
#	Returns 0 if the path exists and is a directory.
#	Returns 1 otherwise, including when no argument is passed.
#
#	Example of use:
#	fs_is_dir "$HOME" && echo "Directory exists" || echo "Directory does not exist"
#
	[ $# -ge 1 ] || return 1
	[ -d "$1" ]
}

fs_is_readable() {
#	Returns 0 if the path exists and is readable.
#	Returns 1 otherwise, including when no argument is passed.
#
#	Example of use:
#	fs_is_readable "$HOME/.profile" && echo "File is readable" || echo "File is not readable"
#
	[ $# -ge 1 ] || return 1
	[ -r "$1" ]
}

fs_is_writable() {
#	Returns 0 if the path exists and is writable.
#	Returns 1 otherwise, including when no argument is passed.
#
#	Example of use:
#	fs_is_writable "/tmp" && echo "Directory is writable" || echo "Directory is not writable"
#
	[ $# -ge 1 ] || return 1
	[ -w "$1" ]
}

fs_is_exec() {
#	Returns 0 if the path exists and is executable.
#	Returns 1 otherwise, including when no argument is passed.
#
#	Example of use:
#	fs_is_exec "/bin/sh" && echo "File is executable" || echo "File is not executable"
#
	[ $# -ge 1 ] || return 1
	[ -x "$1" ]
}

fs_is_empty_file() {
#	Returns 0 if the path is an existing regular file of size 0.
#	Returns 1 otherwise, including when no argument is passed.
#
#	Example of use:
#	fs_is_empty_file "/tmp/empty" && echo "File is empty" || echo "File is not empty or does not exist"
#
	[ $# -ge 1 ] || return 1
	[ -f "$1" ] && [ ! -s "$1" ]
}

fs_is_plain_text() {
#	Returns 0 if the path is a regular readable file whose first 4096
#	bytes are plain text: a valid UTF-8 sequence with no NUL bytes and
#	no control characters other than TAB (0x09), LF (0x0A) and CR
#	(0x0D). DEL (0x7F) and the C1 controls (U+0080-U+009F) are rejected
#	as control characters too: the only control characters accepted are
#	TAB, LF and CR. An empty file is plain text.
#
#	Only the first 4096 bytes are inspected. Binary content appearing
#	after that limit can go unnoticed, and a UTF-8 character cut by the
#	limit is assumed to continue beyond it. This is a deterministic byte
#	heuristic built on the POSIX utilities od and awk: the result is
#	independent of the locale and never uses file(1) or any optional
#	tool. UTF-8 is validated explicitly over bytes (overlong forms,
#	surrogates and code points above U+10FFFF are rejected).
#
#	Returns 1 if the inspected content is not plain text (invalid UTF-8,
#	NUL byte, forbidden control character), silently, and also when the
#	file cannot be evaluated (missing, unreadable, not a regular file,
#	read error or validation error). Tool failures print a diagnostic on
#	stderr and never produce stdout. Returns 2 if no argument is passed.
#
#	Example of use:
#	fs_is_plain_text "$HOME/.profile" && echo "Plain text file" || echo "Not a plain text file"
#
	[ $# -ge 1 ] || return 2
	#	Regular and readable; -f also keeps od away from FIFOs and
	#	devices, where it could block forever.
	[ -f "$1" ] && [ -r "$1" ] || return 1

	#	od would parse a leading '-' operand as an option.
	case $1 in -*) set -- "./$1" ;; esac

	#	od reports the first 4096 bytes as decimal byte numbers, so
	#	the validator below only ever sees ASCII digits and spaces.
	#	Capture and check od's status first: a failed read must return
	#	1, never look like empty text.
	_poshli_fs_is_plain_text_raw=$(LC_ALL=C od -A n -v -t u1 -N 4096 "$1" 2>/dev/null)
	_poshli_fs_is_plain_text_status=$?
	if [ "$_poshli_fs_is_plain_text_status" -ne 0 ]; then
		printf 'poshli: fs_is_plain_text: could not read file\n' >&2
		unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status
		return 1
	fi

	#	A successful od on a non-empty file must produce at least one
	#	byte number; otherwise fail closed instead of treating the
	#	empty capture as plain text.
	if [ -s "$1" ] && [ -z "$_poshli_fs_is_plain_text_raw" ]; then
		printf 'poshli: fs_is_plain_text: could not read file\n' >&2
		unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status
		return 1
	fi

	#	awk consumes all of its input (no early exit) so the writing
	#	builtin never hits a closed pipe; the input is bounded anyway.
	#	It prints exactly VALID or INVALID and exits 0 only after a
	#	complete evaluation. Capture it so no output can leak.
	_poshli_fs_is_plain_text_result=$(printf '%s\n' "$_poshli_fs_is_plain_text_raw" | LC_ALL=C awk '
		BEGIN {
			ok = 1
			need = 0
			n = 0
			nlo = 128
			nhi = 191
		}
		{
			for (i = 1; i <= NF; i++) {
				if (!ok) continue
				b = $i + 0
				n++
				if (need > 0) {
					# continuation byte; nlo/nhi reject
					# overlongs, surrogates and > U+10FFFF
					if (b < nlo || b > nhi) { ok = 0; continue }
					cp = cp * 64 + (b - 128)
					need--
					if (need == 0) {
						# C1 controls (U+0080-U+009F)
						if (cp >= 128 && cp <= 159) ok = 0
					} else { nlo = 128; nhi = 191 }
					continue
				}
				if (b < 128) {
					# ASCII: TAB, LF, CR and printable only
					if (b == 9 || b == 10 || b == 13 || (b >= 32 && b <= 126)) continue
					ok = 0
					continue
				}
				if (b < 194) { ok = 0; continue }
				if (b < 224) { cp = b - 192; need = 1; nlo = 128; nhi = 191; continue }
				if (b == 224) { cp = 0; need = 2; nlo = 160; nhi = 191; continue }
				if (b < 237) { cp = b - 224; need = 2; nlo = 128; nhi = 191; continue }
				if (b == 237) { cp = 13; need = 2; nlo = 128; nhi = 159; continue }
				if (b < 240) { cp = b - 224; need = 2; nlo = 128; nhi = 191; continue }
				if (b == 240) { cp = 0; need = 3; nlo = 144; nhi = 191; continue }
				if (b < 244) { cp = b - 240; need = 3; nlo = 128; nhi = 191; continue }
				if (b == 244) { cp = 4; need = 3; nlo = 128; nhi = 143; continue }
				ok = 0
			}
		}
		END {
			# an incomplete sequence at the 4096-byte window
			# edge is tolerated: it may continue beyond it
			if (ok && (need == 0 || n == 4096)) print "VALID"
			else print "INVALID"
			exit 0
		}
	' 2>/dev/null)
	_poshli_fs_is_plain_text_status=$?

	if [ "$_poshli_fs_is_plain_text_status" -ne 0 ]; then
		printf 'poshli: fs_is_plain_text: could not validate content\n' >&2
		unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
		return 1
	fi

	case $_poshli_fs_is_plain_text_result in
		VALID)
			unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
			return 0
			;;
		INVALID)
			unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
			return 1
			;;
		*)
			printf 'poshli: fs_is_plain_text: could not validate content\n' >&2
			unset _poshli_fs_is_plain_text_raw _poshli_fs_is_plain_text_status _poshli_fs_is_plain_text_result
			return 1
			;;
	esac
}

fs_is_world_writable() {
#	Returns 0 if the object named by "$1" has the "others write" mode
#	bit set. Unlike fs_is_writable, this is a mode-bit check, not an
#	effective-access check: a file the current user can write is not
#	world-writable, and a file the current user cannot write can still
#	have the bit set.
#
#	The path must be a regular file or a directory (symlinks are
#	followed). A missing path, a dangling symlink or another file type
#	returns 1 silently. If the object exists but its mode cannot be read
#	or interpreted, returns 1 with a diagnostic on stderr.
#
#	This is an operational function, like fs_is_plain_text, because it
#	needs an external tool (ls) and can fail to evaluate. It only reads
#	the first field (the mode) of one line; it never reads the file
#	contents. It checks mode bits only: ACLs, read-only mounts, immutable
#	attributes and the TOCTOU window are not detected. The sticky bit is
#	not interpreted (/tmp is 1777 and returns 0).
#
#	Returns:
#		0 if the others-write bit is set
#		1 if it is not set (silently) or the mode cannot be evaluated
#		  (diagnostic on stderr, no stdout)
#		2 if no argument is passed
#
#	Example of use:
#	fs_is_world_writable "$state_file" && reject_insecure_state
#
	[ $# -ge 1 ] || return 2
	#	Prefix a leading '-' before the file tests and ls; both would
	#	otherwise parse the operand as an option.
	case $1 in -*) set -- "./$1" ;; esac
	[ -f "$1" ] || [ -d "$1" ] || return 1

	_poshli_fs_is_world_writable_out=$(LC_ALL=C command ls -ldL "$1" 2>/dev/null)
	_poshli_fs_is_world_writable_status=$?
	if [ "$_poshli_fs_is_world_writable_status" -ne 0 ]; then
		printf 'poshli: fs_is_world_writable: could not read file mode\n' >&2
		unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status
		return 1
	fi

	#	The first 10 characters are the mode string. Extracting them with
	#	pattern removal avoids depending on the separator or on the file
	#	name (which may contain spaces or newlines).
	_poshli_fs_is_world_writable_mode=${_poshli_fs_is_world_writable_out%"${_poshli_fs_is_world_writable_out#??????????}"}
	case $_poshli_fs_is_world_writable_mode in
		[-dlbcps][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT])
			;;
		*)
			printf 'poshli: fs_is_world_writable: could not read file mode\n' >&2
			unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status \
				_poshli_fs_is_world_writable_mode
			return 1
			;;
	esac

	case $_poshli_fs_is_world_writable_mode in
		????????w*)
			unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status \
				_poshli_fs_is_world_writable_mode
			return 0
			;;
	esac

	unset _poshli_fs_is_world_writable_out _poshli_fs_is_world_writable_status \
		_poshli_fs_is_world_writable_mode
	return 1
}

fs_is_owned_by_current_user() {
#	Returns 0 if "$1" is a regular file or a directory (symlinks are
#	followed) whose owner is the current effective user. Returns 1
#	silently if it is owned by another user, and 1 with a diagnostic if
#	the owner or the effective UID cannot be read. Returns 2 without an
#	argument.
#
#	The owner is read from the numeric owner field of ls -nldL, and the
#	effective UID from id -u. Both are POSIX utilities; test -O is not
#	used because it is not available in the target shells.
#
#	This is an operational function, like fs_is_plain_text and
#	fs_is_world_writable: a failure to read the owner must not look like
#	a silent "not owned". Only ownership is checked: ACLs, mount options
#	and the TOCTOU window are out of scope. The path must be a regular
#	file or a directory; other types return 1 silently.
#
#	Example of use:
#	fs_is_owned_by_current_user "$state_file" || reject_untrusted_state
#
	[ $# -ge 1 ] || return 2
	#	Prefix a leading '-' before the file tests and ls; both would
	#	otherwise parse the operand as an option.
	case $1 in -*) set -- "./$1" ;; esac
	[ -f "$1" ] || [ -d "$1" ] || return 1

	_poshli_fs_is_owned_by_current_user_uid=$(command id -u 2>/dev/null)
	_poshli_fs_is_owned_by_current_user_status=$?
	if [ "$_poshli_fs_is_owned_by_current_user_status" -ne 0 ]; then
		printf 'poshli: fs_is_owned_by_current_user: could not read user id\n' >&2
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status
		return 1
	fi
	case $_poshli_fs_is_owned_by_current_user_uid in
		"" | *[!0123456789]*)
			printf 'poshli: fs_is_owned_by_current_user: could not read user id\n' >&2
			unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status
			return 1
			;;
	esac

	_poshli_fs_is_owned_by_current_user_line=$(LC_ALL=C command ls -nldL "$1" 2>/dev/null)
	_poshli_fs_is_owned_by_current_user_status=$?
	if [ "$_poshli_fs_is_owned_by_current_user_status" -ne 0 ]; then
		printf 'poshli: fs_is_owned_by_current_user: could not read file owner\n' >&2
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
			_poshli_fs_is_owned_by_current_user_line
		return 1
	fi
	#	The ls -n line is: mode, links, owner UID, group GID, ...
	#	awk takes the third field of the first line; the pathname may
	#	contain blanks or newlines and is never parsed. Using awk avoids
	#	an unquoted set -- in the bundled source (comments, including
	#	ShellCheck directives, are stripped from the generated bundle).
	_poshli_fs_is_owned_by_current_user_owner=$(
		printf '%s\n' "$_poshli_fs_is_owned_by_current_user_line" |
			LC_ALL=C awk 'NR == 1 { print $3 }' 2>/dev/null
	)
	_poshli_fs_is_owned_by_current_user_status=$?
	if [ "$_poshli_fs_is_owned_by_current_user_status" -ne 0 ]; then
		printf 'poshli: fs_is_owned_by_current_user: could not read file owner\n' >&2
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
			_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
		return 1
	fi
	case $_poshli_fs_is_owned_by_current_user_owner in
		"" | *[!0123456789]*)
			printf 'poshli: fs_is_owned_by_current_user: could not read file owner\n' >&2
			unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
				_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
			return 1
			;;
	esac
	if [ "$_poshli_fs_is_owned_by_current_user_owner" = \
		"$_poshli_fs_is_owned_by_current_user_uid" ]; then
		unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
			_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
		return 0
	fi
	unset _poshli_fs_is_owned_by_current_user_uid _poshli_fs_is_owned_by_current_user_status \
		_poshli_fs_is_owned_by_current_user_line _poshli_fs_is_owned_by_current_user_owner
	return 1
}

fs_mode_allows() {
#	Returns 0 if the regular file or directory "$1" (symlinks are
#	followed) grants permission "$3" to class "$2" in its mode bits.
#	Classes: user, group, other. Permissions: r, w, x. For x, the
#	executable/search bit is set by x, s or t; S and T do not count.
#
#	Returns 1 silently if the permission is not granted or the path is
#	missing or not a regular file/directory, 1 with a diagnostic if ls
#	fails or the output is not a valid mode, and 2 if fewer than three
#	arguments are passed.
#
#	Only mode bits are checked: ACLs, mount options and the TOCTOU
#	window are out of scope. fs_is_world_writable is the special case
#	"other w"; this function generalizes it without changing it.
#
#	Example of use:
#	fs_mode_allows "$config" other w && reject_insecure_config
#
	[ $# -ge 3 ] || return 2
	case $2 in
		user|group|other) ;;
		*)
			printf 'poshli: fs_mode_allows: invalid class\n' >&2
			return 1
			;;
	esac
	case $3 in
		r|w|x) ;;
		*)
			printf 'poshli: fs_mode_allows: invalid permission\n' >&2
			return 1
			;;
	esac
	#	Prefix a leading '-' before the file tests and ls; both would
	#	otherwise parse the operand as an option.
	case $1 in -*) set -- "./$1" "$2" "$3" ;; esac
	[ -f "$1" ] || [ -d "$1" ] || return 1

	_poshli_fs_mode_allows_line=$(LC_ALL=C command ls -ldL "$1" 2>/dev/null)
	_poshli_fs_mode_allows_status=$?
	if [ "$_poshli_fs_mode_allows_status" -ne 0 ]; then
		printf 'poshli: fs_mode_allows: could not read file mode\n' >&2
		unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status
		return 1
	fi
	_poshli_fs_mode_allows_mode=${_poshli_fs_mode_allows_line%"${_poshli_fs_mode_allows_line#??????????}"}
	case $_poshli_fs_mode_allows_mode in
		[-dlbcps][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT][-rwxsStT])
			;;
		*)
			printf 'poshli: fs_mode_allows: could not read file mode\n' >&2
			unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status \
				_poshli_fs_mode_allows_mode
			return 1
			;;
	esac

	#	Positions: 1 type, 2-4 user rwx, 5-7 group rwx, 8-10 other rwx.
	#	One combined case keeps the subject and patterns static, so the
	#	generated bundle does not need a ShellCheck directive.
	case $2:$3:$_poshli_fs_mode_allows_mode in
		user:r:?r*|user:w:??w*|user:x:???[xst]*|\
		group:r:????r*|group:w:?????w*|group:x:??????[xst]*|\
		other:r:???????r*|other:w:????????w*|other:x:?????????[xst]*)
			unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status \
				_poshli_fs_mode_allows_mode
			return 0
			;;
	esac
	unset _poshli_fs_mode_allows_line _poshli_fs_mode_allows_status \
		_poshli_fs_mode_allows_mode
	return 1
}
fi
