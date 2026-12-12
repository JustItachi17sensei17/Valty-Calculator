#!/bin/bash

# --- Settings ---
FORMAT="normal" # normal, sci_e, sci_pow
PRECISION=4
ANGLE_MODE="deg" # deg, rad, grad
ANGLE_UNIT="deg" # deg, rad, grad
UNIT_SYSTEM="metric" # metric, imperial
LAST_RESULT=0
COUNT=0
HISTORY_FILE="${VALTY_HISTORY_FILE:-.valty_history}"
SCRIPT_DIR=${BASH_SOURCE[0]%/*}
[[ "$SCRIPT_DIR" == "${BASH_SOURCE[0]}" ]] && SCRIPT_DIR="."

# Input/Output Settings
INPUT_MODE="MathI" # MathI, Math0, LineI, Line0
OUTPUT_MODE="Math0" # Math0, Decimal0

# Number Format Settings
NUM_FORMAT="Norm" # Fix, Sci, Norm
ENG_SYMBOL="off" # on, off

# Fraction Settings
FRAC_RESULT="ab/c" # ab/c, d/c

# Complex Settings
COMPLEX_FORMAT="a+bi" # a+bi, r<theta

# Statistics Settings
STAT_FREQ="off" # on, off

# Equation Settings
EQ_COMPLEX_RESULT="on" # on, off

# Table Settings
TABLE_MODE="f(x)" # f(x), f(x)+g(x)

# Display Settings
DECIMAL_MARK="dot" # dot, comma
DIGIT_SEP="off" # on, off
MULTILINE_FONT="normal" # normal, small

# Variables Storage (A,B,C,D,E,F,x,y,M)
declare -gA VARIABLES
VARIABLES[A]=0
VARIABLES[B]=0
VARIABLES[C]=0
VARIABLES[D]=0
VARIABLES[E]=0
VARIABLES[F]=0
VARIABLES[x]=0
VARIABLES[y]=0
VARIABLES[M]=0

set -o pipefail # Better error handling in pipes

# --- Color Definitions ---
RED='\033[1;31m'
GREEN='\033[1;32m'
BLUE='\033[1;34m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
MAGENTA='\033[1;35m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
NC='\033[0m' # No Color
 
# --- Helper Functions ---
is_num() {
    [[ "$1" =~ ^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$ ]]
}

is_zero() {
    awk -v value="$1" 'BEGIN { exit !(value == 0) }'
}

is_positive() {
    awk -v value="$1" 'BEGIN { exit !(value > 0) }'
}

compare_numeric() {
    local left=$1 operator=$2 right=$3
    awk -v left="$left" -v operator="$operator" -v right="$right" 'BEGIN {
        if (operator == ">") exit !(left > right)
        if (operator == "<") exit !(left < right)
        if (operator == ">=") exit !(left >= right)
        if (operator == "<=") exit !(left <= right)
        exit 2
    }'
}

check_dependencies() {
    local missing=()
    local dependency
    for dependency in awk sed tail tr sort seq clear sleep rm chmod; do
        command -v "$dependency" >/dev/null 2>&1 || missing+=("$dependency")
    done
    if ((${#missing[@]})); then
        printf 'ERR: Missing required command(s): %s\n' "${missing[*]}" >&2
        return 1
    fi
}

initialize_history() {
    local previous_umask
    previous_umask=$(umask)
    umask 077
    if ! : >> "$HISTORY_FILE"; then
        umask "$previous_umask"
        printf 'ERR: Cannot open history file: %s\n' "$HISTORY_FILE" >&2
        return 1
    fi
    umask "$previous_umask"
    chmod 600 "$HISTORY_FILE" || {
        printf 'ERR: Cannot secure history file: %s\n' "$HISTORY_FILE" >&2
        return 1
    }
}

# --- Startup Sequence ---
startup() {
    clear
    echo -ne "${MAGENTA}Initializing Valty OS...${NC}\n"
    echo -ne "${BLUE}[▰▱▱▱▱▱▱▱▱▱] 10%${NC}\r"
    sleep 0.2
    echo -ne "${BLUE}[▰▰▰▱▱▱▱▱▱▱] 30%${NC}\r"
    sleep 0.2
    echo -ne "${BLUE}[▰▰▰▰▰▰▱▱▱▱] 60%${NC}\r"
    sleep 0.2
    echo -ne "${BLUE}[▰▰▰▰▰▰▰▰▰▰] 100%${NC}\r"
    sleep 0.3
    echo -e "\n${GREEN}System Ready.${NC}"
    sleep 0.5
}

# --- Shutdown Sequence ---
shutdown() {
    clear
    echo -e "${MAGENTA}Shutting down Valty OS...${NC}"
    echo -e "${WHITE}Session Summary: ${YELLOW}${COUNT}${WHITE} calculations performed.${NC}"
    sleep 0.5
    echo -ne "${RED}[▰▰▰▰▰▰▰▰▰▰] 100%${NC}\r"
    sleep 0.2
    echo -ne "${RED}[▰▰▰▰▰▰▱▱▱▱] 60%${NC}\r"
    sleep 0.2
    echo -ne "${RED}[▰▰▰▱▱▱▱▱▱▱] 30%${NC}\r"
    sleep 0.2
    echo -ne "${RED}[▱▱▱▱▱▱▱▱▱▱] 10%${NC}\r"
    sleep 0.3
    echo -e "\n\n${CYAN}  █▀▀ █▀█ █▀█ █▀▄ █▀▄ █ █ █▀▀${NC}"
    echo -e "${CYAN}  █ █ █ █ █ █ █ █ █▀▄ ▀█▀ █▀▀${NC}"
    echo -e "${CYAN}  ▀▀▀ ▀▀▀ ▀▀▀ ▀▀  ▀▀  ▀   ▀▀▀${NC}"
    echo -e "\n${GRAY}Connection Terminated.${NC}"
    sleep 0.8
    clear
}

# --- ASCII Art Header ---
show_header() {
    clear
    echo -e "  ${MAGENTA}╔══════════════════════════════════════════════╗${NC}"
    echo -e "  ${MAGENTA}║${WHITE}     █ █ █▀█ █   ▀█▀ █ █   █▀▀ █▀█ █   █▀▀    ${MAGENTA}║${NC}${GRAY}█${NC}"
    echo -e "  ${MAGENTA}║${WHITE}     █▄█ █▀█ █▄▄  █   █    █▄▄ █▀█ █▄▄ █▄▄    ${MAGENTA}║${NC}${GRAY}█${NC}"
    echo -e "  ${MAGENTA}╠══════════════════════════════════════════════╣${NC}${GRAY}█${NC}"
    echo -e "  ${MAGENTA}║${WHITE}  [m] Manual    [s] Settings  [k] Credits     ${MAGENTA}║${NC}${GRAY}█${NC}"
    echo -e "  ${MAGENTA}║${WHITE}  [y] History   [u] Units     [e] Equations   ${MAGENTA}║${NC}${GRAY}█${NC}"
    echo -e "  ${MAGENTA}║${WHITE}  [v] Variables [l] Clear     [q] Quit        ${MAGENTA}║${NC}${GRAY}█${NC}"
    echo -e "  ${MAGENTA}╚══════════════════════════════════════════════╝${NC}${GRAY}█${NC}"
    echo -e "   ${GRAY}▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀${NC}"
    echo -e "    ${WHITE}Mode: ${YELLOW}${FORMAT}${NC} | ${WHITE}Angle: ${YELLOW}${ANGLE_MODE^^}${NC} | ${WHITE}Prec: ${YELLOW}${PRECISION}${NC} | ${WHITE}Units: ${YELLOW}${UNIT_SYSTEM^^}${NC}"
    echo -e "    ${WHITE}IO: ${YELLOW}${INPUT_MODE}/${OUTPUT_MODE}${NC} | ${WHITE}NumFmt: ${YELLOW}${NUM_FORMAT}${NC} | ${WHITE}Complex: ${YELLOW}${COMPLEX_FORMAT}${NC}"
    echo -e "    ${WHITE}Status: ${GREEN}ONLINE ●${NC}"
    echo -e "    ${GRAY}Larger text (Git Bash): hold Ctrl and scroll up${NC}"
    echo -e "  ${MAGENTA}────────────────────────────────────────────────${NC}"
}

evaluate_expression() {
    local expression=$1
    local evaluator="$SCRIPT_DIR/calculator_eval.awk"
    local args=(-v "angle_mode=$ANGLE_MODE" -v "answer=$LAST_RESULT")
    local variable
    for variable in A B C D E F x y M; do
        args+=(-v "var_${variable}=${VARIABLES[$variable]}")
    done
    LC_NUMERIC=C awk "${args[@]}" -f "$evaluator" <<< "$expression"
}

# --- Formatting Function ---
format_result() {
    local val=$1
    local result=""
    local output_style="fixed"

    if [[ "${val,,}" =~ (nan|inf) ]]; then
        echo -e "${RED}ERR: MATH ERROR${NC}"
        return 1
    fi

    case "$NUM_FORMAT" in
        Fix) output_style="fixed" ;;
        Sci) output_style="scientific" ;;
        *)
            case "$FORMAT" in
                sci_e) output_style="scientific" ;;
                sci_pow) output_style="scientific-power" ;;
                *)
                    local use_scientific
                    use_scientific=$(awk -v value="$val" 'BEGIN {
                        absolute = value < 0 ? -value : value
                        print absolute != 0 && (absolute >= 1e15 || absolute < 1e-4)
                    }')
                    [[ "$use_scientific" == "1" ]] && output_style="scientific"
                    ;;
            esac
            ;;
    esac

    case "$output_style" in
        scientific|scientific-power)
            LC_NUMERIC=C printf -v result "%.*e" "$PRECISION" "$val"
            if [[ "$output_style" == "scientific-power" ]]; then
                local mantissa=${result%%e*}
                local exponent=${result#*e}
                local exponent_sign=${exponent:0:1}
                local exponent_digits=${exponent:1}
                while [[ ${#exponent_digits} -gt 1 && "${exponent_digits:0:1}" == "0" ]]; do
                    exponent_digits=${exponent_digits:1}
                done
                [[ "$exponent_sign" == "-" ]] && exponent_digits="-$exponent_digits"
                if [[ "$exponent_digits" == "0" || "$exponent_digits" == "-0" ]]; then
                    result=$mantissa
                else
                    result="$mantissa * 10^$exponent_digits"
                fi
            fi
            ;;
        *)
            LC_NUMERIC=C printf -v result "%.*f" "$PRECISION" "$val"
            if [[ "$NUM_FORMAT" != "Fix" ]]; then
                while [[ "$result" == *0 ]]; do result=${result%0}; done
                [[ "$result" == *"." ]] && result=${result%.}
                [[ "$result" == "-0" ]] && result="0"
            fi
            ;;
    esac

    local suffix=""
    local body=$result
    if [[ "$result" == *" * 10^"* ]]; then
        body=${result%% * 10^*}
        suffix=" * 10^${result##*10^}"
    elif [[ "$result" == *e* ]]; then
        body=${result%%e*}
        suffix="e${result#*e}"
    fi

    local integer=$body
    local fraction=""
    local sign=""
    if [[ "$integer" == -* ]]; then
        sign="-"
        integer=${integer#-}
    elif [[ "$integer" == +* ]]; then
        sign="+"
        integer=${integer#+}
    fi
    if [[ "$integer" == *.* ]]; then
        fraction=${integer#*.}
        integer=${integer%%.*}
    fi
    if [[ "$DIGIT_SEP" == "on" && "$integer" =~ ^[0-9]+$ ]]; then
        local separator=","
        [[ "$DECIMAL_MARK" == "comma" ]] && separator="."
        local grouped=""
        while ((${#integer} > 3)); do
            grouped="$separator${integer: -3}$grouped"
            integer=${integer:0:${#integer}-3}
        done
        integer+="$grouped"
    fi
    result="$sign$integer"
    if [[ "$body" == *.* ]]; then
        local decimal_mark="."
        [[ "$DECIMAL_MARK" == "comma" ]] && decimal_mark=","
        result+="$decimal_mark$fraction"
    fi
    printf '%s%s' "$result" "$suffix"
}

# --- Calculation Logic ---
calculate() {
    local expr=$1
    local raw_result=""

    if [[ ${#expr} -gt 1000 ]]; then
        echo -e "${RED}ERR: EXPRESSION TOO LONG (MAX 1000 CHARS)${NC}"
        return 1
    fi
    if [[ "$expr" =~ [^[:space:]a-zA-Z0-9_.+*/^(),-] ]]; then
        echo -e "${RED}ERR: INVALID CHARACTER IN EXPRESSION${NC}"
        echo -e "${YELLOW}Tip: Use numbers, math operators, constants, and supported functions only.${NC}"
        return 1
    fi
    if [[ ! -r "$SCRIPT_DIR/calculator_eval.awk" ]]; then
        echo -e "${RED}ERR: CALCULATOR EVALUATOR NOT FOUND${NC}"
        return 1
    fi
    if ! raw_result=$(evaluate_expression "$expr" 2>/dev/null); then
        case "$raw_result" in
            ERROR:DIVISION_BY_ZERO) echo -e "${RED}ERR: DIVISION BY ZERO${NC}" ;;
            ERROR:DOMAIN) echo -e "${RED}ERR: VALUE OUTSIDE FUNCTION DOMAIN${NC}" ;;
            ERROR:TAN_UNDEFINED) echo -e "${RED}ERR: TAN UNDEFINED AT THIS ANGLE${NC}" ;;
            ERROR:UNKNOWN_IDENTIFIER) echo -e "${RED}ERR: UNKNOWN CONSTANT OR VARIABLE${NC}" ;;
            ERROR:OVERFLOW) echo -e "${RED}ERR: RESULT OUT OF RANGE${NC}" ;;
            *) echo -e "${RED}ERR: INVALID EXPRESSION${NC}" ;;
        esac
        echo -e "${YELLOW}Check operator placement, parentheses, and function arguments.${NC}"
        return 1
    fi

    local final_result
    final_result=$(format_result "$raw_result") || return 1
    LAST_RESULT=$raw_result
    COUNT=$((COUNT + 1))

    if ! printf '%s = %s\n' "$expr" "$final_result" >> "$HISTORY_FILE"; then
        echo -e "${RED}ERR: COULD NOT WRITE CALCULATION HISTORY${NC}"
        return 1
    fi

    if [[ "$MULTILINE_FONT" == "small" ]]; then
        echo -e "  ${GREEN}Result: ${WHITE}$final_result${NC}"
    else
        echo -e "  ${MAGENTA}╔══════════════════════════════════════════════╗${NC}"
        echo -ne "  ${MAGENTA}║${GREEN} Result: ${WHITE}$final_result"
        local line=" Result: $final_result"
        local pad=$((46 - ${#line}))
        (( pad < 0 )) && pad=0
        printf "%${pad}s${MAGENTA}║${NC}${GRAY}█${NC}\n" ""
        echo -e "  ${MAGENTA}╚══════════════════════════════════════════════╝${NC}${GRAY}█${NC}"
    fi
    echo -e "   ${GRAY}▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀${NC}"
}

# --- New Professional Unit Converter Engine ---
nested_conv_engine() {
    local category=$1
    local names_str=$2
    local factors_str=$3
    local offsets_str=$4

    local names=($names_str)
    local factors=($factors_str)
    local offsets=($offsets_str)

    while true; do
        clear
        echo -e "  ${MAGENTA}╔══════════════════════════════════════════════╗${NC}"
        echo -e "  ${MAGENTA}║${WHITE}          CONVERTER: $category            ${MAGENTA}║${NC}${GRAY}█${NC}"
        echo -e "  ${MAGENTA}╠══════════════════════════════════════════════╣${NC}${GRAY}█${NC}"
        
        # List units in 2 columns
        echo -e "    ${WHITE}Available Units:${NC}"
        local count=${#names[@]}
        for ((i=0; i<count; i++)); do
            printf "    [${YELLOW}%2d${NC}] %-15s" "$((i+1))" "${names[$i]}"
            [[ $(( (i+1) % 2 )) -eq 0 ]] && echo -ne "  ${MAGENTA}║${NC}${GRAY}█${NC}\n"
        done
        if [[ $(( count % 2 )) -ne 0 ]]; then
            printf "%-21s" ""
            echo -ne "  ${MAGENTA}║${NC}${GRAY}█${NC}\n"
        fi
        echo -e "  ${MAGENTA}╚══════════════════════════════════════════════╝${NC}${GRAY}█${NC}"
        echo -e "   ${GRAY}▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀${NC}"

        read -p "  Select SOURCE unit [1-$count]: " from_idx
        read -p "  Enter VALUE (or 'ans'): " val_in
        read -p "  Select TARGET unit [1-$count]: " to_idx

        # Handle 'ans'
        local val=$val_in
        [[ "${val,,}" == "ans" ]] && val=$LAST_RESULT

        # Validation
        if [[ ! "$from_idx" =~ ^[0-9]+$ ]] || [[ "$from_idx" -gt "$count" ]] || [[ "$from_idx" -lt 1 ]] || \
           [[ ! "$to_idx" =~ ^[0-9]+$ ]] || [[ "$to_idx" -gt "$count" ]] || [[ "$to_idx" -lt 1 ]]; then
            echo -e "  ${RED}Invalid selection.${NC}"; sleep 1; break
        fi

        if ! is_num "$val"; then
            echo -e "  ${RED}Invalid numeric value: $val${NC}"; sleep 1; break
        fi

        local f_idx=$((from_idx - 1))
        local t_idx=$((to_idx - 1))
        
        # Offsets
        local o_from=${offsets[$f_idx]:-0}
        local o_to=${offsets[$t_idx]:-0}

        # Physical Boundary Check (Absolute Zero)
        if [[ "$category" == "Temperature" ]]; then
            local k_val=$(awk "BEGIN { print ($val * ${factors[$f_idx]} + $o_from) }")
            if (( $(awk "BEGIN { print ($k_val < -0.0001) }") )); then
                echo -e "  ${RED}ERR: Physically impossible temperature (below 0K).${NC}"
                sleep 1; break
            fi
        fi

        # Calculation
        local res=$(awk "BEGIN { printf \"%.15g\", (($val * ${factors[$f_idx]} + $o_from) - $o_to) / ${factors[$t_idx]} }")
        local final=$(format_result "$res")

        if [[ "$MULTILINE_FONT" == "small" ]]; then
            echo -e "\n  ${GREEN}Result: ${WHITE}$val_in ${names[$f_idx]} = $final ${names[$t_idx]}${NC}"
        else
            echo -e "\n  ${MAGENTA}╔══════════════════════════════════════════════╗${NC}"
            echo -ne "  ${MAGENTA}║${GREEN} Result: ${WHITE}$val_in ${names[$f_idx]} = $final ${names[$t_idx]}"
            local line=" Result: $val_in ${names[$f_idx]} = $final ${names[$t_idx]}"
            local pad=$((46 - ${#line}))
            (( pad < 0 )) && pad=0
            printf "%${pad}s${MAGENTA}║${NC}${GRAY}█${NC}\n" ""
            echo -e "  ${MAGENTA}╚══════════════════════════════════════════════╝${NC}${GRAY}█${NC}"
        fi
        
        echo "Conv: $val_in ${names[$f_idx]} -> $final ${names[$t_idx]}" >> "$HISTORY_FILE"
        
        read -p "  Another conversion in this category? (y/n): " again
        [[ "${again,,}" != "y" ]] && break
    done
}

show_unit_converter() {
    echo -e "${YELLOW}┌──────────────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│${WHITE}           VALTY PROFESSIONAL CONVERTER           ${YELLOW}│${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────────────┤${NC}"
    echo -e "  [1] Electricity         [6] Energy & Work      "
    echo -e "  [2] Length & Distance   [7] Force & Power      "
    echo -e "  [3] Mass & Weight       [8] Temperature        "
    echo -e "  [4] Volume & Liquid     [9] Time & Area        "
    echo -e "  [5] Pressure            [10] Others (Data)     "
    echo -e "${YELLOW}├──────────────────────────────────────────────────┤${NC}"
    echo -e "${WHITE}  [b] ⬅️  Back to Main OS                           ${NC}"
    echo -e "${YELLOW}└──────────────────────────────────────────────────┘${NC}"
    read -p "Select Category: " cat
    [[ "$cat" == "b" ]] && { show_header; return; }

    case $cat in
        1) conv_electricity ;;
        2) conv_length ;;
        3) conv_mass ;;
        4) conv_volume ;;
        5) conv_pressure ;;
        6) conv_energy ;;
        7) conv_force_power ;;
        8) conv_temperature ;;
        9) conv_time_area ;;
        10) conv_others ;;
        *) echo -e "${RED}Invalid category.${NC}"; sleep 1; show_unit_converter ;;
    esac
}

# --- Conversion Sub-Menus ---

conv_electricity() {
    echo -e "${CYAN}--- ELECTRICITY ---${NC}"
    echo -e " [1] Capacitance (Farads)"
    echo -e " [2] Current (Amps)"
    echo -e " [3] Charge (Coulombs)"
    echo -e " [4] Resistance (Ohms)"
    read -p "Select: " sub
    case $sub in
        1) # Capacitance
            local names="MF kF F mF uF nF pF"
            local factors="1e6 1e3 1 1e-3 1e-6 1e-9 1e-12"
            nested_conv_engine "Capacitance" "$names" "$factors" ;;
        2) # Current
            local names="MA kA A mA uA nA pA"
            local factors="1e6 1e3 1 1e-3 1e-6 1e-9 1e-12"
            nested_conv_engine "Current" "$names" "$factors" ;;
        3) # Charge
            local names="MC kC C mC uC nC pC"
            local factors="1e6 1e3 1 1e-3 1e-6 1e-9 1e-12"
            nested_conv_engine "Charge" "$names" "$factors" ;;
        4) # Resistance
            local names="Gohm Mohm kohm ohm mohm"
            local factors="1e9 1e6 1e3 1 1e-3"
            nested_conv_engine "Resistance" "$names" "$factors" ;;
    esac
    show_unit_converter
}

conv_length() {
    echo -e "${CYAN}--- LENGTH & DISTANCE ---${NC}"
    echo -e " [1] Metric (SI)"
    echo -e " [2] Imperial/Other"
    read -p "Select System: " sys
    if [[ "$sys" == "1" ]]; then
        local names="km m dm cm mm um nm pm Angstrom"
        local factors="1000 1 0.1 0.01 1e-3 1e-6 1e-9 1e-12 1e-10"
        nested_conv_engine "Length (Metric)" "$names" "$factors"
    else
        local names="nmi mi furlong yd ft in"
        local factors="1852 1609.34 201.168 0.9144 0.3048 0.0254"
        nested_conv_engine "Length (Imperial)" "$names" "$factors"
    fi
    show_unit_converter
}

conv_mass() {
    echo -e "${CYAN}--- MASS & WEIGHT ---${NC}"
    echo -e " [1] Metric (SI)"
    echo -e " [2] Imperial/Other"
    read -p "Select System: " sys
    if [[ "$sys" == "1" ]]; then
        local names="ton kg g mg ug"
        local factors="1000 1 1e-3 1e-6 1e-9"
        nested_conv_engine "Mass (Metric)" "$names" "$factors"
    else
        local names="st lb oz slug"
        local factors="6.35029 0.453592 0.0283495 14.5939"
        nested_conv_engine "Mass (Imperial)" "$names" "$factors"
    fi
    show_unit_converter
}

conv_volume() {
    echo -e "${CYAN}--- VOLUME & LIQUID ---${NC}"
    echo -e " [1] Metric (SI)"
    echo -e " [2] Imperial/Other"
    read -p "Select System: " sys
    if [[ "$sys" == "1" ]]; then
        local names="m3 L mL uL"
        local factors="1000 1 1e-3 1e-6"
        nested_conv_engine "Volume (Metric)" "$names" "$factors"
    else
        local names="gal qt pt cup floz"
        local factors="3.78541 0.946353 0.473176 0.236588 0.0295735"
        nested_conv_engine "Volume (Imperial)" "$names" "$factors"
    fi
    show_unit_converter
}

