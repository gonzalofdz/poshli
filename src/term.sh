# shellcheck shell=sh
#
#  POSHLI - POSIX Shell Library
#  Informational terminal support module (optional bundle)
#
#  SPDX-License-Identifier: LGPL-3.0-only
#  Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
#  This file is part of POSHLI. See LICENSE for the full license text.
#
#  PURPOSE
#  -------
#  Capture a small, portable set of facts about the terminal associated with
#  the current process:
#
#	- whether a file descriptor is a terminal (test -t);
#	- the value of the TERM environment variable;
#	- the name of the terminal associated with standard input (tty(1)).
#
#  This module is deliberately informational. It answers questions; it does
#  not format output, paint colours, move the cursor, animate spinners or
#  draw progress bars.
#
#  SCOPE (deliberately NOT here)
#  -----------------------------
#  - No ANSI/ECMA-48 output, colours, cursor movement or line clearing.
#  - No tput, stty, infocmp, terminfo or terminal-capability database.
#  - No traps, background processes, temporary files or eval.
#  - No changes to shell options, IFS, umask, PWD, TERM, COLUMNS, LINES,
#    file descriptors or terminal settings.
#  - No attempt to measure the real terminal width or height: POSIX has no
#    shell-level API for that. COLUMNS and LINES are preferences, not
#    measurements, and are not exposed by this module.
#
#  DEPENDENCIES
#  ------------
#  - POSIX shell builtins: test -t, case, parameter expansion, printf, unset.
#  - POSIX utility tty(1), used only by term_ttyname.
#  - POSIX environment variable TERM, read only by term_type.
#
#  RETURN CODES
#  ------------
#  - term_is_tty is a predicate: 0 true, 1 false. It never returns 2.
#  - term_type and term_ttyname are getters: 0 on success, 1 when the value
#    is unavailable, invalid or cannot be written. They have no mandatory
#    argument, so they do not use status 2. Extra arguments are ignored.
#  - A negative result (no terminal, TERM unset, value rejected) is silent:
#    it is not an error. A failed tty(1) or a write failure is diagnosed on
#    stderr and produces no stdout.
#
#  GLOBAL EFFECTS
#  --------------
#  The functions do not install traps, change shell options, modify IFS,
#  umask, PWD or the public environment variables, close or renumber file
#  descriptors, or change terminal settings. Internal temporaries are named
#  _poshli_term_<function>_<name> and are unset on every path.
#
#  PORTABILITY NOTES
#  -----------------
#  - test -t file_descriptor is specified by POSIX; it is used instead of
#    a shell-specific isatty extension.
#  - tty(1) is a POSIX utility. Its output format is implementation-defined,
#    so the returned name is treated as an opaque string.
#  - Command substitution replaces stdout with a pipe. This is why
#    term_ttyname queries stdin only; asking for the name of stdout or stderr
#    inside $(...) would inspect the pipe, not the caller's terminal.
#  - The module does not consult tput, stty, terminfo or TERM capabilities.
#    Different terminal databases therefore cannot change its behaviour.
#
#  LIMITS
#  ------
#  - A shell argument or variable cannot contain NUL, so NUL is not part of
#    the control-byte validation.
#  - The terminal name is opaque and may differ between Linux, BSD, macOS
#    and Cygwin.
#  - term_ttyname reports the terminal associated with stdin; it does not
#    report the terminal behind stdout or stderr.
#  - The real terminal size and colour capabilities are intentionally out of
#    scope.
#

if [ -z "${_POSHLI_TERM_LOADED+x}" ]; then
_POSHLI_TERM_LOADED=1

_poshli_term_has_control() {
#	Internal helper: returns 0 when the argument contains a C0 control
#	byte (0x01-0x1F) or DEL (0x7F), and 1 otherwise.
#
#	C0 controls include the dangerous output bytes LF, CR, TAB and ESC.
#	Rejecting them here keeps a value that a caller later prints from
#	injecting line breaks, escape sequences or other terminal state
#	changes. NUL cannot appear in a shell argument, so it is not part of
#	the class.
#
#	The control string is built with printf so the source file does not
#	contain raw control bytes in a pattern. The bracket expression is
#	deliberate: [$chars] matches any one character from the class, so a
#	single scan detects a control byte anywhere in the value. If printf
#	itself fails, the helper returns 0 (reject the value), which is the
#	fail-closed direction.
#
#	Returns: 0 when a control byte is present, 1 when the value is safe.
#
	_poshli_term_has_control_chars=$(printf '\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017\020\021\022\023\024\025\026\027\030\031\032\033\034\035\036\037\177') || {
		unset _poshli_term_has_control_chars
		return 0
	}
	case ${1-} in
	*[$_poshli_term_has_control_chars]*)
		unset _poshli_term_has_control_chars
		return 0
		;;
	esac
	unset _poshli_term_has_control_chars
	return 1
}

