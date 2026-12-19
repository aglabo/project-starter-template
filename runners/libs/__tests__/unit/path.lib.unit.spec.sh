#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/path.lib.unit.spec.sh
# @(#) : BDD unit tests for path.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# path.lib.unit.spec.sh - BDD spec for path.lib.sh

# --- Test infrastructure -----------------------------------------------------

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# --- Target under test -------------------------------------------------------

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/path.lib.sh"

# --- Test body ---------------------------------------------------------------

#
# Path utility lib
#
Describe 'path.lib.sh'
  #
  # Convert a path to the bash form. Only absolute paths without "." and ".." are accepted
  #
  Describe 'T-LIB-TBP: _to_bash_path()'
    Describe 'When: Normal cases'
      Parameters
        '01' 'z:/tmp' '/z/tmp'
        '02' 'Z:\tmp\' '/z/tmp'
        '03' 'C:\Users\John Smith\.config' '/c/Users/John Smith/.config'
        '04' '/home//user/' '/home/user'
        '05' '\\server\share' '//server/share'
      End

      It "[Normal] T-LIB-TBP-$1: prints the bash form"
        When call _to_bash_path "$2"
        The output should equal "$3"
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '06' ''
        '07' 'relative/dir'
        '08' 'C:'
        '09' 'C:tmp'
        '10' '/a/./b'
        '11' '/a/../b'
        '12' 'C:\a\..'
        '13' './a'
      End

      It "[Error] T-LIB-TBP-$1: rejects a path that is relative or holds \".\" or \"..\""
        When call _to_bash_path "$2"
        The output should equal ""
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      Parameters
        '14' '/' '/'
        '15' 'C:\' '/c'
        '16' '/a/..b/.config' '/a/..b/.config'
        '17' '/C/Work' '/c/Work'
        '18' '/C' '/c'
        '19' '/Cx/Work' '/Cx/Work'
      End

      It "[Edge] T-LIB-TBP-$1: keeps the root and names that only contain dots partly"
        When call _to_bash_path "$2"
        The output should equal "$3"
        The status should be success
      End
    End
  End

  #
  # Register only the variables whose value can be converted
  #
  Describe 'T-LIB-IPE: init_path_environ()'
    _setup_environ_fixture() {
      export HOME='C:\Users\user'
      export TEMP='w:/temp'
      export TMP=''
      export XDG_CONFIG_HOME='relative/config'
      export PROJECT_ROOT='/work/../project'
      SCRIPT_ROOT='/work/runners'
      init_path_environ
    }
    Before '_setup_environ_fixture'

    _print_path_environ() {
      local __name
      for __name in XDG_CONFIG_HOME HOME TEMP TMP ProjectRoot ScriptRoot; do
        if [[ -v PATH_ENVIRON[$__name] ]]; then
          printf '%s=%s\n' "$__name" "${PATH_ENVIRON[$__name]}"
        fi
      done
    }

    It '[Normal] T-LIB-IPE-01: registers only the usable values, in the bash form'
      When call _print_path_environ
      The line 1 of output should equal 'HOME=/c/Users/user'
      The line 2 of output should equal 'TEMP=/w/temp'
      The line 3 of output should equal 'ScriptRoot=/work/runners'
      The lines of output should equal 3
    End

    It '[Normal] T-LIB-IPE-02: is called by init_vars()'
      PATH_ENVIRON=()
      When call init_vars "${SHELLSPEC_PROJECT_ROOT}/runners/x.sh"
      The value "${PATH_ENVIRON[HOME]}" should equal '/c/Users/user'
    End
  End

  #
  # Accept only allow-listed names in a bash path. Prints nothing
  #
  Describe 'T-LIB-ISP: _is_safe_path()'
    Describe 'When: Normal cases'
      Parameters
        '01' '/c/work/runners/libs/path.lib.sh'
        '02' '/c/work/.github/workflows/ci.yaml'
        '03' '/c/Users/John Smith/.config'
        '04' '//server/share/file.txt'
        '05' '/'
      End

      It "[Normal] T-LIB-ISP-$1: succeeds silently for a path of allowed names"
        When call _is_safe_path "$2"
        The output should equal ""
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '06' '/a/ dir/tool.yaml'
        '07' '/a/dir /tool.yaml'
        '08' '/a;b/tool.yaml'
        '09' '/dir/a..b'
        '10' '/my  dir/tool.yaml'
        '11' '/foo./tool.yaml'
        '12' $'/a\nb/tool.yaml'
        '13' ''
        '14' '/c/C:/tool.yaml'
        '15' '/dir/設定.yaml'
        '16' '/Program Files (x86)/tool.yaml'
        '17' '/a/../b'
      End

      It "[Error] T-LIB-ISP-$1: fails silently for a path with a name that is not allowed"
        When call _is_safe_path "$2"
        The output should equal ""
        The status should equal 1
      End
    End
  End

  #
  # Resolve "." and ".." of an absolute path without looking at the file system
  #
  Describe 'T-LIB-RDT: _resolve_dots()'
    Describe 'When: Normal cases'
      Parameters
        '01' '/work/./configs/tool.yaml' '/work/configs/tool.yaml'
        '02' '/work/a/../b' '/work/b'
        '03' '/work/../etc/passwd' '/etc/passwd'
        '04' 'C:/work/sub/..' 'C:/work'
        '05' '//server/share/a/../b' '//server/share/b'
      End

      It "[Normal] T-LIB-RDT-$1: prints the path with \".\" and \"..\" resolved"
        When call _resolve_dots "$2"
        The output should equal "$3"
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '06' '/..'
        '07' '/a/../../b'
        '08' 'C:/..'
        '09' '//server/share/..'
        '10' 'relative/path'
      End

      It "[Error] T-LIB-RDT-$1: fails for a path above the root or relative"
        When call _resolve_dots "$2"
        The output should equal ""
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      Parameters
        '11' '/a/..' '/'
        '12' 'C:/' 'C:/'
        '13' '/a/.../..b' '/a/.../..b'
        '14' '/a//b/' '/a/b'
      End

      It "[Edge] T-LIB-RDT-$1: keeps the root and names that are not \".\" or \"..\""
        When call _resolve_dots "$2"
        The output should equal "$3"
        The status should be success
      End
    End
  End

  #
  # Pure check that a variable name is one of the allowed names
  #
  Describe 'T-LIB-IAE: _is_allowed_environ()'
    Describe 'When: Normal cases'
      It '[Normal] T-LIB-IAE-01: succeeds silently for one of the names'
        When call _is_allowed_environ 'HOME' 'TEMP' 'HOME'
        The output should equal ""
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '02' 'PATH'
        '03' 'HOM'
        '04' 'home'
        '05' ''
      End

      It "[Error] T-LIB-IAE-$1: fails silently for another name"
        When call _is_allowed_environ "$2" 'TEMP' 'HOME'
        The output should equal ""
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-IAE-06: fails when no name is allowed'
        When call _is_allowed_environ 'HOME'
        The status should equal 1
      End
    End
  End

  #
  # Pure replacement of a leading ${NAME} with the given value
  #
  Describe 'T-LIB-XPE: _expand_environ()'
    Describe 'When: Normal cases'
      Parameters
        '01' '${HOME}/.config' '/c/Users/John Smith' '/c/Users/John Smith/.config'
        '02' '${HOME}' '/c/Users/John Smith' '/c/Users/John Smith'
        '03' '${ProjectRoot}/configs' '/' '/configs'
        '04' '${ProjectRoot}' '/' '/'
      End

      It "[Normal] T-LIB-XPE-$1: puts the value in place of the leading \${NAME}"
        When call _expand_environ "$2" "$3"
        The output should equal "$4"
        The status should be success
      End
    End

    Describe 'When: Edge cases'
      Parameters
        '05' '$HOME/tool.yaml'
        '06' 'dir/${HOME}'
        '07' '${HOME}x/tool.yaml'
      End

      It "[Edge] T-LIB-XPE-$1: prints a path without a leading \${NAME} as it is"
        When call _expand_environ "$2" '/home/user'
        The output should equal "$2"
        The status should be success
      End
    End
  End

  #
  # normalize_path() expands ${NAME} and reports the variables that are not allowed
  #
  Describe 'T-LIB-NP: normalize_path() with ${NAME}'
    _setup_path_environ_fixture() {
      export HOME='C:\Users\John Smith'
      export PROJECT_ROOT='/work'
      export XDG_CONFIG_HOME='relative/config'
      export SCRIPT_ROOT='/work/runners'
      export TEMP='C:\temp'
      export TMP=''
      init_path_environ
    }
    Before '_setup_path_environ_fixture'

    Describe 'When: Normal cases'
      Parameters
        '18' '${HOME}\.config\tool.yaml' '/c/Users/John Smith/.config/tool.yaml'
        '19' '${TEMP}/tool.log' '/c/temp/tool.log'
      End

      It "[Normal] T-LIB-NP-$1: expands an allowed variable"
        When call normalize_path "$2"
        The output should equal "$3"
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '20' '${PATH}/tool.yaml' 'PATH'
        '21' '${TMP}/tool.yaml' 'TMP'
        '22' '${PROJECT_ROOT}/tool.yaml' 'PROJECT_ROOT'
        '23' '${XDG_CONFIG_HOME}/tool.yaml' 'XDG_CONFIG_HOME'
      End

      It "[Error] T-LIB-NP-$1: rejects a variable that is not allowed"
        When call normalize_path "$2"
        The output should equal ""
        The stderr should equal "Error: invalid environ: $3"
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      Parameters
        '24' '$HOME/tool.yaml'
        '25' 'dir/${HOME}'
        '26' '${HOME}x/tool.yaml'
      End

      It "[Edge] T-LIB-NP-$1: reports the path as given when the expanded path is invalid"
        When call normalize_path "$2"
        The output should equal ""
        The stderr should equal "Error: invalid path: $2"
        The status should equal 1
      End
    End
  End

  #
  # Pure check that a normalized path is one of the directories or under one of them
  #
  Describe 'T-LIB-IUD: _is_under_dirs()'
    Describe 'When: Normal cases'
      Parameters
        '01' '/opt/a' '/opt/a'
        '02' '/opt/a/b/tool' '/opt/a'
        '03' '/etc/passwd' '/'
      End

      It "[Normal] T-LIB-IUD-$1: succeeds for a path that is the directory or under it"
        When call _is_under_dirs "$2" "$3"
        The output should equal ""
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '07' '/opt/a-sibling/tool' '/opt/a'
        '08' '/opt' '/opt/a'
        '09' '/opt/A/tool' '/opt/a'
        '10' '/c/Work/tool' '/c/work'
        '11' 'opt/a/tool' 'opt/a'
      End

      It "[Error] T-LIB-IUD-$1: fails silently for a path outside the directory"
        When call _is_under_dirs "$2" "$3"
        The output should equal ""
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-IUD-06: succeeds when any of the directories matches'
        When call _is_under_dirs '/opt/b/tool' '/opt/a' '/opt/b'
        The status should be success
      End

      It '[Edge] T-LIB-IUD-12: fails when no directory is given'
        When call _is_under_dirs '/opt/a'
        The status should equal 1
      End
    End
  End

  #
  # The steps of normalize_path()
  #
  Describe 'normalize_path() steps'
    _setup_step_fixture() {
      PATH_ENVIRON=([HOME]='/home/user' [ProjectRoot]='/work')
    }
    Before '_setup_step_fixture'

    Describe 'T-LIB-REV: _resolve_environ()'
      It '[Normal] T-LIB-REV-01: expands an allowed variable after unifying separators'
        When call _resolve_environ '${HOME}\tool.yaml'
        The output should equal '/home/user/tool.yaml'
        The status should be success
      End

      It '[Error] T-LIB-REV-02: prints the name of a variable that is not allowed'
        When call _resolve_environ '${PATH}/tool.yaml'
        The output should equal 'PATH'
        The status should equal 1
      End

      It '[Edge] T-LIB-REV-03: prints a path without a variable as it is'
        When call _resolve_environ 'dir/tool.yaml'
        The output should equal 'dir/tool.yaml'
        The status should be success
      End
    End

    Describe 'T-LIB-ANC: _anchor_path()'
      It '[Normal] T-LIB-ANC-01: puts a relative path under ProjectRoot'
        When call _anchor_path 'dir/tool.yaml'
        The output should equal '/work/dir/tool.yaml'
        The status should be success
      End

      It '[Normal] T-LIB-ANC-02: prints an absolute path as it is'
        When call _anchor_path 'C:/dir'
        The output should equal 'C:/dir'
        The status should be success
      End

      It '[Error] T-LIB-ANC-03: prints ProjectRoot when a relative path cannot be anchored'
        PATH_ENVIRON=()
        When call _anchor_path 'tool.yaml'
        The output should equal 'ProjectRoot'
        The status should equal 1
      End
    End

    Describe 'T-LIB-LAD: _list_allowed_dirs()'
      It '[Normal] T-LIB-LAD-01: lists PATH_ENVIRON, only .config for HOME'
        When call _list_allowed_dirs
        The lines of output should equal 2
        The output should include '/home/user/.config'
        The output should include '/work'
      End

      It '[Normal] T-LIB-LAD-02: lists the given directories in the bash form'
        When call _list_allowed_dirs 'C:\opt\a' '${HOME}/b'
        The line 1 of output should equal '/c/opt/a'
        The line 2 of output should equal '/home/user/b'
      End

      It '[Edge] T-LIB-LAD-03: skips directories that grant no access'
        When call _list_allowed_dirs '${PATH}' 'relative' '/a;b' '/a/../b'
        The output should equal ""
        The status should be success
      End
    End
  End

  #
  # Make the path absolute and accept it only under an accessible directory, with safe names
  #
  Describe 'T-LIB-NP: normalize_path()'
    _setup_accessible_fixture() {
      export PROJECT_ROOT='C:/work/project'
      export HOME='/home/user'
      export TEMP='/var/temp'
      export TMP='/var/other'
      export XDG_CONFIG_HOME='/home/user/xdg'
      export SCRIPT_ROOT='/opt/scripts'
      init_path_environ
    }
    Before '_setup_accessible_fixture'

    Describe 'When: Normal cases'
      Parameters
        '01' 'configs\tool.yaml' '/c/work/project/configs/tool.yaml'
        '02' 'C:\work\project\tool.yaml' '/c/work/project/tool.yaml'
        '03' '${ProjectRoot}' '/c/work/project'
        '04' '${HOME}/.config/tool.yaml' '/home/user/.config/tool.yaml'
        '05' '${TEMP}/tool.log' '/var/temp/tool.log'
        '09' '${XDG_CONFIG_HOME}/tool.yaml' '/home/user/xdg/tool.yaml'
        '10' '${TMP}/tool.log' '/var/other/tool.log'
        '17' '${ScriptRoot}/tool.sh' '/opt/scripts/tool.sh'
      End

      It "[Normal] T-LIB-NP-$1: prints the absolute path under an accessible directory"
        When call normalize_path "$2"
        The output should equal "$3"
        The status should be success
      End
    End

    Describe 'When: Error cases'
      Parameters
        '06' '${HOME}/tool.yaml'
        '07' '/etc/passwd'
        '08' 'C:/work/project-sibling/tool.yaml'
      End

      It "[Error] T-LIB-NP-$1: rejects a path outside the accessible directories"
        When call normalize_path "$2"
        The output should equal ""
        The stderr should equal "Error: path not accessible: $2"
        The status should equal 1
      End
    End

    Describe 'When: Allowed directories given as arguments'
      It '[Normal] T-LIB-NP-28: matches a C:/ directory with a /c/ path and prints the bash form'
        When call normalize_path '/c/opt/b/tool' 'C:\opt\b'
        The output should equal '/c/opt/b/tool'
        The status should be success
      End

      It '[Normal] T-LIB-NP-15: accepts a path under any of the given directories'
        When call normalize_path '/opt/b/tool' '/opt/a' '/opt/b'
        The output should equal '/opt/b/tool'
        The status should be success
      End

      It '[Error] T-LIB-NP-16: rejects a path under none of them, even under ProjectRoot'
        When call normalize_path 'tool.yaml' '/opt/a' '${PATH}'
        The output should equal ""
        The stderr should equal 'Error: path not accessible: tool.yaml'
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-NP-11: resolves "." and ".." before the check'
        When call normalize_path './configs/sub/../tool.yaml'
        The output should equal '/c/work/project/configs/tool.yaml'
        The status should be success
      End

      It '[Edge] T-LIB-NP-27: rejects a path that leaves the accessible directories with ".."'
        When call normalize_path '${ProjectRoot}/../tool.yaml'
        The output should equal ""
        The stderr should equal 'Error: path not accessible: ${ProjectRoot}/../tool.yaml'
        The status should equal 1
      End

      It '[Edge] T-LIB-NP-30: rejects an empty path instead of taking it as ProjectRoot'
        When call normalize_path ''
        The stderr should equal 'Error: invalid path: '
        The status should equal 1
      End

      It '[Edge] T-LIB-NP-31: rejects ".." above the root'
        When call normalize_path '/../work'
        The stderr should equal 'Error: invalid path: /../work'
        The status should equal 1
      End

      It '[Edge] T-LIB-NP-32: rejects a name that is not allowed under an accessible directory'
        When call normalize_path 'a;b/tool.yaml'
        The stderr should equal 'Error: invalid path: a;b/tool.yaml'
        The status should equal 1
      End

      It '[Edge] T-LIB-NP-12: passes on the invalid environ error'
        When call normalize_path '${PATH}/tool'
        The stderr should equal 'Error: invalid environ: PATH'
        The status should equal 1
      End

      It '[Edge] T-LIB-NP-13: needs ProjectRoot for a relative path'
        unset PROJECT_ROOT
        init_path_environ
        When call normalize_path 'tool.yaml'
        The stderr should equal 'Error: invalid environ: ProjectRoot'
        The status should equal 1
      End

      It '[Edge] T-LIB-NP-14: ignores the case of the drive letter'
        When call normalize_path '/C/work/project/tool.yaml'
        The output should equal '/c/work/project/tool.yaml'
        The status should be success
      End

      It '[Edge] T-LIB-NP-29: tells apart names that differ in case'
        When call normalize_path '/c/Work/project/tool.yaml'
        The output should equal ""
        The stderr should equal 'Error: path not accessible: /c/Work/project/tool.yaml'
        The status should equal 1
      End
    End
  End

  #
  # The lib cannot be loaded before _AGLA_LIB_DIR is set
  #
  Describe 'T-LIB-LGP: load guard'
    # shellcheck disable=SC2016 # expanded by the child shell, not here
    _LOAD_SCRIPT='. "$1"; echo "status=$?"; _AGLA_LIB_DIR="$2"; . "$1" && declare -F normalize_path'

    _run_load_without_lib_dir() {
      env -u _AGLA_LIB_DIR -u _LIB_PATH_LOADED bash -c "$_LOAD_SCRIPT" _ \
        "${SHELLSPEC_PROJECT_ROOT}/runners/libs/path.lib.sh" "${SHELLSPEC_PROJECT_ROOT}/runners/libs"
    }

    It '[Error] T-LIB-LGP-01: returns 1 without _AGLA_LIB_DIR, and loads once it is set'
      When call _run_load_without_lib_dir
      The line 1 of output should equal 'status=1'
      The line 2 of output should equal 'normalize_path'
      The stderr should equal 'Error: path.lib.sh: source init-vars.lib.sh first'
    End
  End
End
