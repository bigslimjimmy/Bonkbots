#!/bin/bash
# dev/keyart.sh IN OUT   the pictures for a Steam library out of dev/keyart.gd (box, wide, hero) and dev/wordmark.gd (logo, shade), at the sizes Steam asks for
set -e; I=$1; O=$2; mkdir -p "$O"; G="eq=contrast=1.14:saturation=1.28:gamma=0.97,curves=r='0/0 0.25/0.21 0.75/0.80 1/1':g='0/0 0.25/0.22 0.75/0.79 1/1':b='0/0.02 0.25/0.25 0.75/0.79 1/1',unsharp=5:5:0.35"
# mark W X Y BLUR: the wordmark W pixels wide at X, Y with a soft shadow under it
put() { echo "[1:v]scale=$1:-1:flags=lanczos[l];[2:v]scale=$1:-1,pad=iw+$4*8:ih+$4*8:$4*4:$4*4:color=0x141a3000,colorchannelmixer=aa=0.75,gblur=sigma=$4[s];[p][s]overlay=$2-$4*4:$3-$4*4+$4/2[q];[q][l]overlay=$2:$3"; }
ffmpeg -v error -y -i "$I/box.png" -i "$I/logo.png" -i "$I/shade.png" -filter_complex "[0:v]$G,vignette=PI/11[p];$(put 1040 80 1160 26),scale=600:900:flags=lanczos" -frames:v 1 "$O/cover_vertical_600x900.png"
ffmpeg -v error -y -i "$I/wide.png" -i "$I/logo.png" -i "$I/shade.png" -filter_complex "[0:v]$G,vignette=PI/11[p];$(put 800 70 210 24),scale=920:430:flags=lanczos" -frames:v 1 "$O/cover_horizontal_920x430.png"
ffmpeg -v error -y -i "$I/hero.png" -vf "$G" -frames:v 1 "$O/background_3840x1240.png"
cp "$I/logo.png" "$O/logo.png"
