# Keeps an interactive shell in a folder that exists.
#
# When the folder a shell sits in is deleted (a one-off package removed, a
# worktree cleaned up), the shell keeps the dead path. iTerm2's "Reuse
# previous session's directory" then hands that path to every new tab and
# pane, shows "The directory ... is unavailable" and stalls for several
# seconds before it starts in home, and gitstatus fails when it starts there.
#
# _cwd_guard moves the shell to the nearest parent that still exists, or to
# ~/Downloads, then ~, when no parent does (or when $PWD is not an absolute
# path, which is what zsh leaves when it starts in a deleted folder). It runs
# once when this file is sourced, at the top of .zshrc, so the prompt and
# gitstatus start somewhere real, and as the first precmd hook (registered by
# _cwd_guard_register at the end of .zshrc), so the folder iTerm2's shell
# integration reports at each prompt is real. It acts only when the folder
# is gone, prints nothing, and passes the last command's exit status on to
# the hooks after it.
#
# A pane left idle at a prompt is moved at its next prompt (press Enter in
# it); no hook runs while the shell waits for input.

function _cwd_guard() {
  local -i ret=$?
  # -ef: the path is still the folder the shell is in, not a new one made
  # at the same path after the old one was deleted
  [[ "$PWD" == /* && -d "$PWD" && "$PWD" -ef . ]] && return ret
  local dir="$PWD"
  if [[ "$dir" == /* ]]; then
    while [[ "$dir" != / && ! -d "$dir" ]]; do
      dir="${dir:h}"
    done
  else
    dir=/
  fi
  if [[ "$dir" == / ]]; then
    for dir in "$HOME/Downloads" "$HOME" /; do
      [[ -d "$dir" ]] && break
    done
  fi
  builtin cd -- "$dir" >/dev/null 2>&1
  return ret
}

# Puts _cwd_guard first in precmd_functions, once.
function _cwd_guard_register() {
  precmd_functions=(_cwd_guard ${precmd_functions:#_cwd_guard})
}

_cwd_guard