conv_pressure() {
    echo -e "${CYAN}--- PRESSURE ---${NC}"
    echo -e " [1] Metric (SI/Pascal)"
    echo -e " [2] Other (atm/bar/Torr)"
    read -p "Select System: " sys
    if [[ "$sys" == "1" ]]; then
        local names="GPa MPa kPa hPa Pa"
        local factors="1e9 1e6 1000 100 1"
        nested_conv_engine "Pressure (Metric)" "$names" "$factors"
    else
        local names="atm bar psi mmHg Torr inHg"
        # Factors relative to Pascal (1 atm = 101325 Pa)
        local factors="101325 100000 6894.76 133.322 133.322 3386.39"
        nested_conv_engine "Pressure (Other)" "$names" "$factors"
    fi
    show_unit_converter
}

conv_energy() {
    echo -e "${CYAN}--- ENERGY & WORK ---${NC}"
    echo -e " [1] Metric (Joule/Watt-hr)"
    echo -e " [2] Other (cal/eV/BTU)"
    read -p "Select System: " sys
    if [[ "$sys" == "1" ]]; then
        local names="GJ MJ kJ J kWh Wh"
        local factors="1e9 1e6 1000 1 3600000 3600"
        nested_conv_engine "Energy (Metric)" "$names" "$factors"
    else
        local names="kcal cal eV BTU ftlb"
        # Factors relative to Joule
        local factors="4184 4.184 1.60218e-19 1055.06 1.35582"
        nested_conv_engine "Energy (Other)" "$names" "$factors"
    fi
    show_unit_converter
}

conv_force_power() {
    echo -e "${CYAN}--- FORCE & POWER ---${NC}"
    echo -e " [1] Force (N/lbf)"
    echo -e " [2] Power (W/hp)"
    read -p "Select: " sub
    if [[ "$sub" == "1" ]]; then
        local names="MN kN N kgf lbf"
        local factors="1e6 1000 1 9.80665 4.44822"
        nested_conv_engine "Force" "$names" "$factors"
    else
        local names="MW kW W hp BTU/h"
        local factors="1e6 1000 1 745.7 0.293071"
        nested_conv_engine "Power" "$names" "$factors"
    fi
    show_unit_converter
}

conv_others() {
    echo -e "${CYAN}--- OTHERS ---${NC}"
    echo -e " [1] Velocity"
    echo -e " [2] Data Storage"
    echo -e " [3] Frequency"
    echo -e " [4] Density"
    read -p "Select: " sub
    case $sub in
        1) local names="m/s km/h mph knot ft/s"
           local factors="1 0.277778 0.44704 0.514444 0.3048"
           nested_conv_engine "Velocity" "$names" "$factors" ;;
        2) local names="PB TB GB MB KB B"
           local factors="1125899906842624 1099511627776 1073741824 1048576 1024 1"
           nested_conv_engine "Data Storage" "$names" "$factors" ;;
        3) local names="THz GHz MHz kHz Hz"
           local factors="1e12 1e9 1e6 1000 1"
           nested_conv_engine "Frequency" "$names" "$factors" ;;
        4) local names="g/cm3 kg/m3 lb/ft3 lb/in3"
           local factors="1000 1 16.0185 27679.9"
           nested_conv_engine "Density" "$names" "$factors" ;;
    esac
    show_unit_converter
}

conv_temperature() {
    echo -e "${CYAN}--- TEMPERATURE ---${NC}"
    # Base unit: Kelvin (K)
    local names="Celsius(C) Fahrenheit(F) Kelvin(K) Rankine(R)"
    local factors="1 0.555555555555556 1 0.555555555555556"
    local offsets="273.15 255.372222222222 0 0"
    nested_conv_engine "Temperature" "$names" "$factors" "$offsets"
    show_unit_converter
}

conv_time_area() {
    echo -e "${CYAN}--- TIME & AREA ---${NC}"
    echo -e " [1] Time"
    echo -e " [2] Area"
    read -p "Select: " sub
    if [[ "$sub" == "1" ]]; then
        local names="year month week day hr min s ms us ns"
        local factors="31557600 2629743 604800 86400 3600 60 1 1e-3 1e-6 1e-9"
        nested_conv_engine "Time" "$names" "$factors"
    else
        local names="km2 hectare acre m2 yd2 ft2 in2 cm2 mm2"
        local factors="1e6 10000 4046.86 1 0.836127 0.092903 0.00064516 1e-4 1e-6"
        nested_conv_engine "Area" "$names" "$factors"
    fi
    show_unit_converter
}



# --- Thanaweya Amma Physics Solver (Full Curriculum) ---
display_physics_res() {
    local label=$1; local value=$2; local unit=$3
    local final=$(format_result "$value")
    if [[ "$MULTILINE_FONT" == "small" ]]; then
        echo -e "\n  ${GREEN}${label}: ${WHITE}$final $unit${NC}"
    else
        echo -e "\n  ${MAGENTA}╔══════════════════════════════════════════════╗${NC}"
        echo -ne "  ${MAGENTA}║${GREEN} ${label}: ${WHITE}$final $unit"
        local line=" ${label}: $final $unit"
        local pad=$((46 - ${#line}))
        (( pad < 0 )) && pad=0
        printf "%${pad}s${MAGENTA}║${NC}${GRAY}█${NC}\n" ""
        echo -e "  ${MAGENTA}╚══════════════════════════════════════════════╝${NC}${GRAY}█${NC}"
    fi
    echo "Physics Solve: $label = $final $unit" >> "$HISTORY_FILE"
}

solve_ch1() { # DC Circuits
    echo -e "${CYAN}--- CH1: DC CIRCUITS ---${NC}"
    echo -e " [1] Resistance (Parallel/Series) [2] Current/Voltage Division"
    echo -e " [3] Resistivity & Conductivity    [4] Ohm's Closed Circuit"
    read -p "Select: " sub
    case $sub in
        1) read -p "Type (p/s): " t; read -p "Enter values (space separated): " -a r
           if [[ "$t" != "p" && "$t" != "s" ]] || ((${#r[@]} == 0)); then
                echo -e "${RED}Choose p or s and enter at least one resistance.${NC}"; return
           fi
           local res=0
           local has_short=0
           for x in "${r[@]}"; do
                if ! is_num "$x"; then echo -e "${RED}Invalid input: $x${NC}"; return; fi
                if (( $(awk "BEGIN { print ($x < 0) }") )); then echo -e "${RED}Resistance cannot be negative.${NC}"; return; fi
                is_zero "$x" && has_short=1
           done
           if [[ "$t" == "s" ]]; then
                for x in "${r[@]}"; do res=$(awk "BEGIN { print $res + $x }"); done
           elif ((has_short)); then
                res=0
           else
                for x in "${r[@]}"; do res=$(awk "BEGIN { print $res + (1/$x) }"); done
                res=$(awk "BEGIN { print 1/$res }")
           fi
           display_physics_res "Req ($t)" "$res" "ohm" ;;
        2) echo -e " [a] Current Div [b] Voltage Div"; read -p "Option: " o
           if [[ "$o" == "a" ]]; then
                read -p "Total I: " it; read -p "R branch: " rb; read -p "R other: " ro
                if ! is_num "$it" || ! is_positive "$rb" || ! is_positive "$ro"; then echo -e "${RED}Invalid input; resistances must be positive.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", $it * ($ro / ($rb + $ro)) }")
                display_physics_res "I branch" "$res" "A"
           else
                read -p "Total V: " vt; read -p "R target: " rt; read -p "R total: " rall
                if ! is_num "$vt" || ! is_num "$rt" || ! is_positive "$rall"; then echo -e "${RED}Invalid input; total resistance must be positive.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", $vt * ($rt / $rall) }")
                display_physics_res "V branch" "$res" "V"
           fi ;;
        3) read -p "R (ohm): " r; read -p "A (m²): " a; read -p "L (m): " l
           if ! is_positive "$r" || ! is_positive "$a" || ! is_positive "$l"; then echo -e "${RED}Resistance, area, and length must be positive.${NC}"; return; fi
           local rho=$(awk "BEGIN { printf \"%.15g\", ($r * $a) / $l }")
           local sigma=$(awk "BEGIN { printf \"%.15g\", 1 / $rho }")
           display_physics_res "Resistivity" "$rho" "ohm.m"
           display_physics_res "Conductivity" "$sigma" "S/m" ;;
        4) read -p "VB (V): " vb; read -p "Req (ohm): " req; read -p "r (ohm): " rint
           if ! is_num "$vb" || ! is_num "$req" || ! is_num "$rint" || is_zero "$(awk -v req="$req" -v rint="$rint" 'BEGIN { print req+rint }')"; then echo -e "${RED}Invalid input; total resistance must be nonzero.${NC}"; return; fi
           local i=$(awk "BEGIN { printf \"%.15g\", $vb / ($req + $rint) }")
           display_physics_res "Total I" "$i" "A" ;;
    esac
    read -p " Solve another in CH1? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_ch1; return; }
}

solve_ch2() { # Magnetism
    local PI_VAL="3.14159265358979323846"
    local u0=$(awk "BEGIN { print 4 * $PI_VAL * 1e-7 }")
    echo -e "${CYAN}--- CH2: MAGNETISM ---${NC}"
    echo -e " [1] Flux (Φm) & Density (B)  [2] Wire Magnetism (Str, Circ, Spir)"
    echo -e " [3] Magnetic Force (F)       [4] Meters (Ammeter, Voltmeter, Ohm)"
    read -p "Select: " sub
    case $sub in
        1) read -p "B (T): " b; read -p "A (m²): " a; read -p "θ (deg): " th
           if ! is_num "$b" || ! is_num "$a" || ! is_num "$th"; then echo -e "${RED}Invalid input.${NC}"; return; fi
           local flux=$(awk "BEGIN { printf \"%.15g\", $b * $a * sin($th * 3.14159265358979323846 / 180) }")
           display_physics_res "Flux" "$flux" "Wb" ;;
        2) echo -e " [a] Straight [b] Circular [c] Spiral"; read -p "Opt: " o
           read -p "I (A): " i
           if ! is_num "$i"; then echo -e "${RED}Invalid input.${NC}"; return; fi
           if [[ "$o" == "a" ]]; then
                read -p "d (m): " d; if ! is_num "$d"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", (2e-7 * $i) / $d }")
           elif [[ "$o" == "b" ]]; then
                read -p "N: " n; read -p "r (m): " r; if ! is_num "$n" || ! is_num "$r"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", ($u0 * $n * $i) / (2 * $r) }")
           else
                read -p "N: " n; read -p "L (m): " l; if ! is_num "$n" || ! is_num "$l"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", ($u0 * $n * $i) / $l }")
           fi
           display_physics_res "B Density" "$res" "T" ;;
        3) read -p "B (T): " b; read -p "I (A): " i; read -p "L (m): " l; read -p "θ (deg): " th
           if ! is_num "$b" || ! is_num "$i" || ! is_num "$l" || ! is_num "$th"; then echo -e "${RED}Invalid input.${NC}"; return; fi
           local f=$(awk "BEGIN { printf \"%.15g\", $b * $i * $l * sin($th * 3.14159265358979323846 / 180) }")
           display_physics_res "Force" "$f" "N" ;;
        4) echo -e " [a] Ammeter (Rs) [b] Voltmeter (Rm) [c] Ohmeter"; read -p "Opt: " o
           if [[ "$o" == "a" ]]; then
                read -p "Ig: " ig; read -p "Rg: " rg; read -p "I: " imax
                if ! is_num "$ig" || ! is_num "$rg" || ! is_num "$imax"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local rs=$(awk "BEGIN { printf \"%.15g\", ($ig * $rg) / ($imax - $ig) }")
                display_physics_res "Shunt Rs" "$rs" "ohm"
           elif [[ "$o" == "b" ]]; then
                read -p "Ig: " ig; read -p "Rg: " rg; read -p "V: " vmax
                if ! is_num "$ig" || ! is_num "$rg" || ! is_num "$vmax"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local rm=$(awk "BEGIN { printf \"%.15g\", ($vmax / $ig) - $rg }")
                display_physics_res "Multiplier Rm" "$rm" "ohm"
           else
                read -p "VB: " vb; read -p "Rtotal: " rt; read -p "I: " i
                if ! is_num "$vb" || ! is_num "$rt" || ! is_num "$i"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local rx=$(awk "BEGIN { printf \"%.15g\", ($vb / $i) - $rt }")
                display_physics_res "Unknown Rx" "$rx" "ohm"
           fi ;;
    esac
    read -p " Solve another in CH2? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_ch2; return; }
}

solve_ch3() { # Induction
    echo -e "${CYAN}--- CH3: INDUCTION ---${NC}"
    echo -e " [1] Faraday (EMF)   [2] Induction (Self/Mutual/Wire)"
    echo -e " [3] Dynamo (AC)     [4] Transformer"
    read -p "Select: " sub
    case $sub in
        1) read -p "N: " n; read -p "ΔΦ (Wb): " dphi; read -p "Δt (s): " dt
           if ! is_num "$n" || ! is_num "$dphi" || ! is_num "$dt" || is_zero "$dt"; then echo -e "${RED}Invalid input; time interval must be nonzero.${NC}"; return; fi
           local res=$(awk "BEGIN { printf \"%.15g\", $n * ($dphi / $dt) }")
           display_physics_res "EMF" "$res" "V" ;;
        2) echo -e " [a] Self [b] Mutual [c] Wire"; read -p "Opt: " o
           if [[ "$o" == "c" ]]; then
                read -p "B (T): " b; read -p "L (m): " l; read -p "v (m/s): " v; read -p "θ (deg): " th
                if ! is_num "$b" || ! is_num "$l" || ! is_num "$v" || ! is_num "$th"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", $b * $l * $v * sin($th * 3.14159265358979 / 180) }")
                display_physics_res "EMF Wire" "$res" "V"
           else
                read -p "Coeff (L/M): " c; read -p "ΔI: " di; read -p "Δt: " dt
                if ! is_num "$c" || ! is_num "$di" || ! is_num "$dt" || is_zero "$dt"; then echo -e "${RED}Invalid input; time interval must be nonzero.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", $c * ($di / $dt) }")
                display_physics_res "EMF Induction" "$res" "V"
           fi ;;
        3) read -p "N: " n; read -p "A (m²): " a; read -p "B (T): " b; read -p "ω (rad/s) or 2πf: " w
           if ! is_num "$n" || ! is_num "$a" || ! is_num "$b" || ! is_num "$w"; then echo -e "${RED}Invalid input.${NC}"; return; fi
           local max=$(awk "BEGIN { printf \"%.15g\", $n * $a * $b * $w }")
           display_physics_res "EMF Max" "$max" "V" ;;
        4) read -p "Vp: " vp; read -p "Np: " np; read -p "Ns: " ns; read -p "Eff (%): " eff
           if ! is_num "$vp" || ! is_num "$np" || ! is_num "$ns" || ! is_num "$eff" || is_zero "$np"; then echo -e "${RED}Invalid input; primary turns must be nonzero.${NC}"; return; fi
           local vs=$(awk "BEGIN { printf \"%.15g\", ($vp * $ns / $np) * ($eff / 100) }")
           display_physics_res "Vs (Secondary)" "$vs" "V" ;;
    esac
    read -p " Solve another in CH3? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_ch3; return; }
}

solve_ch4() { # AC Circuits
    local PI_VAL="3.14159265358979323846"
    echo -e "${CYAN}--- CH4: AC CIRCUITS ---${NC}"
    echo -e " [1] Simple (XL, XC)  [2] Advanced (Z, Resonance)"
    read -p "Select: " sub
    if [[ "$sub" == "1" ]]; then
        read -p "Type (L/C): " t; read -p "f (Hz): " f; read -p "Value (H/F): " v
        if ! is_num "$f" || ! is_num "$v" || is_zero "$f" || is_zero "$v"; then echo -e "${RED}Frequency and component value must be nonzero numbers.${NC}"; return; fi
        if [[ "$t" == "L" ]]; then
            local res=$(awk "BEGIN { printf \"%.15g\", 2 * $PI_VAL * $f * $v }")
            display_physics_res "XL" "$res" "ohm"
        else
            local res=$(awk "BEGIN { printf \"%.15g\", 1 / (2 * $PI_VAL * $f * $v) }")
            display_physics_res "XC" "$res" "ohm"
        fi
    else
        read -p "R: " r; read -p "XL: " xl; read -p "XC: " xc
        if ! is_num "$r" || ! is_num "$xl" || ! is_num "$xc"; then echo -e "${RED}Invalid input.${NC}"; return; fi
        local z=$(awk "BEGIN { printf \"%.15g\", sqrt($r^2 + ($xl - $xc)^2) }")
        display_physics_res "Impedance Z" "$z" "ohm"
        local ph=$(awk "BEGIN { printf \"%.15g\", atan2(($xl - $xc), $r) * 180 / $PI_VAL }")
        display_physics_res "Phase Angle" "$ph" "deg"
    fi
    read -p " Solve another in CH4? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_ch4; return; }
}

solve_modern() { # CH5-8
    local h=6.626e-34 c=3e8 qe=1.602e-19 me=9.1e-31
    echo -e "${CYAN}--- MODERN PHYSICS (CH5-8) ---${NC}"
    echo -e " [5] Photoelectric & Wave  [6] Atomic & X-Ray"
    echo -e " [7] LASER Properties      [8] Electronics & Gates"
    read -p "Select Chapter: " ch
    case $ch in
        5) echo -e " [a] Photoelectric [b] De Broglie"; read -p "Opt: " o
           if [[ "$o" == "a" ]]; then
                read -p "f (Hz): " f; read -p "Ew (J): " ew
                if ! is_num "$f" || ! is_num "$ew"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local ke=$(awk "BEGIN { printf \"%.15g\", ($h * $f) - $ew }")
                display_physics_res "KE max" "$ke" "J"
           else
                read -p "Velocity v: " v; if ! is_num "$v"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local res=$(awk "BEGIN { printf \"%.15g\", $h / ($me * $v) }")
                display_physics_res "λ" "$res" "m"
           fi ;;
        6) read -p "Energy Level n: " n
           if ! is_num "$n"; then echo -e "${RED}Invalid input.${NC}"; return; fi
           local res=$(awk "BEGIN { printf \"%.15g\", -13.6 / ($n^2) }")
           display_physics_res "En (Hydrogen)" "$res" "eV" ;;
        8) echo -e " [a] Transistor (β, α) [b] Logic Gates"; read -p "Opt: " o
           if [[ "$o" == "a" ]]; then
                read -p "Ic: " ic; read -p "Ib: " ib
                if ! is_num "$ic" || ! is_num "$ib"; then echo -e "${RED}Invalid input.${NC}"; return; fi
                local beta=$(awk "BEGIN { print $ic / $ib }")
                local alpha=$(awk "BEGIN { print $beta / (1 + $beta) }")
                display_physics_res "Beta (β)" "$beta" ""; display_physics_res "Alpha (α)" "$alpha" ""
           else
                echo -e " [1] NOT [2] AND [3] OR"; read -p "Gate: " g
                case $g in
                    1) read -p "Input (0/1): " a
                       if [[ "$a" =~ ^[01]$ ]]; then
                           [[ $a -eq 0 ]] && display_physics_res "OUT" "1" "" || display_physics_res "OUT" "0" ""
                       else echo -e "${RED}0/1 only.${NC}"; fi ;;
                    2) read -p "A (0/1): " a; read -p "B (0/1): " b
                       if [[ "$a" =~ ^[01]$ && "$b" =~ ^[01]$ ]]; then
                           [[ $a -eq 1 && $b -eq 1 ]] && display_physics_res "OUT" "1" "" || display_physics_res "OUT" "0" ""
                       else echo -e "${RED}0/1 only.${NC}"; fi ;;
                    3) read -p "A (0/1): " a; read -p "B (0/1): " b
                       if [[ "$a" =~ ^[01]$ && "$b" =~ ^[01]$ ]]; then
                           [[ $a -eq 1 || $b -eq 1 ]] && display_physics_res "OUT" "1" "" || display_physics_res "OUT" "0" ""
                       else echo -e "${RED}0/1 only.${NC}"; fi ;;
                esac
           fi ;;
        *) echo -e "${WHITE}LASER Properties: Coherence, Collimation, Monochromaticity, High Intensity.${NC}" ;;
    esac
    read -p " Solve another in Modern? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_modern; return; }
}

solve_simul() {
    echo -e "${CYAN}--- SIMULTANEOUS EQUATIONS ---${NC}"
    echo -e " [1] 2 Unknowns (x, y)  [2] 3 Unknowns (x, y, z)"
    read -p "Select: " sub
    if [[ "$sub" == "1" ]]; then
        echo -e " Format: a1x + b1y = c1\n         a2x + b2y = c2"
        read -p "a1: " a1; read -p "b1: " b1; read -p "c1: " c1
        read -p "a2: " a2; read -p "b2: " b2; read -p "c2: " c2
        if ! is_num "$a1" || ! is_num "$b1" || ! is_num "$c1" || ! is_num "$a2" || ! is_num "$b2" || ! is_num "$c2"; then echo -e "${RED}Invalid input.${NC}"; return; fi
        local det=$(awk "BEGIN { printf \"%.15g\", ($a1*$b2) - ($a2*$b1) }")
        if (( $(awk "BEGIN { print ($det == 0) }") )); then
            echo -e "${RED}No unique solution (Det = 0)${NC}"
        else
            local dx=$(awk "BEGIN { printf \"%.15g\", ($c1*$b2) - ($c2*$b1) }")
            local dy=$(awk "BEGIN { printf \"%.15g\", ($a1*$c2) - ($a2*$c1) }")
            local x=$(format_result $(awk "BEGIN { print $dx/$det }"))
            local y=$(format_result $(awk "BEGIN { print $dy/$det }"))
            echo -e "${GREEN}Solution: x = $x, y = $y${NC}"
        fi
    else
        echo -e " Format: a1x + b1y + c1z = d1 (etc.)"
        read -p "Row 1 (a1 b1 c1 d1): " a1 b1 c1 d1
        read -p "Row 2 (a2 b2 c2 d2): " a2 b2 c2 d2
        read -p "Row 3 (a3 b3 c3 d3): " a3 b3 c3 d3
        if ! is_num "$a1" || ! is_num "$b1" || ! is_num "$c1" || ! is_num "$d1" || ! is_num "$a2" || ! is_num "$b2" || ! is_num "$c2" || ! is_num "$d2" || ! is_num "$a3" || ! is_num "$b3" || ! is_num "$c3" || ! is_num "$d3"; then echo -e "${RED}Invalid input.${NC}"; return; fi
        local det=$(awk "BEGIN { printf \"%.15g\", $a1*($b2*$c3-$b3*$c2) - $b1*($a2*$c3-$a3*$c2) + $c1*($a2*$b3-$a3*$b2) }")
        if (( $(awk "BEGIN { print ($det == 0) }") )); then
            echo -e "${RED}No unique solution (Det = 0)${NC}"
        else
            local dx=$(awk "BEGIN { printf \"%.15g\", $d1*($b2*$c3-$b3*$c2) - $b1*($d2*$c3-$d3*$c2) + $c1*($d2*$b3-$d3*$b2) }")
            local dy=$(awk "BEGIN { printf \"%.15g\", $a1*($d2*$c3-$d3*$c2) - $d1*($a2*$c3-$a3*$c2) + $c1*($a2*$d3-$a3*$d2) }")
            local dz=$(awk "BEGIN { printf \"%.15g\", $a1*($b2*$d3-$b3*$d2) - $b1*($a2*$d3-$a3*$d2) + $d1*($a2*$b3-$a3*$b2) }")
            local x=$(format_result $(awk "BEGIN { print $dx/$det }"))
            local y=$(format_result $(awk "BEGIN { print $dy/$det }"))
            local z=$(format_result $(awk "BEGIN { print $dz/$det }"))
            echo -e "${GREEN}Solution: x = $x, y = $y, z = $z${NC}"
        fi
    fi
    read -p "Press any key to continue..." -n1 -s
}

