# Drill 04 — A bad change tries to reach a release

**Question:** if someone changes a sorting threshold by mistake, does it reach the machines?

## Break it
In `classifier/include/oresort/classifier.hpp` change:
```cpp
double min_attenuation = 0.55;   // -> 0.45
```
Open a merge request.

## What should happen
- Unit tests still pass, because they only test single cases.
- **`golden` test fails**: the recorded dataset now gives a different ore/waste count.
  The log shows `golden mismatch: got ore=… expected ore=7`.
- The MR cannot merge (pipeline must succeed + protected `main`).

## If it had been released anyway
Releases are immutable Conan packages in Artifactory (`oresort/1.1.0`).
Rollback is: consumers pin the previous version (`oresort/1.0.0`) in their
`conanfile`, and the bad version is removed from the `conan-local` repo so
nobody picks it up by accident. The fix then ships as `1.1.1`.

## Result
_TODO: screenshot of the failed golden test in the MR._

## What I learned
_TODO_
