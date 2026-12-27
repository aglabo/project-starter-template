#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.display-help.unit.spec.sh
# @(#) : BDD unit tests for display_help() of prepare-commit-msg.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips the main block (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

Describe "T-PCM-DH: display_help"
  Describe "Given: the default settings"
    Describe "When: display_help is called"
      Describe "Then: [T-08-01] - names the model actually used by default"
        It "[Normal] T-PCM-DH-01: the --model line shows DEFAULT_AI_MODEL"
          When call display_help
          The output should include "AI model name (default: opus)"
        End
      End
    End
  End
End
