#!/usr/bin/env bash
# src: runners/exec/__tests__/unit/shellspec-exec.main.unit.spec.sh
# @(#) : BDD unit tests for main() of shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# --- internal helpers ---
# @description Install, next to the stub from setup_shellspec_stub(), a ShellSpec stub
#              that reports the integration mode it inherited instead of its argv.
#              Used to prove the flag actually crosses into the ShellSpec process:
#              a mode set inside a subshell never gets that far.
#              Must run after setup_shellspec_stub(); removed with _STUB_DIR by
#              teardown_shellspec_stub() (spec_helper.sh)
# @set _MODE_STUB
setup_mode_stub() {
  _MODE_STUB="${_STUB_DIR}/shellspec-mode-stub"
  # SC2016: the single quotes are intentional. This line only writes the stub body,
  # so SKIP_INTEGRATION_TESTS must be expanded when the stub runs.
  # With double quotes, the value at write time (unset) would be baked in,
  # and all 3 examples using this stub would see SKIP_INTEGRATION_TESTS=unset
  # shellcheck disable=SC2016
  write_bash_stub "$_MODE_STUB" 'printf "SKIP_INTEGRATION_TESTS=%s" "${SKIP_INTEGRATION_TESTS:-unset}"'
}

# @description Run shx_main with SPEC_SEARCH_ROOT pointing at a directory that does not exist
#   The stub rg only matters if the root check is skipped: it would exit 1 (no match) and mask the bug.
# @arg $@ Arguments of main
shx_main_bad_root() {
  _SHX_ROOT="${_RGS_TMP}/no-such-root" shx_main 'exit 1' "$@"
}

