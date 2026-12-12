#!/usr/bin/env bash
set -euo pipefail

task --list --sort none --json |
	jq -r '.tasks[] | [.location.taskfile, .name, .desc] | @tsv' |
	while IFS=$'\t' read -r taskfile name description; do
		category=$(yq -r '[.vars.MENU_ORDER, .vars.MENU_GROUP] | @tsv' "$taskfile")
		printf '%s\t%s\t%s\n' "$category" "$name" "$description"
	done |
	sort -s -t $'\t' -k1,1n |
	awk -F '\t' '
		$2 != group { printf "\n\033[1;37m%s\033[0m\n", $2; group = $2 }
		{ printf "  \033[36m%-21s\033[0m %s\n", $3, $4 }
	'
