#!/usr/bin/env bash
# src: runners/exec/__tests__/spec_helper.sh
# @(#) : shared test helper for runners/exec tests
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1091

# Load the runners/libs helpers (common helpers + shared spec fixture)
. "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# --- Shared by the shellspec-exec.sh specs ---

_EXEC_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# The one spec path a stubbed listing offers
_SHX_SPEC='./a/__tests__/unit/x.spec.sh'

# @description Start a subshell's environment clean, then apply the Case's own
#   Both mode variables are unset first: under `test:sh integration` the parent exports
#   SKIP_INTEGRATION_TESTS=0 into this spec, which would hide the default.
# @arg $1 string Shell snippet with the Case's environment (default: nothing)
shx_clean_env() {
  unset INTEGRATION_TEST SKIP_INTEGRATION_TESTS
  eval "${1:-:}"
}

# @description Run main in a subshell against an empty search root, with nothing real launched
#   A stub rg leads PATH, and SHELLSPEC points at a stub that only leaves a marker file
#   and records the SKIP_INTEGRATION_TESTS it received, so the suite that is running this
#   spec is never started again.
# @arg $1 string Body of the stub rg script
# @arg $@ Arguments of main
# @stdout shellspec_ran=<yes|no> after main returns or exits
# @exitcode Exit status of main
shx_main() {
  _rgs_write_stub "$1" || return 1
  shift
  # shellcheck disable=SC2016 # literal string
  printf '#!/usr/bin/env bash\n: > "%s/shellspec.ran"\nprintf "%%s\\n" "${SKIP_INTEGRATION_TESTS-unset}" > "%s/shellspec.skip"\n' "$_RGS_TMP" "$_RGS_TMP" > "${_RGS_TMP}/shellspec"
  local __status=0
  (
    shx_clean_env "${_SHX_ENV:-}"
    export PATH="${_RGS_TMP}/bin:${PATH}" SHELLSPEC="${_RGS_TMP}/shellspec" SPEC_SEARCH_ROOT="${_SHX_ROOT:-${_RGS_TMP}/root}"
    # A fresh bash: the script has readonly constants and reads its environment on load
    # shellcheck disable=SC2016 # expanded by the child bash
    bash -c '. "$1"; shift; main "$@"' _ "$_EXEC_SCRIPT" "$@"
  ) || __status=$?
  [[ -e "${_RGS_TMP}/shellspec.ran" ]] && echo 'shellspec_ran=yes' || echo 'shellspec_ran=no'
  return "$__status"
}