gcd() {
    local a=${1%.*} b=${2%.*}
    while [ $b -ne 0 ]; do
        local t=$b
        b=$((a % b))
        a=$t
    done
    echo $a
}

solve_ratios() {
    echo -e "${CYAN}--- PROPORTIONAL SOLVER (a/b = c/d) ---${NC}"
    echo -e " Enter '?' for the unknown variable."
    read -p "Value a: " a; read -p "Value b: " b
    read -p "Value c: " c; read -p "Value d: " d
    
    # Validation: Ensure 3 numbers and 1 '?'
    local q_count=0
    [[ "$a" == "?" ]] && ((q_count++))
    [[ "$b" == "?" ]] && ((q_count++))
    [[ "$c" == "?" ]] && ((q_count++))
    [[ "$d" == "?" ]] && ((q_count++))
    
    if [[ $q_count -ne 1 ]]; then echo -e "${RED}Must have exactly one '?'${NC}"; return; fi
    
    for v in "$a" "$b" "$c" "$d"; do
        if [[ "$v" != "?" ]] && ! is_num "$v"; then echo -e "${RED}Invalid numeric input: $v${NC}"; return; fi
    done

    local res=""
    if [[ "$a" == "?" ]]; then res=$(awk "BEGIN { printf \"%.15g\", ($b * $c) / $d }")
    elif [[ "$b" == "?" ]]; then res=$(awk "BEGIN { printf \"%.15g\", ($a * $d) / $c }")
    elif [[ "$c" == "?" ]]; then res=$(awk "BEGIN { printf \"%.15g\", ($a * $d) / $b }")
    elif [[ "$d" == "?" ]]; then res=$(awk "BEGIN { printf \"%.15g\", ($b * $c) / $a }")
    fi
    
    if [[ -n "$res" ]]; then
        display_physics_res "Unknown" "$res" ""
    else
        echo -e "${RED}Calculation error.${NC}"
    fi
}

simplify_ratios() {
    echo -e "${CYAN}--- RATIO SIMPLIFIER (x : y : z) ---${NC}"
    read -p "Enter x, y, and z (space separated): " -a vals
    local count=${#vals[@]}
    if [[ $count -eq 0 ]]; then echo -e "${RED}No input.${NC}"; return; fi

    for v in "${vals[@]}"; do
        if ! is_num "$v"; then echo -e "${RED}Invalid numeric input: $v${NC}"; return; fi
    done
    
    # Normalize decimals (e.g. 0.5 1 1.5 -> 5 10 15)
    local max_d=0
    for v in "${vals[@]}"; do
        if [[ "$v" =~ \. ]]; then
            local d=${v#*.}
            [[ ${#d} -gt $max_d ]] && max_d=${#d}
        fi
    done
    
    local mult=$(awk "BEGIN { print 10^$max_d }")
    local int_vals=()
    for v in "${vals[@]}"; do
        int_vals+=($(awk "BEGIN { printf \"%.0f\", $v * $mult }"))
    done
    
    # Find GCD of all
    local common=${int_vals[0]}
    for ((i=1; i<count; i++)); do
        common=$(gcd $common ${int_vals[$i]})
    done
    
    # Divide and display
    local res=""
    for ((i=0; i<count; i++)); do
        local simplified=$(( int_vals[$i] / common ))
        res+="$simplified"
        [[ $i -lt $((count-1)) ]] && res+=" : "
    done
    
    echo -e "${GREEN}Simplified Ratio: $res${NC}"
}

# --- Equation Solver Menu ---
show_equation_solver() {
    while true; do
        clear
        echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
        echo -e "${YELLOW}│${WHITE}      VALTY EQUATIONS MENU             ${YELLOW}│${NC}"
        echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
        echo -e "  [1] General Solver (Linear/Quadratic)     "
        echo -e "  [2] Physics Solver                        "
        echo -e "  [3] Chemistry Solver                      "
        echo -e "  [4] Biology Solver                        "
        echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
        echo -e "  [5] Simultaneous (2-3 Unknowns)           "
        echo -e "  [6] Ratios & Proportions                  "
        echo -e "  [7] Complex Numbers                       "
        echo -e "  [8] Base-N Converter                      "
        echo -e "  [9] Matrix Calculator                     "
        echo -e "  [0] Vector Calculator                     "
        echo -e "  [S] Statistics                            "
        echo -e "  [T] Table Generator                       "
        echo -e "  [I] Inequality Solver                     "
        echo -e "  [V] Variable Manager                      "
        echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
        echo -e "  [b] Back to Main Menu                     "
        echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
        read -p "Select option: " type
        [[ "$type" == "b" ]] && { show_header; return; }

        case ${type^^} in
            1) 
                echo -e " [1] Linear (ax+b=c) [2] Quadratic (ax²+bx+c=0) [3] Linear Equation"
                read -p "Type: " pt
                if [[ "$pt" == "1" ]]; then
                    read -p "a: " a; read -p "b: " b; read -p "c: " c
                    if ! is_num "$a" || ! is_num "$b" || ! is_num "$c"; then 
                        echo -e "${RED}Invalid input.${NC}"
                    elif is_zero "$a"; then
                        echo -e "${RED}Error: 'a' cannot be zero.${NC}"
                    else
                        local x=$(awk "BEGIN { printf \"%.15g\", ($c - $b) / $a }")
                        echo -e "${GREEN}Solution: x = $(format_result "$x")${NC}"
                    fi
                elif [[ "$pt" == "2" ]]; then
                    read -p "a: " a; read -p "b: " b; read -p "c: " c
                    if ! is_num "$a" || ! is_num "$b" || ! is_num "$c"; then 
                        echo -e "${RED}Invalid input.${NC}"
                    elif is_zero "$a"; then
                        echo -e "${RED}Error: 'a' cannot be zero for quadratic.${NC}"
                    else
                        local d=$(awk "BEGIN { print ($b^2) - (4*$a*$c) }")
                        if (( $(awk "BEGIN { print ($d < 0) }") )); then 
                            echo -e "${RED}No real roots (discriminant = $d).${NC}"
                        else
                            local x1=$(awk "BEGIN { printf \"%.15g\", (-$b + sqrt($d)) / (2*$a) }")
                            local x2=$(awk "BEGIN { printf \"%.15g\", (-$b - sqrt($d)) / (2*$a) }")
                            echo -e "${GREEN}x₁ = $(format_result "$x1"), x₂ = $(format_result "$x2")${NC}"
                        fi
                    fi
                elif [[ "$pt" == "3" ]]; then
                    solve_equation
                else
                    echo -e "${RED}Invalid solver type.${NC}"
                fi
                ;;
            2) show_physics_solver ;;
            3) chemistry_solver ;;
            4) biology_solver ;;
            5) solve_simul ;;
            6) 
               echo -e " [1] Proportional Solver (a/b = c/d) [2] Ratio Simplifier"
               read -p "Select: " rt
               if [[ "$rt" == "1" ]]; then solve_ratios; else simplify_ratios; fi ;;
            7) solve_complex ;;
            8) solve_base_n ;;
            9) solve_matrix ;;
            0) solve_vector ;;
            S) solve_statistics ;;
            T) solve_table ;;
            I) solve_inequality ;;
            V) manage_variables ;;
            *) echo -e "${RED}Invalid option.${NC}" ;;
        esac
        read -p "Press Enter to continue..." -n1 -s
        echo ""
    done
}

# --- Physics Solver Menu ---
show_physics_solver() {
    while true; do
        clear
        echo -e "${CYAN}┌──────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}│${WHITE}         PHYSICS SOLVER                 ${CYAN}│${NC}"
        echo -e "${CYAN}├──────────────────────────────────────────┤${NC}"
        echo -e "  [1] CH1: DC Circuits (Ohm/Req)            "
        echo -e "  [2] CH2: Magnetism & Force                "
        echo -e "  [3] CH3: Induction & Dynamo               "
        echo -e "  [4] CH4: AC Circuits (Z/Resonance)        "
        echo -e "  [5] CH5-8: Modern & Electronics           "
        echo -e "${CYAN}├──────────────────────────────────────────┤${NC}"
        echo -e "  [b] Back to Equations Menu                "
        echo -e "${CYAN}└──────────────────────────────────────────┘${NC}"
        read -p "Select option: " ptype
        [[ "$ptype" == "b" ]] && { return; }

        case ${ptype^^} in
            1) solve_ch1 ;;
            2) solve_ch2 ;;
            3) solve_ch3 ;;
            4) solve_ch4 ;;
            5) solve_modern ;;
            *) echo -e "${RED}Invalid option.${NC}" ;;
        esac
        read -p "Press Enter to continue..." -n1 -s
        echo ""
    done
}

# --- History Menu ---
show_history() {
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│            CALCULATION HISTORY           │${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    if [[ ! -f "$HISTORY_FILE" ]] || [[ ! -s "$HISTORY_FILE" ]]; then
        echo -e "${GRAY}  (No history yet)                         ${NC}"
    else
        tail -n 10 "$HISTORY_FILE" | while read -r line; do
            echo -e "  ${CYAN}•${NC} ${WHITE}$line${NC}"
        done
    fi
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "${WHITE}  [b] Back      [x] Clear History          ${NC}"
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Select option: " opt
    case $opt in
        x) rm -f "$HISTORY_FILE"; show_history ;;
        *) show_header ;;
    esac
}

# --- Enhanced Manual System ---
show_manual() {
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│${WHITE}           VALTY OS: SYSTEM MANUAL       ${YELLOW}│${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "${WHITE}  SELECT CATEGORY:                         ${NC}"
    echo -e "  [1] Basic Math & Constants              "
    echo -e "  [2] Unit Conversion System              "
    echo -e "  [3] Thanaweya Amma Physics (CH1-8)      "
    echo -e "  [4] Advanced Math Solvers               "
    echo -e "  [5] Settings, Shortcuts & History       "
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "${WHITE}  [b] ⬅️  Back to Main OS                   ${NC}"
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Select Category: " mcat
    [[ "$mcat" == "b" ]] && { show_header; return; }

    clear
    case $mcat in
        1)
            echo -e "${CYAN}╔══════════════════════════════════════════╗${NC}"
            echo -e "${CYAN}║${WHITE}      BASIC MATH & SCIENTIFIC CONSTANTS   ${CYAN}║${NC}"
            echo -e "${CYAN}╠══════════════════════════════════════════╣${NC}"
            echo -e " ${WHITE}OPERATORS:${NC} +, -, *, /, ^ (power), v (root)"
            echo -e " ${WHITE}FUNCTIONS:${NC} sin, cos, tan, ln, log, exp"
            echo -e " ${GRAY}Example: 'sin30 + sqrt(16)' -> 4.5${NC}"
            echo -e " ${GRAY}Implicit: 2pi, 2(3+4), 2sin30; powers: 1e-3${NC}"
            echo -e " ${GRAY}Supports nested functions and odd roots of negatives.${NC}"
            echo -e "${CYAN}╟──────────────────────────────────────────╢${NC}"
            echo -e " ${WHITE}CONSTANTS (Curriculum Accurate):${NC}"
            echo -e "  ${MAGENTA}pi${NC} : 3.1415...     ${MAGENTA}e${NC} : 2.7182..."
            echo -e "  ${MAGENTA}c${NC}  : 3e8 (m/s)     ${MAGENTA}h${NC} : 6.626e-34 (J.s)"
            echo -e "  ${MAGENTA}qe${NC} : 1.6e-19 (C)    ${MAGENTA}Na${NC}: 6.022e23"
            echo -e "  ${MAGENTA}G${NC}  : 6.674e-11     ${MAGENTA}kb${NC}: 1.38e-23"
            echo -e "${CYAN}╚══════════════════════════════════════════╝${NC}"
            ;;
        2)
            echo -e "${BLUE}╔══════════════════════════════════════════╗${NC}"
            echo -e "${BLUE}║${WHITE}          UNIT CONVERSION SYSTEM          ${BLUE}║${NC}"
            echo -e "${BLUE}╠══════════════════════════════════════════╣${NC}"
            echo -e " ${WHITE}FLOW:${NC} Category > System > From > To"
            echo -e " ${WHITE}CATEGORIES:${NC} Electricity, Mechanics, Science,"
            echo -e "             Standard, Others."
            echo -e "${BLUE}╟──────────────────────────────────────────╢${NC}"
            echo -e " ${WHITE}SYSTEMS:${NC}"
            echo -e "  ${CYAN}Metric (SI)${NC}  : m, kg, Pa, J, W, etc."
            echo -e "  ${YELLOW}Imperial${NC}     : ft, lb, psi, BTU, hp, etc."
            echo -e " ${GRAY}Tip: Use [s] in main OS to toggle system${NC}"
            echo -e " ${GRAY}highlighting for faster selection.${NC}"
            echo -e "${BLUE}╚══════════════════════════════════════════╝${NC}"
            ;;
        3)
            echo -e "${MAGENTA}╔══════════════════════════════════════════╗${NC}"
            echo -e "${MAGENTA}║${WHITE}     THANAWEYA AMMA PHYSICS (CH1-8)      ${MAGENTA}║${NC}"
            echo -e "${MAGENTA}╠══════════════════════════════════════════╣${NC}"
            echo -e " ${WHITE}CH1-2:${NC} DC Circuits (Req=ΣR), Ohm's Law,"
            echo -e "        Magnetism (B=μI/2πd), Force (F=BIL)."
            echo -e " ${WHITE}CH3-4:${NC} Induction (Faraday), Dynamo (NBAω),"
            echo -e "        AC Circuits (Z=√R²+(XL-XC)²)."
            echo -e " ${WHITE}CH5-8:${NC} Modern Physics (E=hf), Hydrogen"
            echo -e "        levels, Transistors, Logic Gates."
            echo -e "${MAGENTA}╟──────────────────────────────────────────╢${NC}"
            echo -e " ${WHITE}SHORTCUTS:${NC} Type ${WHITE}e1${NC} to ${WHITE}e5${NC} from main prompt"
            echo -e " to jump directly to any chapter solver."
            echo -e "${MAGENTA}╚══════════════════════════════════════════╝${NC}"
            ;;
        4)
            echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
            echo -e "${GREEN}║${WHITE}         ADVANCED MATH SOLVERS            ${GREEN}║${NC}"
            echo -e "${GREEN}╠══════════════════════════════════════════╣${NC}"
            echo -e " ${WHITE}[P] Polynomial:${NC}"
            echo -e "  - Linear: ax + b = c"
            echo -e "  - Quadratic: ax² + bx + c = 0"
            echo -e " ${WHITE}[S] Simultaneous:${NC}"
            echo -e "  - 2 Unknowns (x, y) & 3 Unknowns (x, y, z)"
            echo -e "  - Uses Cramer's Determinant method."
            echo -e " ${WHITE}[R] Ratios:${NC}"
            echo -e "  - Proportions: Solve a/b = c/d (use '?')"
            echo -e "  - Simplifier: Reduce x : y : z to lowest form."
            echo -e "    ${GRAY}Example: '0.5:1:1.5' -> '1:2:3'${NC}"
            echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
            ;;
        5)
            echo -e "${GRAY}╔══════════════════════════════════════════╗${NC}"
            echo -e "${GRAY}║${WHITE}        SETTINGS, SHORTCUTS & HISTORY     ${GRAY}║${NC}"
            echo -e "${GRAY}╠══════════════════════════════════════════╣${NC}"
            echo -e " ${WHITE}[s] Settings:${NC} Toggle format, precision,"
            echo -e "               angle mode, and systems."
            echo -e "               Fix/Sci/Norm, decimal mark, grouping,"
            echo -e "               and boxed/compact result display."
            echo -e " ${WHITE}[y] History:${NC}  Last 10 results are logged."
            echo -e " ${WHITE}[l] Refresh:${NC}  Clear screen/Restores header."
            echo -e " ${WHITE}[q] Shutdown:${NC} Safely exit the OS."
            echo -e "${GRAY}╟──────────────────────────────────────────╢${NC}"
            echo -e " ${WHITE}SECRET CODES:${NC}"
            echo -e "  - ${RED}itachi${NC}   : Activate Sharingan mode."
            echo -e "  - ${WHITE}assassin${NC} : Creed activation code."
            echo -e "  - ${RED}templar${NC}  : Abstergo system override."
            echo -e "${GRAY}╚══════════════════════════════════════════╝${NC}"
            ;;
        *) echo -e "${RED}Invalid category.${NC}"; sleep 1; show_manual; return ;;
    esac
    echo -e ""
    read -p "Press any key to return to Manual Menu... " -n1 -s
    echo ""
    show_manual
}

# --- Chemistry Data & Helpers ---

# Atomic Masses (Approximate average atomic masses)
declare -A ATOMIC_MASSES=(
    ["H"]=1.008 ["He"]=4.0026 ["Li"]=6.94 ["Be"]=9.0122 ["B"]=10.81 ["C"]=12.011 ["N"]=14.007 ["O"]=15.999 ["F"]=18.998 ["Ne"]=20.180
    ["Na"]=22.990 ["Mg"]=24.305 ["Al"]=26.982 ["Si"]=28.085 ["P"]=30.974 ["S"]=32.06 ["Cl"]=35.45 ["Ar"]=39.948
    ["K"]=39.098 ["Ca"]=40.078 ["Sc"]=44.956 ["Ti"]=47.867 ["V"]=50.942 ["Cr"]=51.996 ["Mn"]=54.938 ["Fe"]=55.845 ["Co"]=58.933 ["Ni"]=58.693 ["Cu"]=63.546 ["Zn"]=65.38 ["Ga"]=69.723 ["Ge"]=72.630 ["As"]=74.922 ["Se"]=78.971 ["Br"]=79.904 ["Kr"]=83.798
    ["Rb"]=85.468 ["Sr"]=87.62 ["Y"]=88.906 ["Zr"]=91.224 ["Nb"]=92.906 ["Mo"]=95.95 ["Tc"]=98 ["Ru"]=101.07 ["Rh"]=102.91 ["Pd"]=106.42 ["Ag"]=107.87 ["Cd"]=112.41 ["In"]=114.82 ["Sn"]=118.71 ["Sb"]=121.76 ["Te"]=127.60 ["I"]=126.90 ["Xe"]=131.29
    ["Cs"]=132.91 ["Ba"]=137.33 ["La"]=138.91 ["Ce"]=140.12 ["Pr"]=140.91 ["Nd"]=144.24 ["Pm"]=145 ["Sm"]=150.36 ["Eu"]=151.96 ["Gd"]=157.25 ["Tb"]=158.93 ["Dy"]=162.50 ["Ho"]=164.93 ["Er"]=167.26 ["Tm"]=168.93 ["Yb"]=173.05 ["Lu"]=174.97
    ["Hf"]=178.49 ["Ta"]=180.95 ["W"]=183.84 ["Re"]=186.21 ["Os"]=190.23 ["Ir"]=192.22 ["Pt"]=195.08 ["Au"]=196.97 ["Hg"]=200.59 ["Tl"]=204.38 ["Pb"]=207.2 ["Bi"]=208.98 ["Po"]=209 ["At"]=210 ["Rn"]=222
    ["Fr"]=223 ["Ra"]=226 ["Ac"]=227 ["Th"]=232.04 ["Pa"]=231.04 ["U"]=238.03 ["Np"]=237 ["Pu"]=244 ["Am"]=243 ["Cm"]=247 ["Bk"]=247 ["Cf"]=251 ["Es"]=252 ["Fm"]=257 ["Md"]=258 ["No"]=259 ["Lr"]=262
    ["Rf"]=267 ["Db"]=268 ["Sg"]=271 ["Bh"]=272 ["Hs"]=270 ["Mt"]=276 ["Ds"]=281 ["Rg"]=280 ["Cn"]=285 ["Nh"]=284 ["Fl"]=289 ["Mc"]=288 ["Lv"]=293 ["Ts"]=294 ["Og"]=294
)

# Function to parse chemical formula and calculate molar mass (with parentheses support)
calculate_molar_mass_legacy() {
    local formula="$1"
    local total_mass=0
    
    # Remove all spaces
    formula=$(echo "$formula" | tr -d ' ')
    
    # Validate formula contains at least one uppercase letter
    if [[ ! "$formula" =~ [A-Z] ]]; then
        echo "Error: Invalid formula. Must contain element symbols." >&2
        return 1
    fi
    
    # Expand parentheses recursively (handles nested parentheses)
    local expanded="$formula"
    local max_iterations=10
    local iteration=0
    
    while [[ "$expanded" =~ \(([^()]+)\)([0-9]+) ]] && [[ $iteration -lt $max_iterations ]]; do
        local inner="${BASH_REMATCH[1]}"
        local multiplier="${BASH_REMATCH[2]}"
        
        # Expand each element in the parentheses
        local new_inner=""
        local temp="$inner"
        
        # Parse elements inside parentheses and multiply counts
        while [[ "$temp" =~ ([A-Z][a-z]?)([0-9]*) ]]; do
            local elem="${BASH_REMATCH[1]}"
            local count="${BASH_REMATCH[2]:-1}"
            local new_count=$((count * multiplier))
            new_inner+="${elem}${new_count}"
            # Remove matched portion from temp
            temp="${temp#"${BASH_REMATCH[0]}"}"
        done
        
        # Replace the parenthetical group with expanded version
        expanded="${expanded/\(${inner}\)${multiplier}/${new_inner}}"
        ((iteration++))
    done
    
    # Now parse the expanded formula
    local current_element=""
    local current_count=""
    local len=${#expanded}
    local i=0
    
    while [ $i -lt $len ]; do
        local char="${expanded:$i:1}"
        
        if [[ "$char" =~ [A-Z] ]]; then
            # Process previous element if exists
            if [ -n "$current_element" ]; then
                local count=${current_count:-1}
                local mass=${ATOMIC_MASSES[$current_element]}
                if [ -z "$mass" ]; then
                    echo "Error: Unknown element '$current_element'" >&2
                    return 1
                fi
                total_mass=$(awk "BEGIN {printf \"%.10f\", $total_mass + ($mass * $count)}")
                current_element=""
                current_count=""
            fi
            current_element="$char"
        elif [[ "$char" =~ [a-z] ]]; then
            current_element+="$char"
        elif [[ "$char" =~ [0-9] ]]; then
            current_count+="$char"
        fi
        ((i++))
    done
    
    # Process last element
    if [ -n "$current_element" ]; then
        local count=${current_count:-1}
        local mass=${ATOMIC_MASSES[$current_element]}
        if [ -z "$mass" ]; then
            echo "Error: Unknown element '$current_element'" >&2
            return 1
        fi
        total_mass=$(awk "BEGIN {printf \"%.10f\", $total_mass + ($mass * $count)}")
    fi
    
    printf "%.4f" "$total_mass"
}

read_chemical_multiplier() {
    local digits=""
    local character
    while ((CHEM_FORMULA_INDEX < CHEM_FORMULA_LENGTH)); do
        character=${CHEM_FORMULA:CHEM_FORMULA_INDEX:1}
        [[ "$character" =~ [0-9] ]] || break
        digits+=$character
        CHEM_FORMULA_INDEX=$((CHEM_FORMULA_INDEX + 1))
    done
    if [[ -z "$digits" ]]; then
        CHEM_MULTIPLIER=1
    elif [[ "$digits" =~ ^0+$ ]]; then
        printf 'Error: Formula counts must be greater than zero.\n' >&2
        return 1
    else
        CHEM_MULTIPLIER=$digits
    fi
}

parse_chemical_group() {
    local nested=${1:-0}
    local subtotal=0
    local has_terms=0
    local character symbol mass multiplier group_mass
    while ((CHEM_FORMULA_INDEX < CHEM_FORMULA_LENGTH)); do
        character=${CHEM_FORMULA:CHEM_FORMULA_INDEX:1}
        case "$character" in
            ')')
                if (( ! has_terms )); then
                    printf 'Error: Empty groups are not valid in a formula.\n' >&2
                    return 1
                fi
                CHEM_FORMULA_INDEX=$((CHEM_FORMULA_INDEX + 1))
                CHEM_GROUP_MASS=$subtotal
                return 0
                ;;
            '(')
                CHEM_FORMULA_INDEX=$((CHEM_FORMULA_INDEX + 1))
                parse_chemical_group 1 || return 1
                group_mass=$CHEM_GROUP_MASS
                read_chemical_multiplier || return 1
                multiplier=$CHEM_MULTIPLIER
                subtotal=$(awk -v total="$subtotal" -v mass="$group_mass" -v count="$multiplier" 'BEGIN { printf "%.15g", total + mass * count }')
                has_terms=1
                ;;
            [A-Z])
                symbol=$character
                CHEM_FORMULA_INDEX=$((CHEM_FORMULA_INDEX + 1))
                if ((CHEM_FORMULA_INDEX < CHEM_FORMULA_LENGTH)); then
                    character=${CHEM_FORMULA:CHEM_FORMULA_INDEX:1}
                    if [[ "$character" =~ [a-z] ]]; then
                        symbol+=$character
                        CHEM_FORMULA_INDEX=$((CHEM_FORMULA_INDEX + 1))
                    fi
                fi
                mass=${ATOMIC_MASSES[$symbol]-}
                if [[ -z "$mass" ]]; then
                    printf "Error: Unknown element '%s'.\n" "$symbol" >&2
                    return 1
                fi
                read_chemical_multiplier || return 1
                multiplier=$CHEM_MULTIPLIER
                subtotal=$(awk -v total="$subtotal" -v mass="$mass" -v count="$multiplier" 'BEGIN { printf "%.15g", total + mass * count }')
                has_terms=1
                ;;
            *)
                printf "Error: Invalid character '%s' in formula.\n" "$character" >&2
                return 1
                ;;
        esac
    done
    if ((nested)); then
        printf 'Error: Unmatched opening parenthesis in formula.\n' >&2
        return 1
    fi
    CHEM_GROUP_MASS=$subtotal
    return 0
}

