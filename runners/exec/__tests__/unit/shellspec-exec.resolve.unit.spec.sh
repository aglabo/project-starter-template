#!/usr/bin/env bash
# src: runners/exec/__tests__/unit/shellspec-exec.resolve.unit.spec.sh
# @(#) : BDD unit tests for the target resolution of shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# --- internal helpers ---
# @description Run resolve_spec_files (loaded by Include) in a subshell with get_spec_files redefined
# @arg $1 string Body of the get_spec_files stub
# @arg $@ Arguments of resolve_spec_files
# @stdout status=<N> files=<comma-joined RESOLVED_SPEC_FILES> unknown=<UNKNOWN_SPEC_ARG>
shx_resolve() {
  local __body="$1"
  shift
  (
    eval "get_spec_files() { ${__body}; }"
    local status=0
    resolve_spec_files "$@" || status=$?
    local IFS=,
    printf 'status=%s files=%s unknown=%s\n' "$status" "${RESOLVED_SPEC_FILES[*]-}" "$UNKNOWN_SPEC_ARG"
  )
}

# @description Build the spec tree under a temporary SPEC_SEARCH_ROOT
setup_spec_tree() {
  unset SHELLSPEC_KEEP_DIR
  make_fixture_dir || return
  (
    cd "$FIXTURE_DIR" || exit
    mkdir -p specs/sub with_nm/node_modules other empty
    touch specs/a.unit.spec.sh specs/sub/b.unit.spec.sh specs/helper.sh \
      with_nm/d.unit.spec.sh with_nm/node_modules/x.unit.spec.sh \
      other/c.unit.spec.sh empty/helper.sh
  ) || return
  # shellcheck disable=SC2034 # Read by resolve_spec_files()
  SPEC_SEARCH_ROOT="$FIXTURE_DIR"
}

# @description Keep directory arguments as they are
use_keep_dir() {
  # shellcheck disable=SC2034 # Read by resolve_spec_files()
  SHELLSPEC_KEEP_DIR=1
}

