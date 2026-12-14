#!/usr/bin/env bash
# Build the vertical drawing video: title -> original -> stages -> comparison -> finish.
set -euo pipefail
cd "$(dirname "$0")"
FONT=/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc
FPS=30
OUT=segments
mkdir -p "$OUT"
ENC=(-c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -r $FPS -an)

label() { # stage label box at the top
  local text="$1" color="$2"
  echo "drawbox=x=0:y=90:w=1080:h=170:color=${color}@0.88:t=fill,drawtext=fontfile=$FONT:text='${text}':fontsize=92:fontcolor=white:x=(w-tw)/2:y=128"
}

clip() { # video clip, full-screen vertical, with label
  local in="$1" text="$2" color="$3" out="$4"
  ffmpeg -y -loglevel error -i "$in" -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,setsar=1,$(label "$text" "$color"),fade=t=in:d=0.4" "${ENC[@]}" "$out"
}

photo() { # still photo with slow zoom on a blurred background
  local in="$1" text="$2" color="$3" dur="$4" out="$5"
  local frames=$((dur * FPS))
  ffmpeg -y -loglevel error -i "$in" -filter_complex "[0]scale=1080:1440,setsar=1,split[a][b];[a]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=30:3,eq=brightness=-0.1,loop=$((frames-1)):1:0,setpts=N/$FPS/TB[bg];[b]zoompan=z='1+0.06*on/$frames':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$frames:s=1080x1440:fps=$FPS[fg];[bg][fg]overlay=0:330:shortest=1,$(label "$text" "$color"),fade=t=in:d=0.4" -t "$dur" "${ENC[@]}" "$out"
}

PINK=0xFF4F8B; PURPLE=0x6A4CFF; ORANGE=0xFF8A3D; GREEN=0x1FA971; BLUE=0x2F80ED

cp title.mp4 "$OUT/00_title.mp4"
cp original.mp4 "$OUT/01_original.mp4"
photo source/img8.jpg '1단계  밑그림 그리기' $PURPLE 4 "$OUT/02_sketch_photo.mp4"
clip source/v1_20261208_222712.mp4 '1단계  밑그림 그리기' $PURPLE "$OUT/03_v1.mp4"
clip source/v2_20261208_222805.mp4 '1단계  밑그림 그리기' $PURPLE "$OUT/04_v2.mp4"
clip source/v3_20261208_222829.mp4 '1단계  밑그림 그리기' $PURPLE "$OUT/05_v3.mp4"
clip source/v4_20261209_175435.mp4 '2단계  머리 색칠하기' $ORANGE "$OUT/06_v4.mp4"
clip source/v5_20261209_175829.mp4 '2단계  머리 색칠하기' $ORANGE "$OUT/07_v5.mp4"
photo source/img3.jpg '2단계  머리 색칠하기' $ORANGE 4 "$OUT/08_hair1.mp4"
photo source/img2.jpg '2단계  머리 색칠하기' $ORANGE 4 "$OUT/09_hair2.mp4"
photo source/img4.jpg '3단계  후드와 고글 색칠하기' $BLUE 5 "$OUT/10_hood.mp4"
photo source/img6.jpg '4단계  마지막 다듬기' $GREEN 5 "$OUT/11_final.mp4"

# Comparison: original character (left) vs. daughter's drawing (right)
ffmpeg -y -loglevel error -i source/00_original.jpg -i source/img6.jpg -filter_complex "\
[0]crop=330:476:490:968,scale=500:720,setsar=1[l];[1]scale=540:720,crop=500:720,setsar=1[r];\
color=c=0xFFE3EF:s=1080x1920:d=8[bg];[bg][l]overlay=27:560[t];[t][r]overlay=553:560,\
drawtext=fontfile=$FONT:text='원본':fontsize=70:fontcolor=$PINK:x=27+(500-tw)/2:y=1310,\
drawtext=fontfile=$FONT:text='영주 그림':fontsize=70:fontcolor=$PURPLE:x=553+(500-tw)/2:y=1310,\
$(label '원본과 비교해 볼까요?' $PINK),fade=t=in:d=0.4" -t 8 "${ENC[@]}" "$OUT/12_compare.mp4"

# Finish card with the final drawing
ffmpeg -y -loglevel error -i source/img6.jpg -filter_complex "[0]scale=1080:1440,setsar=1,split[a][b];[a]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=30:3,eq=brightness=-0.1,loop=179:1:0,setpts=N/$FPS/TB[bg];[b]zoompan=z='1.1-0.1*on/180':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=180:s=1080x1440:fps=$FPS[fg];[bg][fg]overlay=0:330:shortest=1,drawbox=x=240:y=1560:w=600:h=200:color=white@0.9:t=fill,drawtext=fontfile=$FONT:text='완성!':fontsize=140:fontcolor=$PINK:x=(w-tw)/2:y=1585,fade=t=in:d=0.4,fade=t=out:st=5:d=1" -t 6 "${ENC[@]}" "$OUT/13_done.mp4"

ls "$OUT"/*.mp4 | sed "s|^|file '$PWD/|; s|$|'|" > "$OUT/list.txt"
ffmpeg -y -loglevel error -f concat -safe 0 -i "$OUT/list.txt" -c copy "$OUT/video_only.mp4"
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/video_only.mp4")
FADE_START=$(python3 -c "print(max(0, $DUR - 3))")
ffmpeg -y -loglevel error -i "$OUT/video_only.mp4" -i bgm.mp3 -filter_complex "[1]atrim=0:$DUR,afade=t=out:st=$FADE_START:d=3[a]" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "이쁜_캐릭터_그림_그리기.mp4"
echo "done: $DUR s"
