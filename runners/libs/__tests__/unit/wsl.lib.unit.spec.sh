#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/wsl.lib.unit.spec.sh
# @(#) : BDD unit tests for wsl.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/wsl.lib.sh"

# --- internal helpers ---
# `uname -s` values that is_windows_host() must treat as a Windows host (input table for T-LIB-IWH-01)
%const _IWH_WINDOWS_OS_NAMES: MINGW64_NT-10.0-26200 MSYS_NT-10.0-26200 CYGWIN_NT-10.0

# `uname -s` values that is_windows_host() must not treat as a Windows host (input table for T-LIB-IWH-02)
%const _IWH_OTHER_OS_NAMES: Linux Darwin

# The lib under test. Kept as an absolute path because the PATH-swapped probe loads it
_WSL_LIB="${SHELLSPEC_PROJECT_ROOT}/runners/libs/wsl.lib.sh"

# Windows-side current directory passed to exec_in_wsl() (the `wsl.exe --cd` argument)
_EIW_WIN_CWD='C:\ws\deckrd'

# Script passed to exec_in_wsl() to run on the WSL side (relative to cwd)
_EIW_SCRIPT='runners/exec/shellspec-exec.sh'

# Exit code returned by the failing stub. Neither 0 nor 1, so pass-through is distinguishable
_EIW_STUB_EXIT_CODE=3

# Commands checked by find_missing_wsl_commands() that are callable inside the fake WSL
# (input for T-LIB-FMW-01/02. Names not listed here are treated as "missing commands")
_FMW_PRESENT_COMMANDS=('bash' 'git' 'rg')

# Argument list mixing in exactly 1 command absent from the fake WSL (input for T-LIB-FMW-03)
_FMW_ONE_MISSING_COMMANDS=('bash' 'jq' 'git')

# The entries of _FMW_ONE_MISSING_COMMANDS not callable inside the fake WSL (expected output for T-LIB-FMW-03)
_FMW_ONE_MISSING_EXPECTED='jq'

# Argument list mixing in 2 commands absent from the fake WSL (input for T-LIB-FMW-04)
_FMW_TWO_MISSING_COMMANDS=('jq' 'bash' 'fzf')

# The entries of _FMW_TWO_MISSING_COMMANDS not callable inside the fake WSL, in argument order (expected output for T-LIB-FMW-04)
_FMW_TWO_MISSING_EXPECTED=('jq' 'fzf')

# Number of wsl.exe launches. Must stay at this count no matter how many commands are checked (expected value for T-LIB-FMW-02)
_FMW_EXPECTED_WSL_CALLS=1

# @description Build a stub environment for swapping PATH. To avoid depending on the real wsl.exe,
#              prepare one directory with wsl.exe and one without, and place a probe script
#              that calls is_wsl_available() with the given PATH.
#              Passing PATH via env(1) makes env itself look up bash in the new PATH and
#              fail, so the PATH swap happens inside the probe
# @noargs
# @exitcode 0 when the stub tree is ready
# @set _STUB_DIR, _WSL_BIN_DIR, _EMPTY_BIN_DIR and _WSL_PROBE
#   Side effect: Creates those directories, the wsl.exe stub and the probe script on disk
setup_wsl_path_probe() {
  make_temp_dir _STUB_DIR || return 1
  _WSL_BIN_DIR="${_STUB_DIR}/with-wsl"
  _EMPTY_BIN_DIR="${_STUB_DIR}/without-wsl"
  mkdir -p "$_WSL_BIN_DIR" "$_EMPTY_BIN_DIR"

  # shellcheck disable=SC2016 # stub body, expanded when the stub runs
  write_bash_stub "${_WSL_BIN_DIR}/wsl.exe" 'printf "[%s]" "$@"'

  _WSL_PROBE="${_STUB_DIR}/is-wsl-available-probe.sh"
  # shellcheck disable=SC2016 # Script body written to the probe. Must not be expanded here
  write_bash_stub "$_WSL_PROBE" \
    'PATH="$1"' \
    "$(printf '. %q' "$_WSL_LIB")" \
    'is_wsl_available'
}

# @description Remove the stub environment created by setup_wsl_path_probe()
# @noargs
# @exitcode 0 always
#   Side effect: Deletes _STUB_DIR and removes the stub variables
teardown_wsl_path_probe() {
  remove_temp_dir _STUB_DIR
  unset _WSL_BIN_DIR _EMPTY_BIN_DIR _WSL_PROBE
}

