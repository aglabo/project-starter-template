#!/usr/bin/env bash
# src: runners/__tests__/config_runner_helper.sh
# @(#) : shared fixtures for the specs of runners that look up one config file
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# A spec sets _CONFIG_NAME to the config file name of its runner, and Includes the runner,
# whose main() _run_main() calls.

# shellcheck shell=bash
# The variables set here are read by the specs and the runners
# shellcheck disable=SC2034

# @description Create the fixture directory and the stub argument log, reset the stub exit
#              code, and point PROJECT_ROOT at the fixture so the repository's configs are not found
# @noargs
# @set _TEST_DIR, _STUB_LOG, _STUB_RC, PROJECT_ROOT
_setup_fixture_env() {
  _TEST_DIR=$(mktemp -d)
  PROJECT_ROOT="${_TEST_DIR}"
  _STUB_LOG=$(mktemp)
  _STUB_RC=0
}

# @description Remove the fixture directory and the stub argument log
# @noargs
_cleanup_env() {
  rm -rf "${_TEST_DIR}"
  rm -f "${_STUB_LOG}"
}

# @description Create the repository config configs/<_CONFIG_NAME> under PROJECT_ROOT
# @noargs
_create_local_config() {
  mkdir -p "${_TEST_DIR}/configs"
  : > "${_TEST_DIR}/configs/${_CONFIG_NAME}"
}

# @description Create the global config global-configs/<_CONFIG_NAME>
# @arg $1 string User config directory (e.g. <tmp>/xdg or <tmp>/home/.config)
_create_global_config() {
  mkdir -p "$1/global-configs"
  : > "$1/global-configs/${_CONFIG_NAME}"
}

# @description Re-read the environment variables changed after Include, then run main()
# @arg $@ Arguments passed to main
_run_main() {
  init_path_environ
  main "$@"
}
