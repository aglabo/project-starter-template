#!/usr/bin/env bash
# src: runners/__tests__/unit/run-ghalint.unit.spec.sh
# @(#) : ShellSpec unit tests for run-ghalint.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-ghalint.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/config_runner_helper.sh"

_CONFIG_NAME='ghalint.yaml'

# ─── Internal Helpers

# Creates the fixture directory (_TEST_DIR) and the stub argument log (_STUB_LOG),
# and resets the stub exit code (_STUB_RC) to 0.
# Points PROJECT_ROOT at _TEST_DIR so the repository's configs/ghalint.yaml is not found.
_setup_env() {
  _setup_fixture_env
  XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
  HOME="${_TEST_DIR}/home"
}

# Stub replacing ghalint: prints each argument as [%s] to _STUB_LOG and returns _STUB_RC.
ghalint() {
  local arg
  for arg in "$@"; do
    printf '[%s]' "${arg//${_TEST_DIR}/<tmp>}" >> "${_STUB_LOG}"
  done
  return "${_STUB_RC}"
}

# ─── Tests

Describe 'T-RUN-MGL: run-ghalint.sh main()'
  BeforeEach '_setup_env'
  AfterEach '_cleanup_env'

  Describe 'Given: a stub ghalint'
    Describe 'When: main is called with a subcommand'
      Describe 'Then: [T-01-01] - ghalint receives the config and the arguments'
        It '[Normal] T-RUN-MGL-01: run -> ghalint run --config <repository config>'
          _create_local_config
          When call _run_main run
          The status should equal 0
          The contents of file "${_STUB_LOG}" should equal '[run][--config][<tmp>/configs/ghalint.yaml]'
        End

        It '[Normal] T-RUN-MGL-02: act a.yml -> arguments forwarded after the config'
          _create_local_config
          When call _run_main act a.yml 'b c.yml'
          The status should equal 0
          The contents of file "${_STUB_LOG}" should equal '[act][--config][<tmp>/configs/ghalint.yaml][a.yml][b c.yml]'
        End

        It '[Normal] T-RUN-MGL-03: only the XDG global config -> it is used'
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main run
          The status should equal 0
          The contents of file "${_STUB_LOG}" should equal '[run][--config][<tmp>/xdg/global-configs/ghalint.yaml]'
        End
      End

      Describe 'Then: [T-01-02] - the exit code of ghalint is returned'
        It '[Error] T-RUN-MGL-07: ghalint returns 3 -> main returns 3'
          _create_local_config
          _STUB_RC=3
          When call _run_main run
          The status should equal 3
        End
      End

      Describe 'Then: [T-01-03] - it fails without running ghalint when no config is found'
        It '[Error] T-RUN-MGL-06: no config -> 78, ghalint not called'
          When call _run_main run
          The status should equal 78
          The stderr should equal 'Error: config file not found: ghalint.yaml'
          The contents of file "${_STUB_LOG}" should equal ''
        End
      End
    End

    Describe 'When: main is called without a leading subcommand'
      Describe 'Then: [T-01-01] - it prints the usage and fails'
        It '[Error] T-RUN-MGL-04: unknown subcommand -> usage, 1, ghalint not called'
          _create_local_config
          When call _run_main lint
          The status should equal 1
          The stderr should equal 'Usage: run-ghalint.sh <run|act> [args...]'
          The contents of file "${_STUB_LOG}" should equal ''
        End

        It '[Error] T-RUN-MGL-05: option before the subcommand -> usage, 1'
          _create_local_config
          When call _run_main -x run
          The status should equal 1
          The stderr should equal 'Usage: run-ghalint.sh <run|act> [args...]'
        End
      End
    End
  End
End
