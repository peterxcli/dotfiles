# ~/.zshrc sources this file. It runs each profile's shell config, with the
# default profile first.

DOTFILES=${${(%):-%x}:A:h}

source $DOTFILES/profiles/default/zshrc
for _dotfile in $DOTFILES/profiles/*/zshrc(N); do
  [[ $_dotfile == */default/zshrc ]] || source $_dotfile
done
unset _dotfile

# Install a profile from anywhere: `dotfiles ai`, `dotfiles --list`.
dotfiles() { "$DOTFILES/install.sh" "$@" }
