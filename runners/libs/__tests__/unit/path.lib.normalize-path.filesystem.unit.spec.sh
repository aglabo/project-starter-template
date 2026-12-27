#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/path.lib.normalize-path.filesystem.unit.spec.sh
# @(#) : BDD unit tests for normalize_path() of path.lib.sh with links and existing files
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The single-quoted strings are expanded later, by ShellSpec, a child shell or the library
# shellcheck disable=SC2016

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# init-vars.lib.sh sources path.lib.sh. --no-finalize, as the fixtures set SCRIPT_ROOT
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

# --- internal helpers ---
# @description Make <fixture>/allowed/real/deep and <fixture>/outside, then the links alias -> allowed,
#              allowed/link -> allowed/real, allowed/deeplink -> allowed/real/deep and
#              allowed/outlink -> outside.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_links() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/outside"
  make_link "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/alias"
  make_link "${FIXTURE_DIR}/allowed/real" "${FIXTURE_DIR}/allowed/link"
  make_link "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/allowed/deeplink"
  make_link "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink"
}

# @description Succeed when a name holding "\" or ending with a newline cannot be created.
# @noargs
# @exitcode 0 Such a name cannot be created
# @exitcode 1 Such names are created in FIXTURE_DIR
no_odd_name() {
  ! mkdir "${FIXTURE_DIR}/probe\\x" "${FIXTURE_DIR}/probe"$'\n' 2>/dev/null
}

# @description Make <fixture>/dir/sub and the file <fixture>/dir/file.md.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_dir() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/dir/sub"
  : >"${FIXTURE_DIR}/dir/file.md"
}

# @description Call normalize_path where the realpath command cannot be found.
# @arg $@ string Arguments of normalize_path
# @stdout Output of normalize_path
# @exitcode * Exit status of normalize_path
without_realpath() {
  local PATH=/nonexistent
  normalize_path "$@"
}

# @description Define a stub of realpath that fails for FAIL_PATH only.
# @noargs
# @exitcode 0 The stub is defined
stub_failing_realpath() {
  realpath() {
    [[ $4 != "$FAIL_PATH" ]] || return 1
    command realpath "$@"
  }
}

# @description Define a realpath that logs its arguments to <fixture>/realpath.log, then runs the
#              command.
# @noargs
# @exitcode 0 The spy is defined
spy_realpath() {
  # shellcheck disable=SC2329 # called by the library under test
  realpath() {
    printf '%s\n' "$*" >>"${FIXTURE_DIR}/realpath.log"
    command realpath "$@"
  }
}

# @description Print each logged call that is not "-m -s -- <path without a leading //>".
# @noargs
# @stdout The offending calls, one per line
bad_realpath_calls() {
  local line
  while IFS= read -r line; do
    [[ $line == "-m -s -- "* && $line != "-m -s -- //"* ]] || printf '%s\n' "$line"
  done <"${FIXTURE_DIR}/realpath.log"
}

# @description Make the link <fixture>/allowed/outlink -> <fixture>/outside, and make uname answer
#              as WSL.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_slash_link() {
  make_fixture_dir || return
  mkdir "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/outside"
  make_link "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink"
  use_wsl_uname
}

# @description Make <fixture>/real/proj and the link <fixture>/link -> <fixture>/real, and use the
#              project through the link.
# @noargs
# @set FIXTURE_DIR string Fixture directory
# @set PROJECT_ROOT string Project path through the link
setup_linked_project() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/real/proj"
  make_link "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/link"
  PROJECT_ROOT="${FIXTURE_DIR}/link/proj"
  init_path_environ
}

