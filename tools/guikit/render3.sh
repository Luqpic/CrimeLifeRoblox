#!/bin/zsh
# ui3.py -> out3/sheet.png (4x) -> out3/*.png + kit.json. usage: zsh render3.sh <scratch dir>
cd "${0:a:h}" && python3 ui3.py || exit 1
H=$(python3 -c "import json;print(json.load(open('ui3_slices.json'))['height'])")
rm -f out3/sheet.png
"/Applications/Google Chrome Dev.app/Contents/MacOS/Google Chrome Dev" --headless=new --disable-gpu --hide-scrollbars --no-first-run --user-data-dir=$1/chr --default-background-color=00000000 --force-device-scale-factor=4 --window-size=1200,$H --screenshot="$PWD/out3/sheet.png" "file://$PWD/ui3_sheet.html" >$1/chr.log 2>&1 &
CP=$!
for i in {1..60}; do sleep 1; grep -q "bytes written" $1/chr.log && break; done
kill $CP 2>/dev/null
uv run -q --with pillow python crop.py ui3
