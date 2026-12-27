#!/usr/bin/env bash
# src: runners/__tests__/unit/run-actionlint.unit.spec.sh
# @(#) : ShellSpec unit tests for run-actionlint.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-actionlint.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/config_runner_helper.sh"

_CONFIG_NAME='arbitre.yaml'

# ─── Internal Helpers

# Creates the fixture directory (_TEST_DIR), the stub argument log (_STUB_LOG),
# and resets the stub exit code (_STUB_RC) to 0.
# Points PROJECT_ROOT at _TEST_DIR so the repository's configs/arbitre.yaml is not found.
_setup_env() {
  _setup_fixture_env
}

# Stub replacing arbitre: appends each argument to _STUB_LOG, one per line,
# and returns _STUB_RC.
arbitre() {
  printf '%s\n' "$@" >> "${_STUB_LOG}"
  return "${_STUB_RC}"
}

# ─── Tests

Describe 'T-RUN-MAL: run-actionlint.sh main()'
  BeforeEach '_setup_env'
  AfterEach '_cleanup_env'

  Describe 'Given: a stub arbitre'
    Describe 'When: main is called and a config file is found'
      Describe 'Then: [T-01-01] - the global config is passed'
        It "[Normal] T-RUN-MAL-01: XDG_CONFIG_HOME=<tmp>/xdg -> --config-file <tmp>/xdg/global-configs/arbitre.yaml"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          _create_global_config "${_TEST_DIR}/xdg"
          HOME="${_TEST_DIR}/home"
          When call _run_main
          The status should equal 0
          The line 1 of contents of file "${_STUB_LOG}" should equal "--config-file"
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/xdg/global-configs/arbitre.yaml"
        End

        It "[Edge] T-RUN-MAL-07: XDG_CONFIG_HOME unset -> <tmp>/home/.config/global-configs/arbitre.yaml"
          unset XDG_CONFIG_HOME
          HOME="${_TEST_DIR}/home"
          _create_global_config "${_TEST_DIR}/home/.config"
          When call _run_main
          The status should equal 0
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/home/.config/global-configs/arbitre.yaml"
        End

        It '[Edge] T-RUN-MAL-08: XDG_CONFIG_HOME="" -> <tmp>/home/.config/global-configs/arbitre.yaml'
          XDG_CONFIG_HOME=""
          HOME="${_TEST_DIR}/home"
          _create_global_config "${_TEST_DIR}/home/.config"
          When call _run_main
          The status should equal 0
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/home/.config/global-configs/arbitre.yaml"
        End

        It "[Edge] T-RUN-MAL-09: no arguments -> only the two config arguments, no unbound variable error"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main
          The status should equal 0
          The stderr should equal ""
          The lines of contents of file "${_STUB_LOG}" should equal 2
          The line 1 of contents of file "${_STUB_LOG}" should equal "--config-file"
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/xdg/global-configs/arbitre.yaml"
        End

        It "[Edge] T-RUN-MAL-13: <tmp>/xdg/global-configs lacks the file, <tmp>/home/.config/global-configs has it -> the HOME config is used"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          HOME="${_TEST_DIR}/home"
          mkdir -p "${_TEST_DIR}/xdg/global-configs"
          _create_global_config "${_TEST_DIR}/home/.config"
          When call _run_main a.yml
          The status should equal 0
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/home/.config/global-configs/arbitre.yaml"
        End
      End

      Describe 'Then: [T-01-02] - the repository config takes priority'
        It "[Normal] T-RUN-MAL-04: <tmp>/configs/arbitre.yaml exists -> the repository config takes priority"
          _create_local_config
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          When call _run_main a.yml
          The status should equal 0
          The lines of contents of file "${_STUB_LOG}" should equal 3
          The line 1 of contents of file "${_STUB_LOG}" should equal "--config-file"
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/configs/arbitre.yaml"
          The line 3 of contents of file "${_STUB_LOG}" should equal "a.yml"
        End

        It "[Edge] T-RUN-MAL-11: repository config exists, XDG_CONFIG_HOME unset -> --config-file <tmp>/configs/arbitre.yaml"
          _create_local_config
          unset XDG_CONFIG_HOME
          HOME="${_TEST_DIR}/home"
          When call _run_main
          The status should equal 0
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/configs/arbitre.yaml"
        End

        It "[Normal] T-RUN-MAL-14: <tmp>/arbitre.yaml and <tmp>/configs/arbitre.yaml exist -> configs/ takes priority"
          _create_local_config
          : > "${_TEST_DIR}/arbitre.yaml"
          When call _run_main
          The status should equal 0
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/configs/arbitre.yaml"
        End
      End

      Describe 'Then: [T-01-03] - the project root config is used'
        It "[Normal] T-RUN-MAL-15: only <tmp>/arbitre.yaml exists -> the project root config is used"
          : > "${_TEST_DIR}/arbitre.yaml"
          When call _run_main
          The status should equal 0
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/arbitre.yaml"
        End
      End
    End

    Describe 'When: main is called with arguments'
      Describe 'Then: [T-01-01] - the arguments follow the config option'
        It "[Normal] T-RUN-MAL-02: main a.yml -> --config-file <config> a.yml"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main a.yml
          The status should equal 0
          The lines of contents of file "${_STUB_LOG}" should equal 3
          The line 1 of contents of file "${_STUB_LOG}" should equal "--config-file"
          The line 2 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/xdg/global-configs/arbitre.yaml"
          The line 3 of contents of file "${_STUB_LOG}" should equal "a.yml"
        End

        It "[Normal] T-RUN-MAL-03: main -color a.yml b.yml -> arguments forwarded in order after the config option"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main -color a.yml b.yml
          The status should equal 0
          The lines of contents of file "${_STUB_LOG}" should equal 5
          The line 3 of contents of file "${_STUB_LOG}" should equal "-color"
          The line 4 of contents of file "${_STUB_LOG}" should equal "a.yml"
          The line 5 of contents of file "${_STUB_LOG}" should equal "b.yml"
        End

        It '[Edge] T-RUN-MAL-10: main "my flow.yml" -> forwarded as a single argument'
          # shellcheck disable=SC2034 # read by main() via utils.lib.sh
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main "my flow.yml"
          The status should equal 0
          The lines of contents of file "${_STUB_LOG}" should equal 3
          The line 3 of contents of file "${_STUB_LOG}" should equal "my flow.yml"
        End
      End

      Describe 'Then: [T-01-02] - the exit code of arbitre is returned'
        It "[Error] T-RUN-MAL-05: arbitre returns 3 -> main returns 3 unchanged"
          _STUB_RC=3
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          _create_global_config "${_TEST_DIR}/xdg"
          When call _run_main a.yml
          The status should equal 3
          The line 3 of contents of file "${_STUB_LOG}" should equal "a.yml"
        End
      End
    End

    Describe 'When: main is called and no config file is found'
      Describe 'Then: [T-01-01] - it fails without running arbitre'
        It "[Error] T-RUN-MAL-06: no config locally or globally -> returns 78, arbitre not called"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          HOME="${_TEST_DIR}/home"
          When call _run_main a.yml
          The status should equal 78
          The stderr should equal "Error: config file not found: arbitre.yaml"
          The contents of file "${_STUB_LOG}" should equal ""
        End

        It "[Error] T-RUN-MAL-12: arbitre.yaml directly under XDG_CONFIG_HOME -> not searched"
          XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
          HOME="${_TEST_DIR}/home"
          mkdir -p "${_TEST_DIR}/xdg"
          : > "${_TEST_DIR}/xdg/arbitre.yaml"
          When call _run_main a.yml
          The status should equal 78
          The stderr should equal "Error: config file not found: arbitre.yaml"
        End
      End
    End
  End
End
