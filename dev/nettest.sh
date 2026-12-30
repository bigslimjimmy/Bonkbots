#!/bin/bash
# dev/nettest.sh OUTDIR home|strict|lan N [game args...]   plays N copies against each other in a made-up network.
# home: every player behind their own router (address-and-port filtering, like most homes). strict: one router also scrambles ports.
# strictj: that of the first one who joins. strict2: all of them do. BOARD=1: with a pretend notice board, so that only the host's short code is typed in; otherwise long codes, both ways.
# Nothing here touches the real network: it all lives in private network namespaces.
[ $# -ge 3 ] && [ -d "$1" ] || { sed -n '2,4s/^# //p' "$0"; exit 1; }
cd "$(dirname "$0")/.."; OUT=$(readlink -f "$1"); KIND=$2; N=$3; shift 3; rm -f $OUT/*.code $OUT/*.log $OUT/*.txt
NP=203.0.113; [ -z "$UPNP" ] || NP=45.60.70 # Godot takes no door from a router whose outside address is in a reserved range
export NP UPNP CLAIM FORGET BOARD GPU WIN WINRUN OUT KIND N G=~/.local/share/godot-4.8/godot LAG=${LAG:-0} LOSS=${LOSS:-0} # UPNP="1 2": the routers of these open doors on request; CLAIM=100.70.1.2: and say that is their outside address
exec unshare -Urnm --kill-child --pid --fork --mount-proc bash -s -- "$@" <<'IN'
[ -n "$GPU" ] && mount -t tmpfs tmpfs /tmp/.X11-unix  # private to this test
ns() { unshare -n sleep 900 & eval "$1=$!"; sleep 0.15; }           # a machine
in_() { local p=$1; shift; nsenter -t $p -n "$@"; }
wire() { ip link add x0 type veth peer name x1; ip link set x0 netns $1 name $2; ip link set x1 netns $3 name $4; }
ns NET; in_ $NET ip link add br0 type bridge; in_ $NET ip link set br0 up; in_ $NET ip link set lo up
in_ $NET ip addr add $NP.10/24 dev br0; in_ $NET ip addr add $NP.11/24 dev br0
if [ $KIND = lan ]; then
  for i in $(seq 1 $N); do ns D$i; d=D$i; wire ${!d} eth0 $NET p$i; in_ $NET ip link set p$i master br0 up; in_ ${!d} ip link set lo up; in_ ${!d} ip addr add $NP.$((20+i))/24 brd + dev eth0; in_ ${!d} ip link set eth0 up; in_ ${!d} ip route add default via $NP.10; done
else
  for i in $(seq 1 $N); do
    ns R$i; ns D$i; r=R$i; d=D$i; wire ${!r} wan $NET p$i; in_ $NET ip link set p$i master br0 up; wire ${!d} eth0 ${!r} lan
    in_ ${!r} ip link set lo up; in_ ${!r} ip addr add $NP.$((20+i))/24 dev wan; in_ ${!r} ip link set wan up; in_ ${!r} ip addr add 192.168.$i.1/24 dev lan; in_ ${!r} ip link set lan up; in_ ${!r} sh -c 'echo 1 > /proc/sys/net/ipv4/ip_forward; echo ${FORGET:-30} > /proc/sys/net/netfilter/nf_conntrack_udp_timeout; echo ${FORGET:-30} > /proc/sys/net/netfilter/nf_conntrack_udp_timeout_stream' 2>/dev/null
    m=masquerade; [ $KIND = strict -a $i = 1 ] && m="masquerade random"; [ $KIND = strictj -a $i = 2 ] && m="masquerade random"; [ $KIND = strict2 ] && m="masquerade random"
    in_ ${!r} nft -f - <<R
table ip t {
 chain p {
  type nat hook postrouting priority 100;
  oifname "wan" $m
 }
 chain f {
  type filter hook forward priority 0; policy drop;
  iifname "lan" accept
  ct state established,related accept
 }
 chain i {
  type filter hook input priority 0; policy drop;
  iifname "lan" accept
  ct state established,related accept
 }
}
R
    in_ ${!d} ip link set lo up; in_ ${!d} ip addr add 192.168.$i.2/24 dev eth0; in_ ${!d} ip link set eth0 up; in_ ${!d} ip route add default via 192.168.$i.1
    [[ " $UPNP " == *" $i "* ]] && { in_ ${!r} ip route add 239.0.0.0/8 dev lan; in_ ${!r} python3 -I dev/fakerouter.py 192.168.$i.1 $NP.$((20+i)) $OUT/router$i.txt $CLAIM > $OUT/router$i.err 2>&1 & }
    [ $LAG != 0 ] && in_ ${!r} tc qdisc add dev wan root netem delay ${LAG}ms $((LAG/4))ms loss ${LOSS}%
  done
fi
[ $KIND = lan ] || in_ $NET python3 -I dev/fakestun.py $NP.10 $NP.11 & sleep 0.6
[ -n "$BOARD" ] && { in_ $NET python3 -I dev/fakeboard.py $NP.10 8080 & sleep 0.4; set -- --board=http://$NP.10:8080 "$@"; }
for i in $(seq 1 $N); do d=D$i; as=join; me=join$i; [ $i = 1 ] && { as=host; me=host; } ; [ $KIND = lan -a $i != 1 ] && as=lan
  mkdir -p $OUT/home$i; wrap=; [ "$GPU" = $i ] && wrap="gamescope --backend headless -W 1280 -H 800 -w 1280 -h 800 --"; hl=--headless; [ "$GPU" = $i ] && hl="--audio-driver Dummy"; run="$G $hl --path ."; [ "$WIN" = $i ] && run="$WINRUN" # WIN=2 WINRUN=command: player 2 runs that instead, the Windows version for one
  XDG_DATA_HOME=$OUT/home$i in_ ${!d} timeout 600 $wrap $run -- --nettest --sandbox --as=$as --me=$me --n=$N --share=$OUT --stun=$NP.10:3478,$NP.11:3478 "$@" $( [ $i = 1 ] && echo $HOST_ARGS || echo $JOIN_ARGS ) > $OUT/$me.txt 2>&1 & P="$P $!"; done
wait $P; kill $(jobs -p) 2>/dev/null
IN
