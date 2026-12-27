#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.lib.get-filelist.unit.spec.sh
# @(#) : BDD unit tests for get_filelist() of get-filelist.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- internal helpers ---
# @description Creates the fixtures under _TEST_DIR.
#   .ignore             : allow-lists .hidden/ so rg lists it, as the repo's .gitignore does for .github/
#   .hidden/x/a.spec.sh : hidden path (rg output has no ./ prefix)
#   visible/b.spec.sh   : visible path (rg output gets ./ prefix)
setup_env() {
  make_temp_dir _TEST_DIR || return 1
  mkdir -p "${_TEST_DIR}/.hidden/x" "${_TEST_DIR}/visible"
  printf '%s\n' '!.hidden/' > "${_TEST_DIR}/.ignore"
  : > "${_TEST_DIR}/.hidden/x/a.spec.sh"
  : > "${_TEST_DIR}/visible/b.spec.sh"
}

# @description Creates the fixtures under _TEST_DIR, without any .gitignore.
#   a.spec.sh, sub/b.spec.sh       : outside node_modules
#   node_modules/pkg/c.spec.sh     : directly under node_modules
#   sub/node_modules/pkg/d.spec.sh : under a nested node_modules
setup_node_modules_env() {
  make_temp_dir _TEST_DIR || return 1
  mkdir -p "${_TEST_DIR}/node_modules/pkg" "${_TEST_DIR}/sub/node_modules/pkg"
  touch "${_TEST_DIR}/a.spec.sh" "${_TEST_DIR}/sub/b.spec.sh" \
    "${_TEST_DIR}/node_modules/pkg/c.spec.sh" "${_TEST_DIR}/sub/node_modules/pkg/d.spec.sh"
}

# @description Succeeds when rg is not installed (used by Skip)
rg_missing() { ! command -v rg > /dev/null 2>&1; }

# @description Run get_filelist in a subshell against the search root
# @arg $@ Arguments after the root, passed to get_filelist
gfl_run() {
  gfl_run_in_root "${_RGS_TMP}/root" "$@"
}

# @description Run get_filelist against an explicit root
# @arg $1 string Search root
# @arg $@ Arguments after the root, passed to get_filelist
gfl_run_in_root() {
  (
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    get_filelist "$@"
  )
}

# @description Run get_filelist with a stub rg first on PATH
# @arg $1 string Body of the stub rg script
# @arg $@ Arguments after the root, passed to get_filelist
gfl_run_stub() {
  _rgs_write_stub "$1"
  shift
  PATH="${_RGS_TMP}/bin:${PATH}" gfl_run "$@"
}

# @description Run get_filelist with a PATH holding sed but no rg
# @arg $@ Arguments after the root, passed to get_filelist
gfl_run_without_rg() {
  local __sed
  __sed="$(command -v sed)"
  mkdir -p "${_RGS_TMP}/no-bin"
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$__sed" > "${_RGS_TMP}/no-bin/sed"
  chmod +x "${_RGS_TMP}/no-bin/sed"
  PATH="${_RGS_TMP}/no-bin" gfl_run "$@"
}

# @description Call _rgs_write_stub with _RGS_TMP pointing at a bad directory, then restore it
#   The bad value is a child of the real temp dir, so nothing outside it can be written.
# @arg $1 string missing (a nonexistent child dir) or empty (_RGS_TMP set to "")
# @stdout status=<N> created=<yes|no> (whether the child dir or an rg file appeared)
gfl_probe_stub_guard() {
  local __base="$_RGS_TMP" __status=0 __created=no
  case "$1" in
    missing) _RGS_TMP="${__base}/missing" ;;
    empty) _RGS_TMP="" ;;
  esac
  (cd "$__base" && _rgs_write_stub 'exit 0') 2> /dev/null || __status=$?
  _RGS_TMP="$__base"
  [[ -e "${__base}/missing" || -e "${__base}/rg" || -e "${__base}/bin" ]] && __created=yes
  printf 'status=%s created=%s\n' "$__status" "$__created"
}

# @description Run get_filelist with a listing rg that succeeds and a sed stub that exits 1
# @arg $@ Arguments after the root, passed to get_filelist
gfl_run_failing_sed() {
  _rgs_write_stub 'echo a/__tests__/unit/x.spec.sh'
  printf '#!/bin/sh\ncat > /dev/null\nexit 1\n' > "${_RGS_TMP}/bin/sed"
  chmod +x "${_RGS_TMP}/bin/sed"
  PATH="${_RGS_TMP}/bin:${PATH}" gfl_run "$@"
}

