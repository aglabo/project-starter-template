#!/usr/bin/env bash
# src: scripts/__tests__/setup_dev_env_helper.sh
# @(#) : shared fixtures for the specs of setup-dev-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_CI_VARS=(CI GITHUB_ACTIONS GITLAB_CI CIRCLECI JENKINS_HOME TRAVIS BUILDKITE DRONE TF_BUILD)

# @description Unset every CI variable
# @noargs
_clear_ci() {
  unset "${_CI_VARS[@]}"
}

# @description Create a temp tools directory
# @noargs
# @set _TOOLS
_setup_tools() {
  _TOOLS="$(make_spec_tmpdir)"
}

# @description Remove the directory created by _setup_tools()
# @noargs
_teardown_tools() {
  rm -rf "$_TOOLS"
}
