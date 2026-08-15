#!/usr/bin/bash

ROW_NUMBER=5

B_WIDTH=120
B_HEIGHT=22
# PLAYABLE HEIGHT : 20

FPS=10

BALL="●"

BALL_X=60
BALL_Y=10

INITIAL_VELOCITY_X=2
INITIAL_VELOCITY_Y=1

# DRAWING

draw_board() {
	for ((w=1;w<=B_WIDTH;w++)); do
		if (( w != 1 && w != B_WIDTH )); then
			printf "\033[${ROW_NUMBER};${w}H-"
			printf "\033[$((ROW_NUMBER + B_HEIGHT - 1));${w}H-"
		else
			printf "\033[${ROW_NUMBER};${w}H+"
			printf "\033[$((ROW_NUMBER + B_HEIGHT - 1));${w}H+"
		fi
	done

	for ((h=1;h<B_HEIGHT-1;h++)); do
		printf "\033[$((ROW_NUMBER + ${h}));0H|"
		printf "\033[$((ROW_NUMBER + ${h}));${B_WIDTH}H|"
	done
}

draw_ball() {
    printf "\033[${BALL_Y};${BALL_X}H%s" "$BALL"
}

clear_screen() {
	printf '\033[?1049h'
	printf '\033[2J\033[H'
}


calculate_ball_co_ordinate() {
	((BALL_X+=INITIAL_VELOCITY_X))
	((BALL_Y+=INITIAL_VELOCITY_Y))
}

#calculate collision.
calculate_collision() {
	if(( BALL_X == B_WIDTH )); then
	
}



while ((BALL_X > 0 && BALL_X < B_WIDTH && BALL_Y > ROW_NUMBER && BALL_Y < B_HEIGHT+ROW_NUMBER-1)); do
	clear_screen
	draw_board
	calculate_ball_co_ordinate
	draw_ball
	sleep 0.3
done

# set a finally block that clears everything after the game is over and takes it back to the original state.

printf "\033[$((ROW_NUMBER + ${B_HEIGHT} + 1));0H"

printf "BALL CO_ORDINATE's: (${BALL_X},${BALL_Y})\n"