calculate_molar_mass() {
    local formula=${1//[[:space:]]/}
    if [[ -z "$formula" ]]; then
        printf 'Error: Formula cannot be empty.\n' >&2
        return 1
    fi

    CHEM_FORMULA=$formula
    CHEM_FORMULA_INDEX=0
    CHEM_FORMULA_LENGTH=${#formula}
    CHEM_GROUP_MASS=0
    parse_chemical_group || return 1
    if ((CHEM_FORMULA_INDEX != CHEM_FORMULA_LENGTH)); then
        printf 'Error: Unmatched closing parenthesis in formula.\n' >&2
        return 1
    fi
    printf '%.4f\n' "$CHEM_GROUP_MASS"
}

chemistry_solver() {
    while true; do
        clear
        echo -e "${GREEN}=========================================="
        echo "       CHEMISTRY SOLVER SUITE"
        echo -e "==========================================${NC}"
        echo "[1] Molar Mass Calculator"
        echo "[2] Stoichiometry (Mole/Mass)"
        echo "[3] Ideal Gas Law (PV=nRT)"
        echo "[4] pH / pOH Calculator"
        echo "[5] Dilution Calculator (C1V1=C2V2)"
        echo "[6] Half-Life / Decay"
        echo "[7] Periodic Table Viewer"
        echo "[0] Back to Equations Menu"
        echo "------------------------------------------"
        read -p "Select Option: " chem_choice

        case $chem_choice in
            1)
                clear
                echo "--- Molar Mass Calculator ---"
                echo "Enter chemical formula (e.g., H2O, CO2, Ca(NO3)2):"
                read -p "Formula: " formula
                formula=$(echo "$formula" | sed 's/ //g')
                
                # Validate formula contains at least one uppercase letter
                if [[ ! "$formula" =~ [A-Z] ]]; then
                    echo "Error: Invalid formula. Must contain element symbols."
                    read -p "Press Enter to continue..."
                    continue
                fi
                
                mass=$(calculate_molar_mass "$formula")
                if [ $? -eq 0 ]; then
                    echo "Molar Mass of $formula is: $mass g/mol"
                else
                    echo "Calculation failed. Check formula syntax."
                fi
                read -p "Press Enter to continue..."
                ;;
            2)
                clear
                echo "--- Stoichiometry ---"
                read -p "Enter Mass of A (g): " mass_a
                read -p "Enter Molar Mass of A (g/mol): " mm_a
                read -p "Coefficient of A: " coef_a
                read -p "Coefficient of B: " coef_b
                read -p "Molar Mass of B (0 for moles only): " mm_b
                
                # Input validation
                if ! is_num "$mass_a" || ! is_num "$mm_a" || ! is_num "$coef_a" || ! is_num "$coef_b"; then
                    echo "Error: Invalid numeric input."
                    read -p "Press Enter..."
                    continue
                fi
                
                if [[ "$mm_a" == "0" ]] || [[ "$coef_a" == "0" ]]; then
                    echo "Error: Zero values not allowed for molar mass or coefficient A."
                    read -p "Press Enter..."
                    continue
                fi
                
                moles_a=$(awk "BEGIN {printf \"%.10f\", $mass_a / $mm_a}")
                moles_b=$(awk "BEGIN {printf \"%.10f\", $moles_a * ($coef_b / $coef_a)}")
                if [[ "$mm_b" != "0" ]] && is_num "$mm_b"; then
                    mass_b=$(awk "BEGIN {printf \"%.10f\", $moles_b * $mm_b}")
                    printf "Result: %.4f moles, %.4f g of B\n" "$moles_b" "$mass_b"
                else
                    printf "Result: %.4f moles of B\n" "$moles_b"
                fi
                read -p "Press Enter to continue..."
                ;;
            3)
                clear
                echo "--- Ideal Gas Law (PV = nRT) ---"
                echo "1) Pressure  2) Volume  3) Moles  4) Temperature"
                read -p "Choice: " gas_choice
                read -p "R (default 0.0821 L·atm/(mol·K)): " R_val
                R_val=${R_val:-0.0821}
                if ! is_positive "$R_val"; then
                    echo "Error: Gas constant must be positive."
                    read -p "Press Enter to continue..."
                    continue
                fi
                
                case $gas_choice in
                    1) 
                        read -p "n (mol): " n
                        read -p "T (K): " T
                        read -p "V (L): " V
                        if ! is_positive "$n" || ! is_positive "$T" || ! is_positive "$V"; then
                            echo "Error: Amount, temperature, and volume must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", ($n*$R_val*$T)/$V}")
                            echo "P = $res atm"
                        fi
                        ;;
                    2) 
                        read -p "n (mol): " n
                        read -p "T (K): " T
                        read -p "P (atm): " P
                        if ! is_positive "$n" || ! is_positive "$T" || ! is_positive "$P"; then
                            echo "Error: Amount, temperature, and pressure must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", ($n*$R_val*$T)/$P}")
                            echo "V = $res L"
                        fi
                        ;;
                    3) 
                        read -p "P (atm): " P
                        read -p "V (L): " V
                        read -p "T (K): " T
                        if ! is_positive "$P" || ! is_positive "$V" || ! is_positive "$T"; then
                            echo "Error: Pressure, volume, and temperature must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", ($P*$V)/($R_val*$T)}")
                            echo "n = $res mol"
                        fi
                        ;;
                    4) 
                        read -p "P (atm): " P
                        read -p "V (L): " V
                        read -p "n (mol): " n
                        if ! is_positive "$P" || ! is_positive "$V" || ! is_positive "$n"; then
                            echo "Error: Pressure, volume, and amount must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", ($P*$V)/($n*$R_val)}")
                            echo "T = $res K"
                        fi
                        ;;
                    *) echo "Invalid choice." ;;
                esac
                read -p "Press Enter to continue..."
                ;;
            4)
                clear
                echo "--- pH / pOH Calculator ---"
                echo "1) pH from [H+]  2) [H+] from pH  3) pOH from [OH-]  4) pH from pOH"
                read -p "Choice: " ph_choice
                case $ph_choice in
                    1) 
                        read -p "[H+] (M): " c
                        if ! is_num "$c" || (( $(awk "BEGIN {print ($c <= 0)}") )); then
                            echo "Error: Concentration must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.4f\", -log($c)/log(10)}")
                            echo "pH = $res"
                        fi
                        ;;
                    2) 
                        read -p "pH: " p
                        if ! is_num "$p"; then
                            echo "Error: Invalid pH value."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", 10^(-$p)}")
                            echo "[H+] = $res M"
                        fi
                        ;;
                    3) 
                        read -p "[OH-] (M): " c
                        if ! is_num "$c" || (( $(awk "BEGIN {print ($c <= 0)}") )); then
                            echo "Error: Concentration must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.4f\", -log($c)/log(10)}")
                            echo "pOH = $res"
                        fi
                        ;;
                    4) 
                        read -p "pOH: " p
                        if ! is_num "$p"; then
                            echo "Error: Invalid pOH value."
                        else
                            res=$(awk "BEGIN {printf \"%.4f\", 14-$p}")
                            echo "pH = $res"
                        fi
                        ;;
                    *) echo "Invalid choice." ;;
                esac
                read -p "Press Enter to continue..."
                ;;
            5)
                clear
                echo "--- Dilution (C1V1=C2V2) ---"
                echo "Leave unknown blank. Enter values for known quantities."
                read -p "C1 (initial concentration): " c1
                read -p "V1 (initial volume): " v1
                read -p "C2 (final concentration): " c2
                read -p "V2 (final volume): " v2
                
                if [ -z "$c1" ]; then
                    if ! is_num "$v1" || ! is_num "$c2" || ! is_num "$v2" || is_zero "$v1"; then echo "Error: Enter numeric values and ensure V1 is nonzero."; else
                        res=$(awk "BEGIN {printf \"%.6f\", ($c2*$v2)/$v1}")
                        echo "C1 = $res"
                    fi
                elif [ -z "$v1" ]; then
                    if ! is_num "$c1" || ! is_num "$c2" || ! is_num "$v2" || is_zero "$c1"; then echo "Error: Enter numeric values and ensure C1 is nonzero."; else
                        res=$(awk "BEGIN {printf \"%.6f\", ($c2*$v2)/$c1}")
                        echo "V1 = $res"
                    fi
                elif [ -z "$c2" ]; then
                    if ! is_num "$c1" || ! is_num "$v1" || ! is_num "$v2" || is_zero "$v2"; then echo "Error: Enter numeric values and ensure V2 is nonzero."; else
                        res=$(awk "BEGIN {printf \"%.6f\", ($c1*$v1)/$v2}")
                        echo "C2 = $res"
                    fi
                elif [ -z "$v2" ]; then
                    if ! is_num "$c1" || ! is_num "$v1" || ! is_num "$c2" || is_zero "$c2"; then echo "Error: Enter numeric values and ensure C2 is nonzero."; else
                        res=$(awk "BEGIN {printf \"%.6f\", ($c1*$v1)/$c2}")
                        echo "V2 = $res"
                    fi
                else
                    echo "All values provided. Checking equation balance:"
                    left=$(awk "BEGIN {printf \"%.6f\", $c1*$v1}")
                    right=$(awk "BEGIN {printf \"%.6f\", $c2*$v2}")
                    echo "C1V1 = $left, C2V2 = $right"
                fi
                read -p "Press Enter to continue..."
                ;;
            6)
                clear
                echo "--- Half-Life / Radioactive Decay ---"
                echo "1) N(t) - Remaining amount  2) N0 - Initial amount"
                echo "3) Time elapsed  4) Half-life"
                read -p "Choice: " hl_choice
                case $hl_choice in
                    1) 
                        read -p "N0 (initial): " n0
                        read -p "t_half: " th
                        read -p "t (time elapsed): " t
                        if ! is_positive "$n0" || ! is_positive "$th" || ! is_num "$t"; then
                            echo "Error: Initial amount and half-life must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", $n0*(0.5^($t/$th))}")
                            echo "N(t) = $res"
                        fi
                        ;;
                    2) 
                        read -p "Nt (remaining): " nt
                        read -p "t_half: " th
                        read -p "t (time elapsed): " t
                        if ! is_positive "$nt" || ! is_positive "$th" || ! is_num "$t"; then
                            echo "Error: Remaining amount and half-life must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", $nt/(0.5^($t/$th))}")
                            echo "N0 = $res"
                        fi
                        ;;
                    3) 
                        read -p "N0 (initial): " n0
                        read -p "Nt (remaining): " nt
                        read -p "t_half: " th
                        if ! is_positive "$n0" || ! is_positive "$nt" || ! is_positive "$th"; then
                            echo "Error: Amounts and half-life must be positive."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", $th*log($nt/$n0)/log(0.5)}")
                            echo "t = $res"
                        fi
                        ;;
                    4) 
                        read -p "N0 (initial): " n0
                        read -p "Nt (remaining): " nt
                        read -p "t (time elapsed): " t
                        if ! is_positive "$n0" || ! is_positive "$nt" || ! is_num "$t" || is_zero "$t"; then
                            echo "Error: Amounts must be positive and time must be nonzero."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", $t*log(0.5)/log($nt/$n0)}")
                            echo "t_half = $res"
                        fi
                        ;;
                    *) echo "Invalid choice." ;;
                esac
                read -p "Press Enter to continue..."
                ;;
            7) periodic_table_viewer ;;
            0) return ;;
            *) echo "Invalid option."; sleep 1 ;;
        esac
    done
}

biology_solver() {
    while true; do
        clear
        echo -e "${BLUE}=========================================="
        echo "         BIOLOGY SOLVER SUITE"
        echo -e "==========================================${NC}"
        echo "[1] Population Growth"
        echo "[2] Microscopy Mag/FOV"
        echo "[3] BMI Calculator"
        echo "[4] DNA Tools (Complement/RNA)"
        echo "[5] Q10 Coefficient"
        echo "[0] Back to Equations Menu"
        echo "------------------------------------------"
        read -p "Select Option: " bio_choice
        
        case $bio_choice in
            1)
                clear
                echo "--- Population Growth (Nt=N0*e^(rt)) ---"
                echo "Solve for: [1] Nt (Final)  [2] N0 (Initial)  [3] r (Rate)  [4] t (Time)"
                read -p "Choice: " pg_choice
                case $pg_choice in
                    1)
                        read -p "N0 (initial population): " n0
                        read -p "r (growth rate): " r
                        read -p "t (time): " t
                        if ! is_positive "$n0" || ! is_num "$r" || ! is_num "$t"; then
                            echo "Error: Initial population must be positive and rate/time must be numeric."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", $n0*exp($r*$t)}")
                            printf "Final Population: %.2f\n" "$res"
                        fi
                        ;;
                    2)
                        read -p "Nt (final population): " nt
                        read -p "r (growth rate): " r
                        read -p "t (time): " t
                        if ! is_positive "$nt" || ! is_num "$r" || ! is_num "$t"; then
                            echo "Error: Final population must be positive and rate/time must be numeric."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", $nt/exp($r*$t)}")
                            printf "Initial Population: %.2f\n" "$res"
                        fi
                        ;;
                    3)
                        read -p "N0 (initial): " n0
                        read -p "Nt (final): " nt
                        read -p "t (time): " t
                        if ! is_positive "$n0" || ! is_positive "$nt" || ! is_num "$t" || is_zero "$t"; then
                            echo "Error: Populations must be positive and time must be nonzero."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", log($nt/$n0)/$t}")
                            printf "Growth Rate (r): %.6f\n" "$res"
                        fi
                        ;;
                    4)
                        read -p "N0 (initial): " n0
                        read -p "Nt (final): " nt
                        read -p "r (growth rate): " r
                        if ! is_positive "$n0" || ! is_positive "$nt" || ! is_num "$r" || is_zero "$r"; then
                            echo "Error: Populations must be positive and growth rate must be nonzero."
                        else
                            res=$(awk "BEGIN {printf \"%.6f\", log($nt/$n0)/$r}")
                            printf "Time (t): %.2f\n" "$res"
                        fi
                        ;;
                    *) echo "Invalid choice." ;;
                esac
                read -p "Press Enter to continue..."
                ;;
            2)
                clear
                echo "--- Microscopy ---"
                echo "1) Magnification  2) Field of View (FOV)"
                read -p "Choice: " mc
                if [[ "$mc" == "1" ]]; then
                    read -p "Ocular magnification: " oc
                    read -p "Objective magnification: " obj
                    if ! is_positive "$oc" || ! is_positive "$obj"; then
                        echo "Error: Magnifications must be positive numbers."
                    else
                        res=$(awk -v ocular="$oc" -v objective="$obj" 'BEGIN { printf "%.6g", ocular * objective }')
                        echo "Total Magnification: ${res}x"
                    fi
                elif [[ "$mc" == "2" ]]; then
                    read -p "Known FOV (um): " fl
                    read -p "Known Magnification: " ml
                    read -p "New Magnification: " mn
                    if ! is_positive "$fl" || ! is_positive "$ml" || ! is_positive "$mn"; then
                        echo "Error: Field of view and magnifications must be positive."
                    else
                        res=$(awk "BEGIN {printf \"%.4f\", $fl*($ml/$mn)}")
                        echo "New FOV: $res um"
                    fi
                else
                    echo "Invalid microscopy choice."
                fi
                read -p "Press Enter to continue..."
                ;;
            3)
                clear
                echo "--- BMI Calculator ---"
                echo "1) Metric (kg/m)  2) Imperial (lbs/in)"
                read -p "System: " sys
                if [ "$sys" == "1" ]; then
                    read -p "Weight (kg): " w
                    read -p "Height (m): " h
                    if ! is_positive "$w" || ! is_positive "$h"; then
                        echo "Error: Weight and height must be positive."
                    else
                        res=$(awk "BEGIN {printf \"%.4f\", $w/($h*$h)}")
                        bmi_category "$res"
                    fi
                elif [ "$sys" == "2" ]; then
                    read -p "Weight (lbs): " w
                    read -p "Height (inches): " h
                    if ! is_positive "$w" || ! is_positive "$h"; then
                        echo "Error: Weight and height must be positive."
                    else
                        res=$(awk "BEGIN {printf \"%.4f\", 703*$w/($h*$h)}")
                        bmi_category "$res"
                    fi
                else
                    echo "Invalid system choice."
                fi
                read -p "Press Enter to continue..."
                ;;
            4)
                clear
                echo "--- DNA/RNA Tools ---"
                echo "1) DNA Complement  2) RNA Transcription (DNA->mRNA)"
                read -p "Choice: " dna_choice
                if [ "$dna_choice" == "1" ]; then
                    read -p "DNA Sequence: " seq
                    seq=$(echo "$seq" | tr 'a-z' 'A-Z' | tr -d ' ')
                    comp=""
                    if [[ ! "$seq" =~ ^[ACGT]+$ ]]; then
                        echo "Error: DNA sequence must contain only A, C, G, and T."
                    else
                        for ((i=0;i<${#seq};i++)); do
                            b="${seq:$i:1}"
                            case $b in
                                A)comp+="T";; T)comp+="A";; C)comp+="G";; G)comp+="C";;
                            esac
                        done
                        echo "Original:   $seq"
                        echo "Complement: $comp"
                    fi
                elif [ "$dna_choice" == "2" ]; then
                    read -p "DNA Template Strand: " seq
                    seq=$(echo "$seq" | tr 'a-z' 'A-Z' | tr -d ' ')
                    mrna=""
                    if [[ ! "$seq" =~ ^[ACGT]+$ ]]; then
                        echo "Error: DNA sequence must contain only A, C, G, and T."
                    else
                        for ((i=0;i<${#seq};i++)); do
                            b="${seq:$i:1}"
                            case $b in
                                A)mrna+="U";; T)mrna+="A";; C)mrna+="G";; G)mrna+="C";;
                            esac
                        done
                        echo "DNA:  $seq"
                        echo "mRNA: $mrna"
                        echo ""
                        echo "Translation (codons -> amino acids):"
                        translate_codons "$mrna"
                    fi
                else
                    echo "Invalid choice."
                fi
                read -p "Press Enter to continue..."
                ;;
            5)
                clear
                echo "--- Q10 Temperature Coefficient ---"
                read -p "R1 (rate at T1): " r1
                read -p "R2 (rate at T2): " r2
                read -p "T1 (temperature): " t1
                read -p "T2 (temperature): " t2
                if ! is_num "$r1" || ! is_num "$r2" || ! is_num "$t1" || ! is_num "$t2"; then
                    echo "Error: Invalid numeric input."
                else
                    diff=$(awk "BEGIN {printf \"%.6f\", $t2-$t1}")
                    if [[ "$diff" != "0" ]] && (( $(awk "BEGIN {print ($r1 > 0 && $r2 > 0)}") )); then
                        exp=$(awk "BEGIN {printf \"%.6f\", 10/$diff}")
                        ratio=$(awk "BEGIN {printf \"%.6f\", $r2/$r1}")
                        res=$(awk "BEGIN {printf \"%.6f\", exp($exp*log($ratio))}")
                        echo "Q10 = $res"
                    else
                        echo "Error: Temperature difference cannot be zero, rates must be positive."
                    fi
                fi
                read -p "Press Enter to continue..."
                ;;
            0) return ;;
            *) echo "Invalid option."; sleep 1 ;;
        esac
    done
}

# Helper function for BMI category
bmi_category() {
    local bmi=$1
    printf "BMI: %.2f - " "$bmi"
    if (( $(awk "BEGIN {print ($bmi < 18.5)}") )); then
        echo "Underweight"
    elif (( $(awk "BEGIN {print ($bmi < 25)}") )); then
        echo "Normal weight"
    elif (( $(awk "BEGIN {print ($bmi < 30)}") )); then
        echo "Overweight"
    else
        echo "Obese"
    fi
}

