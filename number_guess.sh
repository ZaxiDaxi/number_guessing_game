#!/bin/bash

PSQL="psql --username=freecodecamp --dbname=number_guess -X -t --no-align -v ON_ERROR_STOP=1 -c"

echo "Enter your username:"
IFS= read -r USERNAME || exit 0
SQL_USERNAME=${USERNAME//\'/\'\'}

USER_DATA=$($PSQL "SELECT user_id, games_played, best_game FROM users WHERE username = '$SQL_USERNAME';") || exit 1

if [[ -z $USER_DATA ]]; then
  USER_ID=$($PSQL "INSERT INTO users(username) VALUES ('$SQL_USERNAME') RETURNING user_id;" -q) || exit 1
  echo "Welcome, $USERNAME! It looks like this is your first time here."
else
  IFS='|' read -r USER_ID GAMES_PLAYED BEST_GAME <<< "$USER_DATA"
  BEST_GAME=${BEST_GAME:-0}
  echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi

SECRET_NUMBER=$((RANDOM % 1000 + 1))
NUMBER_OF_GUESSES=0

echo "Guess the secret number between 1 and 1000:"

while IFS= read -r GUESS; do
  ((NUMBER_OF_GUESSES += 1))

  if [[ ! $GUESS =~ ^[+-]?[0-9]+$ ]]; then
    echo "That is not an integer, guess again:"
    continue
  fi

  DIGITS=${GUESS#[-+]}
    while [[ $DIGITS == 0* && ${#DIGITS} -gt 1 ]]; do
    DIGITS=${DIGITS#0}
  done
  DIGITS=${DIGITS:-0}

  if [[ $GUESS == -* && $DIGITS != 0 ]]; then
    echo "It's higher than that, guess again:"
  elif [[ ${#DIGITS} -gt 4 ]]; then
    echo "It's lower than that, guess again:"
  else
    GUESS_VALUE=$((10#$DIGITS))

    if ((GUESS_VALUE > SECRET_NUMBER)); then
      echo "It's lower than that, guess again:"
    elif ((GUESS_VALUE < SECRET_NUMBER)); then
      echo "It's higher than that, guess again:"
    else
      $PSQL "UPDATE users SET games_played = games_played + 1,
        best_game = CASE WHEN best_game IS NULL OR best_game > $NUMBER_OF_GUESSES
          THEN $NUMBER_OF_GUESSES ELSE best_game END
        WHERE user_id = $USER_ID;" > /dev/null || exit 1
      echo "You guessed it in $NUMBER_OF_GUESSES tries. The secret number was $SECRET_NUMBER. Nice job!"
      break
    fi
  fi
done
