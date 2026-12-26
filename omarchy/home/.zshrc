# zsh on Omarchy: the Mac's config, then what differs on Linux.
source ~/dotfiles/zsh/.zshrc

# mise manages node here, not nvm.
unfunction nvm node npm npx corepack pnpm yarn claude codex quota-axi _load_nvm 2>/dev/null
(( ${+commands[mise]} )) && eval "$(mise activate zsh)"

# Omarchy's account switcher for claude, codex and grok must come first.
path=($HOME/.local/state/omarchy/agent-accounts/bin $path)
