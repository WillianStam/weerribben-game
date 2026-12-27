#!/bin/bash
# Puts the pictures of game/tests/trailer.gd together: trailer.sh out.mp4 1920x1080 song.ogg from-second
# Every line: the scene, and what it says underneath.
cd "$(dirname "$0")/preview/trailer" || exit 1
OUT=$1; W=${2%x*}; H=${2#*x}; SONG=$3; FROM=${4:-0}; FONT=../../../game/fonts/LilitaOne.ttf
SIZE=$(( (W < H ? W : H) / 15 )); LIST=(); F=""; n=0
while IFS='|' read -r shot text; do
  [ -f "${shot}_0000.jpg" ] || { echo "geen $shot"; continue; }
  LIST+=(-framerate 30 -i "${shot}_%04d.jpg")
  F+="[$n:v]scale=$W:$H:force_original_aspect_ratio=increase,crop=$W:$H,setsar=1"
  [ -n "$text" ] && F+=",drawtext=fontfile=$FONT:text='$text':fontsize=$SIZE:fontcolor=0xFFF6E2:borderw=$((SIZE/11)):bordercolor=0x0F3536:x=(w-text_w)/2:y=h*0.80:enable='gte(t,0.25)'"
  F+="[v$n];"; n=$((n+1))
done <<'T'
drone|Echte sloten. Echte bruggen.
dorp|Een bootje. Geen haast.
schans|Bijna geen haast.
plank|Hou je vast.
jacht|En hou je gedeisd.
ballon|Iemand nog een broodje?
storm|Weer of geen weer.
winter|Het hele jaar door.
weg|
T
for i in $(seq 0 $((n-1))); do F+="[v$i]"; done
F+="concat=n=$n:v=1:a=0[film];[$n:v]scale=$((W*(W<H?84:52)/100)):-1[naam];[film]split[film][weg]"
T=0; for s in drone dorp schans plank jacht ballon storm winter; do T=$((T+$(ls ${s}_*.jpg 2>/dev/null | wc -l))); done
A=$((T+$(ls weg_*.jpg | wc -l)))
S=$(awk "BEGIN{print $T/30+0.8}"); L=$(awk "BEGIN{print $A/30}")
F=${F%;*};  F+=";[film][naam]overlay=x=(W-w)/2:y=H*0.24:enable='gte(t,$S)'[met];[met]drawtext=fontfile=$FONT:text='Gratis, meteen in je browser':fontsize=$SIZE:fontcolor=0xFFF6E2:borderw=$((SIZE/11)):bordercolor=0x0F3536:x=(w-text_w)/2:y=h*0.80:enable='gte(t,$S)',fade=t=out:st=$(awk "BEGIN{print $L-0.5}"):d=0.5[uit]"
ffmpeg -loglevel error -y "${LIST[@]}" -i ../../../docs/start/naam.webp -ss "$FROM" -t "$L" -i "$SONG" -filter_complex "$F;[$((n+1)):a]afade=t=in:d=0.3,afade=t=out:st=$(awk "BEGIN{print $L-1.5}"):d=1.5[geluid]" -map "[uit]" -map "[geluid]" -c:v libx264 -preset medium -crf 25 -maxrate 7M -bufsize 14M -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$OUT" && echo "$OUT: $L seconden"
