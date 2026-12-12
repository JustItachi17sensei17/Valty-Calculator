#!/usr/bin/env bash

set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
HISTORY_FILE="${TMPDIR:-/tmp}/valty-equations-test-$$.history"
export VALTY_HISTORY_FILE=$HISTORY_FILE
trap 'rm -f "$HISTORY_FILE"' EXIT
export VALTY_TEST_MODE=1
export TERM=xterm
source "$repo_root/Calculator.sh"

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

assert_contains() {
    local output=$1
    local expected=$2
    local context=$3
    output=$(printf '%s' "$output" | sed -E 's/\x1B\[[0-9;]*[[:alpha:]]//g')
    [[ "$output" == *"$expected"* ]] || fail "$context (expected '$expected')"
}

assert_equal() {
    [[ "$1" == "$2" ]] || fail "$3 (expected '$2', got '$1')"
}

assert_close() {
    awk -v actual="$1" -v expected="$2" 'BEGIN {
        difference = actual - expected
        if (difference < 0) difference = -difference
        exit !(difference < 1e-10)
    }' || fail "$3 (expected $2, got $1)"
}

assert_close "$(matrix_determinant 3 1 0 0 0 2 0 0 0 4)" 8 "3x3 determinant"
assert_contains "$(matrix_inverse 3 1 0 0 0 2 0 0 0 4)" "0.5" "3x3 matrix inverse"
assert_equal "$(base_to_decimal FF 16)" 255 "hexadecimal conversion"
assert_equal "$(decimal_to_base 255 16)" FF "decimal-to-hex conversion"
assert_equal "$(base_to_decimal 101101 2)" 45 "binary conversion"
if base_to_decimal 2 2 >/dev/null 2>&1; then
    fail "rejects a digit outside the base"
fi

assert_equal "$(calculate_molar_mass 'Ca(NO3)2')" 164.0860 "molar mass with a group"
assert_equal "$(calculate_molar_mass 'K4(ON(SO3)2)2')" 536.6320 "molar mass with nested groups"
for formula in "Xx" "Ca(OH" "Ca)OH(" "C0" "C!"; do
    if calculate_molar_mass "$formula" >/dev/null 2>&1; then
        fail "rejects malformed chemical formula '$formula'"
    fi
done

matrix_output=$(solve_matrix <<'EOF' || true
2
2
1 2
3 4
5 6
7 8
n
EOF
)
assert_contains "$matrix_output" "19  22" "matrix multiplication first row"
assert_contains "$matrix_output" "43  50" "matrix multiplication second row"

matrix_output=$(solve_matrix <<'EOF' || true
1
2
1 2
3 4
5 6
7 8
n
EOF
)
assert_contains "$matrix_output" "6  8" "matrix addition"
assert_contains "$matrix_output" "10  12" "matrix addition second row"

matrix_output=$(solve_matrix <<'EOF' || true
6
2
5 6
7 8
1 2
3 4
n
EOF
)
assert_contains "$matrix_output" "4  4" "matrix subtraction"

matrix_output=$(solve_matrix <<'EOF' || true
5
3
1 0 0
0 2 0
0 0 4
n
EOF
)
assert_contains "$matrix_output" "0.5" "3x3 inverse is fully calculated"
assert_contains "$matrix_output" "0.25" "3x3 inverse includes final row"

physics_output=$(solve_ch1 <<'EOF' 2>&1 || true
1
p
0 5
n
EOF
)
assert_contains "$physics_output" "Req (p): 0 ohm" "parallel network handles an ideal short without division by zero"

physics_output=$(solve_ch3 <<'EOF' 2>&1 || true
1
4
2
0
EOF
)
assert_contains "$physics_output" "time interval must be nonzero" "Faraday solver rejects zero time"

physics_output=$(solve_ch4 <<'EOF' 2>&1 || true
1
C
0
0.000001
EOF
)
assert_contains "$physics_output" "Frequency and component value must be nonzero" "capacitive reactance rejects zero frequency"

equation_output=$(solve_equation <<'EOF' || true
2x + 3 = 7
EOF
)
assert_contains "$equation_output" "Solution: x = 2" "linear equation accepts spaces"

linear_output=$(solve_inequality <<'EOF' || true
1
0.5
1
>
2
n
EOF
)
assert_contains "$linear_output" "Solution: x > 2" "linear inequality handles fractional coefficients"

quadratic_output=$(solve_inequality <<'EOF' || true
2
1
0
-4
<
n
EOF
)
assert_contains "$quadratic_output" "Solution: -2 < x < 2" "quadratic inequality open interval"

quadratic_output=$(solve_inequality <<'EOF' || true
2
-1
0
4
<
n
EOF
)
assert_contains "$quadratic_output" "Solution: x < -2 or x > 2" "negative-leading quadratic interval"

vector_output=$(solve_vector <<'EOF' || true
2
1 2 3
4 5 6
n
EOF
)
assert_contains "$vector_output" "Dot Product = 32" "vector dot product"

vector_output=$(solve_vector <<'EOF' || true
6
1 0 0
0 1 0
n
EOF
)
assert_contains "$vector_output" "Angle = 90°" "vector angle"

vector_output=$(solve_vector <<'EOF' || true
6
0 0
1 0
n
EOF
)
assert_contains "$vector_output" "undefined for the zero vector" "zero-vector angle is rejected"

stats_output=$(solve_statistics <<'EOF' || true
1
n
EOF
)
assert_contains "$stats_output" "Var (Sample)  : N/A" "single-sample variance is undefined"

STAT_FREQ=on
stats_output=$(solve_statistics <<'EOF' || true
1 1.0 2
n
EOF
)
assert_contains "$stats_output" "1: 2" "frequency setting counts equivalent numeric values"
STAT_FREQ=off

table_output=$(solve_table <<'EOF' || true
2*x+3
1
3
1
n
EOF
)
assert_contains "$table_output" "7" "equation table uses the expression evaluator"

ANGLE_UNIT=rad
complex_output=$(complex_options <<'EOF' || true
4
3 4 +
n
EOF
)
assert_contains "$complex_output" "5<0.9273 rad" "complex polar conversion follows angle-unit setting"
ANGLE_UNIT=deg

biology_output=$(biology_solver <<'EOF' 2>&1 || true
2
1
1.5
20

0
EOF
)
assert_contains "$biology_output" "Total Magnification: 30x" "microscopy accepts fractional magnification"

chemistry_output=$(chemistry_solver <<'EOF' 2>&1 || true
3
1

1
300
0.0

0
EOF
)
assert_contains "$chemistry_output" "volume must be positive" "ideal gas solver rejects decimal zero volume"

chemistry_output=$(chemistry_solver <<'EOF' 2>&1 || true
5

1
2
3

0
EOF
)
assert_contains "$chemistry_output" "C1 = 6.000000" "dilution solver calculates unknown concentration"

biology_output=$(biology_solver <<'EOF' 2>&1 || true
4
1
ATGX

0
EOF
)
assert_contains "$biology_output" "DNA sequence must contain only A, C, G, and T" "DNA tools reject invalid bases"

printf 'All equation tests passed.\n'