# Helper function to translate mRNA codons to amino acids
translate_codons() {
    local mrna=$1
    local protein=""
    local i=0
    declare -A CODON_TABLE=(
        [UUU]=Phe [UUC]=Phe [UUA]=Leu [UUG]=Leu
        [UCU]=Ser [UCC]=Ser [UCA]=Ser [UCG]=Ser
        [UAU]=Tyr [UAC]=Tyr [UAA]=STOP [UAG]=STOP
        [UGU]=Cys [UGC]=Cys [UGA]=STOP [UGG]=Trp
        [CUU]=Leu [CUC]=Leu [CUA]=Leu [CUG]=Leu
        [CCU]=Pro [CCC]=Pro [CCA]=Pro [CCG]=Pro
        [CAU]=His [CAC]=His [CAA]=Gln [CAG]=Gln
        [CGU]=Arg [CGC]=Arg [CGA]=Arg [CGG]=Arg
        [AUU]=Ile [AUC]=Ile [AUA]=Ile [AUG]=Met
        [ACU]=Thr [ACC]=Thr [ACA]=Thr [ACG]=Thr
        [AAU]=Asn [AAC]=Asn [AAA]=Lys [AAG]=Lys
        [AGU]=Ser [AGC]=Ser [AGA]=Arg [AGG]=Arg
        [GUU]=Val [GUC]=Val [GUA]=Val [GUG]=Val
        [GCU]=Ala [GCC]=Ala [GCA]=Ala [GCG]=Ala
        [GAU]=Asp [GAC]=Asp [GAA]=Glu [GAG]=Glu
        [GGU]=Gly [GGC]=Gly [GGA]=Gly [GGG]=Gly
    )
    
    while [ $((i+3)) -le ${#mrna} ]; do
        codon="${mrna:$i:3}"
        aa=${CODON_TABLE[$codon]}
        if [[ "$aa" == "STOP" ]]; then
            protein+="*"
            break
        elif [[ -n "$aa" ]]; then
            protein+="$aa-"
        else
            protein+="???"
        fi
        i=$((i+3))
    done
    
    echo "Protein: ${protein%-}"
}

# --- Credits Menu ---
show_credits() {
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│            VALTY CALC CREDITS            │${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "${WHITE}  Idea Founder:                            ${NC}"
    echo -e "${CYAN}  Itachi sensei 17                         ${NC}"
    echo -e ""
    echo -e "${WHITE}  Code Architect:                          ${NC}"
    echo -e "${MAGENTA}  Antigravity (AI Assistant)               ${NC}"
    echo -e ""
    echo -e "${WHITE}  Features: Scientific, Complex, Matrix,   ${NC}"
    echo -e "${WHITE}            Base-N, Equation Solver,       ${NC}"
    echo -e "${WHITE}            Statistics, Tables, Chemistry, ${NC}"
    echo -e "${WHITE}            Biology Solvers                ${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "${WHITE}  [b] Back                                 ${NC}"
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Press any key to go back... " -n1 -s
    show_header
}

# --- Settings Menu Function ---
settings_menu() {
    local settings_done=false
    while [[ "$settings_done" == "false" ]]; do
        clear
        echo -e "${YELLOW}┌────────────────────────────────────────────────────┐${NC}"
        echo -e "${YELLOW}│              VALTY OS: SETTINGS                    │${NC}"
        echo -e "${YELLOW}├────────────────────────────────────────────────────┤${NC}"
        echo -e "${WHITE}  ── Input/Output ──────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [1] Input Mode:      ${CYAN}${INPUT_MODE}${NC}"
        echo -e "${WHITE}  [2] Output Mode:     ${CYAN}${OUTPUT_MODE}${NC}"
        echo -e "${WHITE}  ── Angle Unit ────────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [3] Angle Unit:      ${CYAN}${ANGLE_MODE^^}${NC} (deg/rad/grad)"
        echo -e "${WHITE}  ── Number Format ─────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [4] Number Format:   ${CYAN}${NUM_FORMAT}${NC} (Fix/Sci/Norm)"
        echo -e "${WHITE}  [5] Engineer Symbol: ${CYAN}${ENG_SYMBOL^^}${NC}"
        echo -e "${WHITE}  ── Fraction Result ───────────────────────────────  ${NC}"
        echo -e "${WHITE}  [6] Fraction Format: ${CYAN}${FRAC_RESULT}${NC}"
        echo -e "${WHITE}  ── Complex Format ────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [7] Complex Format:  ${CYAN}${COMPLEX_FORMAT}${NC}"
        echo -e "${WHITE}  ── Statistics ────────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [8] Frequency:       ${CYAN}${STAT_FREQ^^}${NC}"
        echo -e "${WHITE}  ── Equation/Function ─────────────────────────────  ${NC}"
        echo -e "${WHITE}  [9] Complex Result:  ${CYAN}${EQ_COMPLEX_RESULT^^}${NC}"
        echo -e "${WHITE}  ── Table ─────────────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [0] Table Mode:      ${CYAN}${TABLE_MODE}${NC}"
        echo -e "${WHITE}  ── Display ───────────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [A] Decimal Mark:    ${CYAN}${DECIMAL_MARK^^}${NC}"
        echo -e "${WHITE}  [B] Digit Separator: ${CYAN}${DIGIT_SEP^^}${NC}"
        local result_layout="BOXED"
        [[ "$MULTILINE_FONT" == "small" ]] && result_layout="COMPACT"
        echo -e "${WHITE}  [C] Result Layout:    ${CYAN}${result_layout}${NC}"
        echo -e "${WHITE}  ── Basic Settings ────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [D] Display Format:  ${CYAN}${FORMAT}${NC}"
        echo -e "${WHITE}  [E] Precision:       ${CYAN}${PRECISION}${NC}"
        echo -e "${WHITE}  [F] Unit System:     ${CYAN}${UNIT_SYSTEM^^}${NC}"
        echo -e "${WHITE}  ── Specialized Solvers ───────────────────────────  ${NC}"
        echo -e "${WHITE}  [G] Chemistry Solver ${NC}"
        echo -e "${WHITE}  [H] Biology Solver   ${NC}"
        echo -e "${WHITE}  ──────────────────────────────────────────────────  ${NC}"
        echo -e "${WHITE}  [Q] Back to Main Menu                              ${NC}"
        echo -e "${YELLOW}└────────────────────────────────────────────────────┘${NC}"
        echo ""
        read -p "Select option: " opt
        
        case $opt in
            G) chemistry_solver ;;
            H) biology_solver ;;
            1) # Input Mode
                echo -e "${YELLOW}Input Modes:${NC}"
                echo -e "  [1] MathI  - Math input (natural display)"
                echo -e "  [2] Math0  - Math input, decimal output"
                echo -e "  [3] LineI  - Linear input"
                echo -e "  [4] Line0  - Linear input/output"
                read -p "Select: " im
                case $im in
                    1) INPUT_MODE="MathI" ;;
                    2) INPUT_MODE="Math0" ;;
                    3) INPUT_MODE="LineI" ;;
                    4) INPUT_MODE="Line0" ;;
                esac
                ;;
            2) # Output Mode
                echo -e "${YELLOW}Output Modes:${NC}"
                echo -e "  [1] Math0    - Natural display output"
                echo -e "  [2] Decimal0 - Decimal output"
                read -p "Select: " om
                case $om in
                    1) OUTPUT_MODE="Math0" ;;
                    2) OUTPUT_MODE="Decimal0" ;;
                esac
                ;;
            3) # Angle Unit
                echo -e "${YELLOW}Angle Units:${NC}"
                echo -e "  [1] Degrees  (deg)"
                echo -e "  [2] Radians  (rad)"
                echo -e "  [3] Gradians (grad)"
                read -p "Select: " am
                case $am in
                    1) ANGLE_MODE="deg"; ANGLE_UNIT="deg" ;;
                    2) ANGLE_MODE="rad"; ANGLE_UNIT="rad" ;;
                    3) ANGLE_MODE="grad"; ANGLE_UNIT="grad" ;;
                esac
                ;;
            4) # Number Format
                echo -e "${YELLOW}Number Formats:${NC}"
                echo -e "  [1] Fix  - Fixed decimal places"
                echo -e "  [2] Sci  - Scientific notation"
                echo -e "  [3] Norm - Normal display"
                read -p "Select: " nf
                case $nf in
                    1) NUM_FORMAT="Fix" ;;
                    2) NUM_FORMAT="Sci" ;;
                    3) NUM_FORMAT="Norm" ;;
                esac
                ;;
            5) # Engineer Symbol
                [[ "$ENG_SYMBOL" == "off" ]] && ENG_SYMBOL="on" || ENG_SYMBOL="off"
                ;;
            6) # Fraction Format
                [[ "$FRAC_RESULT" == "ab/c" ]] && FRAC_RESULT="d/c" || FRAC_RESULT="ab/c"
                ;;
            7) # Complex Format
                [[ "$COMPLEX_FORMAT" == "a+bi" ]] && COMPLEX_FORMAT="r<theta" || COMPLEX_FORMAT="a+bi"
                ;;
            8) # Statistics Frequency
                [[ "$STAT_FREQ" == "off" ]] && STAT_FREQ="on" || STAT_FREQ="off"
                ;;
            9) # Equation Complex Result
                [[ "$EQ_COMPLEX_RESULT" == "off" ]] && EQ_COMPLEX_RESULT="on" || EQ_COMPLEX_RESULT="off"
                ;;
            0) # Table Mode
                [[ "$TABLE_MODE" == "f(x)" ]] && TABLE_MODE="f(x)+g(x)" || TABLE_MODE="f(x)"
                ;;
            A|a) # Decimal Mark
                [[ "$DECIMAL_MARK" == "dot" ]] && DECIMAL_MARK="comma" || DECIMAL_MARK="dot"
                ;;
            B|b) # Digit Separator
                [[ "$DIGIT_SEP" == "off" ]] && DIGIT_SEP="on" || DIGIT_SEP="off"
                ;;
            C|c) # MultiLine Font
                [[ "$MULTILINE_FONT" == "normal" ]] && MULTILINE_FONT="small" || MULTILINE_FONT="normal"
                ;;
            D|d) # Display Format
                echo -e "${YELLOW}Display Formats:${NC}"
                echo -e "  [1] Normal     (0.0001)"
                echo -e "  [2] Sci (e)    (1e-4)"
                echo -e "  [3] Sci (pow)  (1*10^-4)"
                read -p "Select: " df
                case $df in
                    1) FORMAT="normal" ;;
                    2) FORMAT="sci_e" ;;
                    3) FORMAT="sci_pow" ;;
                esac
                ;;
            E|e) # Precision
                read -p "Enter precision (0-15): " prec
                if [[ "$prec" =~ ^[0-9]+$ ]] && [ "$prec" -ge 0 ] && [ "$prec" -le 15 ]; then
                    PRECISION=$prec
                else
                    echo -e "${RED}Invalid precision.${NC}"
                    sleep 1
                fi
                ;;
            F|f) # Unit System
                [[ "$UNIT_SYSTEM" == "metric" ]] && UNIT_SYSTEM="imperial" || UNIT_SYSTEM="metric"
                ;;
            Q|q) # Quit
                settings_done=true
                ;;
        esac
    done
}

# --- Complex Numbers Calculator ---
solve_complex() {
    echo -e "${CYAN}--- COMPLEX NUMBERS CALCULATOR ---${NC}"
    echo -e " Format: a+bi or a-bi (enter as: a b sign)"
    echo -e " Example: 3+4i -> enter '3 4 +'"
    echo -e " [1] Add  [2] Subtract  [3] Multiply  [4] Divide"
    echo -e " [5] Modulus  [6] Conjugate  [7] Polar Form"
    echo -e " [O] Options (Arg, Real/Imag, Convert, Hyperbolic)"
    read -p "Select operation: " op

    if [[ "${op^^}" == "O" ]]; then
        complex_options
        return
    fi
    
    case $op in
        [1-4])
            read -p "Enter Z1 (a b sign): " a1 b1 s1
            read -p "Enter Z2 (c d sign): " c1 d1 s2
            
            if ! is_num "$a1" || ! is_num "$b1" || ! is_num "$c1" || ! is_num "$d1"; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            if [[ "$s1" != "+" && "$s1" != "-" ]] || [[ "$s2" != "+" && "$s2" != "-" ]]; then
                echo -e "${RED}Imaginary signs must be + or -.${NC}"; return
            fi
            
            # Convert to standard form
            [[ "$s1" == "-" ]] && b1=$(awk "BEGIN { print -$b1 }")
            [[ "$s2" == "-" ]] && d1=$(awk "BEGIN { print -$d1 }")
            
            local real imag
            case $op in
                1) real=$(awk "BEGIN { print $a1 + $c1 }")
                   imag=$(awk "BEGIN { print $b1 + $d1 }") ;;
                2) real=$(awk "BEGIN { print $a1 - $c1 }")
                   imag=$(awk "BEGIN { print $b1 - $d1 }") ;;
                3) real=$(awk "BEGIN { print ($a1 * $c1) - ($b1 * $d1) }")
                   imag=$(awk "BEGIN { print ($a1 * $d1) + ($b1 * $c1) }") ;;
                4) local denom=$(awk "BEGIN { print ($c1^2) + ($d1^2) }")
                   if (( $(awk "BEGIN { print ($denom == 0) }") )); then
                       echo -e "${RED}ERR: Division by zero.${NC}"; return
                   fi
                   real=$(awk "BEGIN { printf \"%.15g\", (($a1 * $c1) + ($b1 * $d1)) / $denom }")
                   imag=$(awk "BEGIN { printf \"%.15g\", (($b1 * $c1) - ($a1 * $d1)) / $denom }") ;;
            esac
            
            local imag_fmt=$(format_result "$imag")
            local real_fmt=$(format_result "$real")
            if (( $(awk "BEGIN { print ($imag < 0) }") )); then
                echo -e "${GREEN}Result: ${real_fmt}${imag_fmt}i${NC}"
            else
                echo -e "${GREEN}Result: ${real_fmt}+${imag_fmt}i${NC}"
            fi
            ;;
        5)
            read -p "Enter Z (a b sign): " a1 b1 s1
            is_num "$a1" && is_num "$b1" || { echo -e "${RED}Invalid input.${NC}"; return; }
            [[ "$s1" == "-" ]] && b1=$(awk "BEGIN { print -$b1 }")
            local mod=$(awk "BEGIN { printf \"%.15g\", sqrt(($a1^2) + ($b1^2)) }")
            echo -e "${GREEN}|Z| = $(format_result "$mod")${NC}"
            ;;
        6)
            read -p "Enter Z (a b sign): " a1 b1 s1
            is_num "$a1" && is_num "$b1" || { echo -e "${RED}Invalid input.${NC}"; return; }
            [[ "$s1" == "-" ]] && s1="+" || s1="-"
            if (( $(awk "BEGIN { print ($b1 < 0) }") )); then
                echo -e "${GREEN}Conjugate: $(format_result "$a1")+$(format_result "${b1#-}")i${NC}"
            else
                echo -e "${GREEN}Conjugate: $(format_result "$a1")-$(format_result "$b1")i${NC}"
            fi
            ;;
        7)
            read -p "Enter Z (a b sign): " a1 b1 s1
            is_num "$a1" && is_num "$b1" || { echo -e "${RED}Invalid input.${NC}"; return; }
            [[ "$s1" == "-" ]] && b1=$(awk "BEGIN { print -$b1 }")
            local r=$(awk "BEGIN { printf \"%.15g\", sqrt(($a1^2) + ($b1^2)) }")
            local theta_rad=$(awk "BEGIN { printf \"%.15g\", atan2($b1, $a1) }")
            local theta_deg=$(awk "BEGIN { printf \"%.15g\", $theta_rad * 180 / 3.14159265358979 }")
            local theta_value=$theta_deg theta_label="°"
            case "$ANGLE_UNIT" in
                rad) theta_value=$theta_rad; theta_label=" rad" ;;
                grad) theta_value=$(awk "BEGIN { printf \"%.15g\", $theta_rad * 200 / 3.14159265358979 }"); theta_label=" grad" ;;
            esac
            echo -e "${GREEN}Polar: r = $(format_result "$r"), θ = $(format_result "$theta_value")$theta_label${NC}"
            echo -e "${GRAY}         = $(format_result "$r") ∠ $(format_result "$theta_value")$theta_label${NC}"
            ;;
        *) echo -e "${RED}Invalid option.${NC}" ;;
    esac
    read -p " Solve another complex? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_complex; return; }
}

# --- Complex Options Menu ---
complex_options() {
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│${WHITE}       COMPLEX OPTIONS MENU          ${YELLOW}│${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "  [1] Argument (Angle)                    "
    echo -e "  [2] Real Part                           "
    echo -e "  [3] Imaginary Part                      "
    echo -e "  [4] Convert to r<θ (Polar)              "
    echo -e "  [5] Convert to a+bi (Rectangular)       "
    echo -e "  [6] Angle Unit (Deg/Rad/Grad)           "
    echo -e "  [7] Hyperbolic Functions                "
    echo -e "  [8] Engineering Symbols                 "
    echo -e "  [b] Back to Complex Calculator          "
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Select option: " opt

    case $opt in
        [1-5])
            read -p "Enter complex number (a b sign): " a b s
            if ! is_num "$a" || ! is_num "$b"; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            [[ "$s" == "-" ]] && b=$(awk "BEGIN { print -$b }")
            
            local r=$(awk "BEGIN { printf \"%.15g\", sqrt(($a^2) + ($b^2)) }")
            local theta_rad=$(awk "BEGIN { printf \"%.15g\", atan2($b, $a) }")
            local theta_deg=$(awk "BEGIN { printf \"%.15g\", $theta_rad * 180 / 3.14159265358979 }")
            local theta_grad=$(awk "BEGIN { printf \"%.15g\", $theta_rad * 200 / 3.14159265358979 }")
            
            case $opt in
                1)
                    echo -e "${GREEN}Argument:${NC}"
                    echo -e "  Degrees:  $(format_result "$theta_deg")°"
                    echo -e "  Radians:  $(format_result "$theta_rad") rad"
                    echo -e "  Gradians: $(format_result "$theta_grad") grad"
                    ;;
                2)
                    echo -e "${GREEN}Real Part: $(format_result "$a")${NC}"
                    ;;
                3)
                    echo -e "${GREEN}Imaginary Part: $(format_result "$b")${NC}"
                    ;;
                4)
                    echo -e "${GREEN}Polar Form (r<θ):${NC}"
                    echo -e "  r = $(format_result "$r")"
                    case $ANGLE_UNIT in
                        deg) echo -e "  θ = $(format_result "$theta_deg")°" ;;
                        rad) echo -e "  θ = $(format_result "$theta_rad") rad" ;;
                        grad) echo -e "  θ = $(format_result "$theta_grad") grad" ;;
                    esac
                    local theta_value=$theta_deg theta_suffix="°"
                    case "$ANGLE_UNIT" in
                        rad) theta_value=$theta_rad; theta_suffix=" rad" ;;
                        grad) theta_value=$theta_grad; theta_suffix=" grad" ;;
                    esac
                    echo -e "  Result: $(format_result "$r")<$(format_result "$theta_value")$theta_suffix"
                    ;;
                5)
                    local real_fmt=$(format_result "$a")
                    local imag_sign="+"
                    local imag_abs=$b
                    if (( $(awk "BEGIN { print ($b < 0) }") )); then
                        imag_sign="-"
                        imag_abs=$(awk "BEGIN { print -$b }")
                    fi
                    echo -e "${GREEN}Rectangular Form (a+bi):${NC}"
                    echo -e "  Result: ${real_fmt}${imag_sign}$(format_result "$imag_abs")i"
                    ;;
            esac
            ;;
        6)
            echo -e "${CYAN}Current Angle Unit: ${YELLOW}$ANGLE_UNIT${NC}"
            echo -e " [1] Degrees  [2] Radians  [3] Gradians"
            read -p "Select: " au
            case $au in
                1) ANGLE_UNIT="deg"; ANGLE_MODE="deg"; echo -e "${GREEN}Set to Degrees${NC}" ;;
                2) ANGLE_UNIT="rad"; ANGLE_MODE="rad"; echo -e "${GREEN}Set to Radians${NC}" ;;
                3) ANGLE_UNIT="grad"; ANGLE_MODE="grad"; echo -e "${GREEN}Set to Gradians${NC}" ;;
                *) echo -e "${RED}Invalid option.${NC}" ;;
            esac
            ;;
        7)
            echo -e "${CYAN}--- Hyperbolic Functions ---${NC}"
            echo -e " Enter real value x:"
            read -p "x: " x
            if ! is_num "$x"; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local sinh=$(awk "BEGIN { printf \"%.15g\", (exp($x) - exp(-$x)) / 2 }")
            local cosh=$(awk "BEGIN { printf \"%.15g\", (exp($x) + exp(-$x)) / 2 }")
            local tanh=$(awk "BEGIN { printf \"%.15g\", (exp($x) - exp(-$x)) / (exp($x) + exp(-$x)) }")
            echo -e "${GREEN}sinh($x) = $(format_result "$sinh")${NC}"
            echo -e "${GREEN}cosh($x) = $(format_result "$cosh")${NC}"
            echo -e "${GREEN}tanh($x) = $(format_result "$tanh")${NC}"
            ;;
        8)
            echo -e "${CYAN}--- Engineering Symbols ---${NC}"
            ENG_SYMBOL="on"
            echo -e " Engineering symbols enabled"
            echo -e " T(10^12), G(10^9), M(10^6), k(10^3)"
            echo -e " c(10^-2), m(10^-3), u(10^-6), n(10^-9), p(10^-12)"
            read -p "Enter value with suffix: " val
            local converted=$(echo "$val" | sed -E \
                -e 's/([0-9.]+)T/\1*1e12/g' \
                -e 's/([0-9.]+)G/\1*1e9/g' \
                -e 's/([0-9.]+)M/\1*1e6/g' \
                -e 's/([0-9.]+)k/\1*1e3/g' \
                -e 's/([0-9.]+)c/\1*1e-2/g' \
                -e 's/([0-9.]+)m/\1*1e-3/g' \
                -e 's/([0-9.]+)u/\1*1e-6/g' \
                -e 's/([0-9.]+)n/\1*1e-9/g' \
                -e 's/([0-9.]+)p/\1*1e-12/g')
            local result=$(awk "BEGIN { printf \"%.15g\", $converted }")
            echo -e "${GREEN}Result: $(format_result "$result")${NC}"
            ;;
        b|B)
            return
            ;;
        *)
            echo -e "${RED}Invalid option.${NC}"
            ;;
    esac
    read -p " Continue with options? (y/n): " cont
    [[ "${cont,,}" == "y" ]] && { complex_options; return; }
}

