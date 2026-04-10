#!/usr/bin/env bats

# Test suite for claude-profile
# Requires: bats-core (brew install bats-core)

CLAUDE_PROFILE="$BATS_TEST_DIRNAME/../bin/claude-profile"

setup() {
  export CLAUDE_PROFILES_DIR="$(mktemp -d)"
  export PATH="$BATS_TEST_DIRNAME/mocks:$PATH"
}

teardown() {
  rm -rf "$CLAUDE_PROFILES_DIR"
}

# --- Version / Help ---

@test "shows version" {
  run "$CLAUDE_PROFILE" --version
  [ "$status" -eq 0 ]
  [[ "$output" == *"claude-profile 0."* ]]
}

@test "shows help with --help" {
  run "$CLAUDE_PROFILE" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"USAGE"* ]]
  [[ "$output" == *"COMMANDS"* ]]
}

@test "shows help with no arguments" {
  run "$CLAUDE_PROFILE" help
  [ "$status" -eq 0 ]
  [[ "$output" == *"USAGE"* ]]
}

@test "unknown command shows error and help" {
  run "$CLAUDE_PROFILE" bogus
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown command"* ]]
}

# --- Name Validation ---

@test "rejects empty profile name" {
  run "$CLAUDE_PROFILE" add ""
  [ "$status" -eq 1 ]
  [[ "$output" == *"required"* ]]
}

@test "rejects name with spaces" {
  run "$CLAUDE_PROFILE" add "bad name"
  [ "$status" -eq 1 ]
  [[ "$output" == *"alphanumeric"* ]]
}

@test "rejects name with special characters" {
  run "$CLAUDE_PROFILE" add "bad@name"
  [ "$status" -eq 1 ]
  [[ "$output" == *"alphanumeric"* ]]
}

@test "accepts valid name with hyphens" {
  # Will fail at claude login but name validation passes
  run "$CLAUDE_PROFILE" add "my-work"
  # Should get past validation (fails at login step)
  [[ "$output" != *"alphanumeric"* ]]
}

@test "accepts valid name with underscores" {
  run "$CLAUDE_PROFILE" add "my_work"
  [[ "$output" != *"alphanumeric"* ]]
}

# --- List ---

@test "list shows message when no profiles" {
  run "$CLAUDE_PROFILE" list
  [ "$status" -eq 0 ]
  [[ "$output" == *"No profiles configured"* ]]
}

@test "list shows profiles" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  echo '{"default":"work","profiles":["work"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" list
  [ "$status" -eq 0 ]
  [[ "$output" == *"work"* ]]
  [[ "$output" == *"PROFILE"* ]]
}

@test "list shows default marker" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  mkdir -p "$CLAUDE_PROFILES_DIR/personal"
  echo '{"default":"work","profiles":["work","personal"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" list
  [ "$status" -eq 0 ]
  [[ "$output" == *"*"* ]]
}

# --- Default ---

@test "default sets default profile" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  echo '{"default":"","profiles":["work"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" default work
  [ "$status" -eq 0 ]
  [[ "$output" == *"Default profile set"* ]]

  # Verify config updated
  run python3 -c "
import json
with open('$CLAUDE_PROFILES_DIR/config.json') as f:
    print(json.load(f)['default'])
"
  [ "$output" = "work" ]
}

@test "default creates default-env.sh" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  echo '{"default":"","profiles":["work"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  "$CLAUDE_PROFILE" default work
  [ -f "$CLAUDE_PROFILES_DIR/default-env.sh" ]
  run cat "$CLAUDE_PROFILES_DIR/default-env.sh"
  [[ "$output" == *"CLAUDE_CONFIG_DIR"* ]]
  [[ "$output" == *"work"* ]]
}

@test "default rejects nonexistent profile" {
  echo '{"default":"","profiles":[]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" default nonexistent
  [ "$status" -eq 1 ]
  [[ "$output" == *"does not exist"* ]]
}

# --- Status ---

@test "status shows no profile when CLAUDE_CONFIG_DIR is unset" {
  echo '{"default":"","profiles":[]}' > "$CLAUDE_PROFILES_DIR/config.json"
  unset CLAUDE_CONFIG_DIR

  run "$CLAUDE_PROFILE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"No profile active"* || "$output" == *"No directory-specific"* ]]
}

@test "status shows active profile when CLAUDE_CONFIG_DIR matches" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  echo '{"default":"work","profiles":["work"]}' > "$CLAUDE_PROFILES_DIR/config.json"
  export CLAUDE_CONFIG_DIR="$CLAUDE_PROFILES_DIR/work"

  run "$CLAUDE_PROFILE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"work"* ]]
}

# --- Init ---

@test "init rejects when profile does not exist" {
  echo '{"default":"","profiles":[]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" init nonexistent
  [ "$status" -eq 1 ]
  [[ "$output" == *"does not exist"* ]]
}

@test "init uses default profile when no name given" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  echo '{"default":"work","profiles":["work"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  # This will fail at direnv check, but we can verify it picks up the default
  run "$CLAUDE_PROFILE" init
  # Either succeeds or fails at direnv — but should mention "work"
  [[ "$output" == *"work"* ]]
}

# --- Remove ---

@test "remove with --force deletes profile" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  echo '{"default":"work","profiles":["work"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" remove --force work
  [ "$status" -eq 0 ]
  [[ "$output" == *"removed"* ]]
  [ ! -d "$CLAUDE_PROFILES_DIR/work" ]
}

@test "remove updates config" {
  mkdir -p "$CLAUDE_PROFILES_DIR/work"
  mkdir -p "$CLAUDE_PROFILES_DIR/personal"
  echo '{"default":"work","profiles":["work","personal"]}' > "$CLAUDE_PROFILES_DIR/config.json"

  "$CLAUDE_PROFILE" remove --force work

  run python3 -c "
import json
with open('$CLAUDE_PROFILES_DIR/config.json') as f:
    data = json.load(f)
    print(len(data['profiles']))
    print(data['default'])
"
  [[ "${lines[0]}" == "1" ]]
  [[ "${lines[1]}" == "personal" ]]
}

@test "remove rejects nonexistent profile" {
  echo '{"default":"","profiles":[]}' > "$CLAUDE_PROFILES_DIR/config.json"

  run "$CLAUDE_PROFILE" remove --force ghost
  [ "$status" -eq 1 ]
  [[ "$output" == *"does not exist"* ]]
}

# --- Add (with mock claude) ---

@test "add creates profile directory and updates config" {
  run "$CLAUDE_PROFILE" add testprofile
  [ "$status" -eq 0 ]
  [ -d "$CLAUDE_PROFILES_DIR/testprofile" ]
  [[ "$output" == *"added successfully"* ]]

  run python3 -c "
import json
with open('$CLAUDE_PROFILES_DIR/config.json') as f:
    data = json.load(f)
    print('testprofile' in data['profiles'])
"
  [ "$output" = "True" ]
}

@test "add rejects duplicate profile" {
  "$CLAUDE_PROFILE" add testprofile

  run "$CLAUDE_PROFILE" add testprofile
  [ "$status" -eq 1 ]
  [[ "$output" == *"already exists"* ]]
}

@test "add sets first profile as default" {
  "$CLAUDE_PROFILE" add firstprofile

  run python3 -c "
import json
with open('$CLAUDE_PROFILES_DIR/config.json') as f:
    print(json.load(f)['default'])
"
  [ "$output" = "firstprofile" ]
}
