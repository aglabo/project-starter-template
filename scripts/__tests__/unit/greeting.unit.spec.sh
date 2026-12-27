#!/usr/bin/env bash
# src: scripts/__tests__/unit/greeting.unit.spec.sh
# @(#) : ShellSpec unit tests for greeting.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"

Describe 'greeting.sh'
  Include scripts/greeting.sh

  Describe 'T-SCR-GRT: greeting()'
    Describe 'Given: greeting.sh is sourced'
      Describe 'When: greeting is called with a name'
        Describe 'Then: [T-01-01] - it prints the greeting'
          It '[Normal] T-SCR-GRT-01: outputs greeting with simple name'
            When call greeting "World"
            The output should eq "Hello, World!!"
            The status should be success
          End

          It '[Normal] T-SCR-GRT-02: outputs greeting with name containing spaces'
            When call greeting "John Doe"
            The output should eq "Hello, John Doe!!"
            The status should be success
          End

          It '[Normal] T-SCR-GRT-03: outputs greeting with special characters'
            When call greeting "User123"
            The output should eq "Hello, User123!!"
            The status should be success
          End
        End
      End

      Describe 'When: greeting is called without a name'
        Describe 'Then: [T-01-01] - it reports the missing name and fails'
          It '[Error] T-SCR-GRT-04: returns error when no arguments provided'
            When call greeting
            The error should include "Error:"
            The error should include "Name parameter is required"
            The status should eq 1
          End

          It '[Error] T-SCR-GRT-05: returns error when empty string provided'
            When call greeting ""
            The error should include "Error:"
            The error should include "Name parameter is required"
            The status should eq 1
          End
        End
      End
    End
  End
End
