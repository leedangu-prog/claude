#!/usr/bin/env bash
# Build the vertical drawing video: title -> original -> stages -> comparison -> finish.
set -euo pipefail
cd "$(dirname "$0")"
FONT=/usr/share/fonts/truetype/nanum/NanumSquareRoundEB.ttf
[ -f "$FONT" ] || FONT=/usr/share/fonts/truetype/nanum/NanumSquareRoundB.ttf
FPS=30
SPEED=2.1          # playback speed for drawing clips (fits the video to ~3 minutes)
BGM=bgm2.mp3
OUT=segments
rm -rf "$OUT"; mkdir -p "$OUT"
ENC=(-c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -r $FPS -an)
PINK=0xFF4F8B; PURPLE=0x6A4CFF; ORANGE=0xFF8A3D; GREEN=0x1FA971; BLUE=0x2F80ED; TEAL=0x00A3B4; RED=0xE5484D

step_label() { # two-line label at the bottom: small step number + big title
  local step="$1" title="$2" color="$3"
  echo "drawbox=x=0:y=1610:w=1080:h=230:color=${color}@0.9:t=fill,\
drawtext=fontfile=$FONT:text='${step}':fontsize=54:fontcolor=white@0.9:x=(w-tw)/2:y=1635,\
drawtext=fontfile=$FONT:text='${title}':fontsize=90:fontcolor=white:borderw=3:bordercolor=black@0.25:x=(w-tw)/2:y=1712"
}
plain_label() { # one-line label at the bottom
  local title="$1" color="$2"
  echo "drawbox=x=0:y=1640:w=1080:h=170:color=${color}@0.9:t=fill,\
drawtext=fontfile=$FONT:text='${title}':fontsize=92:fontcolor=white:borderw=3:bordercolor=black@0.25:x=(w-tw)/2:y=1680"
}

clip() { # sped-up video clip, full-screen vertical, with label
  local in="$1" label="$2" out="$3"
  ffmpeg -y -loglevel error -i "$in" -vf "setpts=PTS/$SPEED,fps=$FPS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,setsar=1,$label,fade=t=in:d=0.3" "${ENC[@]}" "$out"
}

photo() { # still image with slow zoom on a blurred background; $5 = optional crop
  local in="$1" label="$2" dur="$3" out="$4" crop="${5:-null}"
  local frames=$((dur * FPS))
  ffmpeg -y -loglevel error -i "$in" -filter_complex "[0]$crop,scale=1080:1440,setsar=1,split[a][b];\
[a]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=30:3,eq=brightness=-0.1,loop=$((frames-1)):1:0,setpts=N/$FPS/TB[bg];\
[b]zoompan=z='1+0.06*on/$frames':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$frames:s=1080x1440:fps=$FPS[fg];\
[bg][fg]overlay=0:140:shortest=1,$label,fade=t=in:d=0.4" -t "$dur" "${ENC[@]}" "$out"
}

# Title card
ffmpeg -y -loglevel error -f lavfi -i "color=c=0xFFD6E8:s=1080x1920:d=4" -vf "\
drawbox=x=90:y=740:w=900:h=440:color=white@0.9:t=fill,\
drawtext=fontfile=$FONT:text='이쁜 캐릭터':fontsize=120:fontcolor=$PINK:x=(w-tw)/2:y=800,\
drawtext=fontfile=$FONT:text='그림 그리기':fontsize=120:fontcolor=$PURPLE:x=(w-tw)/2:y=975,fade=t=in:d=0.6" "${ENC[@]}" "$OUT/00_title.mp4"

photo source/00_original.jpg "$(plain_label '원본 캐릭터' $PINK)" 5 "$OUT/01_original.mp4" "crop=330:476:490:968"

S1=$(step_label '1단계' '밑그림 그리기' $PURPLE)
photo source/img8.jpg "$S1" 4 "$OUT/02_sketch.mp4"
clip source/v0a_20261208_222427.mp4 "$S1" "$OUT/02a_v0a.mp4"
clip source/v0b_20261208_222539.mp4 "$(step_label '1단계' '얼굴 그리기' $PURPLE)" "$OUT/02b_v0b.mp4"
clip source/v0c_20261208_222627.mp4 "$S1" "$OUT/02c_v0c.mp4"
clip source/v1_20261208_222712.mp4 "$S1" "$OUT/03_v1.mp4"
clip source/v2_20261208_222805.mp4 "$S1" "$OUT/04_v2.mp4"
clip source/v3_20261208_222829.mp4 "$S1" "$OUT/05_v3.mp4"