term_is_tty() {
#	Returns 0 if the file descriptor is associated with a terminal and
#	1 otherwise.
#
#	The descriptor argument is optional and defaults to 1 (stdout). Only a
#	single decimal digit 0-9 is accepted; an empty, non-numeric or
#	out-of-range argument returns 1. A closed descriptor also returns 1,
#	because test -t cannot confirm a terminal.
#
#	The predicate writes nothing to stdout or stderr. It uses the POSIX
#	test -t primary and never executes an external command, so it is safe
#	in command substitutions and in scripts that run without a terminal.
#
#	Arguments:
#	  $1  optional file descriptor number, 0-9; default 1
#
#	Returns:
#	  0  the descriptor is open and associated with a terminal
#	  1  it is not, or the argument is invalid
#
#	Example of use:
#	term_is_tty 0 && printf 'stdin is a terminal\n'
#	term_is_tty 2 || printf 'stderr is redirected\n'
#
	_poshli_term_is_tty_fd=${1-1}
	case $_poshli_term_is_tty_fd in
	[0-9]) ;;
	*)
		unset _poshli_term_is_tty_fd
		return 1
		;;
	esac
	if [ -t "$_poshli_term_is_tty_fd" ]; then
		unset _poshli_term_is_tty_fd
		return 0
	fi
	unset _poshli_term_is_tty_fd
	return 1
}

term_type() {
#	Prints the value of TERM followed by one newline and returns 0.
#
#	TERM is a POSIX environment variable whose format and values are
#	implementation-defined. The value is returned verbatim: this function
#	does not normalise, lowercase, validate against a terminal database or
#	interpret capabilities. In particular, it does not use tput, stty or
#	terminfo.
#
#	Returns 1 with no stdout when TERM is unset, empty, or contains a C0
#	control byte (including LF, CR, TAB and ESC) or DEL. Those values are
#	rejected because a caller that later prints the result could otherwise
#	inject line breaks or escape sequences.
#
#	A write failure returns 1 and writes a diagnostic to stderr. A negative
#	result (TERM absent or rejected) is silent.
#
#	Returns:
#	  0  TERM was printed
#	  1  TERM is unavailable, rejected or could not be written
#
#	Example of use:
#	term=$(term_type) || term=unknown
#	printf 'terminal type: %s\n' "$term"
#
	_poshli_term_type_value=${TERM-}
	if [ -z "$_poshli_term_type_value" ]; then
		unset _poshli_term_type_value
		return 1
	fi
	if _poshli_term_has_control "$_poshli_term_type_value"; then
		unset _poshli_term_type_value
		return 1
	fi
	if ! printf '%s\n' "$_poshli_term_type_value"; then
		unset _poshli_term_type_value
		printf 'poshli: term_type: could not write result\n' >&2
		return 1
	fi
	unset _poshli_term_type_value
	return 0
}

term_ttyname() {
#	Prints the terminal name associated with standard input followed by one
#	newline and returns 0.
#
#	The function first checks [ -t 0 ]. If stdin is not a terminal it
#	returns 1 silently, without invoking tty(1) and without capturing the
#	implementation's "not a tty" message. Otherwise it runs the POSIX
#	tty(1) utility, captures its output, validates it and only then prints
#	it.
#
#	The returned name is opaque: its format depends on the implementation
#	(for example /dev/pts/0 on Linux, /dev/ttysNNN on macOS, or a Cygwin
#	device path). No path prefix, separator or length is promised.
#
#	Returns 1 with no stdout when stdin is not a terminal. If stdin is a
#	terminal but tty(1) fails, returns an empty or multi-line result, or
#	returns a name containing a C0 control byte or DEL, the function
#	returns 1, writes a diagnostic to stderr and writes nothing to stdout.
#
#	Only stdin is queried. Capturing the name of stdout or stderr inside
#	$(...) is not portable because command substitution replaces stdout
#	with a pipe; that pipe is what the child would inspect. Callers that
#	need to know whether stdout is a terminal should use term_is_tty 1.
#
#	Returns:
#	  0  the terminal name was printed
#	  1  stdin is not a terminal, tty(1) failed, the name was invalid or
#	     the result could not be written
#
#	Example of use:
#	name=$(term_ttyname) || name=not-a-terminal
#	printf 'terminal: %s\n' "$name"
#
	if [ ! -t 0 ]; then
		return 1
	fi
	_poshli_term_ttyname_name=$(tty 2>/dev/null) || {
		unset _poshli_term_ttyname_name
		printf 'poshli: term_ttyname: could not query the terminal name\n' >&2
		return 1
	}
	if [ -z "$_poshli_term_ttyname_name" ]; then
		unset _poshli_term_ttyname_name
		printf 'poshli: term_ttyname: tty returned an empty name\n' >&2
		return 1
	fi
	if _poshli_term_has_control "$_poshli_term_ttyname_name"; then
		unset _poshli_term_ttyname_name
		printf 'poshli: term_ttyname: tty returned a name with control characters\n' >&2
		return 1
	fi
	if ! printf '%s\n' "$_poshli_term_ttyname_name"; then
		unset _poshli_term_ttyname_name
		printf 'poshli: term_ttyname: could not write result\n' >&2
		return 1
	fi
	unset _poshli_term_ttyname_name
	return 0
}

fi