# @description Replace wsl.exe with a shell function that only prints its arguments as [%s].
#              Used to observe the argument list built by exec_in_wsl() as-is
# @noargs
# @exitcode 0 always
#   Side effect: Defines the wsl.exe shell function
setup_wsl_exe_stub() {
  # shellcheck disable=SC2329 # Called indirectly from exec_in_wsl()
  wsl.exe() { printf '[%s]' "$@"; }
}

# @description Replace wsl.exe with a shell function that fails with _EIW_STUB_EXIT_CODE
# @noargs
# @exitcode 0 always
#   Side effect: Defines the wsl.exe shell function
setup_failing_wsl_exe_stub() {
  # shellcheck disable=SC2329 # Called indirectly from exec_in_wsl()
  wsl.exe() { return "$_EIW_STUB_EXIT_CODE"; }
}

# @description Remove the wsl.exe stub function
# @noargs
# @exitcode 0 always
#   Side effect: Removes the wsl.exe shell function
teardown_wsl_exe_stub() {
  unset -f wsl.exe
}

# @description Replace wsl.exe with a shell function that acts as a fake WSL.
#              It extracts `-c <probe>` from the arguments and runs the probe with bash, using a PATH
#              set to a bin directory containing only _FMW_PRESENT_COMMANDS.
#              Depends on neither the real WSL nor the real PATH.
#              bash cannot be found from the swapped PATH, so bash is launched by absolute path.
#              Each launch appends 1 line to _FMW_CALL_LOG so the launch count can be counted later
# @noargs
# @exitcode 0 when the fake WSL is ready
# @set _FMW_STUB_DIR, _FMW_WSL_BIN, _FMW_CALL_LOG and _FMW_BASH
#   Side effect: Creates the fake bin tree and defines the wsl.exe shell function
setup_fake_wsl() {
  make_temp_dir _FMW_STUB_DIR || return 1
  _FMW_WSL_BIN="${_FMW_STUB_DIR}/bin"
  _FMW_CALL_LOG="${_FMW_STUB_DIR}/wsl-calls.log"
  _FMW_BASH="$(command -v bash)"
  mkdir -p "$_FMW_WSL_BIN"
  : > "$_FMW_CALL_LOG"

  local __command
  for __command in "${_FMW_PRESENT_COMMANDS[@]}"; do
    write_bash_stub "${_FMW_WSL_BIN}/${__command}"
  done

  # shellcheck disable=SC2329 # Called indirectly from find_missing_wsl_commands()
  wsl.exe() {
    printf 'wsl.exe\n' >> "$_FMW_CALL_LOG"
    local __probe=''
    while (($# > 0)); do
      if [[ $1 == '-c' ]]; then
        __probe="$2"
        shift 2
        break
      fi
      shift
    done
    # Drop the word that becomes $0 in `bash -c <script> <$0> <args>...`, keeping only the commands to check
    if (($# > 0)); then
      shift
    fi
    PATH="$_FMW_WSL_BIN" "$_FMW_BASH" -c "$__probe" 'wsl-probe' "$@"
  }
}

# @description Clean up the fake WSL created by setup_fake_wsl()
# @noargs
# @exitcode 0 always
#   Side effect: Deletes _FMW_STUB_DIR, removes wsl.exe and removes the stub variables
teardown_fake_wsl() {
  remove_temp_dir _FMW_STUB_DIR
  unset -f wsl.exe
  unset _FMW_WSL_BIN _FMW_CALL_LOG _FMW_BASH
}

# @description Return the number of fake WSL launches recorded by setup_fake_wsl()
# @noargs
# @exitcode 0 when at least one launch was recorded
# @stdout The number of wsl.exe launches recorded so far
fake_wsl_call_count() {
  grep -c . "$_FMW_CALL_LOG"
}

# @description Unset the inherited variables and define the printing wsl.exe stub.
# @noargs
# @set SKIP_INTEGRATION_TESTS number 1
setup_wsl_stub() {
  unset INTEGRATION_TEST SHELLSPEC_KEEP_DIR
  SKIP_INTEGRATION_TESTS=1
  setup_wsl_exe_stub
}

# --- test body ---
# @description Pure function that decides whether this is a Windows shell environment from `uname -s` alone.
# It does not call uname itself, so OS names can be fed in from a table
Describe "T-LIB-IWH: is_windows_host()"
  Describe "Given: an OS name of uname -s"
    Describe "When: is_windows_host is called with a Windows OS name"
      Describe "Then: [T-01-01] - succeeds"
        # uname -s on Git Bash / MSYS2 / Cygwin indicates a Windows host
        # shellcheck disable=SC2086 # Split the %const table into one word per case
        Parameters:value $_IWH_WINDOWS_OS_NAMES
        It "[Normal] T-LIB-IWH-01: treats OS name $1 as a Windows host"
          When call is_windows_host "$1"
          The status should be success
        End
      End
    End

    Describe "When: is_windows_host is called with another OS name"
      Describe "Then: [T-01-02] - fails"
        # Non-Windows OS names must not pass the check
        # shellcheck disable=SC2086 # Split the %const table into one word per case
        Parameters:value $_IWH_OTHER_OS_NAMES
        It "[Error] T-LIB-IWH-02: does not treat OS name $1 as a Windows host"
          When call is_windows_host "$1"
          The status should be failure
        End
      End
    End

    Describe "When: is_windows_host is called with an empty name"
      Describe "Then: [T-01-03] - fails"
        # Callers that failed to get uname may pass an empty string
        It '[Edge] T-LIB-IWH-03: does not treat an empty OS name as a Windows host'
          When call is_windows_host ''
          The status should be failure
        End
      End
    End
  End
End

# @description Decides whether wsl.exe can be called from this shell.
# To avoid depending on the real WSL, verify via a probe with a swapped PATH
Describe "T-LIB-IWA: is_wsl_available()"
  Describe "Given: a probe with a swapped PATH"
    BeforeEach 'setup_wsl_path_probe'
    AfterEach 'teardown_wsl_path_probe'

    Describe "When: is_wsl_available runs with wsl.exe on PATH"
      Describe "Then: [T-01-01] - succeeds"
        It '[Normal] T-LIB-IWA-01: returns success when wsl.exe is on PATH'
          When run bash "$_WSL_PROBE" "$_WSL_BIN_DIR"
          The status should be success
        End
      End
    End

    Describe "When: is_wsl_available runs without wsl.exe on PATH"
      Describe "Then: [T-01-02] - fails"
        It '[Error] T-LIB-IWA-02: returns failure when wsl.exe is not on PATH'
          When run bash "$_WSL_PROBE" "$_EMPTY_BIN_DIR"
          The status should be failure
        End
      End
    End
  End
End

# @description Runs a script on WSL. Variables holding Windows-side paths are not passed through;
# only the test mode variables are passed via env(1): SKIP_INTEGRATION_TESTS always,
# INTEGRATION_TEST when set and non-empty
Describe "T-LIB-EIW: exec_in_wsl()"
  BeforeEach 'setup_wsl_stub'
  AfterEach 'teardown_wsl_exe_stub'

  Describe "Given: a host where wsl.exe receives the delegated command"
    Describe "When: exec_in_wsl is called"
      Describe "Then: [T-01-01] - builds the wsl.exe arguments in order"
        It '[Normal] T-LIB-EIW-01: calls wsl.exe with --cd / -e env / bash / script / extra args in order'
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SKIP_INTEGRATION_TESTS=0
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT" 'foo.spec.sh' '--repair'
          The output should equal "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=0][bash][${_EIW_SCRIPT}][foo.spec.sh][--repair]"
          The status should be success
        End

        It '[Normal] T-LIB-EIW-04: passes INTEGRATION_TEST after SKIP_INTEGRATION_TESTS, before bash'
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SKIP_INTEGRATION_TESTS=1
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          INTEGRATION_TEST=1
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT" 'unit'
          The output should equal "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][INTEGRATION_TEST=1][bash][${_EIW_SCRIPT}][unit]"
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - passes the test mode variables safely"
        It '[Edge] T-LIB-EIW-03: passes 1 when SKIP_INTEGRATION_TESTS is unset'
          unset SKIP_INTEGRATION_TESTS
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The output should equal "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][bash][${_EIW_SCRIPT}]"
          The status should be success
        End

        It '[Edge] T-LIB-EIW-05: passes an INTEGRATION_TEST holding a space and a semicolon as one argument'
          unset SKIP_INTEGRATION_TESTS
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          INTEGRATION_TEST='a b;c'
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The output should equal "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][INTEGRATION_TEST=a b;c][bash][${_EIW_SCRIPT}]"
          The status should be success
        End
      End
    End

    Describe "When: SHELLSPEC_KEEP_DIR is set"
      Describe "Then: [T-01-04] - forwards the variable into WSL"
        It "[Normal] T-LIB-EIW-06: passes SHELLSPEC_KEEP_DIR as one env element before bash"
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SHELLSPEC_KEEP_DIR=1
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT" unit
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][SHELLSPEC_KEEP_DIR=1][bash][${_EIW_SCRIPT}][unit]"
        End
      End
    End

    Describe "When: SHELLSPEC_KEEP_DIR is at a value boundary"
      Describe "Then: [T-01-05] - passes a value verbatim and omits an empty one"
        It "[Edge] T-LIB-EIW-07: passes a value holding a space and a semicolon as one element"
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SHELLSPEC_KEEP_DIR='a b;c'
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][SHELLSPEC_KEEP_DIR=a b;c][bash][${_EIW_SCRIPT}]"
        End

        It "[Edge] T-LIB-EIW-08: adds no element when SHELLSPEC_KEEP_DIR is unset"
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][bash][${_EIW_SCRIPT}]"
        End

        It "[Edge] T-LIB-EIW-09: adds no element when SHELLSPEC_KEEP_DIR is empty"
          # shellcheck disable=SC2034 # Read by exec_in_wsl()
          SHELLSPEC_KEEP_DIR=''
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should be success
          The output should eq "[--cd][${_EIW_WIN_CWD}][-e][env][SKIP_INTEGRATION_TESTS=1][bash][${_EIW_SCRIPT}]"
        End
      End
    End
  End

  Describe "Given: a wsl.exe that fails"
    BeforeEach 'setup_failing_wsl_exe_stub'

    Describe "When: exec_in_wsl is called"
      Describe "Then: [T-01-03] - returns its exit code"
        It '[Error] T-LIB-EIW-02: returns the wsl.exe exit code as-is'
          When call exec_in_wsl "$_EIW_WIN_CWD" "$_EIW_SCRIPT"
          The status should equal "$_EIW_STUB_EXIT_CODE"
        End
      End
    End
  End
End

# @description Finds commands that cannot be called on the WSL side. wsl.exe is expensive to launch,
# so it is launched only once regardless of how many commands are checked.
# To avoid depending on the real WSL, verify via a wsl.exe stub that acts as a fake WSL
Describe "T-LIB-FMW: find_missing_wsl_commands()"
  Describe "Given: a fake WSL"
    BeforeEach 'setup_fake_wsl'
    AfterEach 'teardown_fake_wsl'

    Describe "When: find_missing_wsl_commands is called with commands that all exist"
      Describe "Then: [T-01-01] - prints nothing and launches wsl.exe once"
        # If the WSL side has everything, there is nothing to tell the caller
        It '[Normal] T-LIB-FMW-01: outputs nothing when all are callable inside WSL'
          When call find_missing_wsl_commands "${_FMW_PRESENT_COMMANDS[@]}"
          The output should be blank
          The status should be success
        End

        It '[Normal] T-LIB-FMW-02: launches wsl.exe only once even when checking multiple commands'
          When call find_missing_wsl_commands "${_FMW_PRESENT_COMMANDS[@]}"
          The value "$(fake_wsl_call_count)" should equal "$_FMW_EXPECTED_WSL_CALLS"
          The status should be success
        End
      End
    End

    Describe "When: find_missing_wsl_commands is called with missing commands"
      Describe "Then: [T-01-02] - prints only the missing ones in argument order"
        # Return only the ones that cannot be called. Must not report available commands mixed in
        It '[Error] T-LIB-FMW-03: outputs only the commands missing inside WSL'
          When call find_missing_wsl_commands "${_FMW_ONE_MISSING_COMMANDS[@]}"
          The output should equal "$_FMW_ONE_MISSING_EXPECTED"
          The status should be success
        End

        It '[Error] T-LIB-FMW-04: outputs one per line in argument order when several are missing'
          When call find_missing_wsl_commands "${_FMW_TWO_MISSING_COMMANDS[@]}"
          The output should equal "$(printf '%s\n' "${_FMW_TWO_MISSING_EXPECTED[@]}")"
          The status should be success
        End
      End
    End
  End
End
