#!/usr/bin/env zsh
# Set up a new Mac or re-sync a used one (Apple Silicon or Intel). Safe to re-run.
set -e
CONFIG="${HOME}/Projects/config"
[[ $(uname -m) == arm64 ]] && BRANCH="mac-silicon" BREW="/opt/homebrew" || BRANCH="mac-intel" BREW="/usr/local"

# SSH key for GitHub auth and commit signing.
KEY="${HOME}/.ssh/ed"
mkdir -pm 700 "${HOME}/.ssh"
if [[ ! -f ${KEY} ]]; then
  ssh-keygen -qt ed25519 -C "daniil.v.tokarchuk@gmail.com" -f "${KEY}" -N ""
  pbcopy < "${KEY}.pub"
  read -sk $'?Public key copied: add it to github.com/settings/keys (auth and signing), then press a key\n'
fi
ssh-add -q --apple-use-keychain "${KEY}"
ssh-keygen -F github.com > /dev/null || ssh-keyscan github.com >> "${HOME}/.ssh/known_hosts" 2> /dev/null

# Homebrew (also installs the Xcode command line tools and git).
[[ -x ${BREW}/bin/brew ]] ||
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$("${BREW}/bin/brew" shellenv)"

# Configs: clone once, link (backing up real files once).
[[ -d ${CONFIG}/.git ]] || git clone -b "${BRANCH}" git@github.com:daniil-tokarchuk/config.git "${CONFIG}"
mkdir -p "${HOME}/.config/"{nvim,ghostty}
for src dst (.zshrc .zshrc .gitconfig .gitconfig .sshconfig .ssh/config nvim.lua .config/nvim/init.lua \
  ghostty.conf .config/ghostty/config.ghostty); do
  dst="${HOME}/${dst}"
  [[ -e ${dst} && ! -L ${dst} ]] && mv "${dst}" "${dst}.bak"
  ln -sf "${CONFIG}/${src}" "${dst}"
done

# Touch ID for sudo; sudo_local survives macOS updates.
[[ -f /etc/pam.d/sudo_local ]] ||
  sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local > /dev/null

defaults write com.google.Chrome AppleEnableSwipeNavigateWithScrolls -bool false
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write -g com.apple.trackpad.scaling -float 3.0
defaults write NSGlobalDomain NSUserKeyEquivalents -dict-add "Zoom" "@\$F"
defaults write -g KeyRepeat -int 2
defaults write -g InitialKeyRepeat -int 25
defaults write -g ApplePressAndHoldEnabled -bool false # held letters repeat instead of showing accents
defaults write -g AppleWindowTabbingMode always
defaults write com.apple.finder FXDefaultSearchScope SCcf # current folder
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.dock persistent-apps -array
defaults write com.apple.dock persistent-others -array
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock wvous-br-corner -int 0
killall Dock Finder

# Packages: installs what's missing, upgrades what's outdated, adopts apps installed outside brew.
chmod -R go-w "${BREW}/share/zsh" # compinit rejects group-writable completion dirs
brew bundle --file="${CONFIG}/Brewfile" || echo "Some Brewfile entries failed, see above." >&2
brew completions link
brew autoremove
brew cleanup --prune=all

# Node in ~/.n (no sudo), matching .zshrc.
export N_PREFIX="${HOME}/.n"; path=("${N_PREFIX}/bin" $path)
[[ -x ${N_PREFIX}/bin/node ]] || n lts
[[ -x ${N_PREFIX}/bin/yarn ]] || npm i -g yarn

# Neovim plugins and syntax parsers, at the versions in lazy-lock.json.
nvim --headless "+Lazy! restore" +qa
