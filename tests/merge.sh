#!/bin/bash
##
# @file merge.sh
# @brief Prove the merge: two pipes' side copied onto a third, a whole
#        message at a time.
# @details Prove the merge: get three pipes, merge side 0 of two into the
#          third, push a Frames payload bigger than one lane holds through
#          each inlet in turn, read it back whole from the outlet each
#          time, then one through both at once, remove it. The pipes stay
#          up. Then on one lane a side: two counted raspberries bigger
#          than a lane, put on at once by writers that stop partway, come
#          out each whole, and nothing is read until both writers are
#          done, so the merge's own fifos hold what the outlet does not. A
#          line that is not a count ends the merge, and so does an inlet
#          that goes, and an outlet that can no longer be written, with
#          SIGPIPE ignored and not, and none leaves anything running. An
#          inlet
#          waiting its turn holds as many pages as Merge says. A merge whose
#          outlet is full and unread is removed with nothing of it left
#          running. An inlet that is the outlet, one given twice, a lane
#          that is not a lane, an odd lane count and a DEPTH that is not a
#          count of 1 or more are refused; remove takes what create made
#          and not a path out of it or a look-alike; list answers for
#          every merge whatever else /tmp holds, and calls a copierless
#          merge down. A create cut off just after it makes its directory,
#          or while it makes a fifo in it, takes it with it.
# @stdin nothing
# @stdout ok, once every check has passed
# @stderr whatever a failing check printed
# @exit 0 every check passed; otherwise the status of the first that
#       did not
#
# Copyright (c) 2026 Brian Case. All rights reserved.
# AI contributor: Claude (Anthropic)
#
# MIT Licence. See LICENCE.TXT
##
set -eu
cd "$(dirname "$0")/.."
source .claude/skills/icc-lib/scripts/lib
pIccPipes=$(cd .claude/skills/icc-pipes/scripts && pwd)
pIccFrames=$(cd .claude/skills/icc-frames/scripts && pwd)
pIccMerge=$(cd .claude/skills/icc-merge/scripts && pwd)
pIccRaspberry=$(cd .claude/skills/icc-raspberry/scripts && pwd)
# Armed before anything is made, as icc-lib's vArm says: the one cleanup takes
# whatever is named, so a check that fails leaves nothing of the harness's
# own behind.
pWork=
pPipeA=
pPipeB=
pPipeC=
pNarrow=
pBroken=
pOddA=
pOddB=
pLoneA=
pLoneB=
pDead=
pMergeDir=
pOutside=
pDeep=
pNoSrc=
pBadSide=
pIdle=
vArm '[ -n "$pMergeDir" ] && "$pIccMerge/remove" "$pMergeDir" 2>/dev/null || :
      for pFake in $pOutside $pDeep $pNoSrc $pBadSide $pIdle; do
        rm -rf "$pFake"
      done
      for pPipe in $pPipeA $pPipeB $pPipeC $pNarrow $pBroken $pOddA $pOddB \
          $pLoneA $pLoneB $pDead; do
        "$pIccPipes/remove" "$pPipe" 2>/dev/null || rm -rf "$pPipe"
      done
      cd /
      [ -n "$pWork" ] && rm -rf "$pWork" || :'
