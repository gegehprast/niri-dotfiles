#!/usr/bin/env fish

# Keep the Android Emulator's tiled column at the skin's aspect ratio, so the
# area niri gives it never exceeds the skin (the excess renders black).
# Width is derived from the window height niri assigns, so it works on any
# monitor resolution/rotation. Re-applies only when that height changes
# (e.g. moved to another monitor), so manual width changes are left alone.

# Pixel 7 skin: 657x1392 window with no black area
set ratio_w 657
set ratio_h 1392

# "id=height" of windows already sized
set -g sized

niri msg -j event-stream | while read -l line
    # Emits "closed <id>" or "<id> <height> <floating>" per emulator window
    set -l rows (echo $line | jq -r '
        if .WindowClosed then "closed \(.WindowClosed.id)"
        else
            ((.WindowsChanged.windows // []) + ([.WindowOpenedOrChanged.window] - [null]))[]
            | select(.app_id == "Emulator" and (.title | startswith("Android Emulator")))
            | "\(.id) \(.layout.window_size[1]) \(.is_floating)"
        end')

    for row in $rows
        set -l f (string split ' ' -- $row)
        if test $f[1] = closed
            set -g sized (string match -v -- "$f[2]=*" $sized)
            continue
        end

        set -l id $f[1]
        set -l height $f[2]
        test $f[3] = true; and continue
        test $height -gt 0; or continue
        contains -- "$id=$height" $sized; and continue

        set -l width (math --scale 0 "$height * $ratio_w / $ratio_h")
        niri msg action set-window-width --id $id $width
        set -g sized (string match -v -- "$id=*" $sized) "$id=$height"
    end
end
