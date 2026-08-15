#!/bin/bash

ROW_NUMBER=0

B_WIDTH=120
B_HEIGHT=36
# PLAYABLE HEIGHT : 20

FPS=10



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

# ANGLE_OF_INCEDENCE=45 as we have taken both the velocity same to ease out the calculations.

# DRAWING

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
		printf "\033[$((ROW_NUMBER + ${h}));1H|"
		printf "\033[$((ROW_NUMBER + ${h}));${B_WIDTH}H|"
	done
}

draw_ball() {
    printf "\033[${BALL_Y};${BALL_X}H%s" "$BALL"
}

clear_screen() {
	# alternate screen buffer non-ansi
	printf '\033[?1049h'
	# to clear the screen and move the cursor to position 1 ansi
	printf '\033[2J\033[H'
}


calculate_ball_co_ordinate() {
	# to handle over-shoot: ballx + initvx <= width then no issue else ballx = width
	((BALL_X+=INITIAL_VELOCITY_X))
	((BALL_Y+=INITIAL_VELOCITY_Y))
	if ((BALL_X>B_WIDTH)); then
		BALL_X=B_WIDTH
	fi
	
	if((BALL_Y>B_HEIGHT)); then
		BALL_Y=B_HEIGHT
	fi
}

#calculate collision.
calculate_collision() {
    if (( BALL_X >= B_WIDTH || BALL_X <= 1 )); then
        (( INITIAL_VELOCITY_X *= -1 ))
    fi

	# if (( BALL_X >= B_WIDTH || BALL_X <= 1 )); then
    #     exit
	# 	# instead of exit handle the sidha boundry case.
    # fi

    if (( BALL_Y >= B_HEIGHT || BALL_Y <= 1 )); then
        (( INITIAL_VELOCITY_Y *= -1 ))
    fi
}

draw_paddle() {
    local paddle_x=$1
    local paddle_y=$2

    for ((i=0; i<PADDLE_HEIGHT; i++)); do
        printf "\033[$((paddle_y + i));${paddle_x}H%s" "$PADDLE_BLOCK"
    done
}

handle_left_paddle(){
	draw_paddle $PADDLE_LEFT_X $PADDLE_LEFT_Y

}

handle_right_paddle(){
	draw_paddle $PADDLE_RIGHT_X $PADDLE_RIGHT_Y
	
}


# while ((BALL_X > 0 && BALL_X < B_WIDTH && BALL_Y > ROW_NUMBER && BALL_Y < B_HEIGHT+ROW_NUMBER-1)); do
while true; do
	clear_screen
	calculate_ball_co_ordinate
	calculate_collision
	draw_board
	handle_left_paddle
	handle_right_paddle
	draw_ball
	sleep 0.1
done

# set a finally block that clears everything after the game is over and takes it back to the original state.

printf "\033[$((ROW_NUMBER + ${B_HEIGHT} + 1));0H"

printf "BALL CO_ORDINATE's: (${BALL_X},${BALL_Y})\n"
