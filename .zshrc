#!/usr/bin/env zsh

# Out of a deleted folder before anything starts there (see cwd-guard.zsh)
source $CUSTOM_DIR/cwd-guard.zsh

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

source $CUSTOM_DIR/zsh_options.zsh
source $CUSTOM_DIR/env.zsh

source $CUSTOM_DIR/load_zinit.zsh
source $CUSTOM_DIR/p10k.prompt.zsh
source $CUSTOM_DIR/p10k.zsh

source $CUSTOM_DIR/plugins.zsh
source $CUSTOM_DIR/completions.zsh
source $CUSTOM_DIR/aliases.zsh
source $CUSTOM_DIR/wrap-progress.zsh

source $CUSTOM_DIR/load-direnv.zsh
source $CUSTOM_DIR/load-fzf.zsh
# iTerm2 shell integration, on macOS inside iTerm2 only
source $CUSTOM_DIR/load-iterm2.zsh
source $CUSTOM_DIR/configs/ls_colors/ls-colors.sh


source $CUSTOM_DIR/load-projects.zsh

# Last, so the folder check runs before every other precmd hook
_cwd_guard_register
