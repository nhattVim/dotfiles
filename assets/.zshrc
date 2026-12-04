# Zsh Settings -----------------------------------------------------

bindkey -e
setopt AUTO_CD
autoload -Uz compinit
compinit -C

HISTSIZE=1000
SAVEHIST=1000
HISTFILE=~/.zsh_history

zstyle ':completion:*' auto-description 'specify: %d'
zstyle ':completion:*' completer _expand _complete _correct _approximate
zstyle ':completion:*' format 'Completing %d'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' menu select=2
eval "$(dircolors -b)"
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-colors ''
zstyle ':completion:*' list-prompt %SAt %p: Hit TAB for more, or the character to insert%s
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=* l:|=*'
zstyle ':completion:*' menu select=long
zstyle ':completion:*' select-prompt %SScrolling active: current selection at %p%s
zstyle ':completion:*' use-compctl false
zstyle ':completion:*' verbose true

zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'

# --------------------------------------------------------------


# Import path -------------------------------------------------

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.dotnet/tools:$PATH"
export ZSH="$HOME/.oh-my-zsh"
export VISUAL="nvim"

# --------------------------------------------------------------


# Oh My Zsh settings -------------------------------------------

ZSH_THEME="af-magic"

plugins=(
    git
    git-auto-fetch
    aliases
    history
    gradle
    kitty
    themes
    zsh-autosuggestions
)

[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

# --------------------------------------------------------------


# User configuration -------------------------------------------

function nvims() {
    items=("Default" "Kickstart" "NvChad" "LazyVim" "AstroNvim")
    config=$(printf "%s\n" "${items[@]}" | fzf --no-sort --preview-window=wrap --preview='echo Config: {}' --prompt=" Neovim Config  " --height=10% --layout=reverse --border --exit-0)
    if [[ -z $config ]]; then
        echo "Nothing selected"
        return 0
    elif [[ $config == "Default" ]]; then
        config=""
    fi
    NVIM_APPNAME=$config nvim "$@"
}

# Package manager (Arch)
alias up='yay -Syu'
alias yi='yay -S'
alias yr='yay -Rns'
alias yc='yay -Yc --noconfirm && yay -Sc --noconfirm'
alias pclean='[[ -n "$(pacman -Qdtq)" ]] && sudo pacman -Rns $(pacman -Qdtq)'

# Git (OMZ git plugin already provides gst, ga, gcmsg, gco, gp, gcl...)
alias gg="git add . && git commit -m 'update' && git push"

# Lsd
alias ls='lsd'
alias ll='lsd -l'
alias la='lsd -la'
alias lt='lsd --tree'

# Dotnet
alias dnb='dotnet build'
alias dnr='dotnet run'
alias dnt='dotnet test'
alias dnm='dotnet ef migrations'
alias dnma='dotnet ef migrations add'
alias dnmrm='dotnet ef migrations remove'
alias dnmu='dotnet ef database update'
alias dndd='dotnet ef database drop'

# Tools
alias se='sudoedit'
alias myip="ip -4 -o addr show scope global | awk '{print \$4}' | cut -d/ -f1"
alias dl='aria2c --enable-http-pipelining=true --max-concurrent-downloads=32 -s 32 -x 16 -k 8M --file-allocation=none --auto-file-renaming=false --summary-interval=0 --console-log-level=warn'

# --------------------------------------------------------------

# Prompt init --------------------------------------------------
command -v fastfetch >/dev/null && fastfetch
# --------------------------------------------------------------
