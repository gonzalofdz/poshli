#!/bin/sh
#
# POSHLI optional terminal module
#
# SPDX-License-Identifier: LGPL-3.0-only
# Copyright (C) 2017-2018, 2026 Luis Gonzalo Fernández-Díez <humanogonzalo@gmail.com>
# This file is part of POSHLI. See LICENSE for the full license text.
#
# This optional bundle is not part of poshli.sh. Load it explicitly.
#

if [ -z "${_POSHLI_TERM_LOADED+x}" ]; then
_POSHLI_TERM_LOADED=1

_poshli_term_has_control() {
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