# --- test body ---
# @description resolve_spec_files turns the targets into spec files.
#              Failures are reported through the exit code and globals only; main() writes the messages.
Describe "T-EXE-RSF: resolve_spec_files()"
  BeforeEach 'unset INTEGRATION_TEST' 'SKIP_INTEGRATION_TESTS=1' 'setup_temp_specs'
  AfterEach 'teardown_temp_specs'

  Describe "Given: spec files and globs"
    Describe "When: resolve_spec_files is called"
      Describe "Then: [T-01-01] - keeps the targets in argument order"
        It '[Normal] T-EXE-RSF-01: returns spec file unchanged for foo.spec.sh'
          When call resolve_spec_files 'foo.spec.sh'
          The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh'
          The status should be success
        End

        # A glob also ends in .spec.sh, so it must not be taken for a literal spec file
        It '[Normal] T-EXE-RSF-02: expands glob pattern runners/libs/__tests__/unit/*.spec.sh'
          When call resolve_spec_files 'runners/libs/__tests__/unit/*.spec.sh'
          The value "${RESOLVED_SPEC_FILES[*]}" should equal 'runners/libs/__tests__/unit/get-filelist.unit.spec.sh'
          The status should be success
        End

        It '[Normal] T-EXE-RSF-03: keeps every spec file when several are given'
          When call resolve_spec_files 'foo.spec.sh' 'bar.spec.sh'
          The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh bar.spec.sh'
          The status should be success
        End

        It '[Normal] T-EXE-RSF-04: mixes spec files and globs in argument order'
          When call resolve_spec_files 'foo.spec.sh' 'runners/libs/__tests__/unit/*.spec.sh'
          The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh runners/libs/__tests__/unit/get-filelist.unit.spec.sh'
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - records a glob that matches nothing"
        It '[Error] T-EXE-RSF-14: records a glob that matches nothing and keeps the other targets'
          When call resolve_spec_files 'foo.spec.sh' 'runners/libs/__tests__/unit/nonexistent*.spec.sh'
          The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh'
          The value "${UNMATCHED_SPEC_GLOBS[*]}" should equal 'runners/libs/__tests__/unit/nonexistent*.spec.sh'
          The stderr should be blank
          The status should be success
        End
      End
    End
  End

  Describe "Given: a test type"
    Describe "When: resolve_spec_files is called"
      Describe "Then: [T-01-03] - expands it into its spec files"
        It '[Normal] T-EXE-RSF-06: expands unit to unit spec files'
          When call resolve_spec_files 'unit'
          The value "${RESOLVED_SPEC_FILES[*]}" should include '__tests__/unit'
          The status should be success
        End

        It '[Normal] T-EXE-RSF-07: sets SKIP_INTEGRATION_TESTS=0 for system'
          When call resolve_spec_files 'system'
          The variable SKIP_INTEGRATION_TESTS should equal '0'
          The value "${RESOLVED_SPEC_FILES[*]}" should include '__tests__/system'
          The status should be success
        End

        # Verify that a type name resolves to `__tests__/<type>/`
        It '[Normal] T-EXE-RSF-08: expands functional to the functional spec'
          When call resolve_spec_files 'functional'
          The value "${RESOLVED_SPEC_FILES[*]}" should include '__tests__/functional'
          The status should be success
        End

        # T-EXE-RSF-06 checks the resolved result; this one checks stderr.
        # Guards against a regression where an unresolved type emits a "No spec files found" warning
        It '[Normal] T-EXE-RSF-09: leaves stderr silent when unit specs are found'
          When call resolve_spec_files 'unit'
          The value "${#RESOLVED_SPEC_FILES[@]}" should not equal '0'
          The stderr should be blank
        End
      End

      Describe "Then: [T-01-04] - succeeds with nothing when no spec has the type"
        # The fixture has no e2e directory (intentionally omitted by runners/libs/__tests__/spec_helper.sh)
        It '[Error] T-EXE-RSF-13: succeeds silently with an empty result when no spec matches the type'
          When call resolve_spec_files 'e2e'
          The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
          The stderr should be blank
          The status should be success
        End
      End
    End
  End

  Describe "Given: an argument that cannot be resolved"
    Describe "When: resolve_spec_files is called"
      Describe "Then: [T-01-05] - fails without writing to stderr"
        # Failures are reported through the exit code and globals only; main() writes the messages
        It '[Error] T-EXE-RSF-10: returns 2 and records an unknown test type without writing to stderr'
          When call resolve_spec_files 'unknowntype'
          The variable UNKNOWN_SPEC_ARG should equal 'unknowntype'
          The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
          The stderr should be blank
          The status should equal 2
        End

        It '[Error] T-EXE-RSF-11: returns 1 for missing arguments without writing to stderr'
          When call resolve_spec_files
          The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
          The stderr should be blank
          The status should equal 1
        End

        It '[Error] T-EXE-RSF-12: rejects a non-spec argument that follows a spec file'
          When call resolve_spec_files 'foo.spec.sh' 'unit'
          The variable UNKNOWN_SPEC_ARG should equal 'unit'
          The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
          The stderr should be blank
          The status should equal 2
        End
      End
    End
  End

  Describe "Given: a result left by a previous call"
    Describe "When: resolve_spec_files is called again"
      Describe "Then: [T-01-06] - clears it first"
        # _resolve_spec_paths only appends, so resolve_spec_files must clear a previous result first
        It '[Normal] T-EXE-RSF-05: drops a previous result'
          RESOLVED_SPEC_FILES=('stale.spec.sh')
          When call resolve_spec_files 'foo.spec.sh'
          The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh'
          The status should be success
        End

        # Error state from a previous call must not leak into the next one
        It '[Edge] T-EXE-RSF-15: clears UNKNOWN_SPEC_ARG and UNMATCHED_SPEC_GLOBS from a previous call'
          UNKNOWN_SPEC_ARG='stale'
          UNMATCHED_SPEC_GLOBS=('stale*.spec.sh')
          When call resolve_spec_files 'foo.spec.sh'
          The variable UNKNOWN_SPEC_ARG should equal ''
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should equal '0'
          The status should be success
        End
      End
    End
  End

  Describe "Given: a stubbed listing"
    Describe "When: get_spec_files succeeds or fails behind a test type"
      Describe "Then: [T-01-07] - passes the outcome on"
        # Status of the listing behind a test type, with get_spec_files stubbed
        It "[Normal] T-EXE-RSF-16: status 0, the spec is in RESOLVED_SPEC_FILES"
          When call shx_resolve "echo ${_SHX_SPEC}" unit
          The output should eq "status=0 files=${_SHX_SPEC} unknown="
        End

        It "[Error] T-EXE-RSF-17: status 3, RESOLVED_SPEC_FILES and UNKNOWN_SPEC_ARG empty"
          When call shx_resolve 'return 2' unit
          The output should eq "status=3 files= unknown="
        End
      End
    End
  End
