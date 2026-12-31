---
name: icc-merge
description: >-
  Merge icc-pipes pipes. Copy what one side writes into any of several
  pipes onto the same lanes of one pipe, a whole message at a time, in
  order per inlet, until removed. A message is a count line and that many
  bytes, as icc-frames writes one, and it comes out of the outlet whole
  whoever else is writing, at any load. What the bytes are, which inlet
  is talking, and why they are merged, is the caller's business.
---

# icc-merge

A merge is N inlet pipes and one outlet pipe. Every message SIDE writes
into any inlet comes out of the outlet whole, on the same lanes, in the
order it went in on that inlet. It is a fitting: it joins pipes that
icc-pipes already made, and what it makes is its own and nobody else's
to hold. Pipes says what a lane is and which lanes each side writes; see
its SKILL.md.

    /tmp/icc-merge-XXXXXXXX/merge  DST, SIDE, then each SRC, one per line
    /tmp/icc-merge-XXXXXXXX/pid    the copier's
    /tmp/icc-merge-XXXXXXXX/S.L.P  the fifos an inlet waits in: the P-th
                                   behind lane L of the S-th SRC, S from
                                   0 and P from 1

## Operations

    scripts/create DST SIDE DEPTH SRC...
                                    copy what SIDE writes into every SRC
                                    onto DST, each SRC waiting in DEPTH
                                    fifos in series, print the merge's
                                    directory. Every pipe must exist and
                                    have the same even lane count, no
                                    inlet is the outlet, and none is given
                                    twice.
    scripts/list                    one line per merge: DIR up|down DST SIDE SRC...
    scripts/remove DIR              stop the merge, delete DIR. The pipes on
                                    either end are left as they were.

SIDE is 0 or 1, as Pipes says: side 0 writes the even lanes, side 1 the
odd ones. To use a merge, write messages into an inlet as SIDE and read
them off the outlet as the other side. There is nothing else to do.

    pPipeA=$(.../icc-pipes/scripts/create 6)
    pPipeB=$(.../icc-pipes/scripts/create 6)
    pPipeC=$(.../icc-pipes/scripts/create 6)
    pMergeDir=$(scripts/create "$pPipeC" 0 1 "$pPipeA" "$pPipeB")
    .../icc-frames/scripts/write "$pPipeA" 0 < photo.jpg
    timeout 5 .../icc-frames/scripts/read "$pPipeC" 1 > photo.jpg

## A message

A count line, in decimal and at most 18 digits, then that many bytes. The
count is of everything after its own newline. With one lane a side the
whole of it is on that lane:

    printf '%s\n%s' "${#osBytes}" "$osBytes" |
      dd of="$pPipeA/0" bs=4096 iflag=fullblock status=none

under `LC_ALL=C`, so `${#osBytes}` is bytes. With more, it lies over the
lanes by icc-frames' rule: the count on the first, a page to each lane in
turn, the first page short by the count line. icc-frames writes both.

A message comes out as it went in, its count line in front, and `read -r`
and `head -c` take it off the outlet as Pipes says. Bytes that are not in
a message cannot go through a merge.

The scripts source icc-lib's shared functions from beside this skill,
`../../icc-lib/scripts/lib` in the same skills directory, so icc-lib has
to be installed with it.

## Facts about the merge

The fifos hold the bytes, and a dd only copies. An inlet waits in DEPTH
fifos in series: its own lane first, then DEPTH - 1 the merge makes, with
one long-lived `dd(1)` at `bs=4096` from each to the next. One copier per
merge, a shell of its own, reads the last fifo of every inlet and writes
the outlet. It goes round the SRCs in the order create was given them, and
when one has something it takes one message off it and puts all of it on
the outlet before it looks at the next. These are properties of that and
of the lanes. The skill adds nothing to them.

- A merge copies one direction of each inlet. The lanes the other side
  writes are not touched. Nothing goes back through it; the way back
  from the outlet to the inlets would be a tee, not this.
- The merge is the reader of every lane it copies. Bytes it takes are
  gone from that inlet and exist only on the outlet. Read the outlet.
- Every message comes out whole, with no other inlet's bytes inside it,
  even when inlets write at once. Nothing about it is timed: the copier
  goes by the count and not by when bytes come, so a writer that pauses
  partway, for any time and at any load, is waited for.
- A message is waited for until all of it has come. A writer that stops
  partway for good, killed or itself stuck, stops the merge there, and
  with it every inlet. Nothing in the merge ends that; remove it and
  create it again.
- One message from each inlet that has one, then round again, so an inlet
  that never goes quiet does not keep the others out. Which inlet is
  first when several have one is which the copier comes to first.
- A line where a count should be that is not one ends the merge, and list
  says down: nothing else says where the next message starts, and what
  went out after a guess would be out of step for good.
- While one inlet's message goes out the rest wait in their fifos, and so
  does everything while nobody reads the outlet. For no writer to wait,
  DEPTH fifos have to hold all that one inlet is written in the meantime.
  Each inlet has its own, so another inlet's bytes take none of it. A fifo
  is a lane, 16 pages, and the dd behind it has at most one page in hand:
  17 DEPTH - 1 pages, written a page at a time with nobody reading, which
  is 65536, 135168 and 204800 bytes at 1, 2 and 3. A page is a page
  however little is in it, as Pipes says of short writes.
- The page a dd has in hand is not what the depth is for. More room is
  more fifos.
- An outlet that is full and not being drained stops the copier where it
  is. A dd between two fifos keeps on until the next is full.
- When no inlet has anything, the copier waits by a timed read of a pipe
  it holds both ends of, a twentieth of a second at a time, so a message
  that arrives at a quiet merge can wait that long before it moves.
  Nothing is forked to wait. A head(1) is forked for each message, or for
  each page of one with more than one lane a side.
  4 MiB put on a quiet merge two deep came across in a median of 52 ms,
  with no load added, most of it this wait.
- create opens every lane itself, and the copier and the dd's inherit
  them. A pipe whose hold is dead blocks that open, so it blocks
  create, where the caller's bound reaches it; Pipes says what a dead
  hold does to an open.
- remove stops the copier where it stands, kills its dd's and its head,
  and then the copier. What was waiting in the merge's own fifos is lost
  with them, so a message crossing the merge just then comes up short of
  its count; Frames says what that costs. The pipes on either end are
  untouched.
- The copier ends when an inlet it reads hits EOF or a write to the outlet
  fails. Held lanes never do either, so the merge runs until removed,
  until a pipe on either end is removed, or until a line that is not a
  count. Then list says down. An inlet that goes ends its stack a dd at a
  time, and what was in it goes out first. remove it and create it again.
- The copier is a server, as Pipes' hold is. It ignores HUP, and so does
  every dd, so a merge outlives the terminal or shell it was made from.
  TERM, which remove sends, ends it, and however it ends its dd's go with
  it.
- One inlet, one merge. create refuses the same inlet twice on its own
  command line; it does not know what another merge is doing, and two
  merges from one inlet are two readers of one lane, which race as Pipes
  says two readers do. What one takes the other never sees.
- list says up while the copier still has its mark, and down otherwise:
  a merge whose copier has not started yet, or has ended, or whose pipe
  has been removed, is down.
- The copier's fd 0 is the first SRC's first lane it reads, spelled
  canonically, the way list prints it. list and remove know the copier by
  that fd, the way Pipes finds a holder. Its argv is create's, spelled as
  the caller spelled it, so `pkill -f` on a path finds it only in that
  spelling. Its dd's and its head have no path in their argv.
- The copier's stdout and stderr go nowhere. The outlet carries what the
  inlets wrote and nothing else.

## In Claude Code

Every Bash call is a fresh shell. The copier is its own process,
so the merge outlives calls. Everything that shares /tmp can share a
merge: every subagent of a session, and every session run on one
machine. Sessions in separate containers share no /tmp, so no merge
crosses that line.
