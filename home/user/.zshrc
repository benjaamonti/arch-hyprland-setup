# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝

# evilmoonpenguin config

##############
# Fastfetch
##############

fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/mini.jsonc"

##############
# Fix Java
##############
export _JAVA_AWT_WM_NONREPARENTING=1


##############
# Start P10K
##############
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Set up the prompt

autoload -Uz promptinit
promptinit
prompt adam1

setopt histignorealldups sharehistory

# Use emacs keybindings even if our EDITOR is set to vi
bindkey -e

# Keep 2000 lines of history within the shell and save it to ~/.zsh_history:
HISTSIZE=2000
SAVEHIST=2000
HISTFILE=~/.zsh_history

# Use modern completion system
autoload -Uz compinit
compinit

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

[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh

PATH=$HOME/.local/bin:/snap/bin:/usr/sandbox/:/usr/local/bin:/usr/bin:/bin:/usr/local/games:/usr/games:/usr/share/games:/usr/local/sbin:/usr/sbin:/sbin:/usr/local/bin:/usr/bin:/bin:/usr/local/games:/usr/games


[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

##############
# Plugins
##############

source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh-sudo/sudo.plugin.zsh


##############
# Functions
##############

# Extract nmap information
function extractPorts(){
	ports="$(cat $1 | grep -oP '\d{1,5}/open' | awk '{print $1}' FS='/' | xargs | tr ' ' ',')"
	ip_address="$(cat $1 | grep -oP '\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}' | sort -u | head -n 1)"
	echo -e "\n[*] Extracting information...\n" > extractPorts.tmp
	echo -e "\t[*] IP Address: $ip_address"  >> extractPorts.tmp
	echo -e "\t[*] Open ports: $ports\n"  >> extractPorts.tmp
	echo $ports | tr -d '\n' | xclip -sel clip
	echo -e "[*] Ports copied to clipboard\n"  >> extractPorts.tmp
	cat extractPorts.tmp; rm extractPorts.tmp
}

#remove without trace
function rmk(){
	scrub -p dod $1
	shred -zun 10 -v $1
}


#yazi folder, use q to quit
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# yazi to file path
function yazi-insert-path() {
    local tmp="$(mktemp -t "yazi-chooser.XXXXXX")"
    zle -I
    yazi --chooser-file="$tmp" < /dev/tty > /dev/tty 2>&1
    
    if [[ -f "$tmp" ]]; then
        local chosen_file="$(cat "$tmp")"
        if [[ -n "$chosen_file" ]]; then
            LBUFFER+="${(q)chosen_file}"
        fi
    fi
    
    rm -f "$tmp"
    
    zle reset-prompt
}

# Register the function as a Zsh widget
zle -N yazi-insert-path


# Set 'man' colors
function man() {
    env \
    LESS_TERMCAP_mb=$'\e[01;31m' \
    LESS_TERMCAP_md=$'\e[01;31m' \
    LESS_TERMCAP_me=$'\e[0m' \
    LESS_TERMCAP_se=$'\e[0m' \
    LESS_TERMCAP_so=$'\e[01;44;33m' \
    LESS_TERMCAP_ue=$'\e[0m' \
    LESS_TERMCAP_us=$'\e[01;32m' \
    man "$@"
}

# fzf improvement
function fzf-lovely(){

	if [ "$1" = "h" ]; then
		fzf -m --reverse --preview-window down:20 --preview '[[ $(file --mime {}) =~ binary ]] &&
 	                echo {} is a binary file ||
	                 (bat --style=numbers --color=always {} ||
	                  highlight -O ansi -l {} ||
	                  coderay {} ||
	                  rougify {} ||
	                  cat {}) 2> /dev/null | head -500'

	else
	        fzf -m --preview '[[ $(file --mime {}) =~ binary ]] &&
	                         echo {} is a binary file ||
	                         (bat --style=numbers --color=always {} ||
	                          highlight -O ansi -l {} ||
	                          coderay {} ||
	                          rougify {} ||
	                          cat {}) 2> /dev/null | head -500'
	fi
}



# Instalar desde repos, AUR y Flathub
function pkgf {
  local sel
  sel=$(
    {
      yay -Sl | awk '{printf "arch\t%s\t%s \033[90m[%s]\033[0m\n", $2, $2, $1}'
      flatpak remote-ls flathub --app --columns=ref,name |
        awk -F'\t' '!/\.BaseApp\//{printf "flatpak\t%s\t%s \033[90m[flathub]\033[0m\n", $1, $2}'
    } | fzf --multi --ansi --delimiter=$'\t' --with-nth=3 \
          --preview 'if [ {1} = arch ]; then yay -Sii {2}; else flatpak remote-info flathub {2} | sed "s/^ *//"; fi' \
          --preview-window=down:75%
  ) || return

  awk -F'\t' '$1=="arch"{print $2}' <<<"$sel" | xargs -ro yay -S --noconfirm --cleanafter
  awk -F'\t' '$1=="flatpak"{print $2}' <<<"$sel" | xargs -ro flatpak install -y flathub
}

# Desinstalar paquetes de Arch y apps Flatpak
function pkgr {
  local sel flat
  sel=$(
    {
      yay -Qqen | awk '{printf "arch\t%s\t%s \033[90m[repo]\033[0m\n", $1, $1}'
      yay -Qqem | awk '{printf "arch\t%s\t%s \033[90m[aur]\033[0m\n", $1, $1}'
      flatpak list --app --columns=ref,name |
        awk -F'\t' '{printf "flatpak\t%s\t%s \033[90m[flatpak]\033[0m\n", $1, $2}'
    } | fzf --multi --ansi --delimiter=$'\t' --with-nth=3 \
          --preview 'if [ {1} = arch ]; then yay -Qi {2}; else flatpak info {2} | sed "s/^ *//"; fi' \
          --preview-window=down:75%
  ) || return

  awk -F'\t' '$1=="arch"{print $2}' <<<"$sel" | xargs -ro yay -Rns --noconfirm
  flat=$(awk -F'\t' '$1=="flatpak"{print $2}' <<<"$sel")
  if [ -n "$flat" ]; then
    xargs -ro flatpak uninstall -y --delete-data <<<"$flat"
    flatpak uninstall --unused -y
  fi
}




##############
# Key Binding
##############

bindkey '^y' yazi-insert-path
bindkey "^[[H" beginning-of-line
bindkey "^[[F" end-of-line
bindkey "^[[3~" delete-char
bindkey "^[[1;3C" forward-word
bindkey "^[[1;3D" backward-word

##############
# Alias
##############

#fix sudo with alias
alias sudo='sudo '

#search packages
alias yayf="yay -Slq | fzf --multi --preview 'yay -Sii {1}' --preview-window=down:75% | xargs -ro yay -Sy --noconfirm --cleanafter"
#remove packages
alias yayr="yay -Qqe | fzf --multi --preview 'yay -Qi {1}' --preview-window=down:75% | xargs -ro yay -Rns --noconfirm --cleanafter"


#Better cd
alias home='cd ~'
alias hm='cd ~'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'

# Better aliases
alias ls='lsd --group-dirs=first'
alias cat='bat'
alias cp='cp -i'
alias mv='mv -i'
alias rg='rg --color=auto'
alias upd='sudo pacman -Syu --noconfirm && sudo flatpak update -y'
alias aupd='sudo pacman -Syu --noconfirm && yay -Syu --noconfirm && sudo flatpak update -y'
alias tx='micro'
alias nano='micro'
alias ff='fastfetch'
alias st='speedtest-cli'
alias links='links -anonymous'
alias ld='lazydocker'

# Show the date
alias da='date "+%Y-%m-%d %A %T %Z"'

# ls to show hidden files
alias lsh='lsd -a --group-dirs=first'

# Make executable
alias mx='chmod +x'

# View images on terminal
alias img="kitty +kitten icat "

# Download videos from internet 
alias vd="yt-dlp --xattrs --audio-quality 0 --embed-thumbnail --add-metadata -P '$HOME/Downloads/' "
alias vd4="yt-dlp --xattrs --audio-quality 0 --embed-thumbnail --add-metadata -P '$HOME/Downloads/' -t mp4"

# Download music from internet
alias mudw="yt-dlp --xattrs -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --add-metadata -P '$HOME/Downloads/' "

# Download playlist from internet
alias pmdw="yt-dlp --xattrs -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --add-metadata -o '$HOME/Downloads/%(playlist_title)s/%(playlist_index)s.%(title)s.%(ext)s' --playlist-reverse "

##############
# End P10k
##############

(( ! ${+functions[p10k-instant-prompt-finalize]} )) || p10k-instant-prompt-finalize

source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme
source <(fzf --zsh)


export PATH="$PATH:$HOME/flutter/bin"
export PATH="$HOME/.local/bin:$PATH"
