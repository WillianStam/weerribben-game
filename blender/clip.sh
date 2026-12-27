#!/bin/bash
# A short film of one joke: clip.sh out.mp4 1080x1920 song.ogg from-second < lines of  shot|first picture|pictures|text
# The pictures come from game/tests/trailer.gd (LANG_=3 makes them longer). It ends with the name and where to play.
cd "$(dirname "$0")/preview/trailer" || exit 1
OUT=$1; W=${2%x*}; H=${2#*x}; SONG=$3; FROM=${4:-0}; FONT=../../../game/fonts/LilitaOne.ttf
SIZE=$(( (W < H ? W : H) / 14 )); LIST=(); F=""; n=0; T=0
STYLE="fontfile=$FONT:fontsize=$SIZE:fontcolor=0xFFF6E2:borderw=$((SIZE/10)):bordercolor=0x0F3536:x=(w-text_w)/2"
while IFS='|' read -r shot first many text; do
  [ -f "${shot}_0000.jpg" ] || { echo "geen $shot"; exit 1; }
  LIST+=(-framerate 30 -start_number "$first" -i "${shot}_%04d.jpg")
  F+="[$n:v]trim=end_frame=$many,setpts=PTS-STARTPTS,scale=$W:$H:force_original_aspect_ratio=increase,crop=$W:$H,setsar=1"
  # A bar in the text starts a new line.
  y=0; IFS='/' read -ra rows <<< "$text"
  for row in "${rows[@]}"; do F+=",drawtext=$STYLE:text='$row':y=h*0.17+$y"; y=$((y+SIZE*5/4)); done
  F+="[v$n];"; n=$((n+1)); T=$((T+many)); LAST=$many
done
for i in $(seq 0 $((n-1))); do F+="[v$i]"; done
S=$(awk "BEGIN{print ($T-$LAST)/30+0.5}"); L=$(awk "BEGIN{print $T/30}")
F+="concat=n=$n:v=1:a=0[film];[$n:v]scale=$((W*84/100)):-1[naam];[film][naam]overlay=x=(W-w)/2:y=H*0.30:enable='gte(t,$S)'[met];[met]drawtext=$STYLE:text='Gratis, meteen in je browser':y=h*0.62:enable='gte(t,$S)',fade=t=out:st=$(awk "BEGIN{print $L-0.4}"):d=0.4[uit]"
ffmpeg -loglevel error -y "${LIST[@]}" -i ../../../docs/start/naam.webp -ss "$FROM" -t "$L" -i "$SONG" -filter_complex "$F;[$((n+1)):a]afade=t=in:d=0.2,afade=t=out:st=$(awk "BEGIN{print $L-1.2}"):d=1.2[geluid]" -map "[uit]" -map "[geluid]" -c:v libx264 -preset medium -crf 25 -maxrate 7M -bufsize 14M -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$OUT" && echo "$OUT: $L seconden"
