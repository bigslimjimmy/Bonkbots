#!/bin/bash
# dev/keyart.sh IN OUT   the pictures for a Steam library out of dev/boxart.gd (art_box, art_wide, art_hero) and dev/wordmark.gd (mark), at the sizes Steam asks for
set -e; I=$1; O=$2; mkdir -p "$O"
# the wordmark as the main menu shows it to an Anthrobot's pilot: letters in Style.palette().ink, their light (far and near) in its line colour
ffmpeg -v error -y -i "$I/mark.png" -f lavfi -i color=0x82e0e5:s=2752x540 -f lavfi -i color=0xd5f4f7:s=2752x540 -filter_complex "[0:v]alphaextract,format=gray,split=3[a][b][c];[a]gblur=sigma=35:steps=3,lutyuv=y=val*0.496[f];[b]gblur=sigma=9:steps=2,lutyuv=y=val*0.341[n];[f][n]blend=all_mode=addition[g];[1:v]format=rgba[x];[x][g]alphamerge[light];[2:v]format=rgba[y];[y][c]alphamerge[ink];[light][ink]overlay=format=rgb:alpha=straight" -frames:v 1 "$I/logo2.png"
P="noise=c0s=5:c0f=u:allf=u,eq=contrast=1.05:saturation=1.06" # a little of the board it is printed on
ffmpeg -v error -y -i "$I/art_box.png" -i "$I/logo2.png" -filter_complex "[1:v]scale=1200:-1:flags=lanczos[l];[0:v][l]overlay=0:22:format=rgb,scale=600:900:flags=lanczos,$P" -frames:v 1 -pix_fmt rgb24 "$O/cover_vertical_600x900.png"
ffmpeg -v error -y -i "$I/art_wide.png" -i "$I/logo2.png" -filter_complex "[1:v]scale=1500:-1:flags=lanczos[l];[0:v][l]overlay=170:-20:format=rgb,scale=920:430:flags=lanczos,$P" -frames:v 1 -pix_fmt rgb24 "$O/cover_horizontal_920x430.png"
ffmpeg -v error -y -i "$I/art_hero.png" -vf "$P" -frames:v 1 -pix_fmt rgb24 "$O/background_3840x1240.png"
ffmpeg -v error -y -i "$I/logo2.png" -vf "scale=1376:-1:flags=lanczos" -frames:v 1 "$O/logo.png"
