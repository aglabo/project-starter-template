#!/usr/bin/env bash
# src: runners/__tests__/unit/run-shellcheck.unit.spec.sh
# @(#) : ShellSpec unit tests for run-shellcheck.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-shellcheck.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/config_runner_helper.sh"

_CONFIG_NAME='shellcheckrc'

# ─── Internal Helpers

# Creates the fixture directory (_TEST_DIR) and the stub argument log (_STUB_LOG).
_setup_env() {
  _setup_fixture_env
  unset SHELLCHECKRC
  XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
  HOME="${_TEST_DIR}/home"
}

# Creates empty fixture files under _TEST_DIR, making parent directories.
# Arguments: $@ - paths relative to _TEST_DIR
_make_files() {
  local _rel
  for _rel in "$@"; do
    mkdir -p "$(dirname "${_TEST_DIR}/${_rel}")"
    : > "${_TEST_DIR}/${_rel}"
  done
}

# Stub replacing shellcheck: appends each argument to _STUB_LOG, one per line.
# A file is used instead of a variable, so calls made in a subshell are recorded too.
shellcheck() {
  printf '%s\n' "$@" >> "${_STUB_LOG}"
}

# ─── Tests

Describe 'T-RUN-MSC: run-shellcheck.sh main()'
  BeforeEach '_setup_env'
  AfterEach '_cleanup_env'

  Describe 'Given: no repository config unless the example creates one'
    # rc file resolution: --rcfile > $SHELLCHECKRC > repository config > global config
    Describe 'When: main resolves the rc file'
      Describe 'Then: [T-01-01] - the global config is passed'
        It "[Normal] T-RUN-MSC-14: only <tmp>/xdg/global-configs/shellcheckrc exists -> --rcfile=<global>"
          _make_files "a.sh"
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main "${_TEST_DIR}/a.sh"
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--rcfile=${_TEST_DIR}/xdg/global-configs/shellcheckrc"
        End

        It "[Edge] T-RUN-MSC-18: XDG_CONFIG_HOME unset -> <tmp>/home/.config/global-configs/shellcheckrc"
          _make_files "a.sh"
          _create_global_config "${_TEST_DIR}/home/.config"
          unset XDG_CONFIG_HOME
          When call _run_main "${_TEST_DIR}/a.sh"
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--rcfile=${_TEST_DIR}/home/.config/global-configs/shellcheckrc"
        End
      End

      Describe 'Then: [T-01-02] - the repository config takes priority over the global one'
        It "[Normal] T-RUN-MSC-15: <tmp>/configs/shellcheckrc and the global config exist -> the repository config takes priority"
          _make_files "a.sh"
          _create_local_config
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main "${_TEST_DIR}/a.sh"
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--rcfile=${_TEST_DIR}/configs/shellcheckrc"
        End
      End

      Describe 'Then: [T-01-03] - --rcfile and SHELLCHECKRC take priority over the repository config'
        It "[Normal] T-RUN-MSC-16: --rcfile given -> it takes priority over the repository config"
          _make_files "a.sh"
          _create_local_config
          When call _run_main --rcfile /custom/rc "${_TEST_DIR}/a.sh"
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--rcfile=/custom/rc"
        End

        It "[Normal] T-RUN-MSC-17: SHELLCHECKRC set -> it takes priority over the repository config"
          _make_files "a.sh"
          _create_local_config
          SHELLCHECKRC=/env/rc
          When call _run_main "${_TEST_DIR}/a.sh"
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--rcfile=/env/rc"
        End

        It "[Normal] T-RUN-MSC-21: --rcfile=<file> after a path -> --rcfile=<file>"
          _make_files "a.sh"
          When call _run_main "${_TEST_DIR}/a.sh" --rcfile=/custom/rc
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--rcfile=/custom/rc"
        End
      End

      Describe 'Then: [T-01-04] - it fails without running shellcheck when no config is found'
        It "[Error] T-RUN-MSC-19: no config locally or globally -> returns 78, shellcheck not called"
          _make_files "a.sh"
          When call _run_main "${_TEST_DIR}/a.sh"
          The status should equal 78
          The stderr should equal "Error: config file not found: shellcheckrc"
          The contents of file "${_STUB_LOG}" should equal ""
        End
      End
    End

    Describe 'When: main is called with -h or an invalid option'
      Describe 'Then: [T-01-01] - it prints the usage and succeeds'
        It "[Normal] T-RUN-MSC-22: -h -> prints usage, returns 0, shellcheck not called"
          When call _run_main -h
          The status should equal 0
          The stderr should start with "Usage: run-shellcheck.sh"
          The contents of file "${_STUB_LOG}" should equal ""
        End
      End

      Describe 'Then: [T-01-02] - it fails without running shellcheck'
        It "[Error] T-RUN-MSC-06: --bogus -> returns 1, reports Unknown option, and does not call shellcheck"
          When call _run_main --bogus
          The status should equal 1
          The stderr should include "Unknown option: --bogus"
          The contents of file "${_STUB_LOG}" should equal ""
        End

        It "[Error] T-RUN-MSC-20: --rcfile without a value -> returns 1, shellcheck not called"
          When call _run_main --rcfile
          The status should equal 1
          The stderr should equal "--rcfile requires a value"
          The contents of file "${_STUB_LOG}" should equal ""
        End
      End
    End
  End

  # A directory scan prunes node_modules and .tools and skips *.spec.sh.
  # .sh files at the boundary of the exclusion patterns: node_modules/.tools are pruned only in directory scans,
  # *.spec.sh is skipped both in directory scans and when given explicitly
  Describe 'Given: a repository config'
    BeforeEach '_create_local_config'

    Describe 'When: main is called with a directory'
      Describe 'Then: [T-01-01] - node_modules and .tools are not scanned'
        It "[Normal] T-RUN-MSC-01: <tmp>/node_modules/pkg/x.sh is not passed, <tmp>/a.sh is"
          _make_files "a.sh" "node_modules/pkg/x.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/a.sh"
          The contents of file "${_STUB_LOG}" should not include "${_TEST_DIR}/node_modules/pkg/x.sh"
        End

        It "[Normal] T-RUN-MSC-02: <tmp>/sub/node_modules/pkg/x.sh is not passed, <tmp>/a.sh is"
          _make_files "a.sh" "sub/node_modules/pkg/x.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/a.sh"
          The contents of file "${_STUB_LOG}" should not include "${_TEST_DIR}/sub/node_modules/pkg/x.sh"
        End

        It "[Normal] T-RUN-MSC-03: <tmp>/.tools/tool/y.sh is not passed, <tmp>/a.sh is"
          _make_files "a.sh" ".tools/tool/y.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/a.sh"
          The contents of file "${_STUB_LOG}" should not include "${_TEST_DIR}/.tools/tool/y.sh"
        End
      End

      Describe 'Then: [T-01-02] - the other .sh files are passed'
        It "[Normal] T-RUN-MSC-04: <tmp>/a.sh is passed"
          _make_files "a.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/a.sh"
        End

        It "[Normal] T-RUN-MSC-05: <tmp>/lib/b.sh is passed"
          _make_files "lib/b.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/lib/b.sh"
        End

        It "[Edge] T-RUN-MSC-08: <tmp>/.tools_backup/c.sh is passed"
          _make_files ".tools_backup/c.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/.tools_backup/c.sh"
        End
      End

      Describe 'Then: [T-01-03] - spec files are not passed'
        It "[Normal] T-RUN-MSC-10: <tmp>/__tests__/unit/a.unit.spec.sh is not passed in a directory scan, <tmp>/a.sh is"
          _make_files "a.sh" "__tests__/unit/a.unit.spec.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/a.sh"
          The contents of file "${_STUB_LOG}" should not include "${_TEST_DIR}/__tests__/unit/a.unit.spec.sh"
        End
      End

      Describe 'Then: [T-01-04] - shellcheck is not run when no file is left'
        It "[Edge] T-RUN-MSC-07: only <tmp>/.tools/tool/y.sh exists -> No .sh files found, shellcheck not called"
          _make_files ".tools/tool/y.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The stderr should include "No .sh files found."
          The contents of file "${_STUB_LOG}" should equal ""
        End

        It "[Edge] T-RUN-MSC-13: only <tmp>/node_modules/pkg/x.sh exists -> No .sh files found, shellcheck not called"
          _make_files "node_modules/pkg/x.sh"
          When call _run_main "${_TEST_DIR}"
          The status should equal 0
          The stderr should include "No .sh files found."
          The contents of file "${_STUB_LOG}" should equal ""
        End
      End
    End

    Describe 'When: main is called with files'
      Describe 'Then: [T-01-01] - a named file is passed even under an excluded directory'
        It "[Edge] T-RUN-MSC-09: <tmp>/.tools/tool/y.sh given as a file is passed (exclusion applies only to directory scans)"
          _make_files ".tools/tool/y.sh"
          When call _run_main "${_TEST_DIR}/.tools/tool/y.sh"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/.tools/tool/y.sh"
        End
      End

      Describe 'Then: [T-01-02] - spec files are not passed'
        It "[Edge] T-RUN-MSC-11: <tmp>/a.spec.sh given as a file is not passed, <tmp>/a.sh given with it is"
          _make_files "a.sh" "a.spec.sh"
          When call _run_main "${_TEST_DIR}/a.sh" "${_TEST_DIR}/a.spec.sh"
          The status should equal 0
          The contents of file "${_STUB_LOG}" should include "${_TEST_DIR}/a.sh"
          The contents of file "${_STUB_LOG}" should not include "${_TEST_DIR}/a.spec.sh"
        End

        It "[Edge] T-RUN-MSC-12: only spec files given -> No .sh files found, shellcheck not called"
          _make_files "a.spec.sh"
          When call _run_main "${_TEST_DIR}/a.spec.sh"
          The status should equal 0
          The stderr should include "No .sh files found."
          The contents of file "${_STUB_LOG}" should equal ""
        End
      End
    End
  End
End
