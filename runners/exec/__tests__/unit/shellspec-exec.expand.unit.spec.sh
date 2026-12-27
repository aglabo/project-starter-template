#!/usr/bin/env bash
# src: runners/exec/__tests__/unit/shellspec-exec.expand.unit.spec.sh
# @(#) : BDD unit tests for the spec file listing of shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# --- internal helpers ---
# Total number of spec files in the fixture built by setup_temp_specs()
# (unit 6 / integration 1 / system 1 / functional 1)
_FIXTURE_SPEC_COUNT=9

# @description Point SPEC_SEARCH_ROOT at a tree of one example, keeping the previous value.
# @arg $1 string Root of the tree
# @set _ORIG_ROOT string Previous SPEC_SEARCH_ROOT
# @set SPEC_SEARCH_ROOT string Root of the tree
use_search_root() {
  _ORIG_ROOT="${SPEC_SEARCH_ROOT:-}"
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="$1"
}

# @description Build a private tree holding both a real spec root (pkg/__tests__/unit)
#              and a decoy directory whose name merely ends in __tests__. The shared
#              fixture cannot be used here: it is read-only for every example in the run
# @set _TREE_ROOT string Root of the tree
# @set SPEC_SEARCH_ROOT string Root of the tree
setup_decoy_tree() {
  make_temp_dir _TREE_ROOT || return 1
  mkdir -p "${_TREE_ROOT}/not__tests__/unit" "${_TREE_ROOT}/pkg/__tests__/unit"
  touch "${_TREE_ROOT}/not__tests__/unit/decoy.spec.sh" "${_TREE_ROOT}/pkg/__tests__/unit/real.spec.sh"
  use_search_root "$_TREE_ROOT"
}

# @description Build a private tree whose spec files all sit three levels deep, both
#              inside node_modules (direct and nested) and outside it, including a
#              directory whose name merely contains node_modules
#              The shared fixture holds no node_modules
# @set _TREE_ROOT string Root of the tree
# @set SPEC_SEARCH_ROOT string Root of the tree
setup_node_modules_tree() {
  make_temp_dir _TREE_ROOT || return 1
  local path
  for path in \
    node_modules/dep/a.unit.spec.sh \
    pkg/node_modules/b.unit.spec.sh \
    pkg/tests/c.unit.spec.sh \
    my_node_modules/dep/d.unit.spec.sh; do
    mkdir -p "${_TREE_ROOT}/${path%/*}"
    touch "${_TREE_ROOT}/${path}"
  done
  use_search_root "$_TREE_ROOT"
}

# @description Restore SPEC_SEARCH_ROOT and remove the tree of the example.
# @noargs
teardown_search_tree() {
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="${_ORIG_ROOT:-}"
  remove_temp_dir _TREE_ROOT
}

# --- test body ---
# @description get_spec_files lists the spec files of a test type.
Describe "T-EXE-GSF: get_spec_files()"
  Describe "Given: the shared spec fixture"
    BeforeEach 'setup_temp_specs'
    AfterEach 'teardown_temp_specs'

    Describe "When: get_spec_files is called with a test type"
      Describe "Then: [T-01-01] - lists the spec files of that type"
        It '[Normal] T-EXE-GSF-01: returns spec files under __tests__/ for all'
          When call get_spec_files 'all'
          The output should include '.spec.sh'
          The status should be success
        End

        It '[Normal] T-EXE-GSF-02: returns only unit spec files for unit'
          When call get_spec_files 'unit'
          The output should include '__tests__/unit'
          The status should be success
        End

        It '[Normal] T-EXE-GSF-03: does not include integration files for unit'
          When call get_spec_files 'unit'
          The output should not include '__tests__/integration'
        End

        # Verify that a type name resolves to `__tests__/<type>/`
        It '[Normal] T-EXE-GSF-07: returns the functional spec for functional'
          When call get_spec_files 'functional'
          The output should include '__tests__/functional'
          The status should be success
        End

        It '[Normal] T-EXE-GSF-08: collects unit specs from nested __tests__ roots'
          When call get_spec_files 'unit'
          The output should include 'subcommands/__tests__/unit'
          The status should be success
        End

        It '[Normal] T-EXE-GSF-09: returns every fixture spec for all'
          When call get_spec_files 'all'
          The lines of output should equal "$_FIXTURE_SPEC_COUNT"
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - prints paths with \"/\" only"
        It '[Normal] T-EXE-GSF-06: output paths do not contain backslashes'
          When call get_spec_files 'all'
          # shellcheck disable=SC1003
          The output should not include '\'
        End
      End
    End

    Describe "When: get_spec_files is called with a filter"
      Describe "Then: [T-01-03] - lists the matching spec files"
        It '[Normal] T-EXE-GSF-04: filters by glob pattern init* for unit'
          When call get_spec_files 'unit' 'init*'
          The output should include 'init'
          The status should be success
        End

        It '[Normal] T-EXE-GSF-05: filters by exact name kv-store for unit'
          When call get_spec_files 'unit' 'kv-store'
          The output should include 'kv-store'
          The status should be success
        End
      End
    End
  End

  Describe "Given: a directory that merely ends in __tests__"
    BeforeEach 'setup_decoy_tree'
    AfterEach 'teardown_search_tree'

    Describe "When: get_spec_files is called for all"
      Describe "Then: [T-01-04] - collects only real __tests__ roots"
        It '[Edge] T-EXE-GSF-10: collects the real __tests__ root for all'
          When call get_spec_files 'all'
          The output should include 'pkg/__tests__/unit/real.spec.sh'
          The status should be success
        End

        # A directory that merely ends with `__tests__` is not a test root
        It '[Edge] T-EXE-GSF-11: skips a directory that merely ends in __tests__'
          When call get_spec_files 'all'
          The output should not include 'decoy.spec.sh'
        End
      End
    End
  End
End

# @description expand_spec_glob expands a glob of spec files under SPEC_SEARCH_ROOT.
Describe "T-EXE-ESG: expand_spec_glob()"
  BeforeEach 'setup_temp_specs'
  AfterEach 'teardown_temp_specs'

  Describe "Given: the shared spec fixture"
    Describe "When: expand_spec_glob is called"
      Describe "Then: [T-01-01] - prints the matching spec files"
        It '[Normal] T-EXE-ESG-01: returns matching spec files for runners/libs/__tests__/unit/*.spec.sh'
          When call expand_spec_glob 'runners/libs/__tests__/unit/*.spec.sh'
          The output should include '.spec.sh'
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - prints nothing when no file matches"
        # Reporting the unmatched glob is main()'s job, so the expansion itself stays silent
        It '[Error] T-EXE-ESG-02: exits with 0 and prints nothing for non-matching glob'
          When call expand_spec_glob 'runners/libs/__tests__/unit/nonexistent*.spec.sh'
          The output should be blank
          The stderr should be blank
          The status should be success
        End
      End
    End
  End

  Describe "Given: a tree with node_modules directories"
    BeforeEach 'setup_node_modules_tree'
    AfterEach 'teardown_search_tree'

    Describe "When: expand_spec_glob is called"
      Describe "Then: [T-01-03] - omits the files under node_modules"
        # Only a path element exactly equal to node_modules is excluded.
        # The order of the matches is not part of the contract, so it is not asserted
        It '[Edge] T-EXE-ESG-03: omits matches under direct and nested node_modules only'
          When call expand_spec_glob '*/*/*.spec.sh'
          The output should include 'my_node_modules/dep/d.unit.spec.sh'
          The output should include 'pkg/tests/c.unit.spec.sh'
          The lines of output should equal 2
          The status should be success
        End
      End
    End
  End
End
