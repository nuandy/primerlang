# What the cases of the packages use

- `signing.key`: the key that `primer publish` signs with in the cases, which the test runner names in
  `PRIMER_SIGNING_KEY` for every case that does not name another. It is for the tests alone, and it is
  public here: nothing may trust a package signed with it. Its seed is the bytes 1 to 32, so that the
  fingerprints the cases show are the same everywhere.
