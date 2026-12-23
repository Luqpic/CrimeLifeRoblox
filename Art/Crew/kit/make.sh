#!/bin/zsh
# ./make.sh KEY [KEY ...]   build, paint, export and preview (../<KEY>/); two jobs at a time. ./make.sh all = everyone
cd "${0:A:h}"; B=/Applications/Blender.app/Contents/MacOS/Blender; P=${PY:-python3}   # PY: a python with pillow and numpy
K=("$@"); [[ $1 == all ]] && K=($($P -c "import specs; print(*specs.CREW)")); H=$(( (${#K}+1)/2 ))
export BLENDER_USER_RESOURCES=${TMPDIR:-/tmp}/crewkit_blender; mkdir -p $BLENDER_USER_RESOURCES   # own settings folder: two Blenders starting together fight over the installed add-ons
run() { local L=("$@"); [[ ${#L} == 0 ]] && return; $B -b --factory-startup -P build.py -- .. $L 2>&1 | grep -E "BUILT|Error|error|File|assert" ; [[ -n $BUILD_ONLY ]] && return; $P paint.py .. $L && $B -b --factory-startup -P build.py -- --export .. $L 2>&1 | grep -E "EXPORTED|Error|error|File" }
run ${K[1,$H]} & run ${K[$((H+1)),-1]} & wait
