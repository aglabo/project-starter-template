#!/usr/bin/env bash
# src: runners/libs/utils.lib.sh
# @(#) : common utility library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# Refuse to load before init-vars.lib.sh. Checked before the guard below, so that
# sourcing again after init-vars.lib.sh still loads this file
if [[ -z ${_AGLA_LIB_DIR:-} ]]; then
  echo "Error: utils.lib.sh: source init-vars.lib.sh first" >&2
  return 1
fi

# Guard against double sourcing
[[ -n ${_LIB_UTILS_LOADED:-} ]] && return 0
readonly _LIB_UTILS_LOADED=1

# normalize_path()
# shellcheck source=runners/libs/path.lib.sh disable=SC1091 # path.lib.sh is in the same directory as this file
. "${_AGLA_LIB_DIR}/path.lib.sh"

# Exit code returned by runners when no config file is found (EX_CONFIG, the BSD configuration error code)
# shellcheck disable=SC2034 # read by the runner scripts that source this file
readonly EXIT_CONFIG_NOT_FOUND=78

# Directory under the user config directory holding the user-shared config repository
readonly GLOBAL_CONFIGS_DIRNAME='global-configs'

#
# @description List the global (user-shared) config directory candidates in lookup order:
#              ${XDG_CONFIG_HOME}/global-configs when XDG_CONFIG_HOME is set,
#              then ${HOME}/.config/global-configs when HOME is set
# @stdout Candidate directories, one per line; nothing when neither variable is set
# @exitcode 0 Always
#
_global_configdir_candidates() {
  if [[ -n ${XDG_CONFIG_HOME:-} ]]; then
    echo "${XDG_CONFIG_HOME}/${GLOBAL_CONFIGS_DIRNAME}"
  fi
  if [[ -n ${HOME:-} ]]; then
    echo "${HOME}/.config/${GLOBAL_CONFIGS_DIRNAME}"
  fi
}

#
# @description Resolve the global (user-shared) config directory.
#              Use ${XDG_CONFIG_HOME}/global-configs when it exists,
#              otherwise fall back to ${HOME}/.config/global-configs when it exists
# @stdout Path to the config directory; nothing when no directory exists
# @exitcode 0 Config directory found
# @exitcode 1 Config directory not found
#
resolve_global_configdir() {
  local __candidate
  local -a __candidate_list=()

  # Read every candidate first: returning early while the producer is still writing causes "Broken pipe"
  mapfile -t __candidate_list < <(_global_configdir_candidates)
  for __candidate in ${__candidate_list[@]+"${__candidate_list[@]}"}; do
    if [[ -d $__candidate ]]; then
      echo "$__candidate"
      return 0
    fi
  done
  return 1
}

#
# @description Print the first path that is an existing file and that normalize_path() accepts.
#              Rejected paths are skipped; their messages are printed only when nothing is found
# @arg $@ string Config file paths in lookup order; relative paths are relative to PROJECT_ROOT
# @stdout Normalized path of the first existing file; nothing when there is none
# @stderr Error message of normalize_path() for each rejected path, when no file is found
# @exitcode 0 File found
# @exitcode 1 No file found
#
resolve_config_file() {
  local __candidate __path
  local -a __error_list=()

  # Read the current values: they may have changed since init_vars() ran
  init_path_environ
  for __candidate in "$@"; do
    # On failure the captured text is the error message
    if ! __path="$(normalize_path "$__candidate" 2>&1)"; then
      __error_list+=("$__path")
    elif [[ -f $__path ]]; then
      echo "$__path"
      return 0
    fi
  done
  [[ ${#__error_list[@]} -eq 0 ]] || printf '%s\n' "${__error_list[@]}" >&2
  return 1
}

#
# @description Resolve a tool config file: the local paths first, then the file under
#              each global config directory candidate
# @arg $1 string Config file path relative to the global config directory
# @arg $@ string Local config file paths relative to PROJECT_ROOT, in lookup order
# @stdout Path to the config file; nothing when no file is found
# @stderr "Error: config file not found: <candidates>" after the messages of resolve_config_file()
# @exitcode 0 Config file found
# @exitcode 78 (EXIT_CONFIG_NOT_FOUND) No candidate is an accessible file
#
require_config_file() {
  local __global_relpath="$1"
  shift
  local -a __candidate_list=("$@")
  local -a __dir_list=()
  local __candidate
  local __searched=''
  local __path

  # Read every directory first: returning early while the producer is still writing causes "Broken pipe"
  mapfile -t __dir_list < <(_global_configdir_candidates)
  for __candidate in ${__dir_list[@]+"${__dir_list[@]}"}; do
    __candidate_list+=("${__candidate}/${__global_relpath}")
  done

  resolve_config_file ${__candidate_list[@]+"${__candidate_list[@]}"} && return 0

  for __candidate in ${__candidate_list[@]+"${__candidate_list[@]}"}; do
    # A rejected candidate is listed as given
    __path="$(normalize_path "$__candidate" 2> /dev/null)" || __path="$__candidate"
    __searched="${__searched:+${__searched}, }${__path}"
  done
  echo "Error: config file not found: ${__searched}" >&2
  return "$EXIT_CONFIG_NOT_FOUND"
}
