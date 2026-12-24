set +e
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq >/dev/null 2>&1
sudo apt-get install -y -qq clang libssl-dev libreadline-dev libcmocka-dev autoconf automake libtool pkg-config zlib1g-dev flex bison >/dev/null 2>&1; echo APT=$?
./bootstrap >/tmp/bs.log 2>&1; echo BOOT=$?
CC=clang ./configure --disable-shared --disable-pcsc --enable-fuzzing FUZZING_LIBS=-fsanitize=fuzzer,address,undefined CFLAGS='-g -O1 -fsanitize=address,undefined -fsanitize-coverage=trace-pc-guard,trace-cmp -fno-omit-frame-pointer' LDFLAGS='-fsanitize=address,undefined' >/tmp/cf.log 2>&1; echo CONF=$?
make -j4 -C src >/tmp/src.log 2>&1; echo SRC=$?
make -C src/tests/fuzzing fuzz_pkcs15_decode >/tmp/fz.log 2>&1; echo FUZZB=$?
cd src/tests/fuzzing && mkdir -p /tmp/corpus
ASAN_OPTIONS=detect_leaks=0 timeout 1200 ./fuzz_pkcs15_decode -max_total_time=1140 -print_final_stats=1 /tmp/corpus >/tmp/run.log 2>&1; echo RUN=$?
echo "--- stats/errors (input hex dumps excluded)"
grep -E "ERROR: |SUMMARY: |^    #[0-4] |^#[0-9]+ |stat::number_of_executed_units|cov: " /tmp/run.log | head -40
ls /tmp/corpus | wc -l
