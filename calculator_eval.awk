BEGIN {
    pi = 3.14159265358979323846
    if ((getline source) <= 0) {
        print "ERROR:INVALID_EXPRESSION"
        exit 1
    }

    tokenize(source)
    if (error == "") {
        cursor = 1
        result = parse_expression()
        if (error == "" && cursor <= token_count)
            set_error("INVALID_EXPRESSION")
        if (error == "" && !is_finite(result))
            set_error("OVERFLOW")
    }

    if (error != "") {
        print "ERROR:" error
        exit 1
    }
    printf "%.17g\n", result
}

function set_error(message) {
    if (error == "")
        error = message
}

function tokenize(source,    i, start, number_start, ch, digits, name) {
    i = 1
    while (i <= length(source) && error == "") {
        ch = substr(source, i, 1)
        if (ch ~ /[[:space:]]/) {
            i++
            continue
        }

        if (ch ~ /[0-9.]/) {
            number_start = i
            digits = 0
            while (substr(source, i, 1) ~ /[0-9]/) {
                digits++
                i++
            }
            if (substr(source, i, 1) == ".") {
                i++
                while (substr(source, i, 1) ~ /[0-9]/) {
                    digits++
                    i++
                }
            }
            if (digits == 0) {
                set_error("INVALID_EXPRESSION")
                return
            }
            if (tolower(substr(source, i, 1)) == "e") {
                i++
                if (substr(source, i, 1) == "+" || substr(source, i, 1) == "-")
                    i++
                start = i
                while (substr(source, i, 1) ~ /[0-9]/)
                    i++
                if (i == start) {
                    set_error("INVALID_EXPRESSION")
                    return
                }
            }
            token[++token_count] = substr(source, number_start, i - number_start)
            token_type[token_count] = "number"
            continue
        }

        if (ch ~ /[A-Za-z_]/) {
            start = i
            while (substr(source, i, 1) ~ /[A-Za-z_]/)
                i++
            name = substr(source, start, i - start)
            if (!is_function(name)) {
                while (substr(source, i, 1) ~ /[0-9]/)
                    i++
                name = substr(source, start, i - start)
            }
            token[++token_count] = name
            token_type[token_count] = (name == "v" ? "operator" : "name")
            continue
        }

        if (ch ~ /[()+*\/^,-]/) {
            token[++token_count] = ch
            token_type[token_count] = (ch == "(" || ch == ")" || ch == "," ? ch : "operator")
            i++
            continue
        }

        set_error("INVALID_EXPRESSION")
    }
}

function parse_expression(    value, rhs, operator) {
    value = parse_term()
    while (error == "" && (token[cursor] == "+" || token[cursor] == "-")) {
        operator = token[cursor++]
        rhs = parse_term()
        if (operator == "+")
            value += rhs
        else
            value -= rhs
        if (!is_finite(value))
            set_error("OVERFLOW")
    }
    return value
}

function parse_term(    value, rhs, operator, multiplier) {
    value = parse_unary()
    while (error == "") {
        operator = token[cursor]
        if (operator == "*" || operator == "/") {
            cursor++
            rhs = parse_unary()
            if (operator == "/" && rhs == 0) {
                set_error("DIVISION_BY_ZERO")
                return 0
            }
            value = (operator == "*" ? value * rhs : value / rhs)
        } else if (operator == "v") {
            cursor++
            rhs = parse_unary()
            if (rhs == 0) {
                set_error("DIVISION_BY_ZERO")
                return 0
            }
            value = calculate_power(value, 1 / rhs)
        } else if (token_type[cursor] == "name" && cursor > 1 &&
                   token_type[cursor - 1] == "number" &&
                   (multiplier = unit_multiplier(token[cursor])) != 0) {
            value *= multiplier
            cursor++
        } else if (starts_primary(cursor)) {
            rhs = parse_unary()
            value *= rhs
        } else {
            break
        }
        if (!is_finite(value))
            set_error("OVERFLOW")
    }
    return value
}

function parse_unary(    operator) {
    if (token[cursor] == "+" || token[cursor] == "-") {
        operator = token[cursor++]
        if (operator == "-")
            return -parse_unary()
        return parse_unary()
    }
    return parse_power()
}

function parse_power(    value, exponent) {
    value = parse_primary()
    if (error == "" && token[cursor] == "^") {
        cursor++
        exponent = parse_unary()
        value = calculate_power(value, exponent)
    }
    return value
}

function parse_primary(    value, name, lowered) {
    if (token_type[cursor] == "number") {
        value = token[cursor++]
        return value + 0
    }

    if (token[cursor] == "(") {
        cursor++
        value = parse_expression()
        if (token[cursor] != ")")
            set_error("INVALID_EXPRESSION")
        else
            cursor++
        return value
    }

    if (token_type[cursor] == "name") {
        name = token[cursor++]
        if (is_function(name))
            return parse_function(name)
        if (name == "F")
            return constant_value(name)
        if (is_variable(name))
            return variable_value(name)
        lowered = tolower(name)
        if (is_constant(name))
            return constant_value(name)
        if (lowered == "pi")
            return pi
        if (lowered == "e")
            return exp(1)
        if (lowered == "ans")
            return answer + 0
        set_error("UNKNOWN_IDENTIFIER")
        return 0
    }

    set_error("INVALID_EXPRESSION")
    return 0
}

