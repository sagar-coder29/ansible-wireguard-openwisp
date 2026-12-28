#!/bin/bash
# Install the Python and Ansible dependencies used by CI and reviews.
set -e

python -m pip install -U pip wheel setuptools
python -m pip install -r requirements-test.txt
cache=${CI_DEPS_CACHE:-"$HOME/.cache/ci-deps"}/ansible-collections
mkdir -p "$cache"
# Install into the cache even when the collection is already available elsewhere.
if ! ANSIBLE_COLLECTIONS_PATH="$cache" ansible-galaxy collection install -r molecule/resources/requirements.yml -p "$cache"; then
  echo "Ansible Galaxy unavailable; installing collections from GitHub archives" >&2
  tmp=$(mktemp -d)
  for item in "community.docker:docker:5.4.2" "community.general:general:14.1.0" "ansible.posix:posix:2.2.2"; do
    namespace=${item%%.*}
    rest=${item#*.}
    name=${rest%%:*}
    tag=${rest##*:}
    curl -fsSL --retry 3 -o "$tmp/$name.tar.gz" "https://github.com/ansible-collections/$namespace.$name/archive/refs/tags/$tag.tar.gz"
    tar -xzf "$tmp/$name.tar.gz" -C "$tmp"
    (cd "$tmp/$namespace.$name-$tag" && ansible-galaxy collection build --output-path "$tmp/build" >/dev/null)
    mkdir -p "$cache/ansible_collections/$namespace/$name"
    tar -xzf "$tmp/build/$namespace-$name-$tag.tar.gz" -C "$cache/ansible_collections/$namespace/$name"
  done
  rm -rf "$tmp"
fi
