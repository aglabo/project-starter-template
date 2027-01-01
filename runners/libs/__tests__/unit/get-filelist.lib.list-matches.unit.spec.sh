#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.lib.list-matches.unit.spec.sh
# @(#) : BDD unit tests for _list_matches() of get-filelist.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- test target ---
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- helpers ---
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/helpers/get-filelist.helper.sh"

# Responsibility of _list_matches(): list the files matching an rg glob under a directory,
# for resolve_lint_filelist
Describe "T-WDV-LMT: _list_matches()"
  BeforeEach '_setup'
  AfterEach '_cleanup'

  # --- test body ---
  Describe "Given: an exported CDPATH naming another directory of the same name"
    Describe "When: the directory is relative"
      Describe "Then: [T-01-03] - the directory under the working directory is listed"
        It "[Edge] T-WDV-LMT-01: lists the files of that directory only"
          _make_files pkg/x.md decoy/pkg/y.md
          When call _with_cdpath _list_matches pkg '*.md'
          The status should equal 0
          The output should equal "x.md"
        End
      End
    End
  End
End
