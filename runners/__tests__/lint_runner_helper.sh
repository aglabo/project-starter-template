#!/usr/bin/env bash
# src: runners/__tests__/lint_runner_helper.sh
# @(#) : shared fixtures for the specs of the lint runners (textlint, markdownlint)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# A spec sets _LINT_RUNNER (path of the runner), _LINT_COMMAND (command to stub)
# and _LINT_CONFIG (config file name).

# shellcheck shell=bash

# @description Create a project with a local config and a work directory holding docs/
# @noargs
# @set _LINT_TMP Fixture directory
_lint_setup() {
  _LINT_TMP="$(mktemp -d)"
  mkdir -p "${_LINT_TMP}/project/configs" "${_LINT_TMP}/work/docs"
  : > "${_LINT_TMP}/project/configs/${_LINT_CONFIG}"
}

_lint_teardown() {
  [[ -n ${_LINT_TMP:-} && -d $_LINT_TMP ]] && rm -rf "$_LINT_TMP"
  unset _LINT_TMP
}

# @description Create empty files in the work directory
# @arg $@ Paths relative to the work directory
_lint_touch() {
  local file
  for file in "$@"; do
    : > "${_LINT_TMP}/work/${file}"
  done
}

# @description Make the work directory a git root that ignores the given paths
# @arg $@ .gitignore lines
_lint_gitignore() {
  mkdir -p "${_LINT_TMP}/work/.git"
  printf '%s\n' "$@" > "${_LINT_TMP}/work/.gitignore"
}

# @description Stub of the lint command: print the arguments as [%s]
# @arg $@ Arguments of the lint command
_lint_print_args() {
  local arg
  for arg in "$@"; do
    printf '[%s]' "${arg//${_LINT_TMP}/<tmp>}"
  done
  printf '\n'
}

# @description Run main() in a subshell with the lint command replaced by _lint_print_args()
# @arg $@ Arguments passed to main
_lint_run_main() {
  (
    cd "${_LINT_TMP}/work" || exit 99
    export PROJECT_ROOT="${_LINT_TMP}/project"
    # shellcheck disable=SC1090
    . "$_LINT_RUNNER"
    eval "${_LINT_COMMAND}() { _lint_print_args \"\$@\"; }"
    main "$@"
  )
}

# @description Run main() with a stub rg that exits 2 first on PATH
# @arg $@ Arguments passed to main
_lint_run_main_rg_fails() {
  mkdir -p "${_LINT_TMP}/bin"
  printf '#!/bin/sh\nexit 2\n' > "${_LINT_TMP}/bin/rg"
  chmod +x "${_LINT_TMP}/bin/rg"
  PATH="${_LINT_TMP}/bin:${PATH}" _lint_run_main "$@"
}

# @description Remove the local config, so that only a global one can be found
# @noargs
_lint_remove_configs() {
  rm -f "${_LINT_TMP}/project/configs/${_LINT_CONFIG}"
  mkdir -p "${_LINT_TMP}/home"
}