S2=$(step_label '2단계' '머리 색칠하기' $ORANGE)
clip source/v4_20261209_175435.mp4 "$S2" "$OUT/06_v4.mp4"
clip source/v5_20261209_175829.mp4 "$S2" "$OUT/07_v5.mp4"
clip source/v6_20261210_171522.mp4 "$S2" "$OUT/08_v6.mp4"

S3=$(step_label '3단계' '고글 그리기' $BLUE)
clip source/v7_20261210_172058.mp4 "$S3" "$OUT/09_v7.mp4"
clip source/v8_20261210_172309.mp4 "$S3" "$OUT/10_v8.mp4"

S4=$(step_label '4단계' '옷 글씨 색칠하기' $TEAL)
clip source/v9_20261210_200729.mp4 "$S4" "$OUT/11_v9.mp4"
clip source/v10_20261210_200805.mp4 "$S4" "$OUT/12_v10.mp4"
photo source/img3.jpg "$S4" 4 "$OUT/13_img3.mp4"
photo source/img2.jpg "$S4" 4 "$OUT/14_img2.mp4"

photo source/img4.jpg "$(step_label '5단계' '후드와 고글 색칠하기' $RED)" 5 "$OUT/15_hood.mp4"
photo source/img6.jpg "$(step_label '6단계' '마지막 다듬기' $GREEN)" 5 "$OUT/16_final.mp4"

# Comparison: original character (left) vs. the drawing (right)
ffmpeg -y -loglevel error -i source/00_original.jpg -i source/img6.jpg -filter_complex "\
[0]crop=330:476:490:968,scale=500:720,setsar=1[l];[1]scale=540:720,crop=500:720,setsar=1[r];\
color=c=0xFFE3EF:s=1080x1920:d=8[bg];[bg][l]overlay=27:500[t];[t][r]overlay=553:500,\
drawtext=fontfile=$FONT:text='원본':fontsize=72:fontcolor=$PINK:x=27+(500-tw)/2:y=1260,\
drawtext=fontfile=$FONT:text='영주 그림':fontsize=72:fontcolor=$PURPLE:x=553+(500-tw)/2:y=1260,\
$(plain_label '원본과 비교해 볼까요?' $PINK),fade=t=in:d=0.4" -t 8 "${ENC[@]}" "$OUT/17_compare.mp4"

# Finish card
ffmpeg -y -loglevel error -i source/img6.jpg -filter_complex "[0]scale=1080:1440,setsar=1,split[a][b];\
[a]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=30:3,eq=brightness=-0.1,loop=179:1:0,setpts=N/$FPS/TB[bg];\
[b]zoompan=z='1.1-0.1*on/180':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=180:s=1080x1440:fps=$FPS[fg];\
[bg][fg]overlay=0:140:shortest=1,drawbox=x=240:y=1630:w=600:h=200:color=white@0.92:t=fill,\
drawtext=fontfile=$FONT:text='완성!':fontsize=140:fontcolor=$PINK:x=(w-tw)/2:y=1655,fade=t=in:d=0.4,fade=t=out:st=5:d=1" -t 6 "${ENC[@]}" "$OUT/18_done.mp4"

ls "$OUT"/*.mp4 | sed "s|^|file '$PWD/|; s|$|'|" > "$OUT/list.txt"
ffmpeg -y -loglevel error -f concat -safe 0 -i "$OUT/list.txt" -c copy "$OUT/video_only.mp4"
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/video_only.mp4")
FADE_START=$(python3 -c "print(max(0, $DUR - 3))")
ffmpeg -y -loglevel error -i "$OUT/video_only.mp4" -i "$BGM" -filter_complex "[1]atrim=0:$DUR,afade=t=out:st=$FADE_START:d=3[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "이쁜_캐릭터_그림_그리기.mp4"
echo "done: $DUR s"

# Append the talking-character ending clip (has its own voice + music)
MAIN="이쁜_캐릭터_그림_그리기.mp4"
mv "$MAIN" "$OUT/main.mp4"
ffmpeg -y -loglevel error -i "$OUT/main.mp4" -i source/ending_talking.mp4 -filter_complex "\
[0:v]setsar=1[v0];[1:v]scale=1080:1920,setsar=1,fps=$FPS,fade=t=in:d=0.4[v1];\
[0:a]aformat=sample_rates=44100:channel_layouts=stereo[a0];[1:a]aformat=sample_rates=44100:channel_layouts=stereo[a1];\
[v0][a0][v1][a1]concat=n=2:v=1:a=1[v][a]" -map "[v]" -map "[a]" \
  -c:v libx264 -preset veryfast -crf 21 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$MAIN"
echo "with ending: $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$MAIN") s"
