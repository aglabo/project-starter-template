#!/usr/bin/env bash
# src: runners/__tests__/shellspec_runner_helper.sh
# @(#) : shared stubs and constants for the specs of run-shellspec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# The specs Include run-shellspec.sh and this file.
# The constants set here are read by the specs
# shellcheck disable=SC2034

# --- Constants --------------------------------------------------------------

# `uname -s` value for a Windows shell environment. Input that should take the WSL path
_WINDOWS_OS_NAME='MINGW64_NT-10.0-26200'

# `uname -s` value for a non-Windows shell environment. Input that should take the local path
_LOCAL_OS_NAME='Linux'

# Value for _setup_route_stubs() meaning wsl.exe can be invoked
_WSL_AVAILABLE='available'

# Value for _setup_route_stubs() meaning wsl.exe cannot be invoked
_WSL_MISSING='missing'

# Exit code returned by failing stubs. Neither 0 nor 1, so pass-through can be told apart
_ROUTE_STUB_EXIT_CODE=3

# Missing command detected before launching WSL (input and expected output of T-RUN-MSL-07 / T-RUN-CWR-03)
_MISSING_COMMAND='jq'

# --- Stubs ------------------------------------------------------------------

#
# @description Replaces the main() collaborators with shell functions that "only print
#              their own name and arguments as `[%s]`", so the path taken and the forwarded
#              arguments can be observed from the output alone. uname is replaced so the
#              host OS can be chosen, and to avoid depending on a real wsl.exe,
#              is_wsl_available() and find_missing_wsl_commands() are replaced too.
#              The latter reports "no missing commands" by default. SHELLSPEC_NO_WSL is also
#              unset so a value left in the caller environment does not sway the decision
# @arg $1 string `available` makes is_wsl_available() succeed; anything else makes it fail
# @arg $2 string OS name the uname stub prints (defaults to _LOCAL_OS_NAME)
# @return 0 always
# @sideeffect Defines the uname, run_local, exec_in_wsl, is_wsl_available and
#             find_missing_wsl_commands shell functions
# @sideeffect Removes variable SHELLSPEC_NO_WSL
#
_setup_route_stubs() {
  local __wsl_state="$1"
  _STUB_OS_NAME="${2:-$_LOCAL_OS_NAME}"
  unset SHELLSPEC_NO_WSL
  # shellcheck disable=SC2329 # called indirectly from main()
  uname() { printf '%s\n' "$_STUB_OS_NAME"; }
  # shellcheck disable=SC2329 # called indirectly from main()
  run_local() {
    printf '[run_local]'
    printf '[%s]' "$@"
  }
  # shellcheck disable=SC2329 # called indirectly from main()
  exec_in_wsl() {
    printf '[exec_in_wsl]'
    printf '[%s]' "$@"
  }
  if [[ $__wsl_state == "$_WSL_AVAILABLE" ]]; then
    # shellcheck disable=SC2329 # called indirectly from main() / check_wsl_ready()
    is_wsl_available() { return 0; }
  else
    # shellcheck disable=SC2329 # called indirectly from main() / check_wsl_ready()
    is_wsl_available() { return 1; }
  fi
  # shellcheck disable=SC2329 # called indirectly from check_wsl_ready()
  find_missing_wsl_commands() { :; }
}

#
# @description Replaces the main() collaborators with shell functions that fail with
#              _ROUTE_STUB_EXIT_CODE. Used to observe that the exit code is returned unmodified
# @arg $1 string `available` makes is_wsl_available() succeed; anything else makes it fail
# @arg $2 string OS name the uname stub prints
# @return 0 always
# @sideeffect Defines the same shell functions as _setup_route_stubs()
# @sideeffect Removes variable SHELLSPEC_NO_WSL
#
_setup_failing_route_stubs() {
  _setup_route_stubs "$1" "${2:-}"
  # shellcheck disable=SC2329 # called indirectly from main()
  run_local() { return "$_ROUTE_STUB_EXIT_CODE"; }
  # shellcheck disable=SC2329 # called indirectly from main()
  exec_in_wsl() { return "$_ROUTE_STUB_EXIT_CODE"; }
}

#
# @description Replaces find_missing_wsl_commands() among the main() collaborators
#              with a stub that prints the given lines as the missing commands.
#              Simulates required commands missing on the WSL side without a real WSL
# @arg $1 string `available` makes is_wsl_available() succeed; anything else makes it fail
# @arg $2 string OS name the uname stub prints
# @arg $3 string Missing command names, one per line (defaults to _MISSING_COMMAND)
# @return 0 always
# @sideeffect Defines the same shell functions as _setup_route_stubs()
# @sideeffect Removes variable SHELLSPEC_NO_WSL
#
_setup_missing_commands_stubs() {
  _setup_route_stubs "$1" "${2:-}"
  _STUB_MISSING_COMMANDS="${3:-$_MISSING_COMMAND}"
  # shellcheck disable=SC2329 # called indirectly from check_wsl_ready()
  find_missing_wsl_commands() { printf '%s\n' "$_STUB_MISSING_COMMANDS"; }
}

#
# @description Removes the shell functions replaced by _setup_route_stubs()
# @arg none
# @return 0 always
# @sideeffect Removes the uname, run_local, exec_in_wsl, is_wsl_available and
#             find_missing_wsl_commands shell functions
#
_teardown_route_stubs() {
  unset -f uname run_local exec_in_wsl is_wsl_available find_missing_wsl_commands
}
