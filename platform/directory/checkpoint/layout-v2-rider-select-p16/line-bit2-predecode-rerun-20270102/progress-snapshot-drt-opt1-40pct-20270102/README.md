# P16 predecode routing progress snapshot

This immutable snapshot was captured from the persistent replacement run on
2027-01-02 while detailed-route optimization iteration 1 was at 40%. The
router log reported 12,125 violations at that point. These are intermediate
routing violations, not final DRC results. The route is still running; no
final timing, area, power, or DRC result is recorded here.

`route.log` is the log captured at this progress point. `route.guide` is the
global-route guide used by detailed routing. The live route continues in the
separate persistent output directory, so these files will not be overwritten.
