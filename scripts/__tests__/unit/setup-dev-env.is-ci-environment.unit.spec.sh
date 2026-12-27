#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.is-ci-environment.unit.spec.sh
# @(#) : BDD unit tests for is_ci_environment() of setup-dev-env.sh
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

Describe "T-SDE-CI: is_ci_environment"
  BeforeEach '_clear_ci'

  Describe "Given: no CI variable is set"
    Describe "When: is_ci_environment is called"
      Describe "Then: [T-03-01] - returns 1"
        It "[Normal] T-SDE-CI-01: returns failure"
          When call is_ci_environment
          The status should be failure
        End

        It "[Edge] T-SDE-CI-02: an empty CI variable counts as unset"
          _empty_ci() { CI="" is_ci_environment; }
          When call _empty_ci
          The status should be failure
        End
      End
    End
  End

  Describe "Given: one CI variable is set"
    Describe "When: is_ci_environment is called"
      Describe "Then: [T-03-02] - returns 0"
        Parameters
          "01" CI
          "02" GITHUB_ACTIONS
          "03" GITLAB_CI
          "04" CIRCLECI
          "05" JENKINS_HOME
          "06" TRAVIS
          "07" BUILDKITE
          "08" DRONE
          "09" TF_BUILD
        End

        It "[Normal] T-SDE-CI-03-$1: detects $2"
          _with_var() {
            export "$1=1"
            is_ci_environment
          }
          When run _with_var "$2"
          The status should be success
        End
      End
    End
  End
End
