# ~/.zshrc sources this file. It runs each profile's shell config, with the
# default profile first. A profile's config does nothing on a machine that
# does not have its tool.

DOTFILES=${${(%):-%x}:A:h}

source $DOTFILES/profiles/default/zshrc
for _dotfile in $DOTFILES/profiles/*/zshrc(N); do
  [[ $_dotfile == */default/zshrc ]] || source $_dotfile
done
unset _dotfile
