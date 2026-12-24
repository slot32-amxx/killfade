# What is special about this plugin. All the other files in ci/ come from the standards and are the same everywhere.

# The tests go through several maps
TEST_TIME=240

# The test plugins share tests/killfade_util.inc
compile_tests() {
	for source in "$root"/tests/*.sma; do compile "$source" "$root/build/tests/$(basename "$source" .sma).amxx" "-i$root/tests"; done
}
