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
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/helpers/get-filelist.helper.sh"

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

# @description Run get_filelist and sort its output, because the order of rg is not fixed.
#              Used by the cases with more than one line of output
# @arg $@ Arguments of get_filelist
# @stdout Sorted file list
# @exitcode Exit code of get_filelist
_sorted_filelist() {
  local out rc=0
  out=$(get_filelist "$@") || rc=$?
  if [[ -n $out ]]; then
    LC_ALL=C sort <<< "$out"
  fi
  return "$rc"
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

# Responsibility of get_filelist(): list the files under a root that match a glob,
# narrowed by keep filters and `!` exclusion filters
Describe "T-WDV-GFL: get_filelist()"
  BeforeEach '_setup'
  AfterEach '_cleanup'

  # --- test body ---
  Describe "Given: specs in two directories"
    # Fixture shared by the cases below
    BeforeEach "_make_files a/x.spec.sh b/y.spec.sh"

    Describe "When: one directory is excluded"
      Describe "Then: [T-01-01] - the files under it are removed"
        It "[Normal] T-WDV-GFL-01: lists only the files outside the excluded directory"
          When call get_filelist "$_ROOT" "*.spec.sh" '!b/'
          The status should equal 0
          The output should equal "./a/x.spec.sh"
        End
      End
    End

    Describe "When: the exclusion holds a wildcard"
      Describe "Then: [T-01-01] - the wildcard is read as a glob"
        It "[Normal] T-WDV-GFL-04: removes the files matching the wildcard exclusion"
          When call get_filelist "$_ROOT" "*.spec.sh" '!b*.sh'
          The status should equal 0
          The output should equal "./a/x.spec.sh"
        End
      End
    End

    Describe "When: the exclusion matches no spec"
      Describe "Then: [T-01-03] - every spec remains"
        It "[Edge] T-WDV-GFL-07: lists all the specs"
          When call _sorted_filelist "$_ROOT" "*.spec.sh" '!nomatch/'
          The status should equal 0
          The line 1 of output should equal "./a/x.spec.sh"
          The line 2 of output should equal "./b/y.spec.sh"
          The lines of output should equal 2
        End
      End
    End

    Describe "When: the exclusion starts with ./"
      Describe "Then: [T-01-03] - the ./ is not part of the pattern"
        It "[Edge] T-WDV-GFL-09: removes the files under the directory"
          When call get_filelist "$_ROOT" "*.spec.sh" '!./b/'
          The status should equal 0
          The output should equal "./a/x.spec.sh"
        End
      End
    End

    Describe "When: one exclusion matches every spec"
      Describe "Then: [T-01-01] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GFL-24: succeeds with empty stdout and stderr"
          When call get_filelist "$_ROOT" "*.spec.sh" '!spec'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End

    Describe "When: two exclusions together match every spec"
      Describe "Then: [T-01-01] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GFL-25: succeeds with empty stdout and stderr"
          When call get_filelist "$_ROOT" "*.spec.sh" '!a/' '!b/'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End

    Describe "When: a keep filter follows the exclusion that matched every spec"
      Describe "Then: [T-01-01] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GFL-26: succeeds with empty stdout and stderr"
          When call get_filelist "$_ROOT" "*.spec.sh" '!spec' 'a/'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End

    Describe "When: another exclusion follows the exclusion that matched every spec"
      Describe "Then: [T-01-01] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GFL-27: succeeds with empty stdout and stderr"
          When call get_filelist "$_ROOT" "*.spec.sh" '!spec' '!a/'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End
  End

  Describe "Given: specs in two directories with two names in one of them"
    Describe "When: a keep filter and an exclusion are given"
      Describe "Then: [T-01-01] - only the files passing both remain"
        It "[Normal] T-WDV-GFL-02: ANDs the exclusion with the keep filter"
          _make_files a/x.spec.sh a/z.spec.sh b/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" 'a/' '!z'
          The status should equal 0
          The output should equal "./a/x.spec.sh"
        End
      End
    End
  End

  Describe "Given: specs in three directories"
    Describe "When: two directories are excluded"
      Describe "Then: [T-01-01] - every exclusion applies"
        It "[Normal] T-WDV-GFL-03: removes the files of both excluded directories"
          _make_files a/x.spec.sh b/y.spec.sh c/w.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!b/' '!c/'
          The status should equal 0
          The output should equal "./a/x.spec.sh"
        End
      End
    End

    Describe "When: the exclusion is a regex without * or ?"
      Describe "Then: [T-01-02] - the regex is used as is"
        It "[Edge] T-WDV-GFL-18: removes the files of both alternatives"
          _make_files a/x.spec.sh b/y.spec.sh c/z.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!/(a|b)/'
          The status should equal 0
          The output should equal "./c/z.spec.sh"
        End
      End
    End
  End

  Describe "Given: specs and an exclusion that is not a valid regex"
    Describe "When: get_filelist is called"
      Describe "Then: [T-01-02] - the rg failure is reported"
        It "[Error] T-WDV-GFL-05: fails with the status of rg and lists nothing"
          _make_files a/x.spec.sh b/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!['
          The status should equal 2
          The output should equal ""
          The stderr should include "Error: rg filter"
        End
      End
    End
  End

  Describe "Given: a directory whose name holds a !"
    Describe "When: a filter holds a ! after its first character"
      Describe "Then: [T-01-03] - the ! is literal"
        It "[Edge] T-WDV-GFL-08: keeps the files matching the filter"
          _make_files 'a!b/x.spec.sh' c/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" 'a!b'
          The status should equal 0
          The output should equal "./a!b/x.spec.sh"
        End
      End
    End
  End

  Describe "Given: specs, one of them under node_modules"
    Describe "When: an exclusion is given"
      Describe "Then: [T-01-03] - node_modules stays excluded"
        It "[Edge] T-WDV-GFL-10: lists no spec under node_modules"
          _make_files a/x.spec.sh b/y.spec.sh node_modules/m/n.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!b/'
          The status should equal 0
          The output should equal "./a/x.spec.sh"
        End
      End
    End
  End

  Describe "Given: a spec inside dir and a spec outside it"
    Describe "When: the exclusion is a glob"
      Describe "Then: [T-01-01] - it matches like a keep filter and removes"
        It "[Normal] T-WDV-GFL-11: removes the files matching the glob exclusion"
          _make_files dir/a.spec.sh e/b.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!dir/*.spec.sh'
          The status should equal 0
          The output should equal "./e/b.spec.sh"
        End
      End
    End

    Describe "When: the exclusion is spelled the Windows way"
      Describe "Then: [T-01-01] - it removes the same files as dir/*"
        It "[Normal] T-WDV-GFL-14: removes the files under dir"
          _make_files dir/a.spec.sh e/b.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!.\dir\*.spec.sh'
          The status should equal 0
          The output should equal "./e/b.spec.sh"
        End
      End
    End

    Describe "When: a keep filter is spelled the Windows way"
      Describe "Then: [T-01-01] - the keep filter rule is unchanged"
        It "[Normal] T-WDV-GFL-15: lists the files under dir"
          _make_files dir/a.spec.sh e/b.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '.\dir\*.spec.sh'
          The status should equal 0
          The output should equal "./dir/a.spec.sh"
        End
      End
    End
  End

  Describe "Given: specs in dir and in a subdirectory of it"
    Describe "When: the exclusion uses backslashes"
      Describe "Then: [T-01-01] - the backslashes are read as /"
        It "[Normal] T-WDV-GFL-12: removes the files under the subdirectory"
          _make_files dir/sub/a.spec.sh dir/c.spec.sh
          # shellcheck disable=SC1003 # the trailing backslash is the input under test
          When call get_filelist "$_ROOT" "*.spec.sh" '!dir\sub\'
          The status should equal 0
          The output should equal "./dir/c.spec.sh"
          The stderr should equal ""
        End
      End
    End
  End

  Describe "Given: a spec whose name ends with the excluded name"
    Describe "When: the exclusion starts with ./"
      Describe "Then: [T-01-01] - the ./ is dropped and the regex is unanchored"
        It "[Normal] T-WDV-GFL-13: removes a name that holds the pattern"
          _make_files ab.spec.sh c.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!./b.spec.sh'
          The status should equal 0
          The output should equal "./c.spec.sh"
        End
      End
    End
  End

  Describe "Given: a spec nested two directories deep"
    Describe "When: the exclusion holds * before the file name"
      Describe "Then: [T-01-02] - * also matches /"
        It "[Edge] T-WDV-GFL-16: removes the nested file"
          _make_files a/b/c.spec.sh d/e.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!a/*.spec.sh'
          The status should equal 0
          The output should equal "./d/e.spec.sh"
        End
      End
    End
  End

  Describe "Given: specs with one and two character names"
    Describe "When: the exclusion holds ?"
      Describe "Then: [T-01-02] - ? matches one character"
        It "[Edge] T-WDV-GFL-17: removes only the one character name"
          _make_files dir/a.spec.sh dir/ab.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!dir/?.spec.sh'
          The status should equal 0
          The output should equal "./dir/ab.spec.sh"
        End
      End
    End
  End

  Describe "Given: unit and e2e specs in two packages"
    # Fixture shared by the cases below
    BeforeEach "_make_files a/unit/x.spec.sh a/unit/slow.spec.sh a/e2e/y.spec.sh b/unit/z.spec.sh b/e2e/w.spec.sh"

    Describe "When: a keep filter and two exclusions are given"
      Describe "Then: [T-01-01] - all of them are ANDed"
        It "[Normal] T-WDV-GFL-19: lists the spec passing the three filters"
          When call get_filelist "$_ROOT" "*.spec.sh" 'a/' '!e2e/' '!slow'
          The status should equal 0
          The output should equal "./a/unit/x.spec.sh"
        End
      End
    End

    Describe "When: two keep filters and an exclusion are given"
      Describe "Then: [T-01-01] - all of them are ANDed"
        It "[Normal] T-WDV-GFL-20: lists the spec passing the three filters"
          When call get_filelist "$_ROOT" "*.spec.sh" 'a/' 'unit/' '!slow'
          The status should equal 0
          The output should equal "./a/unit/x.spec.sh"
        End
      End
    End

    Describe "When: two exclusions are given without a keep filter"
      Describe "Then: [T-01-01] - all of them are ANDed"
        It "[Normal] T-WDV-GFL-21: lists the specs passing both exclusions"
          When call _sorted_filelist "$_ROOT" "*.spec.sh" '!e2e/' '!slow'
          The status should equal 0
          The line 1 of output should equal "./a/unit/x.spec.sh"
          The line 2 of output should equal "./b/unit/z.spec.sh"
          The lines of output should equal 2
        End
      End
    End

    Describe "When: only keep filters are given"
      Describe "Then: [T-01-02] - the result is as before"
        It "[Normal] T-WDV-GFL-22: lists the specs passing both keep filters"
          When call _sorted_filelist "$_ROOT" "*.spec.sh" 'a/' 'unit/'
          The status should equal 0
          The line 1 of output should equal "./a/unit/slow.spec.sh"
          The line 2 of output should equal "./a/unit/x.spec.sh"
          The lines of output should equal 2
        End
      End
    End

    Describe "When: exclusions come before and between the keep filters"
      Describe "Then: [T-01-03] - the order does not change the result"
        It "[Edge] T-WDV-GFL-23: lists the spec passing the four filters"
          When call get_filelist "$_ROOT" "*.spec.sh" '!slow' 'unit/' '!e2e/' 'a/'
          The status should equal 0
          The output should equal "./a/unit/x.spec.sh"
        End
      End
    End
  End

  Describe "Given: a spec and an exclusion that rg cannot parse"
    Describe "When: get_filelist is called"
      Describe "Then: [T-01-01] - the rg failure is reported"
        It "[Error] T-WDV-GFL-28: fails with the status of rg and lists nothing"
          _make_files a/x.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!('
          The status should equal 2
          The output should equal ""
          The stderr should include "Error: rg filter"
        End
      End
    End
  End

  Describe "Given: an rg that records the MSYS conversion setting of its filter calls"
    # Stub of `rg`: record MSYS2_ARG_CONV_EXCL of every call but the file listing, then run rg
    rg() {
      [[ $1 == --files ]] || printf '%s\n' "${MSYS2_ARG_CONV_EXCL-unset}" >> "${_ROOT}/rg-env.log"
      command rg "$@"
    }

    # The value inherited from the host would hide a missing setting
    BeforeEach 'unset MSYS2_ARG_CONV_EXCL'

    Describe "When: the exclusion starts with /"
      Describe "Then: [T-01-03] - the pattern is not converted to a Windows path"
        It "[Edge] T-WDV-GFL-29: runs the filter with the MSYS path conversion off"
          _make_files a/x.spec.sh b/y.spec.sh c/z.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!/(a|b)/'
          The status should equal 0
          The output should equal "./c/z.spec.sh"
          The contents of file "${_ROOT}/rg-env.log" should equal "*"
        End
      End
    End
  End

  Describe "Given: specs whose names hold the text of an rg option"
    Describe "When: the exclusion starts with -"
      Describe "Then: [T-01-03] - the - is part of the pattern"
        It "[Edge] T-WDV-GFL-30: removes only the names holding the pattern"
          _make_files a-e2e/x.spec.sh b/c2e.spec.sh d/y.spec.sh
          When call _sorted_filelist "$_ROOT" "*.spec.sh" '!-e2e'
          The status should equal 0
          The line 1 of output should equal "./b/c2e.spec.sh"
          The line 2 of output should equal "./d/y.spec.sh"
          The lines of output should equal 2
        End
      End
    End
  End

  Describe "Given: an exclusion filter without a pattern"
    Describe "When: the filter is a bare !"
      Describe "Then: [T-01-03] - the filter is rejected"
        It "[Error] T-WDV-GFL-31: fails with status 2 and names the filter"
          _make_files a/x.spec.sh b/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: exclusion filter without a pattern: !"
        End
      End
    End

    Describe "When: the filter is !./"
      Describe "Then: [T-01-03] - the filter is rejected"
        It "[Error] T-WDV-GFL-32: fails like a bare ! does"
          _make_files a/x.spec.sh b/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!./'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: exclusion filter without a pattern: !./"
        End
      End
    End

    Describe "When: an earlier exclusion has emptied the list"
      Describe "Then: [T-01-03] - the filter is rejected"
        It "[Error] T-WDV-GFL-33: fails although no file is left to filter"
          _make_files a/x.spec.sh b/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!spec' '!'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: exclusion filter without a pattern: !"
        End
      End
    End

    Describe "When: the search matches nothing"
      Describe "Then: [T-01-03] - the filter is rejected"
        It "[Error] T-WDV-GFL-34: fails although the list was never filled"
          _make_files a/x.txt
          When call get_filelist "$_ROOT" "*.spec.sh" '!'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: exclusion filter without a pattern: !"
        End
      End
    End
  End

  Describe "Given: an exported CDPATH naming another directory of the same name as the root"
    Describe "When: get_filelist is called with a relative root"
      Describe "Then: [T-01-03] - the root under the working directory is listed"
        It "[Edge] T-WDV-GFL-35: lists the files of that root only"
          _make_files pkg/x.spec.sh decoy/pkg/y.spec.sh
          When call _with_cdpath get_filelist pkg "*.spec.sh"
          The status should equal 0
          The output should equal "./x.spec.sh"
        End
      End
    End
  End

  Describe "Given: a spec under a directory written in [ ] and specs outside it"
    # Fixture shared by the cases below
    BeforeEach "_make_files '[id]/x.spec.sh' i/y.spec.sh d/z.spec.sh"

    Describe "When: the exclusion holds \\[ and \\]"
      Describe "Then: [T-01-03] - the brackets are literal"
        It "[Edge] T-WDV-GFL-36: removes only the directory written in [ ]"
          When call _sorted_filelist "$_ROOT" "*.spec.sh" '!\[id\]'
          The status should equal 0
          The line 1 of output should equal "./d/z.spec.sh"
          The line 2 of output should equal "./i/y.spec.sh"
          The lines of output should equal 2
        End
      End
    End
  End

  Describe "Given: a spec under a directory written in [ ] and specs a class would match"
    # Fixture shared by the cases below
    BeforeEach "_make_files '[id]/x.spec.sh' i/y.spec.sh d/z.spec.sh"

    Describe "When: the keep filter holds \\[ and \\]"
      Describe "Then: [T-01-03] - the brackets are literal"
        It "[Edge] T-WDV-GFL-37: lists only the directory written in [ ]"
          When call get_filelist "$_ROOT" "*.spec.sh" '\[id\]'
          The status should equal 0
          The output should equal "./[id]/x.spec.sh"
        End
      End
    End
  End

  Describe "Given: specs in three one-character directories"
    Describe "When: the keep filter holds an unescaped [ab]"
      Describe "Then: [T-01-03] - [ab] is a character class"
        It "[Edge] T-WDV-GFL-38: lists the specs under a and b"
          _make_files a/x.spec.sh b/y.spec.sh c/z.spec.sh
          When call _sorted_filelist "$_ROOT" "*.spec.sh" '/[ab]/'
          The status should equal 0
          The line 1 of output should equal "./a/x.spec.sh"
          The line 2 of output should equal "./b/y.spec.sh"
          The lines of output should equal 2
        End
      End
    End
  End

  Describe "Given: a spec under a directory written in [ ] and one outside it"
    Describe "When: the exclusion is only \\["
      Describe "Then: [T-01-03] - it is a pattern, not an empty exclusion"
        It "[Edge] T-WDV-GFL-39: removes the names holding ["
          _make_files '[id]/x.spec.sh' i/y.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!\['
          The status should equal 0
          The output should equal "./i/y.spec.sh"
          The stderr should equal ""
        End
      End
    End
  End

  Describe "Given: an exclusion holding \\[ that rg cannot parse"
    Describe "When: get_filelist is called"
      Describe "Then: [T-01-02] - the error names the pattern with the escape"
        It "[Error] T-WDV-GFL-40: reports the pattern as written"
          _make_files a/x.spec.sh
          When call get_filelist "$_ROOT" "*.spec.sh" '!\[('
          The status should equal 2
          The output should equal ""
          The stderr should include 'Error: rg filter \[( failed'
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
