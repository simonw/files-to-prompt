#!/usr/bin/env bash
set -euo pipefail

agentfw=${1:?supply the absolute path to agentfw}
fixtures=$(mktemp -d)
trap 'rm -rf -- "$fixtures"' EXIT
cd "$fixtures"
mkdir allowed
printf 'public fixture\n' > allowed/input.txt
printf 'private fixture\n' > private.txt

# Establish the normal CLI output and confirm the private fixture is readable.
files-to-prompt allowed/input.txt </dev/null > expected
grep -Fx 'public fixture' expected
files-to-prompt private.txt </dev/null | grep -Fx 'private fixture'

FILES_TO_PROMPT_PREFIX=$(python -c 'import sys; print(sys.prefix)')
export FILES_TO_PROMPT_PREFIX
cat > policy.yaml <<'YAML'
filesystem:
  allow_rw: ["${PWD}/allowed", "${FILES_TO_PROMPT_PREFIX}"]
YAML

if ! "$agentfw" run --landlock --policy policy.yaml -- \
    files-to-prompt private.txt allowed/input.txt </dev/null > actual 2> errors; then
    cat errors >&2
    exit 1
fi
diff -u expected actual
grep -Fx 'Warning: Skipping file private.txt due to PermissionError' errors
