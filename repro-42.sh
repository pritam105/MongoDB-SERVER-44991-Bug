#!/usr/bin/env bash
set -euo pipefail

# --- HARD-CODED FOR MongoDB 4.2.1 ---
MONGO_BIN="/opt/mongo/mongodb-4.2/bin"
DB="/data/4.2"
PORT=27018
LOG="/var/log/mongo/42.log"

# parallelTester.js should be next to this script
PAR_LIB="./parallelTester.js"

start() {
    echo "[repro42] START: killing old mongod, resetting $DB"

    sudo killall -9 -w mongod mongo || true

    sudo rm -rf "$DB"
    sudo mkdir -p "$DB" /var/log/mongo

    echo "[repro42] launching mongod @ $MONGO_BIN/mongod"
    sudo "$MONGO_BIN/mongod" \
        --dbpath "$DB" \
        --port "$PORT" \
        --wiredTigerCacheSizeGB 10 \
        --fork \
        --logpath "$LOG" \
        --bind_ip 0.0.0.0

    sleep 3
    "$MONGO_BIN/mongo" --quiet --port "$PORT" --eval 'db.runCommand({ping:1})' || true
}

insert() {
    echo "[repro42] INSERT: creating indexes + inserting data"

    "$MONGO_BIN/mongo" --quiet --port "$PORT" --eval "
        load('$PAR_LIB');

        for (var b = 0; b < 10; b++) {
            var spec = {x:1, a:1, _id:1};
            spec['b'+b] = 1;
            db.c0.createIndex(spec);
            db.c1.createIndex(spec);
            db.c2.createIndex(spec);
            db.c3.createIndex(spec);
            db.c4.createIndex(spec);
        }

        var nthreads = 5;
        var threads = [];

        for (var t = 0; t < nthreads; t++) {
            var thread = new ScopedThread(function(t) {
                var size = 20;
                var count = 1000000;
                var every = 1000;
                var x = Array(size+1).join('x');
                var c = db['c'+t];
                var many = [];

                for (var i = 0; i < count; i++) {
                    if (i % every == 0) {
                        if (i > 0) c.insertMany(many);
                        many = [];
                    }
                    var doc = {_id:i, x:x, a:0,
                        b0:0,b1:0,b2:0,b3:0,b4:0,b5:0,b6:0,b7:0,b8:0,b9:0};
                    many.push(doc);
                    if (i % 10000 == 0) print('insert thread',t,'i',i);
                }
                if (many.length) c.insertMany(many);
            }, t);

            threads.push(thread);
            thread.start();
        }

        for (var t = 0; t < nthreads; t++) threads[t].join();
    "

    echo "[repro42] INSERT done"
}

update() {
    echo "[repro42] UPDATE: updating ~20% of docs using 5 threads"

    "$MONGO_BIN/mongo" --quiet --port "$PORT" --eval "
        load('$PAR_LIB');

        var nthreads = 5;
        var threads = [];

        for (var t = 0; t < nthreads; t++) {
            var thread = new ScopedThread(function(t) {
                var mod = 100;
                var c = db['c'+t];
                for (var i = 0; i < 20; i++) {
                    c.updateMany({_id: {\$mod:[mod, i % mod]}}, {\$inc:{a:1}});
                }
                print('update thread',t,'done');
            }, t);

            threads.push(thread);
            thread.start();
        }

        for (var t = 0; t < nthreads; t++) threads[t].join();
    "

    echo "[repro42] UPDATE done"
}

if [[ $# -gt 0 ]]; then
  "$@"
else
  start
  insert
  update
fi
