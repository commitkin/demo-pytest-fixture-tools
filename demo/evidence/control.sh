#!/usr/bin/env bash
# Run from the Commitkin source checkout at 6b9a4cb157a382965a4b4806b3a4ab1810fbcf88.
set -euo pipefail
suite=$PWD/runner/assets/suite.py
work=$(mktemp -d)
cd "$work"
image=ghcr.io/astral-sh/uv:python3.14-bookworm-slim@sha256:e1869b1ddae289d6aa3c76649d0b663c11cb3215371146bf7dce95c821935fea
producer=1c45f151aaf01115b1258faf85c6b89f4229a08f
consumer=bb65ca8427f35fb81d82577daa5647274e36e261
echo "Linux amd64 image $image"
echo "pytest $producer, pytest-fixture-tools $consumer plus the plugin.py only from #19"
git clone -q https://github.com/commitkin/demo-pytest-fixture-registry.git producer
git clone -q https://github.com/commitkin/demo-pytest-fixture-tools.git consumer
git -C consumer checkout -q "$consumer"
mkdir inputs output wheels
git -C producer archive --prefix=pytest/ "$producer" > inputs/source.tar
git -C consumer apply demo/19-plugin.patch
git -C consumer diff --stat
git -C consumer diff --exit-code -- tests
git -C consumer diff --exit-code -- pyproject.toml requirements.txt
shasum -a 256 consumer/tests/test_fixture_duplicates.py consumer/demo/19-plugin.patch
docker run --rm --platform linux/amd64 -v "$PWD/consumer:/source:ro" -v "$PWD/wheels:/wheels" "$image" \
  pip download --disable-pip-version-check --only-binary=:all: --require-hashes -r /source/requirements.txt -d /wheels
run_suite() {
  docker run --rm --network none --platform linux/amd64 -e CI=true \
    -e COMMITKIN_FRAMEWORK=pytest -e COMMITKIN_COMMAND='["pytest","-s","-o","addopts=","tests/test_fixture_duplicates.py::test_there_are_fixture_duplicates"]' \
    -v "$PWD/wheels:/opt/commitkin/wheels:ro" -v "$suite:/suite.py:ro" \
    -v "$PWD/inputs:/inputs:ro" -v "$PWD/output:/output" "$image" python /suite.py "$@"
}
run_suite build pyproject.toml pytest
echo "ce3c56950686122015781ea788d57498ae2b73dffc287c4fcaee1ce901abddf7  output/change.whl" | shasum -a 256 --check
cp output/change.whl inputs/
COPYFILE_DISABLE=1 tar -cf inputs/source.tar --exclude=.git consumer
echo 'pytest -s -o addopts= tests/test_fixture_duplicates.py::test_there_are_fixture_duplicates'
run_suite test requirements.txt pytest
