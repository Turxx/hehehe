# Zsh Auto-Suggestions (configure before sourcing)
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_USE_ASYNC=1
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=40
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#7f849c"

# Plugins
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

[[ -f /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh

[[ -f /usr/share/zsh/plugins/zsh-sudo/sudo.plugin.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-sudo/sudo.plugin.zsh

[[ -f /usr/share/zsh/plugins/zsh-auto-notify/auto-notify.plugin.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-auto-notify/auto-notify.plugin.zsh

[[ -f /usr/share/zsh/plugins/fzf-tab-git/fzf-tab.plugin.zsh ]] && \
    source /usr/share/zsh/plugins/fzf-tab-git/fzf-tab.plugin.zsh

# Accept autosuggestion with Ctrl+Space (in addition to Right Arrow / End)
bindkey '^ ' autosuggest-accept

# Set up fzf key bindings and fuzzy completion
command -v fzf &>/dev/null && source <(fzf --zsh)

# Syntax highlighting should be sourced last
[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
