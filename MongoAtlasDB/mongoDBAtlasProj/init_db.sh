#!/usr/bin/env bash
# Run after terraform apply. Prompt for the DB password without a CLI argument.
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

for command in terraform mongosh; do
  if ! command -v "$command" >/dev/null 2>&1; then
    printf 'Required command not found: %s\n' "$command" >&2
    exit 1
  fi
done

uri="$(terraform output -raw connection_string_srv)"
username="$(terraform output -raw database_username)"
database="$(terraform output -raw database_name)"

if [[ "$uri" != mongodb+srv://* || "$uri" == *"@"* || -z "$username" || -z "$database" ]]; then
  printf 'Invalid or missing Terraform outputs. Run a successful apply first.\n' >&2
  exit 1
fi

export MONGO_DEMO_DB="$database"

# Atlas API credentials and Terraform password are not needed by mongosh.
unset TF_VAR_database_password MONGODB_ATLAS_CLIENT_ID MONGODB_ATLAS_CLIENT_SECRET
unset MONGODB_ATLAS_PUBLIC_API_KEY MONGODB_ATLAS_PRIVATE_API_KEY MONGODB_ATLAS_ACCESS_TOKEN

# --password without a value, as the final option, forces a hidden prompt.
exec mongosh "$uri" \
  --username "$username" \
  --authenticationDatabase admin \
  --quiet --norc --file seed_db.js --password
