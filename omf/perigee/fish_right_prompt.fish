# The status of a failed command, and how long the last one took when it was long enough to wonder.
function fish_right_prompt
    set -l last $status
    set_color brblack
    test $CMD_DURATION -gt 3000; and echo -n (math -s1 $CMD_DURATION / 1000)"s "
    set_color red
    test $last -ne 0; and echo -n $last
    set_color normal
end