# --- Base Conversion Helpers ---
base_to_decimal() {
    local value=${1^^}
    local base=$2
    local sign=1
    local digits=0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ
    local number=0
    local character digit index

    [[ "$value" == -* ]] && { sign=-1; value=${value#-}; }
    [[ -z "$value" || ! "$base" =~ ^[0-9]+$ || "$base" -lt 2 || "$base" -gt 36 ]] && return 1
    for ((index=0; index<${#value}; index++)); do
        character=${value:index:1}
        digit=-1
        for ((position=0; position<base; position++)); do
            if [[ "$character" == "${digits:position:1}" ]]; then
                digit=$position
                break
            fi
        done
        if ((digit < 0 || number > (9223372036854775807 - digit) / base)); then
            return 1
        fi
        number=$((number * base + digit))
    done
    printf '%s\n' "$((sign * number))"
}

decimal_to_base() {
    local value=$1
    local base=$2
    local digits=0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ
    local sign=""
    local result=""

    [[ "$value" =~ ^-?[0-9]+$ && "$base" =~ ^[0-9]+$ && "$base" -ge 2 && "$base" -le 36 ]] || return 1
    value=$(base_to_decimal "$value" 10) || return 1
    if ((value < 0)); then
        sign="-"
        value=$((-value))
    fi
    if ((value == 0)); then
        printf '0\n'
        return 0
    fi
    while ((value > 0)); do
        local remainder=$((value % base))
        result="${digits:remainder:1}$result"
        value=$((value / base))
    done
    printf '%s%s\n' "$sign" "$result"
}

# --- Base-N Converter ---
solve_base_n() {
    echo -e "${CYAN}--- BASE-N CONVERTER ---${NC}"
    echo -e " [1] Decimal to Binary/Hex/Octal"
    echo -e " [2] Binary to Decimal/Hex/Octal"
    echo -e " [3] Hexadecimal to Decimal/Bin/Oct"
    echo -e " [4] Octal to Decimal/Bin/Hex"
    echo -e " [5] Custom Base Conversion"
    echo -e " [O] Options (Logic Ops, Neg, NOT)"
    read -p "Select conversion type: " ctype

    if [[ "${ctype^^}" == "O" ]]; then
        base_n_options
        return
    fi
    
    case $ctype in
        1)
            read -p "Enter Decimal number: " dec
            if ! [[ "$dec" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid decimal number.${NC}"; return; fi
            echo -e "${GREEN}Binary:  $(decimal_to_base "$dec" 2)${NC}"
            echo -e "${GREEN}Hex:     $(decimal_to_base "$dec" 16)${NC}"
            echo -e "${GREEN}Octal:   $(decimal_to_base "$dec" 8)${NC}"
            ;;
        2)
            read -p "Enter Binary number: " bin
            if ! [[ "$bin" =~ ^[01]+$ ]]; then echo -e "${RED}Invalid binary number.${NC}"; return; fi
            local dec
            dec=$(base_to_decimal "$bin" 2) || { echo -e "${RED}Binary value is out of range.${NC}"; return; }
            echo -e "${GREEN}Decimal: $dec${NC}"
            echo -e "${GREEN}Hex:     $(decimal_to_base "$dec" 16)${NC}"
            echo -e "${GREEN}Octal:   $(decimal_to_base "$dec" 8)${NC}"
            ;;
        3)
            read -p "Enter Hexadecimal number: " hex
            if ! [[ "$hex" =~ ^[0-9A-Fa-f]+$ ]]; then echo -e "${RED}Invalid hexadecimal number.${NC}"; return; fi
            local dec
            dec=$(base_to_decimal "$hex" 16) || { echo -e "${RED}Hexadecimal value is out of range.${NC}"; return; }
            echo -e "${GREEN}Decimal: $dec${NC}"
            echo -e "${GREEN}Binary:  $(decimal_to_base "$dec" 2)${NC}"
            echo -e "${GREEN}Octal:   $(decimal_to_base "$dec" 8)${NC}"
            ;;
        4)
            read -p "Enter Octal number: " oct
            if ! [[ "$oct" =~ ^[0-7]+$ ]]; then echo -e "${RED}Invalid octal number.${NC}"; return; fi
            local dec
            dec=$(base_to_decimal "$oct" 8) || { echo -e "${RED}Octal value is out of range.${NC}"; return; }
            echo -e "${GREEN}Decimal: $dec${NC}"
            echo -e "${GREEN}Binary:  $(decimal_to_base "$dec" 2)${NC}"
            echo -e "${GREEN}Hex:     $(decimal_to_base "$dec" 16)${NC}"
            ;;
        5)
            read -p "Enter value: " val
            read -p "From base (2-36): " from_base
            read -p "To base (2-36): " to_base
            if ! [[ "$from_base" =~ ^[0-9]+$ && "$to_base" =~ ^[0-9]+$ ]]; then
                echo -e "${RED}Invalid bases.${NC}"; return
            fi
            if [[ $from_base -lt 2 || $from_base -gt 36 || $to_base -lt 2 || $to_base -gt 36 ]]; then
                echo -e "${RED}Bases must be between 2 and 36.${NC}"; return
            fi
            local dec
            dec=$(base_to_decimal "$val" "$from_base") || { echo -e "${RED}Invalid or out-of-range value for base $from_base.${NC}"; return; }
            local result
            result=$(decimal_to_base "$dec" "$to_base") || { echo -e "${RED}Value is out of range.${NC}"; return; }
            echo -e "${GREEN}Result: $result${NC}"
            ;;
        *) echo -e "${RED}Invalid option.${NC}" ;;
    esac
    read -p " Convert another? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_base_n; return; }
}

# --- Base-N Options Menu ---
base_n_options() {
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│${WHITE}       BASE-N OPTIONS MENU             ${YELLOW}│${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "  [1] NOT (Bitwise Complement)            "
    echo -e "  [2] AND                                 "
    echo -e "  [3] OR                                  "
    echo -e "  [4] XOR                                 "
    echo -e "  [5] XNOR                                "
    echo -e "  [6] NAND                                "
    echo -e "  [7] Negation (Two's Complement)         "
    echo -e "  [8] Display Format (d/h/b/o)            "
    echo -e "  [b] Back to Base-N Converter            "
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Select option: " opt

    case $opt in
        1)
            read -p "Enter decimal value: " val
            if ! [[ "$val" =~ ^-?[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((~val))
            echo -e "${GREEN}NOT($val) = $result${NC}"
            echo -e "  Binary: $(decimal_to_base "$result" 2)${NC}"
            ;;
        2)
            read -p "Enter first decimal value: " a
            read -p "Enter second decimal value: " b
            if ! [[ "$a" =~ ^[0-9]+$ && "$b" =~ ^[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((a & b))
            echo -e "${GREEN}$a AND $b = $result${NC}"
            echo -e "  Binary: $(decimal_to_base "$result" 2)"
            ;;
        3)
            read -p "Enter first decimal value: " a
            read -p "Enter second decimal value: " b
            if ! [[ "$a" =~ ^[0-9]+$ && "$b" =~ ^[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((a | b))
            echo -e "${GREEN}$a OR $b = $result${NC}"
            echo -e "  Binary: $(decimal_to_base "$result" 2)"
            ;;
        4)
            read -p "Enter first decimal value: " a
            read -p "Enter second decimal value: " b
            if ! [[ "$a" =~ ^[0-9]+$ && "$b" =~ ^[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((a ^ b))
            echo -e "${GREEN}$a XOR $b = $result${NC}"
            echo -e "  Binary: $(decimal_to_base "$result" 2)"
            ;;
        5)
            read -p "Enter first decimal value: " a
            read -p "Enter second decimal value: " b
            if ! [[ "$a" =~ ^[0-9]+$ && "$b" =~ ^[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((~(a ^ b)))
            echo -e "${GREEN}$a XNOR $b = $result${NC}"
            ;;
        6)
            read -p "Enter first decimal value: " a
            read -p "Enter second decimal value: " b
            if ! [[ "$a" =~ ^[0-9]+$ && "$b" =~ ^[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((~(a & b)))
            echo -e "${GREEN}$a NAND $b = $result${NC}"
            ;;
        7)
            read -p "Enter decimal value: " val
            if ! [[ "$val" =~ ^-?[0-9]+$ ]]; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local result=$((-val))
            echo -e "${GREEN}Neg($val) = $result${NC}"
            ;;
        8)
            echo -e "${CYAN}Display Format Options:${NC}"
            echo -e "  d = Decimal, h = Hexadecimal, b = Binary, o = Octal"
            read -p "Enter value: " val
            read -p "Input format (d/h/b/o): " infmt
            read -p "Output format (d/h/b/o): " outfmt
            
            local dec_val
            case $infmt in
                d)
                    if ! [[ "$val" =~ ^-?[0-9]+$ ]]; then
                        echo -e "${RED}Invalid decimal value.${NC}"; return
                    fi
                    dec_val=$(base_to_decimal "$val" 10) || { echo -e "${RED}Decimal value is out of range.${NC}"; return; }
                    ;;
                h) dec_val=$(base_to_decimal "$val" 16) || { echo -e "${RED}Invalid hexadecimal value.${NC}"; return; } ;;
                b) dec_val=$(base_to_decimal "$val" 2) || { echo -e "${RED}Invalid binary value.${NC}"; return; } ;;
                o) dec_val=$(base_to_decimal "$val" 8) || { echo -e "${RED}Invalid octal value.${NC}"; return; } ;;
                *) echo -e "${RED}Invalid input format.${NC}"; return ;;
            esac
            
            local result
            case $outfmt in
                d) result=$dec_val ;;
                h) result=$(decimal_to_base "$dec_val" 16) ;;
                b) result=$(decimal_to_base "$dec_val" 2) ;;
                o) result=$(decimal_to_base "$dec_val" 8) ;;
                *) echo -e "${RED}Invalid output format.${NC}"; return ;;
            esac
            echo -e "${GREEN}Result: $result${NC}"
            ;;
        b|B)
            return
            ;;
        *)
            echo -e "${RED}Invalid option.${NC}"
            ;;
    esac
    read -p " Continue with options? (y/n): " cont
    [[ "${cont,,}" == "y" ]] && { base_n_options; return; }
}

# --- Matrix Input and Operations ---
read_numeric_values() {
    local prompt=$1
    local target_name=$2
    local minimum=${3:-1}
    local maximum=${4:-100}
    local -a values
    local value
    local -n target=$target_name

    read -r -p "$prompt" -a values
    if ((${#values[@]} < minimum || ${#values[@]} > maximum)); then
        echo -e "${RED}Enter between $minimum and $maximum values.${NC}"
        return 1
    fi
    for value in "${values[@]}"; do
        if ! is_num "$value"; then
            echo -e "${RED}Invalid numeric value: $value${NC}"
            return 1
        fi
    done
    target=("${values[@]}")
}

matrix_determinant() {
    local size=$1
    shift
    printf '%s ' "$@" | LC_NUMERIC=C awk -v n="$size" '
        {
            for (i = 1; i <= n * n; i++)
                matrix[i] = $i + 0
        }
        END {
            determinant = 1
            for (column = 1; column <= n; column++) {
                pivot = column
                for (row = column + 1; row <= n; row++)
                    if (abs(matrix[(row - 1) * n + column]) > abs(matrix[(pivot - 1) * n + column]))
                        pivot = row
                pivot_value = matrix[(pivot - 1) * n + column]
                if (pivot_value == 0) {
                    print 0
                    exit
                }
                if (pivot != column) {
                    for (j = 1; j <= n; j++) {
                        temp = matrix[(column - 1) * n + j]
                        matrix[(column - 1) * n + j] = matrix[(pivot - 1) * n + j]
                        matrix[(pivot - 1) * n + j] = temp
                    }
                    determinant = -determinant
                }
                pivot_value = matrix[(column - 1) * n + column]
                determinant *= pivot_value
                for (row = column + 1; row <= n; row++) {
                    factor = matrix[(row - 1) * n + column] / pivot_value
                    for (j = column + 1; j <= n; j++)
                        matrix[(row - 1) * n + j] -= factor * matrix[(column - 1) * n + j]
                }
            }
            printf "%.17g\n", determinant
        }
        function abs(value) { return value < 0 ? -value : value }
    '
}

matrix_inverse() {
    local size=$1
    shift
    printf '%s ' "$@" | LC_NUMERIC=C awk -v n="$size" '
        {
            for (i = 1; i <= n * n; i++)
                matrix[i] = $i + 0
        }
        END {
            for (row = 1; row <= n; row++)
                inverse[(row - 1) * n + row] = 1

            for (column = 1; column <= n; column++) {
                pivot = column
                for (row = column + 1; row <= n; row++)
                    if (abs(matrix[(row - 1) * n + column]) > abs(matrix[(pivot - 1) * n + column]))
                        pivot = row
                if (matrix[(pivot - 1) * n + column] == 0) {
                    print "SINGULAR"
                    exit
                }
                if (pivot != column) {
                    for (j = 1; j <= n; j++) {
                        temp = matrix[(column - 1) * n + j]
                        matrix[(column - 1) * n + j] = matrix[(pivot - 1) * n + j]
                        matrix[(pivot - 1) * n + j] = temp
                        temp = inverse[(column - 1) * n + j]
                        inverse[(column - 1) * n + j] = inverse[(pivot - 1) * n + j]
                        inverse[(pivot - 1) * n + j] = temp
                    }
                }
                pivot_value = matrix[(column - 1) * n + column]
                for (j = 1; j <= n; j++) {
                    matrix[(column - 1) * n + j] /= pivot_value
                    inverse[(column - 1) * n + j] /= pivot_value
                }
                for (row = 1; row <= n; row++) {
                    if (row == column)
                        continue
                    factor = matrix[(row - 1) * n + column]
                    for (j = 1; j <= n; j++) {
                        matrix[(row - 1) * n + j] -= factor * matrix[(column - 1) * n + j]
                        inverse[(row - 1) * n + j] -= factor * inverse[(column - 1) * n + j]
                    }
                }
            }
            for (row = 1; row <= n; row++) {
                for (column = 1; column <= n; column++)
                    printf "%.17g%s", inverse[(row - 1) * n + column], column == n ? "\n" : " "
            }
        }
        function abs(value) { return value < 0 ? -value : value }
    '
}

read_matrix_rows() {
    local matrix_name=$1
    local size=$2
    local -n matrix_output=$matrix_name
    local -a row
    local row_index value
    matrix_output=()
    for ((row_index=0; row_index<size; row_index++)); do
        read -r -p "Row $((row_index+1)): " -a row
        if ((${#row[@]} != size)); then
            echo -e "${RED}Each row must contain exactly $size values.${NC}"
            return 1
        fi
        for value in "${row[@]}"; do
            if ! is_num "$value"; then
                echo -e "${RED}Invalid numeric value: $value${NC}"
                return 1
            fi
            matrix_output+=("$value")
        done
    done
}

# --- Matrix Calculator ---
solve_matrix() {
    echo -e "${CYAN}--- MATRIX CALCULATOR ---${NC}"
    echo -e " Supports matrices from 1×1 to 4×4"
    echo -e " [1] Add Matrices   [6] Subtract Matrices"
    echo -e " [2] Multiply Matrices"
    echo -e " [3] Determinant"
    echo -e " [4] Transpose"
    echo -e " [5] Inverse (1×1, 2×2, 3×3)"
    echo -e " [O] Options (Define, Edit, Recall, Det, Trans, Identity)"
    read -p "Select operation: " op

    if [[ "${op^^}" == "O" ]]; then
        matrix_options
        return
    fi

    read -p "Enter matrix size (1-4): " n
    if ! [[ "$n" =~ ^[1-4]$ ]]; then echo -e "${RED}Size must be 1-4.${NC}"; return; fi

    case $op in
        1|2|6)
            local -a matrix_a matrix_b
            echo "Enter Matrix A (${n}×${n}):"
            read_matrix_rows matrix_a "$n" || return
            echo "Enter Matrix B (${n}×${n}):"
            read_matrix_rows matrix_b "$n" || return
            echo -e "${GREEN}Result:${NC}"
            for ((i=0; i<n; i++)); do
                local line=""
                for ((j=0; j<n; j++)); do
                    local result
                    if [[ "$op" == "2" ]]; then
                        result=$(awk -v n="$n" -v i="$i" -v j="$j" -v a="${matrix_a[*]}" -v b="${matrix_b[*]}" 'BEGIN {
                            split(a, left); split(b, right); total = 0
                            for (k = 0; k < n; k++)
                                total += left[i*n+k+1] * right[k*n+j+1]
                            printf "%.17g", total
                        }')
                    else
                        local sign=1
                        [[ "$op" == "6" ]] && sign=-1
                        result=$(awk -v a="${matrix_a[$((i*n+j))]}" -v b="${matrix_b[$((i*n+j))]}" -v sign="$sign" 'BEGIN { printf "%.17g", a + sign * b }')
                    fi
                    line+="$(format_result "$result")  "
                done
                echo -e "  $line"
            done
            ;;
        3)
            local -a matrix
            echo "Enter Matrix (${n}×${n}):"
            read_matrix_rows matrix "$n" || return
            local det
            det=$(matrix_determinant "$n" "${matrix[@]}")
            echo -e "${GREEN}Determinant = $(format_result "$det")${NC}"
            ;;
        4)
            local -a matrix
            echo "Enter Matrix (${n}×${n}):"
            read_matrix_rows matrix "$n" || return
            echo -e "${GREEN}Transpose:${NC}"
            for ((i=0; i<n; i++)); do
                local line=""
                for ((j=0; j<n; j++)); do
                    line+="$(format_result "${matrix[$((j*n+i))]}")  "
                done
                echo -e "  $line"
            done
            ;;
        5)
            if [[ $n -gt 3 ]]; then
                echo -e "${RED}Inverse is supported for sizes 1-3.${NC}"
                return
            fi
            local -a matrix
            echo "Enter Matrix (${n}×${n}):"
            read_matrix_rows matrix "$n" || return
            local inverse_result
            inverse_result=$(matrix_inverse "$n" "${matrix[@]}")
            if [[ "$inverse_result" == "SINGULAR" ]]; then
                echo -e "${RED}Matrix is singular (no inverse).${NC}"
                return
            fi
            echo -e "${GREEN}Inverse:${NC}"
            while IFS= read -r line; do
                local -a inverse_row=()
                read -r -a inverse_row <<< "$line"
                local formatted_row=""
                for value in "${inverse_row[@]}"; do
                    formatted_row+="$(format_result "$value")  "
                done
                echo -e "  $formatted_row"
            done <<< "$inverse_result"
            ;;
        *) echo -e "${RED}Invalid option.${NC}" ;;
    esac
    read -p " Calculate another matrix? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_matrix; return; }
}

# --- Matrix Options Menu ---
matrix_options() {
    # Global matrix storage arrays
    declare -gA MatA MatB MatC MatD MatAns
    declare -g MatA_size MatB_size MatC_size MatD_size MatAns_size
    
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│${WHITE}       MATRIX OPTIONS MENU             ${YELLOW}│${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "  [1] Define Matrix (A, B, C, D)            "
    echo -e "  [2] Edit Matrix                           "
    echo -e "  [3] Recall Matrix (MatA, B, C, D, Ans)    "
    echo -e "  [4] Determinant of Stored Matrix          "
    echo -e "  [5] Transpose of Stored Matrix            "
    echo -e "  [6] Identity Matrix                       "
    echo -e "  [7] Angle Unit (Deg/Rad/Grad)             "
    echo -e "  [8] Hyperbolic Functions                  "
    echo -e "  [b] Back to Matrix Calculator             "
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Select option: " opt

    case $opt in
        1)
            echo -e "Define which matrix?"
            echo -e " [A] MatA  [B] MatB  [C] MatC  [D] MatD"
            read -p "Select: " matname
            matname=${matname^^}
            if [[ ! "$matname" =~ ^[ABCD]$ ]]; then
                echo -e "${RED}Choose matrix A, B, C, or D.${NC}"; return
            fi
            local matref="Mat$matname"
            read -p "Enter size (e.g., 2 for 2x2): " n
            if ! [[ "$n" =~ ^[1-4]$ ]]; then
                echo -e "${RED}Size must be 1-4.${NC}"; return
            fi
            echo -e "Enter $matref (${n}×${n}):"
            local -n mat=$matref
            local sizeref="${matref}_size"
            read_matrix_rows "$matref" "$n" || return
            printf -v "$sizeref" '%s' "$n"
            echo -e "${GREEN}$matref defined.${NC}"
            ;;
        2)
            echo -e "Edit which matrix? (A/B/C/D)"
            read -p "Select: " matname
            matname=${matname^^}
            if [[ ! "$matname" =~ ^[ABCD]$ ]]; then
                echo -e "${RED}Choose matrix A, B, C, or D.${NC}"; return
            fi
            local matref="Mat$matname"
            local sizeref="${matref}_size"
            local -n mat=$matref
            local n=${!sizeref}
            if [[ -z "$n" ]]; then
                echo -e "${RED}Matrix not defined.${NC}"; return
            fi
            echo -e "Editing $matref (${n}×${n}):"
            local -a edited_matrix
            read_matrix_rows edited_matrix "$n" || return
            mat=("${edited_matrix[@]}")
            echo -e "${GREEN}$matref updated.${NC}"
            ;;
        3)
            echo -e "Recall which matrix?"
            echo -e " [A] MatA  [B] MatB  [C] MatC  [D] MatD  [M] MatAns"
            read -p "Select: " matname
            matname=${matname^^}
            if [[ "$matname" == "M" ]]; then
                matname="Ans"
            elif [[ ! "$matname" =~ ^[ABCD]$ ]]; then
                echo -e "${RED}Choose matrix A, B, C, D, or M.${NC}"; return
            fi
            local matref="Mat$matname"
            local sizeref="${matref}_size"
            local -n mat=$matref
            local n=${!sizeref}
            if [[ -z "$n" ]]; then
                echo -e "${RED}Matrix not defined.${NC}"; return
            fi
            echo -e "${GREEN}$matref:${NC}"
            for ((i=0; i<n; i++)); do
                local line=""
                for ((j=0; j<n; j++)); do
                    line+="$(awk "BEGIN { printf \"%.4f\", ${mat[$((i*n+j))]} }")  "
                done
                echo -e "  $line"
            done
            ;;
        4)
            echo -e "Determinant of which matrix? (A/B/C/D/Ans)"
            read -p "Select: " matname
            matname=${matname^^}
            if [[ "$matname" == "ANS" || "$matname" == "M" ]]; then
                matname="Ans"
            elif [[ ! "$matname" =~ ^[ABCD]$ ]]; then
                echo -e "${RED}Choose matrix A, B, C, D, or Ans.${NC}"; return
            fi
            local matref="Mat$matname"
            local sizeref="${matref}_size"
            local -n mat=$matref
            local n=${!sizeref}
            if [[ -z "$n" ]]; then
                echo -e "${RED}Matrix not defined.${NC}"; return
            fi
            local det
            det=$(matrix_determinant "$n" "${mat[@]}")
            echo -e "${GREEN}Det($matref) = $(format_result "$det")${NC}"
            ;;
        5)
            echo -e "Transpose of which matrix? (A/B/C/D/Ans)"
            read -p "Select: " matname
            matname=${matname^^}
            if [[ "$matname" == "ANS" || "$matname" == "M" ]]; then
                matname="Ans"
            elif [[ ! "$matname" =~ ^[ABCD]$ ]]; then
                echo -e "${RED}Choose matrix A, B, C, D, or Ans.${NC}"; return
            fi
            local matref="Mat$matname"
            local sizeref="${matref}_size"
            local -n mat=$matref
            local n=${!sizeref}
            if [[ -z "$n" ]]; then
                echo -e "${RED}Matrix not defined.${NC}"; return
            fi
            echo -e "${GREEN}Transpose of $matref:${NC}"
            for ((j=0; j<n; j++)); do
                local line=""
                for ((i=0; i<n; i++)); do
                    line+="$(awk "BEGIN { printf \"%.4f\", ${mat[$((i*n+j))]} }")  "
                done
                echo -e "  $line"
            done
            ;;
        6)
            read -p "Enter identity matrix size (1-4): " n
            if ! [[ "$n" =~ ^[1-4]$ ]]; then
                echo -e "${RED}Size must be 1-4.${NC}"; return
            fi
            echo -e "${GREEN}Identity Matrix (${n}×${n}):${NC}"
            for ((i=0; i<n; i++)); do
                local line=""
                for ((j=0; j<n; j++)); do
                    if [[ $i -eq $j ]]; then
                        line+="1  "
                    else
                        line+="0  "
                    fi
                done
                echo -e "  $line"
            done
            ;;
        7)
            echo -e "${CYAN}Current Angle Unit: ${YELLOW}$ANGLE_UNIT${NC}"
            echo -e " [1] Degrees  [2] Radians  [3] Gradians"
            read -p "Select: " au
            case $au in
                1) ANGLE_UNIT="deg"; ANGLE_MODE="deg"; echo -e "${GREEN}Set to Degrees${NC}" ;;
                2) ANGLE_UNIT="rad"; ANGLE_MODE="rad"; echo -e "${GREEN}Set to Radians${NC}" ;;
                3) ANGLE_UNIT="grad"; ANGLE_MODE="grad"; echo -e "${GREEN}Set to Gradians${NC}" ;;
                *) echo -e "${RED}Invalid option.${NC}" ;;
            esac
            ;;
        8)
            echo -e "${CYAN}--- Hyperbolic Functions ---${NC}"
            echo -e " Enter real value x:"
            read -p "x: " x
            if ! is_num "$x"; then
                echo -e "${RED}Invalid input.${NC}"; return
            fi
            local sinh=$(awk "BEGIN { printf \"%.15g\", (exp($x) - exp(-$x)) / 2 }")
            local cosh=$(awk "BEGIN { printf \"%.15g\", (exp($x) + exp(-$x)) / 2 }")
            local tanh=$(awk "BEGIN { printf \"%.15g\", (exp($x) - exp(-$x)) / (exp($x) + exp(-$x)) }")
            echo -e "${GREEN}sinh($x) = $(format_result "$sinh")${NC}"
            echo -e "${GREEN}cosh($x) = $(format_result "$cosh")${NC}"
            echo -e "${GREEN}tanh($x) = $(format_result "$tanh")${NC}"
            ;;
        b|B)
            return
            ;;
        *)
            echo -e "${RED}Invalid option.${NC}"
            ;;
    esac
    read -p " Continue with options? (y/n): " cont
    [[ "${cont,,}" == "y" ]] && { matrix_options; return; }
}

