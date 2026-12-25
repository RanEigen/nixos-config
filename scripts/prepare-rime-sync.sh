#!/usr/bin/env bash
set -euo pipefail

# librime copies the read-only permissions of HM-managed YAML into sync snapshots.
# Before a new generation changes those sources, allow overwriting regular backups.
# Remove once librime can update read-only destination snapshots itself.
if (($# != 1)); then
	echo "Usage: $0 SYNC_DIRECTORY" >&2
	exit 2
fi
if [[ -d $1 ]]; then
	find "$1" -mindepth 2 -maxdepth 2 -type f -name '*.yaml' ! -perm -u=w \
		-exec chmod u+w -- {} +
fi
