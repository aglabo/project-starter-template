#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.setup-agla-tool.unit.spec.sh
# @(#) : BDD unit tests for setup_agla_tool() of setup-dev-env.sh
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

Describe "T-SDE-AT: setup_agla_tool"
  BeforeEach '_setup_tools'
  AfterEach '_teardown_tools'

  _make_installed() { mkdir -p "${_TOOLS}/t/bin" "${_TOOLS}/t/node_modules/.bin"; }

  Describe "Given: a tools directory"
    Describe "When: setup_agla_tool is called"
      Describe "Then: [T-06-01] - runs only the missing steps"
        It "[Normal] T-SDE-AT-01: an installed tool is skipped"
          _make_installed
          When call setup_agla_tool t "$_TOOLS"
          The status should be success
          The output should eq "t is already installed in ${_TOOLS}/t"
        End

        It "[Edge] T-SDE-AT-02: a checkout without dependencies is not cloned again"
          mkdir -p "${_TOOLS}/t/bin"
          git() { echo "unexpected clone" >&2; return 1; }
          pnpm() { return 0; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be success
          The output should include "t installed successfully"
        End

        It "[Error] T-SDE-AT-03: a failed clone returns 1"
          git() { return 1; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be failure
          The output should include "Installing"
          The stderr should eq "Error: t installation failed"
        End

        It "[Error] T-SDE-AT-04: a failed pnpm install returns 1"
          git() { return 0; }
          pnpm() { return 1; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be failure
          The output should include "Installing"
          The stderr should include "t pnpm install failed"
        End

        It "[Normal] T-SDE-AT-05: a missing tool is cloned, installed and reported with the PATH hint"
          # The clone destination is the last argument; pnpm gets it after --dir
          git() { mkdir -p "${*: -1}/bin"; }
          pnpm() { mkdir -p "$2/node_modules/.bin"; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be success
          The output should include "installed successfully"
          The output should include "Add to PATH:"
          The path "${_TOOLS}/t/bin" should be directory
          The path "${_TOOLS}/t/node_modules/.bin" should be directory
        End
      End
    End
  End
End
