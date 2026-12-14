# Duplicate fixture locations disappear

[Commitkin App 2043789](https://github.com/commitkin/demo-pytest-fixture-registry/pull/1/checks?check_run_id=151692952404) ran on demo head `1c45f151aaf01115b1258faf85c6b89f4229a08f`. [Command verification](https://github.com/commitkin/demo-pytest-fixture-tools/actions/runs/49300798480) passed before the [demo PR](https://github.com/commitkin/demo-pytest-fixture-registry/pull/1) opened. The [comparison workflow](https://github.com/commitkin/demo-pytest-fixture-tools/actions/runs/49301001685) used consumer `bb65ca8427f35fb81d82577daa5647274e36e261`.

| Snapshot | Demo | Original pytest |
| --- | --- | --- |
| Base | ada590d4221281f85e5ad9c98f0dc9b8e84e74bd | 516aecd4abe603754fd08833a269f6dc820907b9 |
| Proposed merge | a4988a796465df992c70d0824fd6675d3ce2a74c (same tree as head) | a84e5039c6311735b44dc6518b7e8cfb00d63775 |

The [comparison log](commitkin.log) preserves the build and test output from the Actions job with step labels, timestamps and trailing whitespace removed. All three attempts used the same dependency fingerprint. The base printed both fixture locations. Both candidate attempts raised the same AttributeError in the child and the enclosing test failed on the first missing line.

## What ran

The [original test](https://github.com/pytest-dev/pytest-fixture-tools/blob/f7ac6315451d0c537454648e04a8dd13fabee989/tests/test_fixture_duplicates.py#L32-L56) declares `arg1` twice in nested directories. Its subprocess collects the examples to print the duplicate locations. The enclosing test checks both paths on line 5.

```
pytest -s -o addopts= tests/test_fixture_duplicates.py::test_there_are_fixture_duplicates
```

The full tests tree is `513aa8e751de7ba9f1d4108f8abefa0a3e36c3b1` and the original plugin tree is `642cfc22e99e3fae4d26b92249bc8f87a734d9c2`. Both match [pytest-fixture-tools f7ac6315](https://github.com/pytest-dev/pytest-fixture-tools/tree/f7ac6315451d0c537454648e04a8dd13fabee989). Clearing tox.ini’s default test paths isolates the original test. The added [audit plugin](../../replay_audit.py) uses `-qq` for the child’s terminal output because fnmatch_lines includes elapsed time in its failure message. It checks the loaded pytest and _pytest.fixtures files against the built wheel and records the active plugin in both processes. The outer test loads the checkout. The subprocess loads the installed plugin with matching SHA-256.

## Separate control

[control.log](control.log) records a fresh Linux amd64 run on the same image. [control.sh](control.sh) clones both demos and checks the rebuilt candidate wheel digest before running the original test. From Commitkin at `6b9a4cb157a382965a4b4806b3a4ab1810fbcf88`, run `bash /path/to/control.sh` with Git, Docker and shasum available.

Only [plugin.py](../19-plugin.patch) changes from f7ac6315 to [PR #19’s head](https://github.com/pytest-dev/pytest-fixture-tools/commit/97fde36006a0743f343c5eb3690442d361cbd369). That changes the dependency fingerprint because the consumer itself is installed. The plugin hash changes from `3b3cd35772ed5a33481953f672f47e50224597d80fd3d2c0b252bc6f7a79f27d` to `137649e2ce92c0075598e6243b9fe6fe13c3bf7926c560e1227b2357eb998940`. Both original assertions pass without the test edits in PR #19.

## Why the released wheel differs

Two extra local runs substituted the published pytest 9.2.0 wheel (SHA-256 `07acdcf88ec174f907dc01af70bf52d49b014bbab03faeeade31c96b18c2e588`). [Original plugin](release.log) reproduces the registry crash. [Patched plugin](release-plugin-only.log) prints both paths but fails the original line-5 assertion. A [later pytest change](https://github.com/pytest-dev/pytest/commit/09d0020ff205d1166b9b541efccf19333ca69c3a) removed an extra increment from the reported line number, so both locations point to the decorator on line 4. The passing control above uses the isolated September change.
