#!/usr/bin/env bash
#
# sqrtpricex96 - Convert Uniswap V3 sqrtPriceX96 values to actual prices
# Based on: https://rareskills.io/post/uniswap-v3-sqrtpricex96
#
# Requirements: bc (for arbitrary precision math)
#

set -euo pipefail

# Check for bc
if ! command -v bc &> /dev/null; then
    echo "Error: 'bc' is required but not installed." >&2
    echo "Install with: brew install bc (macOS) or apt-get install bc (Linux)" >&2
    exit 1
fi

# Usage information
usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] <sqrtPriceX96>

Convert Uniswap V3 sqrtPriceX96 to actual token price.

OPTIONS:
    -h, --help              Show this help message
    -d0, --decimals0 NUM    Token0 decimals (default: 18)
    -d1, --decimals1 NUM    Token1 decimals (default: 18)
    -i, --invert            Invert price (token0/token1 instead of token1/token0)
    -s0, --symbol0 SYMBOL   Token0 symbol (for display)
    -s1, --symbol1 SYMBOL   Token1 symbol (for display)
    -p, --precision NUM     Output precision (default: 8)

EXAMPLES:
    # ETH:DAI pool
    $(basename "$0") 4552234755200983230583166215033
    
    # USDC:ETH pool (6 vs 18 decimals, inverted)
    $(basename "$0") -d0 6 -d1 18 -i -s0 USDC -s1 ETH 1506673274302120988651364689808458
    
    # Convert with custom precision
    $(basename "$0") -p 4 4552234755200983230583166215033

EOF
    exit 0
}

# Default values
DECIMALS0=18
DECIMALS1=18
INVERT=false
SYMBOL0=""
SYMBOL1=""
PRECISION=8

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            ;;
        -d0|--decimals0)
            DECIMALS0="$2"
            shift 2
            ;;
        -d1|--decimals1)
            DECIMALS1="$2"
            shift 2
            ;;
        -i|--invert)
            INVERT=true
            shift
            ;;
        -s0|--symbol0)
            SYMBOL0="$2"
            shift 2
            ;;
        -s1|--symbol1)
            SYMBOL1="$2"
            shift 2
            ;;
        -p|--precision)
            PRECISION="$2"
            shift 2
            ;;
        -*)
            echo "Unknown option: $1" >&2
            usage
            ;;
        *)
            SQRTPRICEX96="$1"
            shift
            ;;
    esac
done

# Validate input
if [ -z "${SQRTPRICEX96:-}" ]; then
    echo "Error: sqrtPriceX96 value required" >&2
    usage
fi

# Main conversion function
sqrtpricex96_to_price() {
    local sqrt_price_x96="$1"
    local decimals0="$2"
    local decimals1="$3"
    local invert="$4"
    local precision="$5"
    
    # Use bc for arbitrary precision calculation
    # Scale needs to be high enough for accurate division
    local calc_precision=$((precision + 20))
    
    # Step 1: Convert sqrtPriceX96 to sqrt(p) by dividing by 2^96
    # sqrt(p) = sqrtPriceX96 / 2^96
    local sqrt_price
    sqrt_price=$(bc -l << EOF
scale=${calc_precision}
${sqrt_price_x96} / (2^96)
EOF
)
    
    # Step 2: Square to get actual price
    # p = sqrt(p)^2
    local price
    price=$(bc -l << EOF
scale=${calc_precision}
${sqrt_price} * ${sqrt_price}
EOF
)
    
    # Step 3: Adjust for decimal differences
    # price = price * 10^(decimals0 - decimals1)
    local decimal_diff=$((decimals0 - decimals1))
    if [ "$decimal_diff" -ne 0 ]; then
        price=$(bc -l << EOF
scale=${calc_precision}
${price} * (10^${decimal_diff})
EOF
)
    fi
    
    # Step 4: Invert if requested
    if [ "$invert" = true ]; then
        price=$(bc -l << EOF
scale=${calc_precision}
1 / ${price}
EOF
)
    fi
    
    # Step 5: Format output with requested precision
    # Use bc for formatting to handle all edge cases (like numbers starting with .)
    local formatted
    formatted=$(bc << EOF
scale=${precision}
x = ${price}
if (x < 0) {
    print "-"
    x = -x
}
if (x < 1 && x != 0) {
    print "0"
}
x / 1
EOF
)
    
    echo "$formatted"
}

# Convert and display
PRICE=$(sqrtpricex96_to_price "$SQRTPRICEX96" "$DECIMALS0" "$DECIMALS1" "$INVERT" "$PRECISION")

# Display result
if [ -n "$SYMBOL0" ] && [ -n "$SYMBOL1" ]; then
    if [ "$INVERT" = false ]; then
        echo "1 ${SYMBOL1} = ${PRICE} ${SYMBOL0}"
    else
        echo "1 ${SYMBOL0} = ${PRICE} ${SYMBOL1}"
    fi
else
    echo "$PRICE"
fi

# Optional: Show calculation details if verbose
if [ "${VERBOSE:-false}" = true ]; then
    echo >&2
    echo "Calculation details:" >&2
    echo "  sqrtPriceX96: $SQRTPRICEX96" >&2
    echo "  Token0 decimals: $DECIMALS0" >&2
    echo "  Token1 decimals: $DECIMALS1" >&2
    echo "  Inverted: $INVERT" >&2
    echo "  Price: $PRICE" >&2
fi