# --- test body ---
# @description main resolves the targets and runs ShellSpec on them.
Describe "T-EXE-MRS: main()"
  BeforeEach 'unset INTEGRATION_TEST' 'SKIP_INTEGRATION_TESTS=1'
  BeforeEach 'setup_temp_specs' 'setup_shellspec_stub' 'setup_mode_stub'
  AfterEach 'teardown_shellspec_stub' 'teardown_temp_specs'

  Describe "Given: a ShellSpec stub"
    Describe "When: the script runs with targets and options"
      Describe "Then: [T-01-01] - forwards them to ShellSpec"
        It '[Normal] T-EXE-MRS-01: forwards an option placed after the spec file to ShellSpec'
          When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh' '--repair'
          The output should equal '[foo.spec.sh][--repair]'
          The status should be success
        End

        It '[Normal] T-EXE-MRS-02: keeps the value of a value-taking option out of the targets'
          When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh' '--format' 'documentation'
          The output should equal '[foo.spec.sh][--format][documentation]'
          The status should be success
        End

        It '[Normal] T-EXE-MRS-03: consumes --integration itself and forwards the remaining options'
          When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh' '--integration' '--repair'
          The output should equal '[foo.spec.sh][--repair]'
          The status should be success
        End

        It '[Edge] T-EXE-MRS-08: launches ShellSpec with the target alone when no option is given'
          When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh'
          The output should equal '[foo.spec.sh]'
          The status should be success
        End

        It '[Edge] T-EXE-MRS-09: launches ShellSpec with every spec file given'
          When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh' 'bar.spec.sh'
          The output should equal '[foo.spec.sh][bar.spec.sh]'
          The status should be success
        End
      End
    End

    Describe "When: the script runs in a test mode"
      Describe "Then: [T-01-02] - hands the mode to ShellSpec"
        # If main() sets SKIP_INTEGRATION_TESTS inside a subshell, ShellSpec receives
        # the default of 1 and integration tests are silently skipped.
        # Unit tests of _parse_args() / resolve_spec_files() do not take this path,
        # so verify here the value the ShellSpec process actually received
        It '[Normal] T-EXE-MRS-04: hands SKIP_INTEGRATION_TESTS=0 to ShellSpec for --integration'
          When run env SHELLSPEC="$_MODE_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh' '--integration'
          The output should equal 'SKIP_INTEGRATION_TESTS=0'
          The status should be success
        End

        It '[Normal] T-EXE-MRS-05: hands SKIP_INTEGRATION_TESTS=0 to ShellSpec for the system type'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_MODE_STUB" bash "$_EXEC_SCRIPT" 'system'
          The output should equal 'SKIP_INTEGRATION_TESTS=0'
          The status should be success
        End

        It '[Edge] T-EXE-MRS-10: keeps SKIP_INTEGRATION_TESTS=1 for a plain unit run'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_MODE_STUB" bash "$_EXEC_SCRIPT" 'unit'
          The output should equal 'SKIP_INTEGRATION_TESTS=1'
          The status should be success
        End
      End
    End

    Describe "When: the script runs without a target"
      Describe "Then: [T-01-03] - falls back to the all suite"
        # `pnpm run test:sh` calls this runner without arguments. Without a default type,
        # the standard test command would always fail
        It '[Edge] T-EXE-MRS-11: falls back to the all suite when no argument is given'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT"
          The output should include '__tests__/unit/'
          The output should include '__tests__/system/'
          The status should be success
        End

        It '[Edge] T-EXE-MRS-12: falls back to the all suite when only options are given'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" '--repair'
          The output should include '__tests__/unit/'
          The output should include '[--repair]'
          The status should be success
        End
      End
    End

    Describe "When: the script runs with an unknown argument"
      Describe "Then: [T-01-04] - reports it and exits 1"
        # ShellSpec strips trailing newlines from captured stderr, so a stray blank
        # line is invisible to 'The lines of stderr'. Count the lines in-pipeline and
        # propagate the script exit code via PIPESTATUS.
        It '[Error] T-EXE-MRS-06: writes exactly one stderr line for an unknown argument'
          When run bash -c "bash \"$_EXEC_SCRIPT\" unknowntype 2>&1 1>/dev/null | grep -c ^; exit \${PIPESTATUS[0]}"
          The output should equal '1'
          The status should equal 1
        End

        It '[Error] T-EXE-MRS-07: reports the unknown argument on stderr'
          When run bash "$_EXEC_SCRIPT" unknowntype
          The stderr should include "Unknown argument 'unknowntype'"
          The output should be blank
          The status should equal 1
        End
      End
    End

    Describe "When: the script runs with a target that matches nothing"
      Describe "Then: [T-01-05] - warns and goes on"
        # resolve_spec_files() stays silent, so the warning must come from main()
        It '[Error] T-EXE-MRS-13: warns about a glob that matches nothing and exits 0 without running ShellSpec'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'nonexistent/*.spec.sh'
          The stderr should equal "Warning: No spec files found matching glob 'nonexistent/*.spec.sh'"
          The output should be blank
          The status should be success
        End

        # The fixture has no e2e directory (intentionally omitted by runners/libs/__tests__/spec_helper.sh)
        It '[Error] T-EXE-MRS-14: warns about a test type with no spec and exits 0 without running ShellSpec'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'e2e'
          The stderr should equal "Warning: No spec files found for test type 'e2e'"
          The output should be blank
          The status should be success
        End

        It '[Error] T-EXE-MRS-15: warns about an unmatched glob and still runs the other spec files'
          When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$_EXEC_SCRIPT" 'foo.spec.sh' 'nonexistent/*.spec.sh'
          The stderr should equal "Warning: No spec files found matching glob 'nonexistent/*.spec.sh'"
          The output should equal '[foo.spec.sh]'
          The status should be success
        End
      End
    End
  End

  Describe "Given: a stub rg"
    BeforeEach '_rgs_setup'
    AfterEach '_rgs_teardown'

    Describe "When: main runs with a test type"
      Describe "Then: [T-01-06] - fails when the listing fails"
        It "[Error] T-EXE-MRS-16: non-zero status, listing error on stderr, no warning, ShellSpec not run"
          When call shx_main 'exit 2' unit
          The status should be failure
          The output should eq "shellspec_ran=no"
          The error should include "Error:"
          The error should include "Spec file discovery failed"
          The error should not include "No spec files found"
          The error should not include "Unknown argument"
        End

        It "[Error] T-EXE-MRS-18: non-zero status, Error: naming the root, ShellSpec not run"
          When call shx_main_bad_root unit
          The status should be failure
          The output should eq "shellspec_ran=no"
          The error should include "Error:"
          The error should include "no-such-root"
          The error should not include "No spec files found"
        End
      End

      Describe "Then: [T-01-07] - warns when the listing finds no spec"
        It "[Edge] T-EXE-MRS-17: exit 0, No spec files warning on stderr, ShellSpec not run"
          When call shx_main 'exit 1' unit
          The status should be success
          The output should eq "shellspec_ran=no"
          The error should eq "Warning: No spec files found for test type 'unit'"
        End
      End
    End
  End
End
