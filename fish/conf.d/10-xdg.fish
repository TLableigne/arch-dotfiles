# XDG Base Directories
set -gx XDG_CONFIG_HOME "$HOME/.config"
set -gx XDG_CACHE_HOME "$HOME/.cache"
set -gx XDG_DATA_HOME "$HOME/.local/share"
set -gx XDG_STATE_HOME "$HOME/.local/state"

# Dev & CLI tools
set -gx CARGO_HOME "$XDG_DATA_HOME/cargo"
set -gx NPM_CONFIG_USERCONFIG "$XDG_CONFIG_HOME/npm/npmrc"
set -gx npm_config_cache "$XDG_CACHE_HOME/npm"
set -gx GNUPGHOME "$XDG_DATA_HOME/gnupg"
set -gx ANDROID_USER_HOME "$XDG_DATA_HOME/android"
set -gx HISTFILE "$XDG_STATE_HOME/bash/history"
set -gx LESSHISTFILE "$XDG_STATE_HOME/less/history"
set -gx WGETRC "$XDG_CONFIG_HOME/wget/wgetrc"
set -gx VIMINIT "source $XDG_CONFIG_HOME/vim/vimrc"
set -gx MAVEN_OPTS "-Dmaven.repo.local=$XDG_DATA_HOME/m2/repository"

# Gaming (Proton / VKD3D)
set -gx VKD3D_SHADER_CACHE_PATH "$XDG_CACHE_HOME/vkd3d-proton"
set -gx PROTON_LOG_DIR "$XDG_CACHE_HOME/proton-logs"
