#!/usr/bin/env bash

set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
export VALTY_TEST_MODE=1
source "$repo_root/Calculator.sh"

HISTORY_FILE="${TMPDIR:-/tmp}/valty-calculator-test-$$.history"
trap 'rm -f "$HISTORY_FILE"' EXIT
initialize_history

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

assert_close() {
    local expression=$1
    local expected=$2
    local actual
    actual=$(evaluate_expression "$expression") || fail "$expression should evaluate"
    awk -v actual="$actual" -v expected="$expected" \
        'BEGIN { difference = actual - expected; if (difference < 0) difference = -difference; exit !(difference < 1e-10) }' \
        || fail "$expression: expected $expected, got $actual"
}

assert_error() {
    local expression=$1
    local expected=$2
    local actual
    if actual=$(evaluate_expression "$expression" 2>/dev/null); then
        fail "$expression should return $expected, got $actual"
    fi
    [[ "$actual" == "ERROR:$expected" ]] || fail "$expression: expected $expected, got $actual"
}

assert_formatted() {
    local actual
    actual=$(format_result "$2")
    [[ "$actual" == "$1" ]] || fail "expected formatted '$1', got '$actual'"
}

ANGLE_MODE=deg
assert_close 'sin30 + sqrt(16)' 4.5
assert_close '2sin30' 1
assert_close '2(3+4)' 14
assert_close '(2+3)(4+1)' 25
assert_close '1e-3 + 2E-3' 0.003
assert_close '2 + 3' 5
assert_close '27^(1/3)' 3
assert_close '(-8)^(1/3)' -2
assert_close '(-8)^(2/3)' 4
assert_close '(-8) v 3' -2
assert_close '-2^2' -4
assert_close '2 v 3' 1.2599210498948732
assert_close 'ln(exp(2))' 2
assert_close 'log(10,100)' 2
assert_close '2km + 50cm' 2000.5
assert_close 'F' 96485.33212
VARIABLES[x]=7
assert_close '2x' 14
LAST_RESULT=4
assert_close 'ans + 1' 5
VARIABLES[x]=0
LAST_RESULT=0

ANGLE_MODE=rad
assert_close 'sin(pi/6)' 0.5
ANGLE_MODE=grad
assert_close 'sin(100)' 1
ANGLE_MODE=deg
assert_error '1/0' DIVISION_BY_ZERO
assert_error 'ln(0)' DOMAIN
assert_error 'sqrt(-1)' DOMAIN
assert_error '(-2)^(1/2)' DOMAIN
assert_error 'tan(90)' TAN_UNDEFINED
assert_error 'unknown(2)' UNKNOWN_IDENTIFIER

FORMAT=normal
NUM_FORMAT=Fix
PRECISION=2
DECIMAL_MARK=dot
DIGIT_SEP=off
assert_formatted '1.50' 1.5
NUM_FORMAT=Sci
assert_formatted '1.50e+00' 1.5
NUM_FORMAT=Norm
FORMAT=sci_pow
assert_formatted '1.00 * 10^3' 1000
FORMAT=sci_e
assert_formatted '1.00e+03' 1000
FORMAT=normal
NUM_FORMAT=Fix
DECIMAL_MARK=comma
assert_formatted '1,50' 1.5
DIGIT_SEP=on
assert_formatted '12.345,67' 12345.67
DECIMAL_MARK=dot
assert_formatted '12,345.67' 12345.67
NUM_FORMAT=Norm
assert_formatted '1.5' 1.5

NUM_FORMAT=Norm
PRECISION=4
FORMAT=normal
calculate '2pi' >/dev/null
[[ "$COUNT" -eq 1 ]] || fail "successful calculations increment the count"
[[ $(wc -l < "$HISTORY_FILE") -eq 1 ]] || fail "successful calculations append history"
if calculate '1/0' >/dev/null 2>&1; then
    fail "division by zero must fail through calculate"
fi
[[ "$COUNT" -eq 1 ]] || fail "failed calculations do not increment the count"
[[ $(wc -l < "$HISTORY_FILE") -eq 1 ]] || fail "failed calculations are not logged"
if calculate '1+$(echo unsafe)' >/dev/null 2>&1; then
    fail "shell metacharacters must be rejected"
fi
[[ "$COUNT" -eq 1 ]] || fail "rejected input does not increment the count"
MULTILINE_FONT=small
compact_result=$(display_physics_res "TestResult" 2 "units")
[[ "$compact_result" == *"TestResult:"* && "$compact_result" != *"╔"* ]] \
    || fail "small result display uses the compact layout"

FORMAT=normal
PRECISION=4
MULTILINE_FONT=normal
NUM_FORMAT=Norm
export TERM=xterm
settings_menu <<'EOF' >/dev/null 2>&1
D
3
E
2
C
Q
EOF
[[ "$FORMAT" == "sci_pow" && "$PRECISION" -eq 2 && "$MULTILINE_FONT" == "small" ]] \
    || fail "display, precision, and compact-layout settings take effect"
menu_result=$(calculate 1000)
[[ "$menu_result" == *"1.00 * 10^3"* ]] || fail "menu-selected display settings format results"

printf 'All calculator tests passed.\n'
