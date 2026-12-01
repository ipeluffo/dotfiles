#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"

# Install extra Homebrew packages from Brewfile.extra
brew bundle --file="$SCRIPT_DIR/Brewfile.extra"

# Terminal configuration
touch ~/.zshrc
if ! grep -qF 'unsetopt share_history' ~/.zshrc; then
    echo '\n' >> ~/.zshrc
    echo '# Disable share history between sessions' >> ~/.zshrc
    echo '# https://stackoverflow.com/questions/48873643/how-to-stop-zsh-from-merging-history-for-all-closing-tabs' >> ~/.zshrc
    echo '# https://github.com/ohmyzsh/ohmyzsh/issues/2537' >> ~/.zshrc
    echo 'unsetopt share_history' >> ~/.zshrc
fi