pWork=$(mktemp -d)
cd "$pWork"
pPipeA=$("$pIccPipes/create" 6)
pPipeB=$("$pIccPipes/create" 6)
pPipeC=$("$pIccPipes/create" 6)
pNarrow=$("$pIccPipes/create" 2)
"$pIccMerge/create" "$pPipeC" 0 1 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 2 1 "$pPipeA" 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 0 1 "$pNarrow" 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 0 1 /tmp 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 0 1 "$pPipeC" 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 0 1 "$pPipeA" "$pPipeA" 2>/dev/null && exit 1
# DEPTH is a count, 1 or more, and it is not left out
"$pIccMerge/create" "$pPipeC" 0 0 "$pPipeA" 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 0 x "$pPipeA" 2>/dev/null && exit 1
"$pIccMerge/create" "$pPipeC" 0 "$pPipeA" "$pPipeB" 2>/dev/null && exit 1
# a lane that is not a lane
pBroken=$("$pIccPipes/create" 6)
rm -f "$pBroken/2"
mkdir "$pBroken/2"
"$pIccMerge/create" "$pPipeC" 0 1 "$pBroken" 2>/dev/null && exit 1
rmdir "$pBroken/2"
"$pIccPipes/remove" "$pBroken"
# an odd lane count, refused in Pipes' words: one lane, where SIDE 1 has
# none to copy and no copier would start, and three
mkdir one two
mkfifo one/0 two/0
"$pIccMerge/create" one 1 1 two 2>/dev/null && exit 1
pOddA=$("$pIccPipes/create" 4)
pOddB=$("$pIccPipes/create" 4)
rm -f "$pOddA/3" "$pOddB/3"
"$pIccMerge/create" "$pOddA" 0 1 "$pOddB" 2>/dev/null && exit 1
"$pIccPipes/remove" "$pOddA"
"$pIccPipes/remove" "$pOddB"
# Cut off just after its directory is made, or while it makes a fifo in it, a
# create takes it with it.
vCutOff "$pIccMerge/create" "$pPipeC" 0 1 "$pPipeA"
vCutOffAt TERM mkfifo "$pIccMerge/create" "$pPipeC" 0 2 "$pPipeA"
pMergeDir=$("$pIccMerge/create" "$pPipeC" 0 2 "$pPipeA" "$pPipeB")
"$pIccMerge/list" | grep -qx "$pMergeDir up $pPipeC 0 $pPipeA $pPipeB"
# A copier is a server, as Pipes' hold is, and a hangup is not its business:
# the merge is still up after every copier has had one.
mapfile -t aCopiers < "$pMergeDir/pid"
kill -HUP "${aCopiers[@]}"
sleep 1
"$pIccMerge/list" | grep -qx "$pMergeDir up $pPipeC 0 $pPipeA $pPipeB"
# remove takes what create made and nothing else, and list answers for every
# merge whatever else is in /tmp.
pOutside=$(mktemp -d)
mkdir "$pOutside/deep"
printf '%s\n0\n%s\n' "$pPipeC" "$pPipeA" > "$pOutside/merge"
: > "$pOutside/pid"
"$pIccMerge/remove" "$pMergeDir/../$(basename "$pOutside")" 2>/dev/null &&
  exit 1
[ -d "$pOutside/deep" ]
pDeep=$(mktemp -d /tmp/icc-merge-XXXXXXXX)
mkdir "$pDeep/deep"
printf '%s\n0\n%s\n' "$pPipeC" "$pPipeA" > "$pDeep/merge"
: > "$pDeep/pid"
"$pIccMerge/remove" "$pDeep" 2>/dev/null && exit 1
[ -d "$pDeep/deep" ]
pNoSrc=$(mktemp -d /tmp/icc-merge-XXXXXXXX)
printf '%s\n0\n' "$pPipeC" > "$pNoSrc/merge"
echo 1 > "$pNoSrc/pid"
# A SIDE that is not 0 or 1 is not a merge either, and list skips it:
# arithmetic on it stopped the listing, and a subscript in it ran.
pBadSide=$(mktemp -d /tmp/icc-merge-XXXXXXXX)
printf '%s\n' "$pPipeC" 'a[$(touch pwned)]' "$pPipeA" > "$pBadSide/merge"
echo 1 > "$pBadSide/pid"
"$pIccMerge/list" > /dev/null
[ -z "$("$pIccMerge/list" 2>&1 >/dev/null)" ]
[ ! -e pwned ]
"$pIccMerge/list" | grep -q "$pBadSide" && exit 1
"$pIccMerge/list" | grep -qx "$pMergeDir up $pPipeC 0 $pPipeA $pPipeB"
pIdle=$(mktemp -d /tmp/icc-merge-XXXXXXXX)
printf '%s\n0\n%s\n' "$pPipeC" "$pPipeA" > "$pIdle/merge"
: > "$pIdle/pid"
"$pIccMerge/list" | grep -qx "$pIdle down $pPipeC 0 $pPipeA"
"$pIccMerge/remove" "$pIdle"
[ ! -d "$pIdle" ]
rm -rf "$pOutside" "$pDeep" "$pNoSrc" "$pBadSide"
head -c 150000 /dev/urandom > in
"$pIccFrames/write" "$pPipeA" 0 < in
timeout 5 "$pIccFrames/read" "$pPipeC" 1 > out
cmp in out
"$pIccFrames/write" "$pPipeB" 0 < in
timeout 5 "$pIccFrames/read" "$pPipeC" 1 > out
cmp in out
# Inlets that write at once: the merge passes each payload whole, in either
# order, one frame or many. Random bytes, random sizes up to a frame and
# then up to thirty, and many rounds, because what broke it did so only now
# and then.
for iRound in $(seq 30); do
  nMost=4000
  [ "$iRound" -le 20 ] || nMost=120000
  head -c $((1 + (RANDOM * 32768 + RANDOM) % nMost)) /dev/urandom > inA
  head -c $((1 + (RANDOM * 32768 + RANDOM) % nMost)) /dev/urandom > inB
  "$pIccFrames/write" "$pPipeA" 0 < inA &
  pidA=$!
  "$pIccFrames/write" "$pPipeB" 0 < inB &
  pidB=$!
  wait "$pidA" "$pidB"
  timeout 5 "$pIccFrames/read" "$pPipeC" 1 > out1
  timeout 5 "$pIccFrames/read" "$pPipeC" 1 > out2
  if cmp -s inA out1; then
    cmp inB out2
  else
    cmp inA out2
    cmp inB out1
  fi
