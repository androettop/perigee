# Flat blocks like the bar: the folder on the accent, as the active workspace, and the git branch on the
# selection gray. Blue is the accent, which the interface sets as the terminal palette; red after a failure.
function fish_prompt
    set -l last $status
    test $last -eq 0; and set -l color blue; or set -l color red
    set_color -b $color black
    echo -n " "(prompt_pwd)" "
    set -l branch (command git symbolic-ref --short HEAD 2>/dev/null; or command git rev-parse --short HEAD 2>/dev/null)
    if test -n "$branch"
        command git diff --quiet --ignore-submodules HEAD 2>/dev/null; or set branch "$branch*"
        set_color -b black brwhite
        echo -n " $branch "
    end
    set_color normal
    echo -n " "
end
