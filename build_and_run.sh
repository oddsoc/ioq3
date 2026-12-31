#!/bin/bash

# Builds ioquake3 for x86-64 Linux with asjcc, and runs it in a window. Only what
# has changed since the last time is built.
#
# usage: ./build_and_run.sh [--pk3 <folder>] [<game option>...]
#
# --pk3 says where the game's .pk3 files are, such as pak0.pk3. They're linked to
# from build/Release/baseq3, so this is only needed the first time.
#
# Any other options go to the game after the ones here, so they can replace them.
# For example, to go straight to a map with a bot:
#
#   ./build_and_run.sh +devmap q3dm17 +addbot sarge 3
#
#   CC=<path>      where asjcc is, if it isn't in $PATH
#   WIDTH, HEIGHT  the size of the window, which is 1920x1080 if they aren't set
#   QVM=1          use the game code in the .pk3 files, not what asjcc built
#   JOBS=<n>       how many files to compile at once

set -e

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
build=$root/build
out=$build/Release
log=$build/build.log

fail() {
	echo "build_and_run.sh: $*" >&2
	exit 1
}

case ${1:-} in
	-h | --help) sed -n '3,/^$/s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit ;;
	--pk3)
		[ -e "${2:-}/pak0.pk3" ] || fail "--pk3 needs the folder which has pak0.pk3 in it"
		pk3=$(cd "$2" && pwd)
		shift 2 ;;
esac

[ -n "$pk3" ] || [ -e "$out/baseq3/pak0.pk3" ] \
	|| fail "the game's .pk3 files are needed. Use --pk3 <folder> to say where they are"
command -v cmake >/dev/null || fail "cmake is needed"
compiler=$(command -v "${CC:-asjcc}") || fail "can't find ${CC:-asjcc}. Set CC to where asjcc is"
compiler=$(realpath -s "$compiler")

if [ -e "$build/CMakeCache.txt" ] \
		&& ! grep -q '^CMAKE_TOOLCHAIN_FILE:.*x86_64-asjcc.cmake$' "$build/CMakeCache.txt"; then
	fail "$build was made for something else. Move or delete it first"
fi

mkdir -p "$out/baseq3"
if [ -n "$pk3" ] && [ "$pk3" != "$out/baseq3" ]; then
	ln -sf "$pk3"/*.pk3 "$out/baseq3"
fi

echo "Building. The details are in $log"
cmake -S "$root" -B "$build" --toolchain "$root/cmake/toolchains/x86_64-asjcc.cmake" \
	-DCMAKE_C_COMPILER="$compiler" -DCMAKE_BUILD_TYPE=Release >"$log" 2>&1 || {
	cat "$log" >&2
	fail "CMake failed. If it can't find SDL2: sudo apt install libsdl2-dev"
}
cmake --build "$build" -j "${JOBS:-$(nproc)}" >>"$log" 2>&1 || {
	grep -E -A5 'error:|undefined reference|\*\*\*' "$log" | head -n 40 >&2
	fail "the build failed"
}

# 0 is a native library and 2 is a compiled QVM. The game saves these, so they're
# always given. sv_pure would only allow the game code in the .pk3 files
if [ "${QVM:-}" == 1 ]; then
	game=(+set vm_game 2 +set vm_cgame 2 +set vm_ui 2)
else
	game=(+set sv_pure 0 +set vm_game 0 +set vm_cgame 0 +set vm_ui 0)
fi

# The field of view is for a wide window, as the default is meant for 4:3
exec "$out/ioquake3" +set fs_basepath "$out" "${game[@]}" \
	+set r_fullscreen 0 +set r_mode -1 \
	+set r_customwidth "${WIDTH:-1920}" +set r_customheight "${HEIGHT:-1080}" \
	+set cg_fov 106 "$@"