done
"$pIccMerge/remove" "$pMergeDir"
[ ! -d "$pMergeDir" ]
for pPipe in $pPipeA $pPipeB $pPipeC; do
  "$pIccPipes/list" | grep -qx "$pPipe up"
done

##
# @fn vPut()
# @brief Put a file on an inlet as one message, stopping partway.
# @details The count line and the first half, then nothing for longer than
#          the copier looks for, then the rest.
# @param $1 pIn - the file
# @param $2 pInlet - the pipe, whose lane 0 it goes on
# @return 0
##
vPut() {
  local pIn=$1
  local pInlet=$2
  local nBytes
  nBytes=$(wc -c < "$pIn")
  {
    echo "$nBytes"
    head -c $((nBytes / 2)) "$pIn"
    sleep 0.2
    tail -c +$((nBytes / 2 + 1)) "$pIn"
  } | timeout 10 dd of="$pInlet/0" bs=4096 iflag=fullblock 2>/dev/null
}

##
# @fn vGone()
# @brief Check that a merge says down and has left nothing running.
# @param $1 pidCopier - its copier's pid
# @global pMergeDir - read, the merge
# @return 0 it is down with no copier and no child of one; 1 it is not,
#         which ends the harness
##
vGone() {
  local pidCopier=$1
  sleep 1
  "$pIccMerge/list" | grep -q "^$pMergeDir down "
  [ -z "$(pgrep -P "$pidCopier")" ]
}

# Counted messages, one lane a side, more than a lane each, from writers that
# stop partway: each comes out whole, one after the other. Nothing is read
# until both writers are done, and the outlet holds less than one of them, so
# the rest waited in the merge's own fifos. A raspberry checks itself.
pLoneA=$("$pIccPipes/create" 2)
pLoneB=$("$pIccPipes/create" 2)
pMergeDir=$("$pIccMerge/create" "$pNarrow" 0 4 "$pLoneA" "$pLoneB")
[ "$(ls "$pMergeDir" | grep -c '^[01]\.0\.[123]$')" -eq 6 ]
for iRound in $(seq 5); do
  "$pIccRaspberry/raspberry" $((150000 + 2 * RANDOM)) > inA
  "$pIccRaspberry/raspberry" $((150000 + 2 * RANDOM)) > inB
  for osName in A B; do
    wc -c < "in$osName" > "counted$osName"
    cat "in$osName" >> "counted$osName"
  done
  vPut inA "$pLoneA" &
  pidA=$!
  vPut inB "$pLoneB" &
  pidB=$!
  wait "$pidA"
  wait "$pidB"
  nBoth=$(($(wc -c < countedA) + $(wc -c < countedB)))
  timeout 10 head -c "$nBoth" "$pNarrow/0" > out
  cat countedA countedB | cmp -s - out || cat countedB countedA | cmp - out
