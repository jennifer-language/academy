#!/bin/sh
# usage: ./run.sh program.j [args]
# Starts mock.j on 127.0.0.1:28790, runs the program, then prints the
# mock's log. MOCK_LIMIT passes through to the mock.
# git checks the .env files out readable by everyone, which dotenv refuses
# from Jennifer 0.31.0 on: make them the caller's alone first.
chmod 600 .env.test .env.broken
jennifer run mock.j 28790 > mock.log 2>&1 &
pid=$!
sleep 0.5
jennifer run "$@"
echo "exit $?"
sleep 0.2
kill $pid
echo "---- mock"
cat mock.log
