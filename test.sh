#!/bin/bash

ROW_NUMBER=0

B_WIDTH=120
B_HEIGHT=36

BALL="●"
BALL_X=61
BALL_Y=10

PADDLE_BLOCK="█"
PADDLE_HEIGHT=6

PADDLE_LEFT_X=3
PADDLE_LEFT_Y=$((B_HEIGHT/2 - PADDLE_HEIGHT/2))

PADDLE_RIGHT_X=$((B_WIDTH-2))
PADDLE_RIGHT_Y=$((B_HEIGHT/2 - PADDLE_HEIGHT/2))

INITIAL_VELOCITY_X=2
INITIAL_VELOCITY_Y=-1

# Arrow keys arrive as a 3-byte escape sequence, not a single character.
KEY_UP=$'\x1b[A'
KEY_DOWN=$'\x1b[B'

KEY_FILE=$(mktemp "${TMPDIR:-/tmp}/pong_key.XXXXXX")
READER_PID=""

# SCORE VARIABLES
LEFT_PLAYER_SCORE=0
RIGHT_PLAYER_SCORE=0

# ---------- STATE (input + physics) ----------

move_paddle() {
    local key=$1

    case "$key" in
        w)
            if (( PADDLE_LEFT_Y > 2 )); then (( PADDLE_LEFT_Y-- )); fi
            ;;
        s)
            if (( PADDLE_LEFT_Y + PADDLE_HEIGHT < B_HEIGHT )); then (( PADDLE_LEFT_Y++ )); fi
            ;;
        "$KEY_UP")
            if (( PADDLE_RIGHT_Y > 2 )); then (( PADDLE_RIGHT_Y-- )); fi
            ;;
        "$KEY_DOWN")
            if (( PADDLE_RIGHT_Y + PADDLE_HEIGHT < B_HEIGHT )); then (( PADDLE_RIGHT_Y++ )); fi
            ;;
    esac
}

# Called once per frame. Never blocks: just checks whether the reader
# process dropped a key in the file since we last looked.
consume_input() {
    if [[ -s "$KEY_FILE" ]]; then
        local key
        # drain every key queued up since the last frame, in the order they arrived,
        # so two near-simultaneous presses (w + up arrow) both get applied
        while IFS= read -r key; do
            move_paddle "$key"
        done < "$KEY_FILE"
        : > "$KEY_FILE"     # clear the queue now that everything's been applied
    fi
}

calculate_ball_co_ordinate() {
    ((BALL_X+=INITIAL_VELOCITY_X))
    ((BALL_Y+=INITIAL_VELOCITY_Y))
    if ((BALL_X>B_WIDTH)); then BALL_X=B_WIDTH; fi
    if ((BALL_Y>B_HEIGHT)); then BALL_Y=B_HEIGHT; fi
	if ((BALL_X<1)); then BALL_X=1; fi
	if ((BALL_Y<1)); then BALL_Y=1; fi
}

calculate_collision() {
    # top / bottom walls
    if (( BALL_Y >= B_HEIGHT || BALL_Y <= 1 )); then
        (( INITIAL_VELOCITY_Y *= -1 ))
    fi

    # left paddle — only reflect if the ball is moving toward it and
    # actually within the paddle's Y range
    if (( BALL_X <= PADDLE_LEFT_X && INITIAL_VELOCITY_X < 0 )); then
        if (( BALL_Y >= PADDLE_LEFT_Y && BALL_Y < PADDLE_LEFT_Y + PADDLE_HEIGHT )); then
            (( INITIAL_VELOCITY_X *= -1 ))
        fi
    fi

    # right paddle — same idea, mirrored
    if (( BALL_X >= PADDLE_RIGHT_X && INITIAL_VELOCITY_X > 0 )); then
        if (( BALL_Y >= PADDLE_RIGHT_Y && BALL_Y < PADDLE_RIGHT_Y + PADDLE_HEIGHT )); then
            (( INITIAL_VELOCITY_X *= -1 ))
        fi
    fi

    # ball got past a paddle -> that's a point, and the ball needs resetting
    if (( BALL_X <= 1 )); then
        (( RIGHT_PLAYER_SCORE += 1 ))
        reset_ball
    elif (( BALL_X >= B_WIDTH )); then
        (( LEFT_PLAYER_SCORE += 1 ))
        reset_ball
    fi
}