done
# A line that is not a count ends the merge: nothing says where the next
# message starts. Nor does a line too long to be one wait for its end.
pidCopier=$(cat "$pMergeDir/pid")
printf 'pfft\n' > "$pLoneB/0"
vGone "$pidCopier"
"$pIccMerge/remove" "$pMergeDir"
pMergeDir=$("$pIccMerge/create" "$pNarrow" 0 2 "$pLoneA" "$pLoneB")
pidCopier=$(cat "$pMergeDir/pid")
printf '1234567890123456789' > "$pLoneA/0"
vGone "$pidCopier"
"$pIccMerge/remove" "$pMergeDir"
[ ! -d "$pMergeDir" ]
# An inlet waiting its turn holds 17 DEPTH - 1 pages, as Merge says, and not
# one more: the copier is on the other inlet, which has said a count and
# nothing after it.
pMergeDir=$("$pIccMerge/create" "$pNarrow" 0 3 "$pLoneA" "$pLoneB")
echo 10 > "$pLoneA/0"
sleep 0.5
head -c $((50 * 4096)) /dev/zero |
  timeout 5 dd of="$pLoneB/0" bs=4096 iflag=fullblock 2>/dev/null
head -c 4096 /dev/zero |
  timeout 1 dd of="$pLoneB/0" bs=4096 iflag=fullblock 2>/dev/null && exit 1
"$pIccMerge/remove" "$pMergeDir"
"$pIccPipes/remove" "$pNarrow"
"$pIccPipes/remove" "$pLoneB"
"$pIccPipes/remove" "$pLoneA"
pNarrow=$("$pIccPipes/create" 2)
pLoneA=$("$pIccPipes/create" 2)
pLoneB=$("$pIccPipes/create" 2)
# A merge whose outlet is full and unread is waiting on it partway through a
# message. remove takes all of it, and nothing of the merge is left running.
pMergeDir=$("$pIccMerge/create" "$pNarrow" 0 2 "$pLoneA")
pidCopier=$(cat "$pMergeDir/pid")
{
  echo 300000
  head -c 300000 /dev/zero
} | timeout 2 dd of="$pLoneA/0" bs=4096 2>/dev/null && exit 1
[ "$(pgrep -c -P "$pidCopier")" -eq 2 ]
"$pIccMerge/remove" "$pMergeDir"
sleep 1
[ -z "$(pgrep -P "$pidCopier")" ]
case $(ps -o stat= -p "$pidCopier" 2>/dev/null) in
  ''|Z*)
    ;;
  *)
    exit 1
    ;;
esac
# An outlet that can no longer be written ends the merge too, whether or not
# whoever made it ignores SIGPIPE. Set by env, since a trap cannot undo an
# ignore the harness started with.
for osSigPipe in --default-signal=PIPE --ignore-signal=PIPE; do
  pDead=$("$pIccPipes/create" 2)
  pMergeDir=$(env "$osSigPipe" "$pIccMerge/create" "$pDead" 0 3 "$pLoneB")
  pidCopier=$(cat "$pMergeDir/pid")
  "$pIccPipes/remove" "$pDead"
  printf '4\npfft' > "$pLoneB/0"
  vGone "$pidCopier"
  "$pIccMerge/remove" "$pMergeDir"
done
# An inlet that goes ends the merge, however deep its stack.
pMergeDir=$("$pIccMerge/create" "$pPipeC" 0 3 "$pPipeA" "$pPipeB")
pidCopier=$(cat "$pMergeDir/pid")
"$pIccPipes/remove" "$pPipeB"
vGone "$pidCopier"
"$pIccMerge/remove" "$pMergeDir"
[ ! -d "$pMergeDir" ]
"$pIccPipes/remove" "$pLoneB"
"$pIccPipes/remove" "$pLoneA"
"$pIccPipes/remove" "$pNarrow"
"$pIccPipes/remove" "$pPipeC"
"$pIccPipes/remove" "$pPipeA"
cd /
rm -rf "$pWork"
vDisarm
echo ok
