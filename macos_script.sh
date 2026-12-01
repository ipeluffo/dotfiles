#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"

# Helper: prompt user for yes/no confirmation
confirm() {
    echo "$1 [y/n]"
    read -r confirmation
    [[ "${confirmation:l}" == "y" ]]
}

touch ~/.zshrc

# 1. Install/Update Homebrew

if ! command -v brew &>/dev/null; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo "\n" >> ~/.zprofile
    echo "# Homebrew" >> ~/.zprofile
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
else
    brew update
fi

# 2. Install Homebrew packages from Brewfile

brew bundle --file="$SCRIPT_DIR/Brewfile"

if command -v direnv &>/dev/null && ! grep -qF 'direnv hook zsh' ~/.zshrc; then
    echo "\n" >> ~/.zshrc
    echo "# direnv" >> ~/.zshrc
    echo 'eval "$(direnv hook zsh)"' >> ~/.zshrc
fi

# 3. Configure version manager (asdf)
needs_compinit=false
if command -v asdf &>/dev/null; then
    export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"
    if ! grep -qF '.asdf}/shims' ~/.zshrc; then
        echo "\n" >> ~/.zshrc
        echo "# asdf" >> ~/.zshrc
        # Instructions: https://asdf-vm.com/guide/getting-started.html#_2-configure-asdf
        echo 'export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"' >> ~/.zshrc
        echo "# append completions to fpath" >> ~/.zshrc
        echo 'fpath=(${ASDF_DATA_DIR:-$HOME/.asdf}/completions $fpath)' >> ~/.zshrc
        needs_compinit=true
    fi

    mkdir -p "${ASDF_DATA_DIR:-$HOME/.asdf}/completions"
    asdf completion zsh > "${ASDF_DATA_DIR:-$HOME/.asdf}/completions/_asdf"

    installed_plugins="$(asdf plugin list 2>/dev/null || true)"
    for plugin in python golang nodejs rust yarn; do
        if ! echo "$installed_plugins" | grep -qx "$plugin"; then
            asdf plugin add "$plugin"
        fi
    done
fi

# 4. Setup Python (pipx & Poetry)
pipx ensurepath

## Poetry: https://python-poetry.org/docs/#installing-with-the-official-installer
if ! command -v poetry &>/dev/null; then
    curl -sSL https://install.python-poetry.org | python3 -

    export PATH="$HOME/.local/bin:$PATH"
    poetry config virtualenvs.in-project false
    # poetry config virtualenvs.path ~/.virtualenvs

    # Install Poetry completions for Zsh
    mkdir -p ~/.zfunc
    poetry completions zsh > ~/.zfunc/_poetry
    if ! grep -qF 'fpath+=~/.zfunc' ~/.zshrc; then
        echo "\n" >> ~/.zshrc
        echo "# poetry" >> ~/.zshrc
        echo 'fpath+=~/.zfunc' >> ~/.zshrc
        needs_compinit=true
    fi
else
    echo "Poetry is already installed"
fi

if [[ "$needs_compinit" == true ]] && ! grep -qF 'compinit' ~/.zshrc; then
    echo "\n" >> ~/.zshrc
    echo "# initialise completions with ZSH's compinit" >> ~/.zshrc
    echo "autoload -Uz compinit && compinit" >> ~/.zshrc
fi

# 5. Configure Google Cloud SDK
if command -v gcloud &>/dev/null; then
    source "$(brew --prefix)/share/google-cloud-sdk/path.zsh.inc"
    if ! grep -qF 'google-cloud-sdk/path.zsh.inc' ~/.zshrc; then
        echo '\n' >> ~/.zshrc
        echo "# Google Cloud SDK" >> ~/.zshrc
        echo 'source "$HOMEBREW_PREFIX/share/google-cloud-sdk/path.zsh.inc"' >> ~/.zshrc
        echo 'source "$HOMEBREW_PREFIX/share/google-cloud-sdk/completion.zsh.inc"' >> ~/.zshrc
    fi

    if confirm "Configure Google Cloud SDK (gcloud init & Docker auth)?"; then
        echo "Enter your GCP project ID (or press Enter for 'spider-ef8f'):"
        read -r gcp_project
        gcp_project="${gcp_project:-spider-ef8f}"
        gcloud init --project "$gcp_project"

        # Enable authentication to pull private Docker images from GCR
        gcloud components install docker-credential-gcr
        gcloud auth configure-docker
    fi
fi

# 6. Add extra handy commands
if ! grep -qF "alias clean_branches=" ~/.zshrc; then
    echo "\n" >> ~/.zshrc
    echo "# Handy commands" >> ~/.zshrc
    echo "alias clean_branches='git fetch --prune && git branch -vv | grep \": gone]\" | awk \"{print \\\$1}\" | xargs -I % git branch -D %'" >> ~/.zshrc
fi

# 7. Install non-Homebrew AI CLI Tools

if confirm "Install Antigravity CLI?"; then
    curl -fsSL https://antigravity.google/cli/install.sh | bash
fi

if confirm "Install Claude Code CLI?"; then
    curl -fsSL https://claude.ai/install.sh | bash
fi

if confirm "Install Opencode CLI?"; then
    curl -fsSL https://opencode.ai/v2/install | bash
fi