End

# @description Resolution of spec file, glob and directory arguments.
Describe "T-EXE-SPE: _resolve_spec_paths"

  BeforeEach 'setup_spec_tree'
  AfterEach 'cleanup_fixture_dir'

  Describe "Given: a spec tree under SPEC_SEARCH_ROOT"
    Describe "When: a directory is named in the default mode"
      Describe "Then: [T-01-01] - expands the directory into its spec files"
        It "[Normal] T-EXE-SPE-01: expands recursively and skips non-spec files"
          When call resolve_spec_files specs
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/a.unit.spec.sh specs/sub/b.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-EXE-SPE-02: excludes spec files under node_modules"
          When call resolve_spec_files with_nm
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "with_nm/d.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-EXE-SPE-03: expands when SHELLSPEC_KEEP_DIR is not exactly 1"
          # shellcheck disable=SC2034 # Read by resolve_spec_files()
          SHELLSPEC_KEEP_DIR=0
          When call resolve_spec_files specs
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/a.unit.spec.sh specs/sub/b.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-EXE-SPE-04: keeps argument order between glob, directory and spec file"
          When call resolve_spec_files 'other/*.spec.sh' specs z.unit.spec.sh
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq \
            "other/c.unit.spec.sh specs/a.unit.spec.sh specs/sub/b.unit.spec.sh z.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End
      End
    End

    Describe "When: a directory is named with SHELLSPEC_KEEP_DIR=1"
      Describe "Then: [T-01-02] - keeps the directory as one element"
        BeforeEach 'use_keep_dir'

        It "[Normal] T-EXE-SPE-05: appends the directory without expanding it"
          When call resolve_spec_files specs
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Normal] T-EXE-SPE-06: keeps argument order between glob, directory and spec file"
          When call resolve_spec_files 'other/*.spec.sh' specs z.unit.spec.sh
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "other/c.unit.spec.sh specs z.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End
      End
    End

    Describe "When: an argument is neither a spec file, a glob nor a directory"
      Describe "Then: [T-01-03] - returns 2 and sets UNKNOWN_SPEC_ARG"
        It "[Error] T-EXE-SPE-07: rejects a nonexistent path"
          When call resolve_spec_files missing
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "missing"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-EXE-SPE-08: rejects an existing non-spec file"
          When call resolve_spec_files specs/helper.sh
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "specs/helper.sh"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-EXE-SPE-09: rejects an empty string instead of resolving SPEC_SEARCH_ROOT"
          When call resolve_spec_files ""
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq ""
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-EXE-SPE-10: rejects a directory found only in the current directory"
          When call resolve_spec_files runners
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "runners"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End

        It "[Error] T-EXE-SPE-11: rejects a current-directory-only directory in keep mode"
          use_keep_dir
          When call resolve_spec_files runners
          The status should eq 2
          The variable UNKNOWN_SPEC_ARG should eq "runners"
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
        End
      End
    End

    Describe "When: a directory holds no spec file or is written with backslashes"
      Describe "Then: [T-01-04] - resolves the directory at its boundaries"
        It "[Edge] T-EXE-SPE-12: records a directory holding no spec file as unmatched"
          When call resolve_spec_files empty
          The status should be success
          The value "${#RESOLVED_SPEC_FILES[@]}" should eq 0
          The value "${UNMATCHED_SPEC_GLOBS[*]}" should eq "empty"
        End

        It "[Edge] T-EXE-SPE-13: keeps a directory holding no spec file as is in keep mode"
          use_keep_dir
          When call resolve_spec_files empty
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "empty"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Edge] T-EXE-SPE-14: expands a backslash-separated directory with forward slashes"
          When call resolve_spec_files 'specs\sub'
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/sub/b.unit.spec.sh"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End

        It "[Edge] T-EXE-SPE-15: keeps a backslash-separated directory with forward slashes"
          use_keep_dir
          When call resolve_spec_files 'specs\sub'
          The status should be success
          The value "${RESOLVED_SPEC_FILES[*]}" should eq "specs/sub"
          The value "${#UNMATCHED_SPEC_GLOBS[@]}" should eq 0
        End
      End
    End
  End
End