function parse_function(name,    first, second, argument_count) {
    name = tolower(name)
    if (token[cursor] == "(") {
        cursor++
        first = parse_expression()
        argument_count = 1
        if (token[cursor] == ",") {
            cursor++
            second = parse_expression()
            argument_count = 2
        }
        if (token[cursor] != ")")
            set_error("INVALID_EXPRESSION")
        else
            cursor++
    } else {
        first = parse_unary()
        argument_count = 1
    }
    if (error != "")
        return 0

    if (name == "sin" || name == "cos" || name == "tan") {
        if (angle_mode == "deg")
            first *= pi / 180
        else if (angle_mode == "grad")
            first *= pi / 200
        if (name == "sin")
            return sin(first)
        if (name == "cos")
            return cos(first)
        if (absolute(cos(first)) < 1e-14) {
            set_error("TAN_UNDEFINED")
            return 0
        }
        return sin(first) / cos(first)
    }

    if (name == "sqrt") {
        if (first < 0) {
            set_error("DOMAIN")
            return 0
        }
        return sqrt(first)
    }
    if (name == "ln") {
        if (first <= 0) {
            set_error("DOMAIN")
            return 0
        }
        return log(first)
    }
    if (name == "log") {
        if (first <= 0 || (argument_count == 2 && (second <= 0 || second == 1))) {
            set_error("DOMAIN")
            return 0
        }
        if (argument_count == 2)
            return log(second) / log(first)
        return log(first) / log(10)
    }
    if (name == "exp")
        return exp(first)
    if (name == "abs")
        return abs(first)
    if (name == "root") {
        if (argument_count != 2 || second == 0) {
            set_error(argument_count == 2 ? "DIVISION_BY_ZERO" : "INVALID_EXPRESSION")
            return 0
        }
        return calculate_power(second, 1 / first)
    }
    set_error("UNKNOWN_IDENTIFIER")
    return 0
}

function calculate_power(base, exponent,    denominator, numerator, magnitude) {
    if (base == 0 && exponent < 0) {
        set_error("DIVISION_BY_ZERO")
        return 0
    }
    if (base == 0 && exponent == 0)
        return 1

    if (base < 0 && exponent != int(exponent)) {
        for (denominator = 1; denominator <= 999; denominator += 2) {
            numerator = exponent * denominator
            if (absolute(numerator - int(numerator)) < 1e-10) {
                magnitude = (-base) ^ exponent
                if (int(numerator) % 2)
                    magnitude = -magnitude
                return magnitude
            }
        }
        set_error("DOMAIN")
        return 0
    }
    if (base < 0 && int(exponent) % 2)
        return -((-base) ^ exponent)
    return base ^ exponent
}

function starts_primary(position) {
    return token_type[position] == "number" || token_type[position] == "name" || token[position] == "("
}

function is_function(name) {
    name = tolower(name)
    return name == "sin" || name == "cos" || name == "tan" ||
           name == "sqrt" || name == "ln" || name == "log" ||
           name == "exp" || name == "abs" || name == "root"
}

function is_variable(name) {
    return name == "A" || name == "B" || name == "C" || name == "D" ||
           name == "E" || name == "F" || name == "x" || name == "y" ||
           name == "M"
}

function variable_value(name) {
    if (name == "A") return var_A + 0
    if (name == "B") return var_B + 0
    if (name == "C") return var_C + 0
    if (name == "D") return var_D + 0
    if (name == "E") return var_E + 0
    if (name == "F") return var_F + 0
    if (name == "x") return var_x + 0
    if (name == "y") return var_y + 0
    return var_M + 0
}

function is_constant(name) {
    return name == "c" || name == "G" || name == "h" || name == "qe" ||
           name == "Na" || name == "kb" || name == "mu0" || name == "eps0" ||
           name == "me" || name == "mp" || name == "mn" || name == "R" ||
           name == "F" || name == "stefan" || name == "rydberg" ||
           name == "bohr" || name == "g0" || name == "atm" || name == "Ry" ||
           name == "lambda_c"
}

function constant_value(name) {
    if (name == "c") return 2.99792458e8
    if (name == "G") return 6.67430e-11
    if (name == "h") return 6.62607015e-34
    if (name == "qe") return 1.602176634e-19
    if (name == "Na") return 6.02214076e23
    if (name == "kb") return 1.380649e-23
    if (name == "mu0") return 1.25663706212e-6
    if (name == "eps0") return 8.8541878128e-12
    if (name == "me") return 9.1093837015e-31
    if (name == "mp") return 1.67262192369e-27
    if (name == "mn") return 1.67492749804e-27
    if (name == "R") return 8.314462618
    if (name == "F") return 96485.33212
    if (name == "stefan") return 5.670374419e-8
    if (name == "rydberg") return 1.0973731568160e7
    if (name == "bohr") return 5.29177210903e-11
    if (name == "g0") return 9.80665
    if (name == "atm") return 1.01325e5
    if (name == "Ry") return 2.1798723611035e-18
    if (name == "lambda_c") return 2.42631023867e-12
    return 0
}

function unit_multiplier(name) {
    if (name == "km") return 1e3
    if (name == "cm") return 1e-2
    if (name == "mm") return 1e-3
    if (name == "kg") return 1e3
    if (name == "ton") return 1e6
    if (name == "T") return 1e12
    if (name == "G") return 1e9
    if (name == "M") return 1e6
    if (name == "k") return 1e3
    if (name == "c") return 1e-2
    if (name == "m") return 1e-3
    if (name == "u") return 1e-6
    if (name == "n") return 1e-9
    if (name == "p") return 1e-12
    if (name == "f") return 1e-15
    return 0
}

function is_finite(value) {
    return value == value && value <= 1.7976931348623157e308 &&
           value >= -1.7976931348623157e308
}

function absolute(value) {
    return value < 0 ? -value : value
}