# Stub rg prefix: the listing call (--files) succeeds with one path; the filter call falls through
# shellcheck disable=SC2016 # literal string
_GFL_LISTING_OK='[[ $1 == --files ]] && { echo a/__tests__/unit/x.spec.sh; exit 0; }; '

# --- test body ---
# @description get_filelist lists the files under a search root that match the filters.
Describe "T-LIB-GFL: get_filelist()"
  Describe "Given: the shared spec fixture"
    BeforeEach 'setup_temp_specs'
    AfterEach 'teardown_temp_specs'

    Describe "When: get_filelist is called without a filter"
      Describe "Then: [T-02-01] - lists the spec files with \"/\" only"
        It '[Normal] T-LIB-GFL-01: returns all spec files'
          When call get_filelist "$TEMP_DIR" "*.spec.sh"
          The output should include '.spec.sh'
          The status should be success
        End

        It '[Normal] T-LIB-GFL-02: output has no backslashes'
          When call get_filelist "$TEMP_DIR" "*.spec.sh"
          # shellcheck disable=SC1003
          The output should not include '\'
          The status should be success
        End
      End
    End

    Describe "When: get_filelist is called with a filter"
      Describe "Then: [T-02-02] - keeps the files that match it"
        It '[Normal] T-LIB-GFL-03: filters by plain string kv-store'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "kv-store"
          The output should include 'kv-store'
          The output should not include 'args-normalize'
          The status should be success
        End

        It '[Normal] T-LIB-GFL-04: filters by glob init*'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "init*"
          The output should include 'init'
          The status should be success
        End

        It '[Normal] T-LIB-GFL-05: restricts to runners/ directory'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "runners/"
          The output should include 'runners/'
          The output should not include 'skills/'
          The status should be success
        End

        It '[Normal] T-LIB-GFL-06: restricts to runners/libs/__tests__/unit path'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "runners/libs/__tests__/unit"
          The output should include '__tests__/unit'
          The output should not include 'integration'
          The status should be success
        End

        It '[Normal] T-LIB-GFL-07: restricts to __tests__/unit path filter'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "__tests__/unit"
          The output should include '__tests__/unit'
          The output should not include 'integration'
          The status should be success
        End

        It '[Normal] T-LIB-GFL-08: combines runners/ + kv-store'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "runners/" "kv-store"
          The output should include 'kv-store'
          The output should not include 'skills/'
          The status should be success
        End
      End

      Describe "Then: [T-02-03] - reads a backslash filter as a path"
        It '[Edge] T-LIB-GFL-12: handles backslash dir_filter'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" 'runners\libs\__tests__\unit'
          The output should include '__tests__/unit'
          The output should not include 'integration'
          The status should be success
        End
      End

      Describe "Then: [T-02-04] - prints nothing when no file matches"
        It '[Edge] T-LIB-GFL-13: returns empty for nonexistent filter'
          When call get_filelist "$TEMP_DIR" "*.spec.sh" "nonexistent-filter-xyz"
          The output should equal ''
          The status should be success
        End
      End
    End
  End

  Describe "Given: a tree with a hidden and a visible directory"
    BeforeEach 'setup_env'
    AfterEach 'remove_temp_dir _TEST_DIR'

    Describe "When: get_filelist is called with a directory filter"
      Describe "Then: [T-02-05] - keeps the \"./\" spelling that rg uses"
        It '[Normal] T-LIB-GFL-09: filter "./.hidden/x" -> ".hidden/x/a.spec.sh"'
          When call get_filelist "${_TEST_DIR}" "*.spec.sh" "./.hidden/x"
          The output should equal ".hidden/x/a.spec.sh"
        End

        It '[Normal] T-LIB-GFL-10: filter "./visible" -> "./visible/b.spec.sh"'
          When call get_filelist "${_TEST_DIR}" "*.spec.sh" "./visible"
          The output should equal "./visible/b.spec.sh"
        End

        It '[Normal] T-LIB-GFL-11: filter ".hidden/x" -> ".hidden/x/a.spec.sh"'
          When call get_filelist "${_TEST_DIR}" "*.spec.sh" ".hidden/x"
          The output should equal ".hidden/x/a.spec.sh"
        End
      End
    End
  End

  Describe "Given: a tree with node_modules directories and no .gitignore"
    Skip if 'rg is not installed' rg_missing
    BeforeEach 'setup_node_modules_env'
    AfterEach 'remove_temp_dir _TEST_DIR'

    Describe "When: get_filelist is called"
      Describe "Then: [T-02-06] - omits the files under node_modules"
        # The order of the files is not part of the contract, so it is not asserted
        It '[Edge] T-LIB-GFL-14: omits files under direct and nested node_modules without .gitignore'
          When call get_filelist "${_TEST_DIR}" "*.spec.sh"
          The output should include './a.spec.sh'
          The output should include './sub/b.spec.sh'
          The lines of output should equal 2
          The status should be success
        End
      End
    End
  End

  # Exit status contract of get_filelist(), observed with a real or stubbed rg
  Describe "Given: a search root with one spec file"
    BeforeEach 'gfl_setup'
    AfterEach '_rgs_teardown'

    Describe "When: rg finds the spec file"
      Describe "Then: [T-01-01-01] - the file is listed with exit 0"
        It "[Normal] T-LIB-GFL-15: the spec file is printed ./-prefixed"
          When call gfl_run "*.spec.sh"
          The status should be success
          The output should eq "./a/__tests__/unit/x.spec.sh"
        End
      End
    End

    Describe "When: the listing rg exits 2"
      Describe "Then: [T-01-02-01] - get_filelist fails with an error"
        It "[Error] T-LIB-GFL-16: non-zero status, empty stdout, Error: on stderr"
          When call gfl_run_stub 'exit 2' "*.spec.sh"
          The status should be failure
          The output should eq ""
          The error should include "Error:"
        End
      End
    End

    Describe "When: the filter rg exits 2 after a successful listing"
      Describe "Then: [T-01-02-02] - get_filelist fails with an error"
        It "[Error] T-LIB-GFL-17: non-zero status, empty stdout, Error: on stderr"
          When call gfl_run_stub "${_GFL_LISTING_OK}exit 2" "*.spec.sh" "[/]__tests__/"
          The status should be failure
          The output should eq ""
          The error should include "Error:"
        End
      End
    End

    Describe "When: rg is not on PATH"
      Describe "Then: [T-01-02-03] - get_filelist fails with an error"
        It "[Error] T-LIB-GFL-18: non-zero status, empty stdout, Error: on stderr"
          When call gfl_run_without_rg "*.spec.sh"
          The status should be failure
          The output should eq ""
          The error should include "Error:"
        End
      End
    End

    Describe "When: the listing rg exits 1 (no match)"
      Describe "Then: [T-01-03-01] - get_filelist succeeds with empty output"
        It "[Edge] T-LIB-GFL-19: exit 0, empty stdout"
          When call gfl_run_stub 'exit 1' "*.spec.sh"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: the filter rg exits 1 (no match) after a successful listing"
      Describe "Then: [T-01-03-02] - get_filelist succeeds with empty output"
        It "[Edge] T-LIB-GFL-20: exit 0, empty stdout"
          When call gfl_run_stub "${_GFL_LISTING_OK}exit 1" "*.spec.sh" "[/]__tests__/"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: the search root does not exist"
      Describe "Then: [T-01-02-04] - get_filelist fails with an error naming the root"
        It "[Error] T-LIB-GFL-21: non-zero status, empty stdout, Error: naming the root on stderr"
          When call gfl_run_in_root "${_RGS_TMP}/no-such-root" "*.spec.sh"
          The status should be failure
          The output should eq ""
          The error should include "Error:"
          The error should include "no-such-root"
        End
      End
    End

    Describe "When: the listing succeeds but sed exits 1"
      Describe "Then: [T-01-02-05] - get_filelist fails with an error"
        It "[Error] T-LIB-GFL-22: non-zero status, empty stdout, Error: on stderr"
          When call gfl_run_failing_sed "*.spec.sh"
          The status should be failure
          The output should eq ""
          The error should include "Error:"
        End
      End
    End
  End
End

#
# Guard of the rg stub writer in runners/__tests__/spec_helper.sh:
# a bad _RGS_TMP must never make it write outside its temp dir.
#
Describe 'T-LIB-RGS: _rgs_write_stub()'
  BeforeEach '_rgs_setup'
  AfterEach '_rgs_teardown'

  Describe "Given: an unusable _RGS_TMP"
    Describe "When: _RGS_TMP names a directory that does not exist"
      Describe "Then: [T-01-04-01] - _rgs_write_stub refuses and creates nothing"
        It "[Error] T-LIB-RGS-01: non-zero status, the missing directory is not created"
          When call gfl_probe_stub_guard missing
          The output should eq "status=1 created=no"
        End
      End
    End

    Describe "When: _RGS_TMP is empty"
      Describe "Then: [T-01-04-02] - _rgs_write_stub refuses and creates nothing"
        It "[Error] T-LIB-RGS-02: non-zero status, no rg or bin appears in the temp dir"
          When call gfl_probe_stub_guard empty
          The output should eq "status=1 created=no"
        End
      End
    End
  End
End
