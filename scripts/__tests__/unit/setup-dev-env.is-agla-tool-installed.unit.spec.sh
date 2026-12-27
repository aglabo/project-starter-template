#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.is-agla-tool-installed.unit.spec.sh
# @(#) : BDD unit tests for is_agla_tool_installed() of setup-dev-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/setup_dev_env_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/setup-dev-env.sh"

Describe "T-SDE-IT: is_agla_tool_installed"
  BeforeEach '_setup_tools'
  AfterEach '_teardown_tools'

  Describe "Given: an incomplete tool directory"
    Describe "When: is_agla_tool_installed is called"
      Describe "Then: [T-06-02] - returns 1"
        Parameters
          "01" "node_modules/.bin is missing" "t/bin"
          "02" "bin is missing" "t/node_modules/.bin"
          "03" "the checkout is missing" "."
        End

        It "[Error] T-SDE-IT-01-$1: $2"
          mkdir -p "${_TOOLS}/$3"
          When call is_agla_tool_installed t "$_TOOLS"
          The status should be failure
        End
      End
    End
  End
End
