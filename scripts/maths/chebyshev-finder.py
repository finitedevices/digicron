import sys
import mpmath as mp
import re

mp.mp.dps = 12

if len(sys.argv) < 2:
    print("Please provide function to use as argument")

    sys.exit(1)

match sys.argv[1]:
    case "exp":
        function = mp.exp
        function_range = (-(mp.ln(10) / mp.mpf(2)), mp.ln(10) / mp.mpf(2))
        terms = 9

    case "ln":
        function = mp.ln
        function_range = (mp.mpf(1) / mp.sqrt(2), mp.sqrt(2))
        terms = 8

    case "cos":
        function = mp.cos
        function_range = (mp.mpf(0), mp.pi)
        terms = 9

    case "asin":
        function = mp.asin
        function_range = (mp.mpf(0), mp.mpf(1) / mp.sqrt(2))
        terms = 10

    case _:
        print("Unknown function:", sys.argv[1])

        sys.exit(1)

coeffs, error = mp.chebyfit(
    function,
    function_range,
    terms,
    error=True
)

# Reverse coefficients so smallest coefficient (of X ^ 0) is first
coeffs = list(reversed(coeffs))

print("Coefficients:", coeffs)
print("Maximum error:", error)

for coeff in coeffs:
    # Convert each coefficient to scientific format and output assembly-format
    # code that represents the float's value

    string = f"{coeff:+1.11E}"
    line = "\t!byte\t"
    mneg = string[0] == "-"
    eneg = string[15] == "-"
    digits = re.sub(r"\D", "", string)
    status = "$00\t\t"

    if mneg and eneg:
        status = "FLOAT_S_MNEG | FLOAT_S_ENEG\t"
    elif mneg:
        status = "FLOAT_S_MNEG\t"
    elif eneg:
        status = "FLOAT_S_ENEG\t"

    for i in range(0, 14, 2):
        line += f"${digits[i]}{digits[i + 1]}, "

    print(line + status + "; " + mp.nstr(coeff, 8, strip_zeros=True))