# --- Variable Manager ---
manage_variables() {
    echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│${WHITE}       VARIABLE MANAGER                ${YELLOW}│${NC}"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "  Stored Variables: A, B, C, D, E, F, x, y, M"
    echo -e "${YELLOW}├──────────────────────────────────────────┤${NC}"
    echo -e "  [1] Store Value to Variable           "
    echo -e "  [2] Recall Variable Value             "
    echo -e "  [3] Clear Variable                    "
    echo -e "  [4] Clear All Variables               "
    echo -e "  [5] List All Variables                "
    echo -e "  [b] Back to Main Menu                 "
    echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
    read -p "Select option: " opt

    case $opt in
        1)
            echo -e "Available: A, B, C, D, E, F, x, y, M"
            read -p "Variable name: " vname
            if [[ ! "$vname" =~ ^[ABCDEFxMyM]$ ]]; then
                echo -e "${RED}Invalid variable name.${NC}"
                return
            fi
            read -p "Value (or 'ans'): " val
            [[ "${val,,}" == "ans" ]] && val=$LAST_RESULT
            if ! is_num "$val"; then
                echo -e "${RED}Invalid numeric value.${NC}"
                return
            fi
            VARIABLES[$vname]=$val
            echo -e "${GREEN}Stored: $vname = $(format_result "$val")${NC}"
            ;;
        2)
            echo -e "Available: A, B, C, D, E, F, x, y, M"
            read -p "Variable name: " vname
            if [[ ! "$vname" =~ ^[ABCDEFxMyM]$ ]]; then
                echo -e "${RED}Invalid variable name.${NC}"
                return
            fi
            echo -e "${GREEN}$vname = $(format_result "${VARIABLES[$vname]}")${NC}"
            ;;
        3)
            echo -e "Available: A, B, C, D, E, F, x, y, M"
            read -p "Variable to clear: " vname
            if [[ ! "$vname" =~ ^[ABCDEFxMyM]$ ]]; then
                echo -e "${RED}Invalid variable name.${NC}"
                return
            fi
            VARIABLES[$vname]=0
            echo -e "${GREEN}Cleared: $vname = 0${NC}"
            ;;
        4)
            for v in A B C D E F x y M; do
                VARIABLES[$v]=0
            done
            echo -e "${GREEN}All variables cleared.${NC}"
            ;;
        5)
            echo -e "${CYAN}Current Variable Values:${NC}"
            for v in A B C D E F x y M; do
                echo -e "  $v = $(format_result "${VARIABLES[$v]}")"
            done
            ;;
        b|B)
            return
            ;;
        *)
            echo -e "${RED}Invalid option.${NC}"
            ;;
    esac
    read -p " Continue with variables? (y/n): " cont
    [[ "${cont,,}" == "y" ]] && { manage_variables; return; }
}

# --- Equation Solver (Single Variable) ---
solve_equation() {
    echo -e "${CYAN}--- EQUATION SOLVER ---${NC}"
    echo -e " Solves linear equations in one variable"
    echo -e " Format: ax + b = c  or  expression = expression"
    echo -e ""
    echo -e " Enter equation (use 'x' as unknown):"
    read -p "Equation: " eq
    eq=${eq//[[:space:]]/}
    
    local equals_count=${eq//[^=]/}
    if [[ ${#equals_count} -ne 1 ]]; then
        echo -e "${RED}Equation must contain exactly one '=' sign.${NC}"
        return
    fi
    
    # Split by '='
    local lhs="${eq%%=*}"
    local rhs="${eq#*=}"
    
    # Simple linear form: ax+b=c or ax=b+c etc.
    # Normalize: collect x terms on left, constants on right
    
    # Check if it's a simple form like "ax+b=c"
    if [[ "$lhs" =~ ^(-?[0-9.]*)(\*)?x([+-][0-9.]*)?$ ]]; then
        local a_part="${BASH_REMATCH[1]}"
        local op_part="${BASH_REMATCH[3]}"
        
        [[ -z "$a_part" ]] && a_part="1"
        [[ "$a_part" == "-" ]] && a_part="-1"
        
        local b_val=0
        if [[ -n "$op_part" ]]; then
            b_val="$op_part"
        fi
        
        # Now we have: a*x + b = rhs
        # Solution: x = (rhs - b) / a
        if [[ "$a_part" == *"*" ]]; then
            a_part=${a_part%\*}
        fi
        if ! is_num "$a_part" || ! is_num "$b_val" || ! is_num "$rhs"; then
            echo -e "${RED}Invalid equation format.${NC}"
            echo -e "${YELLOW}Try: 2x+3=7  or  5x-4=10${NC}"
            return
        fi
        
        if is_zero "$a_part"; then
            if is_zero "$(awk -v rhs="$rhs" -v b="$b_val" 'BEGIN { printf "%.17g", rhs-b }')"; then
                echo -e "${GREEN}Solution: all real numbers${NC}"
            else
                echo -e "${GREEN}Solution: no solution${NC}"
            fi
            return
        fi
        local result=$(awk "BEGIN { printf \"%.15g\", ($rhs - $b_val) / $a_part }")
        echo -e "${GREEN}Solution: x = $(format_result "$result")${NC}"
        
        # Check degree hint
        if [[ "$eq" =~ x\^([2-9]) ]]; then
            echo -e "${YELLOW}Note: Higher degree detected. Use polynomial solver for all roots.${NC}"
        fi
        return
    fi
    
    # More complex parsing would go here
    echo -e "${YELLOW}Complex equation detected.${NC}"
    echo -e "${CYAN}For now, please use the form: ax+b=c${NC}"
    echo -e "${YELLOW}Example: 2x+5=13${NC}"
}

# --- Vector Calculator ---
solve_vector() {
    echo -e "${CYAN}--- VECTOR CALCULATOR ---${NC}"
    echo -e " [1] Vector Addition   [7] Vector Subtraction"
    echo -e " [2] Dot Product"
    echo -e " [3] Cross Product (3D)"
    echo -e " [4] Magnitude"
    echo -e " [5] Unit Vector"
    echo -e " [6] Angle Between Vectors"
    read -p "Select operation: " op
    
    case $op in
        1|7)
            local -a vector_a vector_b
            read_numeric_values "Enter vector A (space-separated): " vector_a || return
            read_numeric_values "Enter vector B (same dimensions): " vector_b || return
            if [[ ${#vector_a[@]} -ne ${#vector_b[@]} ]]; then
                echo -e "${RED}Vectors must have same dimensions.${NC}"; return
            fi
            local operation="A + B"
            [[ "$op" == "7" ]] && operation="A - B"
            echo -e "${GREEN}$operation: ["
            local line=""
            for ((i=0; i<${#vector_a[@]}; i++)); do
                local sign=1
                [[ "$op" == "7" ]] && sign=-1
                local result
                result=$(awk -v a="${vector_a[$i]}" -v b="${vector_b[$i]}" -v sign="$sign" 'BEGIN { printf "%.17g", a + sign*b }')
                line+="$(format_result "$result")"
                [[ $i -lt $((${#vector_a[@]}-1)) ]] && line+=", "
            done
            echo -e "  $line ]${NC}"
            ;;
        2)
            local -a vector_a vector_b
            read_numeric_values "Enter vector A (space-separated): " vector_a || return
            read_numeric_values "Enter vector B (same dimensions): " vector_b || return
            if [[ ${#vector_a[@]} -ne ${#vector_b[@]} ]]; then
                echo -e "${RED}Vectors must have same dimensions.${NC}"; return
            fi
            local dot=0
            for ((i=0; i<${#vector_a[@]}; i++)); do
                dot=$(awk -v sum="$dot" -v a="${vector_a[$i]}" -v b="${vector_b[$i]}" 'BEGIN { printf "%.17g", sum + a*b }')
            done
            echo -e "${GREEN}Dot Product = $(format_result "$dot")${NC}"
            ;;
        3)
            local -a vector_a vector_b
            read_numeric_values "Enter vector A (3 components): " vector_a 3 3 || return
            read_numeric_values "Enter vector B (3 components): " vector_b 3 3 || return
            local cx=$(awk -v a1="${vector_a[1]}" -v a2="${vector_a[2]}" -v b1="${vector_b[1]}" -v b2="${vector_b[2]}" 'BEGIN { printf "%.17g", a1*b2-a2*b1 }')
            local cy=$(awk -v a1="${vector_a[2]}" -v a2="${vector_a[0]}" -v b1="${vector_b[2]}" -v b2="${vector_b[0]}" 'BEGIN { printf "%.17g", a1*b2-a2*b1 }')
            local cz=$(awk -v a1="${vector_a[0]}" -v a2="${vector_a[1]}" -v b1="${vector_b[0]}" -v b2="${vector_b[1]}" 'BEGIN { printf "%.17g", a1*b2-a2*b1 }')
            echo -e "${GREEN}Cross Product = [$(format_result "$cx"), $(format_result "$cy"), $(format_result "$cz")]${NC}"
            ;;
        4)
            local -a vector
            read_numeric_values "Enter vector (space-separated): " vector || return
            local sum=0
            for value in "${vector[@]}"; do
                sum=$(awk -v sum="$sum" -v value="$value" 'BEGIN { printf "%.17g", sum+value*value }')
            done
            local mag=$(awk -v sum="$sum" 'BEGIN { printf "%.17g", sqrt(sum) }')
            echo -e "${GREEN}|V| = $(format_result "$mag")${NC}"
            ;;
        5)
            local -a vector
            read_numeric_values "Enter vector (space-separated): " vector || return
            local sum=0
            for value in "${vector[@]}"; do
                sum=$(awk -v sum="$sum" -v value="$value" 'BEGIN { printf "%.17g", sum+value*value }')
            done
            local mag=$(awk -v sum="$sum" 'BEGIN { printf "%.17g", sqrt(sum) }')
            if is_zero "$mag"; then
                echo -e "${RED}Zero vector has no unit vector.${NC}"; return
            fi
            echo -e "${GREEN}Unit Vector = ["
            local line=""
            for ((i=0; i<${#vector[@]}; i++)); do
                local result
                result=$(awk -v value="${vector[$i]}" -v magnitude="$mag" 'BEGIN { printf "%.17g", value/magnitude }')
                line+="$(format_result "$result")"
                [[ $i -lt $((${#vector[@]}-1)) ]] && line+=", "
            done
            echo -e "  $line ]${NC}"
            ;;
        6)
            local -a vector_a vector_b
            read_numeric_values "Enter vector A (space-separated): " vector_a || return
            read_numeric_values "Enter vector B (same dimensions): " vector_b || return
            if [[ ${#vector_a[@]} -ne ${#vector_b[@]} ]]; then
                echo -e "${RED}Vectors must have same dimensions.${NC}"; return
            fi
            local dot=0 magA=0 magB=0
            for ((i=0; i<${#vector_a[@]}; i++)); do
                dot=$(awk -v sum="$dot" -v a="${vector_a[$i]}" -v b="${vector_b[$i]}" 'BEGIN { printf "%.17g", sum+a*b }')
                magA=$(awk -v sum="$magA" -v value="${vector_a[$i]}" 'BEGIN { printf "%.17g", sum+value*value }')
                magB=$(awk -v sum="$magB" -v value="${vector_b[$i]}" 'BEGIN { printf "%.17g", sum+value*value }')
            done
            magA=$(awk -v sum="$magA" 'BEGIN { printf "%.17g", sqrt(sum) }')
            magB=$(awk -v sum="$magB" 'BEGIN { printf "%.17g", sqrt(sum) }')
            if is_zero "$magA" || is_zero "$magB"; then
                echo -e "${RED}Angle is undefined for the zero vector.${NC}"; return
            fi
            local cos_theta=$(awk -v dot="$dot" -v a="$magA" -v b="$magB" 'BEGIN {
                value = dot/(a*b)
                if (value > 1) value = 1
                if (value < -1) value = -1
                printf "%.17g", value
            }')
            local theta_rad=$(awk -v cosine="$cos_theta" 'BEGIN { printf "%.17g", atan2(sqrt(1-cosine*cosine), cosine) }')
            local theta_value=$theta_rad theta_label=" rad"
            case "$ANGLE_MODE" in
                deg) theta_value=$(awk -v angle="$theta_rad" 'BEGIN { printf "%.17g", angle*180/atan2(0,-1) }'); theta_label="°" ;;
                grad) theta_value=$(awk -v angle="$theta_rad" 'BEGIN { printf "%.17g", angle*200/atan2(0,-1) }'); theta_label=" grad" ;;
            esac
            echo -e "${GREEN}Angle = $(format_result "$theta_value")$theta_label${NC}"
            ;;
        *) echo -e "${RED}Invalid option.${NC}" ;;
    esac
    read -p " Calculate another vector? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_vector; return; }
}

# --- Statistics Calculator ---
solve_statistics() {
    echo -e "${CYAN}--- STATISTICS CALCULATOR ---${NC}"
    echo -e " Enter data values separated by spaces"
    read -p "Data: " -a data
    local n=${#data[@]}
    
    if [[ $n -eq 0 ]]; then echo -e "${RED}No data entered.${NC}"; return; fi
    
    for v in "${data[@]}"; do
        if ! is_num "$v"; then echo -e "${RED}Invalid numeric value: $v${NC}"; return; fi
    done
    
    local sum=0
    for v in "${data[@]}"; do
        sum=$(awk "BEGIN { print $sum + $v }")
    done
    local mean=$(awk "BEGIN { printf \"%.15g\", $sum / $n }")
    
    local sorted=($(printf '%s\n' "${data[@]}" | sort -n))
    
    local median
    if [[ $((n % 2)) -eq 0 ]]; then
        median=$(awk "BEGIN { printf \"%.15g\", (${sorted[$((n/2-1))]} + ${sorted[$((n/2))]}) / 2 }")
    else
        median=${sorted[$((n/2))]}
    fi
    
    local mode_freq=0 mode_val=""
    local -A freq=() seen=()
    for v in "${data[@]}"; do
        local normalized
        normalized=$(awk -v value="$v" 'BEGIN { if (value == 0) print 0; else printf "%.15g", value }')
        freq[$normalized]=$((${freq[$normalized]:-0} + 1))
        if [[ ${freq[$normalized]} -gt $mode_freq ]]; then
            mode_freq=${freq[$normalized]}
            mode_val=$v
        fi
    done
    
    local var_sum=0
    for v in "${data[@]}"; do
        var_sum=$(awk "BEGIN { print $var_sum + ($v - $mean)^2 }")
    done
    local variance_pop=$(awk "BEGIN { printf \"%.15g\", $var_sum / $n }")
    local variance_samp std_samp
    if ((n > 1)); then
        variance_samp=$(awk "BEGIN { printf \"%.15g\", $var_sum / ($n - 1) }")
        std_samp=$(awk "BEGIN { printf \"%.15g\", sqrt($variance_samp) }")
    else
        variance_samp="N/A"
        std_samp="N/A"
    fi
    local std_pop=$(awk "BEGIN { printf \"%.15g\", sqrt($variance_pop) }")
    
    local min=${sorted[0]} max=${sorted[$((n-1))]}
    
    local q1_idx=$(( (n-1) / 4 ))
    local q3_idx=$(( 3 * (n-1) / 4 ))
    local q1=${sorted[$q1_idx]}
    local q3=${sorted[$q3_idx]}
    local iqr=$(awk "BEGIN { printf \"%.15g\", $q3 - $q1 }")
    
    echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║${WHITE}         STATISTICAL RESULTS              ${GREEN}║${NC}"
    echo -e "${GREEN}╠══════════════════════════════════════════╣${NC}"
    echo -e "${WHITE}  Count (n)     : ${YELLOW}$n${NC}"
    echo -e "${WHITE}  Mean          : ${YELLOW}$(format_result "$mean")${NC}"
    echo -e "${WHITE}  Median        : ${YELLOW}$(format_result "$median")${NC}"
    if [[ $mode_freq -gt 1 ]]; then
        echo -e "${WHITE}  Mode          : ${YELLOW}$mode_val${WHITE} (freq: $mode_freq)${NC}"
    else
        echo -e "${WHITE}  Mode          : ${GRAY}None (all unique)${NC}"
    fi
    if [[ "$STAT_FREQ" == "on" ]]; then
        echo -e "${WHITE}  Frequency:${NC}"
        for v in "${sorted[@]}"; do
            local normalized
            normalized=$(awk -v value="$v" 'BEGIN { if (value == 0) print 0; else printf "%.15g", value }')
            if [[ -z "${seen[$normalized]:-}" ]]; then
                seen[$normalized]=1
                echo -e "${WHITE}    $(format_result "$normalized"): ${YELLOW}${freq[$normalized]}${NC}"
            fi
        done
    fi
    echo -e "${WHITE}  Min           : ${YELLOW}$(format_result "$min")${NC}"
    echo -e "${WHITE}  Max           : ${YELLOW}$(format_result "$max")${NC}"
    echo -e "${WHITE}  Q1            : ${YELLOW}$(format_result "$q1")${NC}"
    echo -e "${WHITE}  Q3            : ${YELLOW}$(format_result "$q3")${NC}"
    echo -e "${WHITE}  IQR           : ${YELLOW}$(format_result "$iqr")${NC}"
    echo -e "${WHITE}  Var (Pop)     : ${YELLOW}$(format_result "$variance_pop")${NC}"
    if [[ "$variance_samp" == "N/A" ]]; then
        echo -e "${WHITE}  Var (Sample)  : ${YELLOW}N/A (need at least 2 values)${NC}"
        echo -e "${WHITE}  StdDev (Samp) : ${YELLOW}N/A (need at least 2 values)${NC}"
    else
        echo -e "${WHITE}  Var (Sample)  : ${YELLOW}$(format_result "$variance_samp")${NC}"
        echo -e "${WHITE}  StdDev (Samp) : ${YELLOW}$(format_result "$std_samp")${NC}"
    fi
    echo -e "${WHITE}  StdDev (Pop)  : ${YELLOW}$(format_result "$std_pop")${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
    
    read -p " Calculate another statistics? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_statistics; return; }
}

# --- Table Generator ---
solve_table() {
    echo -e "${CYAN}--- EQUATION TABLE GENERATOR ---${NC}"
    echo -e " Enter equation in terms of x (e.g., 2*x+3, x^2, sin(x)*10)"
    read -p "Equation: " eq
    local second_eq=""
    if [[ "$TABLE_MODE" == "f(x)+g(x)" ]]; then
        read -p "Second equation g(x): " second_eq
    fi
    read -p "Start x: " start
    read -p "End x: " end
    read -p "Step: " step
    
    if ! is_num "$start" || ! is_num "$end" || ! is_num "$step"; then
        echo -e "${RED}Invalid numeric range.${NC}"; return
    fi
    
    if ! awk -v step="$step" 'BEGIN { exit !(step > 0) }'; then
        echo -e "${RED}Step must be positive.${NC}"; return
    fi
    if ! awk -v start="$start" -v end="$end" 'BEGIN { exit !(start <= end) }'; then
        echo -e "${RED}Start x must be less than or equal to end x.${NC}"; return
    fi
    local row_count
    row_count=$(awk -v start="$start" -v end="$end" -v step="$step" 'BEGIN { print int((end-start)/step)+1 }')
    if ((row_count > 200)); then
        echo -e "${RED}Range too large (maximum 200 rows). Increase the step size.${NC}"; return
    fi
    local previous_x=${VARIABLES[x]}
    
    echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║${WHITE}           TABLE: y = $eq             ${GREEN}║${NC}"
    echo -e "${GREEN}╠════════════════╦══════════════════════════╣${NC}"
    if [[ -n "$second_eq" ]]; then
        echo -e "${GREEN}║${WHITE}      x         ║${WHITE}       f(x)       ║      g(x)       ${GREEN}║${NC}"
    else
        echo -e "${GREEN}║${WHITE}      x         ║${WHITE}           y                ${GREEN}║${NC}"
    fi
    echo -e "${GREEN}╠════════════════╬══════════════════════════╣${NC}"
    
    local x=$start
    local rows=0
    while (( $(awk "BEGIN { print ($x <= $end) }") )); do
        VARIABLES[x]=$x
        local y
        if y=$(evaluate_expression "$eq" 2>/dev/null); then
            y=$(format_result "$y")
        else
            y="ERROR"
        fi
        if [[ -n "$second_eq" ]]; then
            local second_y
            if second_y=$(evaluate_expression "$second_eq" 2>/dev/null); then
                second_y=$(format_result "$second_y")
            else
                second_y="ERROR"
            fi
            printf "${GREEN}║${WHITE} %-14s ${GREEN}║${WHITE} %-14s ${GREEN}║${WHITE} %-14s ${GREEN}║${NC}\n" "$(format_result "$x")" "$y" "$second_y"
        else
            printf "${GREEN}║${WHITE} %-14s ${GREEN}║${WHITE} %-22s   ${GREEN}║${NC}\n" "$(format_result "$x")" "$y"
        fi
        x=$(awk "BEGIN { print $x + $step }")
        rows=$((rows + 1))
        if ((rows >= 200)); then
            break
        fi
    done
    VARIABLES[x]=$previous_x
    
    echo -e "${GREEN}╚════════════════╩══════════════════════════╝${NC}"
    
    echo -e "${GRAY}  To plot: Use these points on graph paper${NC}"
    echo -e "${GRAY}  Steps: 1) Plot each (x,y) pair${NC}"
    echo -e "${GRAY}         2) Connect points smoothly${NC}"
    
    read -p " Generate another table? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_table; return; }
}

# --- Inequality Solver ---
solve_inequality() {
    echo -e "${CYAN}--- INEQUALITY SOLVER ---${NC}"
    echo -e " [1] Linear (ax + b ? c)"
    echo -e " [2] Quadratic (ax² + bx + c ? 0)"
    echo -e " [3] Absolute Value (|ax + b| ? c)"
    read -p "Select type: " itype
    
    case $itype in
        1)
            echo -e "Solve: ax + b ? c (? can be >, <, >=, <=)"
            read -p "a: " a
            read -p "b: " b
            read -p "Operator (> < >= <=): " op
            read -p "c: " c
            if ! is_num "$a" || ! is_num "$b" || ! is_num "$c"; then
                echo -e "${RED}Invalid coefficients.${NC}"; return
            fi
            if [[ ! "$op" =~ ^(>|<|>=|<=)$ ]]; then
                echo -e "${RED}Invalid comparison operator.${NC}"; return
            fi
            if is_zero "$a"; then
                if compare_numeric "$b" "$op" "$c"; then
                    echo -e "${GREEN}Solution: All real numbers${NC}"
                else
                    echo -e "${GREEN}Solution: No solution${NC}"
                fi
                return
            fi
            local boundary
            boundary=$(awk -v a="$a" -v b="$b" -v c="$c" 'BEGIN { printf "%.17g", (c-b)/a }')
            local solved_operator=$op
            if ! is_positive "$a"; then
                case "$op" in
                    ">") solved_operator="<" ;;
                    "<") solved_operator=">" ;;
                    ">=") solved_operator="<=" ;;
                    "<=") solved_operator=">=" ;;
                esac
            fi
            local display_operator=$solved_operator
            [[ "$display_operator" == ">=" ]] && display_operator="≥"
            [[ "$display_operator" == "<=" ]] && display_operator="≤"
            echo -e "${GREEN}Solution: x $display_operator $(format_result "$boundary")${NC}"
            ;;
        2)
            echo -e "Solve: ax² + bx + c ? 0"
            read -p "a: " a
            read -p "b: " b
            read -p "c: " c
            read -p "Operator (> < >= <=): " op
            if ! is_num "$a" || ! is_num "$b" || ! is_num "$c"; then
                echo -e "${RED}Invalid coefficients.${NC}"; return
            fi
            if [[ ! "$op" =~ ^(>|<|>=|<=)$ ]]; then
                echo -e "${RED}Invalid comparison operator.${NC}"; return
            fi
            if is_zero "$a"; then
                if is_zero "$b"; then
                    if compare_numeric "$c" "$op" 0; then
                        echo -e "${GREEN}Solution: All real numbers${NC}"
                    else
                        echo -e "${GREEN}Solution: No solution${NC}"
                    fi
                    return
                fi
                local linear_root
                linear_root=$(awk -v b="$b" -v c="$c" 'BEGIN { printf "%.17g", -c/b }')
                local linear_operator=$op
                if ! is_positive "$b"; then
                    case "$op" in
                        ">") linear_operator="<" ;;
                        "<") linear_operator=">" ;;
                        ">=") linear_operator="<=" ;;
                        "<=") linear_operator=">=" ;;
                    esac
                fi
                [[ "$linear_operator" == ">=" ]] && linear_operator="≥"
                [[ "$linear_operator" == "<=" ]] && linear_operator="≤"
                echo -e "${GREEN}Linear solution: x $linear_operator $(format_result "$linear_root")${NC}"
                return
            fi
            local disc
            disc=$(awk -v a="$a" -v b="$b" -v c="$c" 'BEGIN { printf "%.17g", b*b-4*a*c }')
            echo -e "${GRAY}Discriminant Δ = $(format_result "$disc")${NC}"
            if awk -v value="$disc" 'BEGIN { exit !(value < 0) }'; then
                local sign_value=1
                is_positive "$a" || sign_value=-1
                if compare_numeric "$sign_value" "$op" 0; then
                    echo -e "${GREEN}Solution: All real numbers${NC}"
                else
                    echo -e "${GREEN}Solution: No solution${NC}"
                fi
            elif is_zero "$disc"; then
                local root
                root=$(awk -v a="$a" -v b="$b" 'BEGIN { printf "%.17g", -b/(2*a) }')
                echo -e "${GRAY}Double root at x = $(format_result "$root")${NC}"
                if is_positive "$a"; then
                    case "$op" in
                        ">") echo -e "${GREEN}Solution: x < $(format_result "$root") or x > $(format_result "$root")${NC}" ;;
                        ">=") echo -e "${GREEN}Solution: All real numbers${NC}" ;;
                        "<") echo -e "${GREEN}Solution: No solution${NC}" ;;
                        "<=") echo -e "${GREEN}Solution: x = $(format_result "$root")${NC}" ;;
                    esac
                else
                    case "$op" in
                        ">") echo -e "${GREEN}Solution: No solution${NC}" ;;
                        ">=") echo -e "${GREEN}Solution: x = $(format_result "$root")${NC}" ;;
                        "<") echo -e "${GREEN}Solution: x < $(format_result "$root") or x > $(format_result "$root")${NC}" ;;
                        "<=") echo -e "${GREEN}Solution: All real numbers${NC}" ;;
                    esac
                fi
            else
                local x1 x2 tmp
                x1=$(awk -v a="$a" -v b="$b" -v d="$disc" 'BEGIN { printf "%.17g", (-b-sqrt(d))/(2*a) }')
                x2=$(awk -v a="$a" -v b="$b" -v d="$disc" 'BEGIN { printf "%.17g", (-b+sqrt(d))/(2*a) }')
                if awk -v x1="$x1" -v x2="$x2" 'BEGIN { exit !(x1 > x2) }'; then
                    tmp=$x1; x1=$x2; x2=$tmp
                fi
                echo -e "${GRAY}Roots: x₁ = $(format_result "$x1"), x₂ = $(format_result "$x2")${NC}"
                local inside outside
                inside="$(format_result "$x1") < x < $(format_result "$x2")"
                outside="x < $(format_result "$x1") or x > $(format_result "$x2")"
                local inside_closed="$(format_result "$x1") ≤ x ≤ $(format_result "$x2")"
                local outside_closed="x ≤ $(format_result "$x1") or x ≥ $(format_result "$x2")"
                if is_positive "$a"; then
                    case "$op" in
                        ">") echo -e "${GREEN}Solution: $outside${NC}" ;;
                        ">=") echo -e "${GREEN}Solution: $outside_closed${NC}" ;;
                        "<") echo -e "${GREEN}Solution: $inside${NC}" ;;
                        "<=") echo -e "${GREEN}Solution: $inside_closed${NC}" ;;
                    esac
                else
                    case "$op" in
                        ">") echo -e "${GREEN}Solution: $inside${NC}" ;;
                        ">=") echo -e "${GREEN}Solution: $inside_closed${NC}" ;;
                        "<") echo -e "${GREEN}Solution: $outside${NC}" ;;
                        "<=") echo -e "${GREEN}Solution: $outside_closed${NC}" ;;
                    esac
                fi
            fi
            ;;
        3)
            echo -e "Solve: |ax + b| ? c"
            read -p "a: " a
            read -p "b: " b
            read -p "c: " c
            read -p "Operator (> < >= <=): " op
            if ! is_num "$a" || ! is_num "$b" || ! is_num "$c"; then
                echo -e "${RED}Invalid coefficients.${NC}"; return
            fi
            if [[ ! "$op" =~ ^(>|<|>=|<=)$ ]]; then
                echo -e "${RED}Invalid comparison operator.${NC}"; return
            fi
            local absolute_b
            absolute_b=$(awk -v b="$b" 'BEGIN { print b < 0 ? -b : b }')
            if is_zero "$a"; then
                if compare_numeric "$absolute_b" "$op" "$c"; then
                    echo -e "${GREEN}Solution: All real numbers${NC}"
                else
                    echo -e "${GREEN}Solution: No solution${NC}"
                fi
                return
            fi
            if awk -v c="$c" 'BEGIN { exit !(c < 0) }'; then
                if [[ "$op" == ">" || "$op" == ">=" ]]; then
                    echo -e "${GREEN}Solution: All real numbers${NC}"
                else
                    echo -e "${GREEN}Solution: No solution${NC}"
                fi
                return
            fi
            local root1 root2 temp
            root1=$(awk -v a="$a" -v b="$b" -v c="$c" 'BEGIN { printf "%.17g", (-c-b)/a }')
            root2=$(awk -v a="$a" -v b="$b" -v c="$c" 'BEGIN { printf "%.17g", (c-b)/a }')
            if awk -v x1="$root1" -v x2="$root2" 'BEGIN { exit !(x1 > x2) }'; then
                temp=$root1; root1=$root2; root2=$temp
            fi
            if is_zero "$c"; then
                case "$op" in
                    ">") echo -e "${GREEN}Solution: x ≠ $(format_result "$root1")${NC}" ;;
                    ">=") echo -e "${GREEN}Solution: All real numbers${NC}" ;;
                    "<") echo -e "${GREEN}Solution: No solution${NC}" ;;
                    "<=") echo -e "${GREEN}Solution: x = $(format_result "$root1")${NC}" ;;
                esac
            else
                case "$op" in
                    ">") echo -e "${GREEN}Solution: x < $(format_result "$root1") or x > $(format_result "$root2")${NC}" ;;
                    ">=") echo -e "${GREEN}Solution: x ≤ $(format_result "$root1") or x ≥ $(format_result "$root2")${NC}" ;;
                    "<") echo -e "${GREEN}Solution: $(format_result "$root1") < x < $(format_result "$root2")${NC}" ;;
                    "<=") echo -e "${GREEN}Solution: $(format_result "$root1") ≤ x ≤ $(format_result "$root2")${NC}" ;;
                esac
            fi
            ;;
        *) echo -e "${RED}Invalid option.${NC}" ;;
    esac
    read -p " Solve another inequality? (y/n): " again
    [[ "${again,,}" == "y" ]] && { solve_inequality; return; }
}