reset_ball() {
    BALL_X=$((B_WIDTH/2))
    BALL_Y=$((B_HEIGHT/2))
    (( RANDOM % 2 == 0 )) && INITIAL_VELOCITY_X=2 || INITIAL_VELOCITY_X=-2
    (( RANDOM % 2 == 0 )) && INITIAL_VELOCITY_Y=1 || INITIAL_VELOCITY_Y=-1
}

# ---------- DRAWING ----------

draw_board() {
    for ((w=1;w<=B_WIDTH;w++)); do
        if (( w != 1 && w != B_WIDTH )); then
            printf "\033[${ROW_NUMBER};${w}H-"
            printf "\033[$((ROW_NUMBER + B_HEIGHT));${w}H-"
        else
            printf "\033[1;${w}H+"
            printf "\033[$((1 + B_HEIGHT - 1));${w}H+"
        fi
    done
    for ((h=2;h<B_HEIGHT;h++)); do
        printf "\033[$((ROW_NUMBER + h));1H|"
        printf "\033[$((ROW_NUMBER + h));${B_WIDTH}H|"
    done
}

draw_paddle() {
    local paddle_x=$1
    local paddle_y=$2
    for ((i=0; i<PADDLE_HEIGHT; i++)); do
        printf "\033[$((paddle_y + i));${paddle_x}H%s" "$PADDLE_BLOCK"
    done
}

draw_ball() {
    printf "\033[${BALL_Y};${BALL_X}H%s" "$BALL"
}

clear_screen() {
    printf '\033[2J\033[H'
}

draw_score_board() {
    printf "\033[$((B_HEIGHT + 2));1H\033[KLeft: %-3d  Right: %-3d" \
        "$LEFT_PLAYER_SCORE" "$RIGHT_PLAYER_SCORE"
}

# ---------- INPUT READER (separate background process) ----------
# The only thing allowed to block on read. Runs as its own process, so
# however long it waits, the render loop below never notices.

start_input_reader() {
    stty -echo -icanon < /dev/tty
    (
        while true; do
            stty min 1 time 0 < /dev/tty   # block here until a key is pressed
            read -rsn1 key < /dev/tty

            if [[ $key == $'\x1b' ]]; then
                # arrow keys send ESC followed by 2 more bytes ('[' then 'A' or 'B').
                # switch to a short timeout (0.1s) just to catch those, then go back
                # to blocking for the next real keypress.
                stty min 0 time 1 < /dev/tty
                read -rsn2 rest < /dev/tty
                key+="$rest"
            fi

            printf '%s\n' "$key" >> "$KEY_FILE"
        done
    ) &
	# $! is a special bash parameter that always holds the process ID of the most recently backgrounded job 
	# — i.e., whatever you just launched with &. 
    READER_PID=$!
}

# ---------- SETUP / TEARDOWN ----------

init_screen() {
    printf '\033[?1049h'
    printf '\033[2J\033[H'
    printf '\033[?25l'
    OLD_STTY=$(stty -g < /dev/tty)
}

cleanup() {
    [[ -n "$READER_PID" ]] && kill "$READER_PID" 2>/dev/null
    rm -f "$KEY_FILE"
    stty "$OLD_STTY" < /dev/tty
    printf '\033[?25h'
    printf '\033[?1049l'
}

# ---------- MAIN ----------

init_screen
trap cleanup EXIT
start_input_reader

# paint the very first frame immediately
draw_board
draw_paddle "$PADDLE_LEFT_X" "$PADDLE_LEFT_Y"
draw_paddle "$PADDLE_RIGHT_X" "$PADDLE_RIGHT_Y"
draw_ball
draw_score_board
while true; do
    consume_input
    calculate_ball_co_ordinate
    calculate_collision

    clear_screen
    draw_board
    draw_paddle "$PADDLE_LEFT_X" "$PADDLE_LEFT_Y"
    draw_paddle "$PADDLE_RIGHT_X" "$PADDLE_RIGHT_Y"
    draw_ball
	draw_score_board

    sleep 0.1
done