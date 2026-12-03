# Encoding benchmark raw results

These files are development evidence for the measurements in the
*Performance and memory measurements* section of `README.md`. They are not
runtime data and are not part of the bundle.

- `2026-12-04-environment.txt`: measured environment and package versions.
- `2026-12-04-session1.csv`: session 1, five measured runs per cell.
- `2026-12-04-session2.csv`: session 2, five measured runs per cell.
- `2026-12-04-rss-calibration.txt`: GNU time RSS interpretation check.
  The baseline shell was 1,808 KiB, one child with a 1M-element awk array
  reached 121,060 KiB, and two sequential children with 1M and 2M arrays
  reached 238,744 KiB: the result is a peak, not a sum.

The two sessions are kept separate; the README table shows each session's
median and the range across both sessions. The raw CSV format is:

```text
session,shell,awk,operation,size_bytes,run,elapsed_s,maxrss_kb
```

Reproduce a session with:

```sh
dash tools/bench/encoding.sh dash /usr/bin/gawk 1
dash tools/bench/encoding.sh dash /usr/bin/mawk 1
```

`size_bytes` is the plaintext size for `encode` and the decoded size for
`decode`. The time includes loading the pre-generated input file into the
shell variable; it excludes generating the file. `maxrss_kb` is GNU time's
peak RSS for the shell and its children, not a sum and not a per-function
allocation.

These are measurements from one environment, not performance guarantees or
maximum input limits. Sizes above 5 MB were not measured.