# --- Easter Egg ---
show_easter_egg() {
    local type=$1
    clear
    case $type in
        "itachi")
            echo -e "${RED}"
            echo -e "          .▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄.          "
            echo -e "       ▄▀▀               ▀▀▄       "
            echo -e "     ▄▀                     ▀▄     "
            echo -e "    █     ▄▄▄         ▄▄▄     █    "
            echo -e "   █    ▄▀   ▀▄     ▄▀   ▀▄    █   "
            echo -e "  █    █   ▄   █   █   ▄   █    █  "
            echo -e "  █    █  █ █  █   █  █ █  █    █  "
            echo -e "  █    █   ▀   █   █   ▀   █    █  "
            echo -e "   █    ▀▄   ▄▀     ▀▄   ▄▀    █   "
            echo -e "    █     ▀▀▀         ▀▀▀     █    "
            echo -e "     ▀▄                     ▄▀     "
            echo -e "       ▀▄▄               ▄▄▀       "
            echo -e "          ▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀          ${NC}"
            echo -e "${WHITE}      You are under my Genjutsu...${NC}"
            echo -e "${RED}       - Itachi Sensei 17 -        ${NC}"
            ;;
        "assassin")
            echo -e "${WHITE}"
            echo -e "               /\\                "
            echo -e "              /  \\               "
            echo -e "             /    \\              "
            echo -e "            /      \\             "
            echo -e "           /   /\\   \\            "
            echo -e "          /   /  \\   \\           "
            echo -e "         /   /    \\   \\          "
            echo -e "        /   /      \\   \\         "
            echo -e "       /___/        \\___\\        "
            echo -e "      (__________________)        ${NC}"
            echo -e "${CYAN}   Nothing is true, everything is permitted.${NC}"
            ;;
        "templar")
            echo -e "${RED}"
            echo -e "               _|_               "
            echo -e "              |   |              "
            echo -e "           ___|   |___           "
            echo -e "          |           |          "
            echo -e "          |___     ___|          "
            echo -e "              |   |              "
            echo -e "              |___|              ${NC}"
            echo -e "${WHITE}     May the Father of Understanding  ${NC}"
            echo -e "${WHITE}            guide us...               ${NC}"
            ;;
    esac
    echo -e ""
    sleep 2
    show_header
}

# --- Main Logic ---
main() {
    if ! check_dependencies || ! initialize_history; then
        return 1
    fi
    startup
    show_header

    while true; do
        echo -ne "  ${MAGENTA}λ${NC} ${CYAN}VALTY > ${NC}"
        if ! IFS= read -r input; then
            shutdown
            break
        fi

        if [[ "$input" == "q" ]]; then
            shutdown; break
        elif [[ "$input" == "m" ]]; then
            show_manual; continue
        elif [[ "$input" == "u" ]]; then
            show_unit_converter; continue
        elif [[ "$input" == "y" ]]; then
            show_history; continue
        elif [[ "$input" == "l" ]]; then
            show_header; continue
        elif [[ "$input" == "k" ]]; then
            show_credits; continue
        elif [[ "$input" == "e" ]]; then
            show_equation_solver; continue
        elif [[ "$input" == "v" ]]; then
            manage_variables; continue
        # Direct Chapter Jumps (Fluent Shortcuts)
        elif [[ "$input" =~ ^e[1-5]$ ]]; then
            case ${input:1} in
                1) solve_ch1 ;; 2) solve_ch2 ;; 3) solve_ch3 ;; 4) solve_ch4 ;; 5) solve_modern ;;
            esac
            show_header; continue
        elif [[ "$input" == "s" ]]; then
            settings_menu
            show_header; continue
        elif [[ "$input" == "itachi" || "$input" == "sharingan" ]]; then
            show_easter_egg "itachi"; continue
        elif [[ "$input" == "assassin" ]]; then
            show_easter_egg "assassin"; continue
        elif [[ "$input" == "templar" ]]; then
            show_easter_egg "templar"; continue
        elif [[ -z "$input" ]]; then
            continue
        else
            calculate "$input"
        fi
        echo -e "${CYAN}------------------------------------------${NC}"
    done
}

# --- Periodic Table Viewer ---
periodic_table_viewer() {
    while true; do
        clear
        echo -e "${GREEN}=========================================="
        echo "       PERIODIC TABLE VIEWER"
        echo -e "==========================================${NC}"
        echo "[1] Search by Symbol (e.g., Fe)"
        echo "[2] Search by Name (e.g., Iron)"
        echo "[3] Search by Atomic Number"
        echo "[4] Browse All Elements"
        echo "[0] Back to Chemistry Menu"
        echo "------------------------------------------"
        read -p "Select Option: " pt_choice
        
        case $pt_choice in
            1)
                read -p "Enter element symbol: " sym
                sym=$(echo "$sym" | sed 's/\b\(.\)/\u\1/g')
                local found=false
                for atomic_num in "${!ELEMENT_DATA[@]}"; do
                    IFS='|' read -r name symbol mass category phase <<< "${ELEMENT_DATA[$atomic_num]}"
                    if [[ "${symbol,,}" == "${sym,,}" ]]; then
                        echo ""
                        echo "Atomic Number: $atomic_num"
                        echo "Name: $name"
                        echo "Symbol: $symbol"
                        echo "Atomic Mass: $mass u"
                        echo "Category: $category"
                        echo "Phase at STP: $phase"
                        found=true
                        break
                    fi
                done
                if [[ "$found" == "false" ]]; then
                    echo "Element '$sym' not found."
                fi
                read -p "Press Enter to continue..."
                ;;
            2)
                read -p "Enter element name: " ename
                ename=$(echo "$ename" | sed 's/\b\(.\)/\u\1/g')
                local found=false
                for atomic_num in "${!ELEMENT_DATA[@]}"; do
                    IFS='|' read -r name symbol mass category phase <<< "${ELEMENT_DATA[$atomic_num]}"
                    if [[ "${name,,}" == "${ename,,}" ]]; then
                        echo ""
                        echo "Atomic Number: $atomic_num"
                        echo "Name: $name"
                        echo "Symbol: $symbol"
                        echo "Atomic Mass: $mass u"
                        echo "Category: $category"
                        echo "Phase at STP: $phase"
                        found=true
                        break
                    fi
                done
                if [[ "$found" == "false" ]]; then
                    echo "Element '$ename' not found."
                fi
                read -p "Press Enter to continue..."
                ;;
            3)
                read -p "Enter atomic number: " anum
                if [[ "$anum" =~ ^[0-9]+$ ]] && [[ -n "${ELEMENT_DATA[$anum]}" ]]; then
                    IFS='|' read -r name symbol mass category phase <<< "${ELEMENT_DATA[$anum]}"
                    echo ""
                    echo "Atomic Number: $anum"
                    echo "Name: $name"
                    echo "Symbol: $symbol"
                    echo "Atomic Mass: $mass u"
                    echo "Category: $category"
                    echo "Phase at STP: $phase"
                else
                    echo "Invalid atomic number or element not found."
                fi
                read -p "Press Enter to continue..."
                ;;
            4)
                clear
                echo "=== Periodic Table (All 118 Elements) ==="
                echo "No. | Sym | Name             | Mass      | Category"
                echo "----+-----+------------------+-----------+------------------"
                for atomic_num in $(seq 1 118); do
                    if [[ -n "${ELEMENT_DATA[$atomic_num]}" ]]; then
                        IFS='|' read -r name symbol mass category phase <<< "${ELEMENT_DATA[$atomic_num]}"
                        printf "%3d | %3s | %-16s | %9s | %s\n" "$atomic_num" "$symbol" "$name" "$mass" "$category"
                    fi
                done
                read -p "Press Enter to continue..."
                ;;
            0) return ;;
            *) echo "Invalid option."; sleep 1 ;;
        esac
    done
}

# Element data: Atomic Number -> "Name|Symbol|Mass|Category|Phase"
declare -A ELEMENT_DATA=(
    [1]="Hydrogen|H|1.008|Nonmetal|Gas"
    [2]="Helium|He|4.0026|Noble Gas|Gas"
    [3]="Lithium|Li|6.94|Alkali Metal|Solid"
    [4]="Beryllium|Be|9.0122|Alkaline Earth|Solid"
    [5]="Boron|B|10.81|Metalloid|Solid"
    [6]="Carbon|C|12.011|Nonmetal|Solid"
    [7]="Nitrogen|N|14.007|Nonmetal|Gas"
    [8]="Oxygen|O|15.999|Nonmetal|Gas"
    [9]="Fluorine|F|18.998|Halogen|Gas"
    [10]="Neon|Ne|20.180|Noble Gas|Gas"
    [11]="Sodium|Na|22.990|Alkali Metal|Solid"
    [12]="Magnesium|Mg|24.305|Alkaline Earth|Solid"
    [13]="Aluminum|Al|26.982|Post-transition|Solid"
    [14]="Silicon|Si|28.085|Metalloid|Solid"
    [15]="Phosphorus|P|30.974|Nonmetal|Solid"
    [16]="Sulfur|S|32.06|Nonmetal|Solid"
    [17]="Chlorine|Cl|35.45|Halogen|Gas"
    [18]="Argon|Ar|39.948|Noble Gas|Gas"
    [19]="Potassium|K|39.098|Alkali Metal|Solid"
    [20]="Calcium|Ca|40.078|Alkaline Earth|Solid"
    [21]="Scandium|Sc|44.956|Transition|Solid"
    [22]="Titanium|Ti|47.867|Transition|Solid"
    [23]="Vanadium|V|50.942|Transition|Solid"
    [24]="Chromium|Cr|51.996|Transition|Solid"
    [25]="Manganese|Mn|54.938|Transition|Solid"
    [26]="Iron|Fe|55.845|Transition|Solid"
    [27]="Cobalt|Co|58.933|Transition|Solid"
    [28]="Nickel|Ni|58.693|Transition|Solid"
    [29]="Copper|Cu|63.546|Transition|Solid"
    [30]="Zinc|Zn|65.38|Transition|Solid"
    [31]="Gallium|Ga|69.723|Post-transition|Solid"
    [32]="Germanium|Ge|72.630|Metalloid|Solid"
    [33]="Arsenic|As|74.922|Metalloid|Solid"
    [34]="Selenium|Se|78.971|Nonmetal|Solid"
    [35]="Bromine|Br|79.904|Halogen|Liquid"
    [36]="Krypton|Kr|83.798|Noble Gas|Gas"
    [37]="Rubidium|Rb|85.468|Alkali Metal|Solid"
    [38]="Strontium|Sr|87.62|Alkaline Earth|Solid"
    [39]="Yttrium|Y|88.906|Transition|Solid"
    [40]="Zirconium|Zr|91.224|Transition|Solid"
    [41]="Niobium|Nb|92.906|Transition|Solid"
    [42]="Molybdenum|Mo|95.95|Transition|Solid"
    [43]="Technetium|Tc|98|Transition|Solid"
    [44]="Ruthenium|Ru|101.07|Transition|Solid"
    [45]="Rhodium|Rh|102.91|Transition|Solid"
    [46]="Palladium|Pd|106.42|Transition|Solid"
    [47]="Silver|Ag|107.87|Transition|Solid"
    [48]="Cadmium|Cd|112.41|Transition|Solid"
    [49]="Indium|In|114.82|Post-transition|Solid"
    [50]="Tin|Sn|118.71|Post-transition|Solid"
    [51]="Antimony|Sb|121.76|Metalloid|Solid"
    [52]="Tellurium|Te|127.60|Metalloid|Solid"
    [53]="Iodine|I|126.90|Halogen|Solid"
    [54]="Xenon|Xe|131.29|Noble Gas|Gas"
    [55]="Cesium|Cs|132.91|Alkali Metal|Solid"
    [56]="Barium|Ba|137.33|Alkaline Earth|Solid"
    [57]="Lanthanum|La|138.91|Lanthanide|Solid"
    [58]="Cerium|Ce|140.12|Lanthanide|Solid"
    [59]="Praseodymium|Pr|140.91|Lanthanide|Solid"
    [60]="Neodymium|Nd|144.24|Lanthanide|Solid"
    [61]="Promethium|Pm|145|Lanthanide|Solid"
    [62]="Samarium|Sm|150.36|Lanthanide|Solid"
    [63]="Europium|Eu|151.96|Lanthanide|Solid"
    [64]="Gadolinium|Gd|157.25|Lanthanide|Solid"
    [65]="Terbium|Tb|158.93|Lanthanide|Solid"
    [66]="Dysprosium|Dy|162.50|Lanthanide|Solid"
    [67]="Holmium|Ho|164.93|Lanthanide|Solid"
    [68]="Erbium|Er|167.26|Lanthanide|Solid"
    [69]="Thulium|Tm|168.93|Lanthanide|Solid"
    [70]="Ytterbium|Yb|173.05|Lanthanide|Solid"
    [71]="Lutetium|Lu|174.97|Lanthanide|Solid"
    [72]="Hafnium|Hf|178.49|Transition|Solid"
    [73]="Tantalum|Ta|180.95|Transition|Solid"
    [74]="Tungsten|W|183.84|Transition|Solid"
    [75]="Rhenium|Re|186.21|Transition|Solid"
    [76]="Osmium|Os|190.23|Transition|Solid"
    [77]="Iridium|Ir|192.22|Transition|Solid"
    [78]="Platinum|Pt|195.08|Transition|Solid"
    [79]="Gold|Au|196.97|Transition|Solid"
    [80]="Mercury|Hg|200.59|Transition|Liquid"
    [81]="Thallium|Tl|204.38|Post-transition|Solid"
    [82]="Lead|Pb|207.2|Post-transition|Solid"
    [83]="Bismuth|Bi|208.98|Post-transition|Solid"
    [84]="Polonium|Po|209|Post-transition|Solid"
    [85]="Astatine|At|210|Halogen|Solid"
    [86]="Radon|Rn|222|Noble Gas|Gas"
    [87]="Francium|Fr|223|Alkali Metal|Solid"
    [88]="Radium|Ra|226|Alkaline Earth|Solid"
    [89]="Actinium|Ac|227|Actinide|Solid"
    [90]="Thorium|Th|232.04|Actinide|Solid"
    [91]="Protactinium|Pa|231.04|Actinide|Solid"
    [92]="Uranium|U|238.03|Actinide|Solid"
    [93]="Neptunium|Np|237|Actinide|Solid"
    [94]="Plutonium|Pu|244|Actinide|Solid"
    [95]="Americium|Am|243|Actinide|Solid"
    [96]="Curium|Cm|247|Actinide|Solid"
    [97]="Berkelium|Bk|247|Actinide|Solid"
    [98]="Californium|Cf|251|Actinide|Solid"
    [99]="Einsteinium|Es|252|Actinide|Solid"
    [100]="Fermium|Fm|257|Actinide|Solid"
    [101]="Mendelevium|Md|258|Actinide|Solid"
    [102]="Nobelium|No|259|Actinide|Solid"
    [103]="Lawrencium|Lr|262|Actinide|Solid"
    [104]="Rutherfordium|Rf|267|Transition|Solid"
    [105]="Dubnium|Db|268|Transition|Solid"
    [106]="Seaborgium|Sg|271|Transition|Solid"
    [107]="Bohrium|Bh|272|Transition|Solid"
    [108]="Hassium|Hs|270|Transition|Solid"
    [109]="Meitnerium|Mt|276|Unknown|Solid"
    [110]="Darmstadtium|Ds|281|Unknown|Solid"
    [111]="Roentgenium|Rg|280|Unknown|Solid"
    [112]="Copernicium|Cn|285|Transition|Solid"
    [113]="Nihonium|Nh|284|Unknown|Solid"
    [114]="Flerovium|Fl|289|Post-transition|Solid"
    [115]="Moscovium|Mc|288|Unknown|Solid"
    [116]="Livermorium|Lv|293|Unknown|Solid"
    [117]="Tennessine|Ts|294|Unknown|Solid"
    [118]="Oganesson|Og|294|Noble Gas|Solid"
)

if [[ "${BASH_SOURCE[0]}" == "$0" && "${VALTY_TEST_MODE:-0}" != "1" ]]; then
    main
fi
