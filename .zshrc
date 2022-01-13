CONFIG="${HOME}/Projects/config"
PROJECTS="${HOME}/Projects"
BREW="/opt/homebrew"; [[ -d ${BREW} ]] || BREW="/usr/local" # Apple Silicon or Intel
export N_PREFIX="${HOME}/.n" EDITOR="nvim" MANPAGER="nvim +Man!"
export LG_CONFIG_FILE="${CONFIG}/lazygit.yml"
typeset -U path fpath
path=("${N_PREFIX}/bin" "${BREW}"/{bin,sbin} $path)
fpath=("${BREW}"/share/{zsh/site-functions,zsh-completions} $fpath)
HISTSIZE=1000000; SAVEHIST=${HISTSIZE}
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE

alias cd.="cd ${CONFIG}"
alias cdp="cd ${PROJECTS}"
alias cdm="cd ${PROJECTS}/dom-monorepo"
alias cdh="cd ${PROJECTS}/personal"
# Dynamically create aliases for navigating up directory levels
for i in {1..5}; do
  alias $(printf '.%.s' {0..$i})="cd $(printf '../%.s' {1..$i})"
done

alias g="git"
alias v="nvim"
alias q="exit"
alias l="eza -lA --icons --group-directories-first"
alias lg="lazygit"
alias o="nvim +NvimTreeOpen"
alias uz="v ${HOME}/.zshrc && . ${HOME}/.zshrc"
alias uv="v ${HOME}/.config/nvim/init.lua"
alias ug="v ${HOME}/.gitconfig"
alias us="v ${CONFIG}/setup.sh"
alias ut="v ${CONFIG}/ghostty.conf"
alias u="brew update && brew upgrade --greedy && brew autoremove && brew cleanup --prune=all && \
brew bundle dump --file=${CONFIG}/Brewfile --force --no-npm"

alias d="docker"
alias ds="d ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'"
alias dr="d restart"
alias dv="d volume ls"
alias dsp="d system prune"

alias dcu="d compose -f compose.yaml up -d --build --pull always"
alias dcd="d compose down"
alias dcs="d compose ps -a --format 'table {{.Name}}\t{{.Image}}\t{{.Status}}'"

# Hosts live in the private ~/.ssh/config.local (see README).
for h (csp csd csb) alias $h="ssh $h"

alias uds=".agent/skills/update-submodules/update.sh"

setopt NO_BEEP
setopt globdots
zmodload zsh/complist
bindkey -M menuselect 'h' vi-backward-char
bindkey -M menuselect 'j' vi-down-line-or-history
bindkey -M menuselect 'k' vi-up-line-or-history
bindkey -M menuselect 'l' vi-forward-char
zstyle ':completion:*' menu select
# Use the cached dump for speed, but rebuild it daily so newly installed completions get picked up.
autoload -Uz compinit
rm -f ${ZDOTDIR:-$HOME}/.zcompdump(N.mh+24); compinit -C

PROMPT='%~ > '
bindkey -v; KEYTIMEOUT=1
# Ctrl+R searches history, Ctrl+T files, Option+C folders; Right accepts the grey suggestion.
. "${BREW}/opt/fzf/shell/key-bindings.zsh"; . "${BREW}/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
zle-line-init() { echo -n '\e[6 q'}; zle -N zle-line-init
zle-keymap-select() { echo -n "\e[$([[ $KEYMAP == main ]] && echo 6 || echo 2) q" }; zle -N zle-keymap-select
git-status-cli() {
  if ! git rev-parse --is-inside-work-tree &>/dev/null; then
    RPROMPT=''
  return
  fi
  local git_info=$(git status -sb && git stash list -n 1)
  local branch_info=${git_info%%$'\n'*}
  local file_statuses=$(echo $git_info | awk '{print $1}')
  [[ $branch_info =~ [[:space:]]([^.]*) ]] && RPROMPT="λ:$match[1]"
  [[ $branch_info =~ behind   ]] && RPROMPT+=' <'
  [[ $branch_info =~ ahead    ]] && RPROMPT+=' >'
  [[ $file_statuses =~ A      ]] && RPROMPT+=' a'
  [[ $file_statuses =~ [MT]   ]] && RPROMPT+=' m'
  [[ $file_statuses =~ D      ]] && RPROMPT+=' d'
  [[ $file_statuses =~ R      ]] && RPROMPT+=' r'
  [[ $file_statuses =~ UU     ]] && RPROMPT+=' ='
  [[ $file_statuses =~ \\?\\? ]] && RPROMPT+=' u'
  [[ $file_statuses =~ stash  ]] && RPROMPT+=' s'
}; autoload add-zsh-hook; add-zsh-hook precmd git-status-cli
