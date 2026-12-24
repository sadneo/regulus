alias tree="eza -T --sort type --git-ignore"
alias ls="eza --sort type"
alias ll="eza -lg --sort type"
alias dot="git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME"
alias q="rlwrap -r ~/Projects/q/l64/q"

if status is-interactive
    set fish_greeting
    direnv hook fish | source
end

if test -f ~/.config/fish/secrets.fish
    source ~/.config/fish/secrets.fish
end
