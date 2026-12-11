#!/bin/bash

CSV_FILE="batches/payments.csv"
LIMIT=550

if [ ! -f "$CSV_FILE" ]; then
    echo "ERROR: Payments file not found!"
    exit 1
fi

echo "Starting Payment Ledger Validation..."
echo "High Value Limit: $LIMIT USD"
echo "-----------------------------------"

awk -F',' -v limit="$LIMIT" '
NR == 1 { next }

{
    if ($3 > limit && $4 == "USD") {
        print "HIGH VALUE: " $1 " - $" $3
    }

    if ($5 != "COMPLETED" && $5 != "PENDING") {
        print "INVALID STATUS: " $1
    }
}

END {
    print "-----------------------------------"
    print "Ledger validation completed."
}
' "$CSV_FILE"
