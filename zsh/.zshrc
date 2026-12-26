# ~/.zshrc — lean, fast, keyboard-first zsh.
# Keys: Ctrl-r history (atuin) · Ctrl-t files (fzf) · Alt-c cd into dir (fzf)
#       Esc = vi normal mode · v (in normal mode) = edit command in nvim

typeset -U path fpath   # no duplicate PATH entries

### Zinit plugin manager bootstrap
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
    print -P "%F{33} %F{220}Installing %F{33}zdharma-continuum/zinit%F{220} (plugin manager)…%f"
    command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
    command git clone https://github.com/zdharma-continuum/zinit "$HOME/.local/share/zinit/zinit.git" && \
        print -P "%F{33} %F{34}Installation successful.%f%b" || \
        print -P "%F{160} The clone has failed.%f%b"
fi
source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
autoload -Uz _zinit
(( ${+_comps} )) && _comps[zinit]=_zinit

zinit light-mode for \
    zdharma-continuum/zinit-annex-as-monitor \
    zdharma-continuum/zinit-annex-bin-gem-node \
    zdharma-continuum/zinit-annex-patch-dl \
    zdharma-continuum/zinit-annex-rust

### Completion search path (the prompt is Starship, initialised further down)
fpath+=("/opt/homebrew/share/zsh/site-functions" ~/.zsh/completions ~/.grok/completions/zsh)

### Completions — one compinit, after every fpath addition above.
autoload -Uz compinit && compinit -C
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'   # case-insensitive
zstyle ':completion:*' menu select                        # arrow/Tab through matches

### Vi mode (must come before plugins/tools that add keybindings)
bindkey -v
KEYTIMEOUT=1
autoload -Uz edit-command-line && zle -N edit-command-line
bindkey -M vicmd v edit-command-line
bindkey '^A' beginning-of-line   # keep the emacs basics in insert mode
bindkey '^E' end-of-line
bindkey '^W' backward-kill-word
bindkey '^?' backward-delete-char

### Interactive plugins. syntax-highlighting LAST (it wraps other widgets).
zinit light redxtech/zsh-kitty
zinit light zsh-users/zsh-autosuggestions
zinit light zdharma-continuum/fast-syntax-highlighting
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=244'
bindkey '^ ' autosuggest-accept   # Ctrl-Space accepts the grey suggestion

### History
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS INTERACTIVE_COMMENTS

### Editor & pagers
export EDITOR=nvim VISUAL=nvim PAGER=less LESS='-R -F -i'
export MANPAGER='nvim +Man!'
export BAT_THEME=Dracula
export LG_CONFIG_FILE=$HOME/.config/lazygit/config.yml   # lazygit defaults to ~/Library on macOS

### Cache slow `tool init` output; regenerated automatically when the tool is updated.
_cached_init() {   # _cached_init <name> <command...>
  local f=~/.cache/zsh/$1.zsh bin=${commands[$2]}
  [[ -n $bin ]] || return 0   # not installed on this machine
  if [[ ! -s $f || $bin -nt $f ]]; then
    mkdir -p ~/.cache/zsh && "${@:2}" >| $f
  fi
  source $f
}

### PATH / tools
path=(
  $HOME/dotfiles/bin             # personal scripts (sit-dev, sit-clone, val, …)
  /opt/homebrew/opt/postgresql@16/bin
  /opt/homebrew/opt/ruby/bin /opt/homebrew/lib/ruby/gems/4.0.0/bin
  $HOME/.opencode/bin
  $HOME/.grok/bin
  $HOME/.local/bin
  $path
  $HOME/.spicetify
)

alias sec='lockshelf'   # secrets store

# pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && path=($PYENV_ROOT/bin $path)
_cached_init pyenv pyenv init - --no-rehash zsh

# nvm — lazy-loaded: sourced on first use of nvm/node/npm/npx to keep startup fast.
export NVM_DIR="$HOME/.nvm"
_load_nvm() {
  unset -f nvm node npm npx corepack pnpm yarn claude codex quota-axi 2>/dev/null
  [ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh"
  [ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"
}
for _cmd in nvm node npm npx corepack pnpm yarn claude codex quota-axi; do
  eval "${_cmd}() { _load_nvm; ${_cmd} \"\$@\"; }"
done
unset _cmd

### Smarter navigation & history
_cached_init zoxide zoxide init zsh --cmd cd   # cd learns your folders: `cd proj` jumps; `cdi` picks
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_DEFAULT_OPTS='--height 40% --layout reverse --border
  --color=fg:#f8f8f2,bg:-1,hl:#bd93f9,fg+:#f8f8f2,bg+:#44475a,hl+:#bd93f9
  --color=info:#ffb86c,prompt:#50fa7b,pointer:#ff79c6,marker:#ff79c6,spinner:#ffb86c,header:#6272a4'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always --icons {}'"
_cached_init fzf fzf --zsh                      # Ctrl-t files, Alt-c dirs
_cached_init atuin atuin init zsh --disable-up-arrow   # Ctrl-r: searchable history (after fzf so it wins)

### Prompt: Starship (config: ~/.config/starship.toml, Dracula colours)
_cached_init starship starship init zsh

### Aliases — modern replacements
alias ls='eza --group-directories-first --icons=auto'
alias l='eza -lah --git --group-directories-first --icons=auto'
alias ll='eza -lh --git --group-directories-first --icons=auto'
alias la='eza -la --group-directories-first --icons=auto'
alias lt='eza --tree --level=2 --icons=auto'
alias cat='bat --paging=never --style=plain'
alias v='nvim'
alias lg='lazygit'
alias lzd='lazydocker'
alias top='btop'
alias music='spotify_player'
alias mail='aerc'
alias agenda='gcalcli agenda'
alias wttr='curl -s "wttr.in/?format=3"'
alias weather='curl -s "wttr.in/?F"'
alias help='tldr'

# y — yazi file manager that leaves your shell in the folder you ended in
y() {
  local tmp="$(mktemp -t yazi-cwd.XXXXXX)" cwd
  yazi "$@" --cwd-file="$tmp"
  cwd="$(command cat -- "$tmp")"
  [[ -n $cwd && $cwd != $PWD ]] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

# herdr with no arguments opens the agent team (claude · codex · grok-a · grok-b) and closes
# it when you leave: detach, quit, or close the window. `herdr <anything>` is the real CLI.
herdr() {
  if (( $# == 0 )) && [[ ${HERDR_ENV:-} != 1 ]]; then
    "$HOME/dotfiles/bin/herdr-team" --attach
  else
    command herdr "$@"
  fi
}

# t [name] — attach to a tmux session (fzf picker, or create one named after this folder)
t() {
  if [[ -n $1 ]]; then
    tmux new-session -A -s "$1"
    return
  fi
  local s
  s=$( { tmux list-sessions -F '#S' 2>/dev/null; echo "+ new: ${PWD:t}"; } | fzf --prompt='tmux> ') || return
  [[ $s == "+ new: "* ]] && s=${PWD:t//./-}
  if [[ -n $TMUX ]]; then
    tmux has-session -t "$s" 2>/dev/null || tmux new-session -d -s "$s"
    tmux switch-client -t "$s"
  else
    tmux new-session -A -s "$s"
  fi
}

### Work repos: WORK_DIR and per-repo aliases live in ~/.zshrc.local (not in git). See bin/sit-dev.

# Machine-local, NEVER-committed overrides (secrets, DB URLs, etc.).
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

# Hermes Agent command
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac
