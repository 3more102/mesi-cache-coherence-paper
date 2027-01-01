# P16 grant-path candidate directed replay

`JOBS=1 bash platform/directory/checkpoint/v2-wip/verify.sh` completed with
207 of 207 runs passing. The captured 209-line output is byte-identical to
`platform/directory/verify.txt`. Both files have SHA-256
`7a0ae071092f9466779b1872a05e36a7e27e760215d95e9acef949d69f72762a`.

The candidate source hash is recorded in `source-hash.txt`; the replay output,
source hash, and this note are covered by `SHA256SUMS`. This verifies the
directed replay only. The fault-mutation suite is a separate, still-running
check and is not represented as complete here.