# --- test body ---
# @description normalize_path prints the bash form of a path that is in an allowed directory, and rejects any
#              other. Scenarios: default and --allow directories, names, links, realpath failures, UNC and
#              drive paths per shell, and unusable values.
Describe "T-LIB-PTH: normalize_path"
  BeforeEach 'setup_path_environ'

  Describe "Given: directory links under a temporary directory"
    BeforeEach 'setup_links'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path through a link"
      Describe "Then: [T-01-01] - prints the link name, without following it"
        It '[Normal] T-LIB-PTH-52: accepts a link inside the allowed directory'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/link/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-53: accepts a path under an allowed directory that is a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/alias/a.md" --allow "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path that needs care before realpath"
      Describe "Then: [T-01-02] - resolves \".\" and \"..\" as text"
        It '[Edge] T-LIB-PTH-55: keeps the missing rest below a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/link/new/sub/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/new/sub/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PTH-56: applies ".." to the link name, not to its target'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/deeplink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path through a link that points outside"
      Describe "Then: [T-02-01] - accepts an existing file below the link"
        It '[Normal] T-LIB-PTH-57: accepts the path under the link name'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/outside/a.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-02-02] - accepts a missing rest below the link"
        It '[Edge] T-LIB-PTH-58: accepts a missing directory and file below the link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/none/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/none/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path that leaves the directory through a link"
      Describe "Then: [T-02-03] - accepts the path, as the link is not read"
        It '[Normal] T-LIB-PTH-99: accepts a dangling link whose target is outside'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          ln -s "${FIXTURE_DIR}/outside/none.md" "${FIXTURE_DIR}/allowed/leak.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/leak.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/leak.md"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-98: applies ".." to the name of a link that points outside'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path through a file link or a dangling link"
      Describe "Then: [T-03-01] - judges a link by its own name"
        It "[Normal] T-LIB-PTH-59: accepts a file link that points outside"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/outside.md"
          ln -s "${FIXTURE_DIR}/outside.md" "${FIXTURE_DIR}/allowed/f.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/f.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/f.md"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PTH-60: prints the name of a file link that points inside"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/allowed/real/t.md"
          ln -s "${FIXTURE_DIR}/allowed/real/t.md" "${FIXTURE_DIR}/allowed/in.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/in.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/in.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-04-01] - judges a link without a target by its own name"
        It "[Normal] T-LIB-PTH-61: accepts a dangling link by its name"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          ln -s "${FIXTURE_DIR}/allowed/none.md" "${FIXTURE_DIR}/allowed/dangling.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/dangling.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/dangling.md"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PTH-62: accepts a dangling link used as a directory"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          ln -s "${FIXTURE_DIR}/allowed/none" "${FIXTURE_DIR}/allowed/gone"
          When call normalize_path "${FIXTURE_DIR}/allowed/gone/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/gone/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: a name holds \"\\\" or a newline"
      Describe "Then: [T-05-01] - judges the names the path is written with"
        It '[Error] T-LIB-PTH-87: rejects a resolved name that holds "\"'
          # shellcheck disable=SC2329 # called by the library under test
          realpath() { printf '%s\n' "${FIXTURE_DIR}/odd\\x"; }
          When call normalize_path "${FIXTURE_DIR}/f" --allow "$FIXTURE_DIR"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/f"
        End

        It '[Error] T-LIB-PTH-88: rejects a path whose own name holds a newline'
          When call normalize_path "${FIXTURE_DIR}/allowed/a"$'\n'"b" --allow "${FIXTURE_DIR}/allowed"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/allowed/a"$'\n'"b"
        End

        It '[Normal] T-LIB-PTH-89: reads an allowed link by its name, not by a target holding "\\"'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          Skip if "such a name cannot be created" no_odd_name
          mkdir "${FIXTURE_DIR}/allowed\real"
          ln -s "${FIXTURE_DIR}/allowed\real" "${FIXTURE_DIR}/odd"
          When call normalize_path "${FIXTURE_DIR}/odd/a.md" --allow "${FIXTURE_DIR}/odd"
          The status should be success
          The output should eq "${FIXTURE_DIR}/odd/a.md"
          The stderr should eq ""
        End

        # _path_is_plain rejects the whole --allow value before it is split into lines
        It '[Error] T-LIB-PTH-90: fails for an --allow value that holds a newline'
          When call normalize_path "${FIXTURE_DIR}/a.md" --allow "/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
        End
      End
    End
  End

  Describe "Given: an existing directory under a temporary directory"
    BeforeEach 'setup_dir' 'spy_realpath'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called and realpath cannot resolve the path or a directory"
      Describe "Then: [T-01-01] - rejects the path"
        It "[Error] T-LIB-PTH-63: rejects the path when realpath is missing"
          When call without_realpath "${FIXTURE_DIR}/dir/./sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/./sub/a.md"
        End

        It "[Error] T-LIB-PTH-64: rejects the path when realpath fails on the path only"
          FAIL_PATH="${FIXTURE_DIR}/dir/sub/a.md"
          stub_failing_realpath
          When call normalize_path "${FIXTURE_DIR}/dir/sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/sub/a.md"
        End

        It "[Error] T-LIB-PTH-65: leaves out an allowed directory that realpath fails on"
          FAIL_PATH="${FIXTURE_DIR}/dir"
          stub_failing_realpath
          When call normalize_path "${FIXTURE_DIR}/dir/sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/sub/a.md"
        End
      End
    End

    Describe "When: normalize_path is called with a local path"
      Describe "Then: [T-01-01] - gives realpath -m -s no UNC path"
        It "[Normal] T-LIB-PTH-66: accepts a missing file under an existing directory"
          When call normalize_path "${FIXTURE_DIR}/dir/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End

        It "[Normal] T-LIB-PTH-67: accepts a path and a directory that do not exist"
          # shellcheck disable=SC2034 # read by the library under test
          PROJECT_ROOT='/base/dir'
          init_path_environ
          When call normalize_path "sub/a.md" --allow "/base/dir"
          The status should be success
          The output should eq "/base/dir/sub/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a UNC path or directory"
      Describe "Then: [T-01-02] - keeps a UNC path as a string"
        It "[Normal] T-LIB-PTH-68: accepts a UNC path that does not exist"
          When call normalize_path "//server/share/dir/a.md" --allow "//server/share/dir"
          The status should be success
          The output should eq "//server/share/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End

        It "[Normal] T-LIB-PTH-69: keeps // of a directory that exists"
          When call normalize_path "/${FIXTURE_DIR}/dir/a.md" --allow "/${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "/${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End
      End
    End

    Describe "When: normalize_path is called with a UNC path or directory outside the allowed one"
      Describe "Then: [T-01-03] - rejects the path without realpath on //"
        It "[Error] T-LIB-PTH-70: rejects a UNC path outside a UNC directory"
          When call normalize_path "//server/other/a.md" --allow "//server/share"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //server/other/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End

        It "[Error] T-LIB-PTH-71: rejects a UNC path under a local directory"
          When call normalize_path "/${FIXTURE_DIR}/dir/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End

        It "[Error] T-LIB-PTH-72: rejects a local path under a UNC directory"
          When call normalize_path "${FIXTURE_DIR}/dir/a.md" --allow "/${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with an existing regular file"
      Describe "Then: [T-01-04] - resolves an existing file"
        It "[Edge] T-LIB-PTH-73: accepts an existing file"
          When call normalize_path "${FIXTURE_DIR}/dir/file.md" --allow "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/file.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End
  End

  Describe "Given: a link that points outside the allowed directory, and paths written with //"
    BeforeEach 'setup_slash_link'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called on WSL"
      Describe "Then: [T-06-03] - reads // as a local path and keeps the link name"
        It '[Normal] T-LIB-PTH-35: accepts a // path under a // --allow directory'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/outlink"
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md" --allow "/${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-36: accepts it when the allowed directory comes from a // TEMP'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/outlink"
          # shellcheck disable=SC2034 # read by the library under test
          TEMP="/${FIXTURE_DIR}/allowed"
          init_path_environ
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a project used under a linked directory"
    BeforeEach 'setup_linked_project'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a relative path"
      Describe "Then: [T-06-04] - accepts it under the link name"
        It '[Normal] T-LIB-PTH-37: accepts a path of a tree reached through a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call normalize_path 'a.md'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End
      End
    End
  End
End
