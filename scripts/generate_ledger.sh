#!/usr/bin/env bash
set -u

target_dir="${1:-batches}"
maintainer_id="241008661"
high_value_limit=550

[[ -d "$target_dir" ]] || { echo "Error: Missing dir $target_dir" >&2; exit 1; }

shopt -s nullglob
csv_files=("$target_dir"/*.csv)
shopt -u nullglob
(( ${#csv_files[@]} > 0 )) || { echo "Error: No CSV in $target_dir" >&2; exit 1; }

total_tx=0; approved_volume=0; total_issues=0; high_value_tx=0
declare -A cat_tx cat_approved cat_issues

for f in "${csv_files[@]}"; do
  while IFS=, read -r tx_id category status amount; do
    tx_id="${tx_id%$'\r'}"; category="${category%$'\r'}"
    status="${status%$'\r'}"; amount="${amount%$'\r'}"
    [[ -z "$tx_id" || "$tx_id" == "TX_ID" ]] && continue
    total_tx=$((total_tx + 1))
    cat_tx["$category"]=$(( ${cat_tx["$category"]:-0} + 1 ))
    if [[ "$status" == "APPROVED" ]]; then
      approved_volume=$((approved_volume + amount))
      cat_approved["$category"]=$(( ${cat_approved["$category"]:-0} + amount ))
    elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
      total_issues=$((total_issues + 1))
      cat_issues["$category"]=$(( ${cat_issues["$category"]:-0} + 1 ))
    fi
    (( amount > high_value_limit )) && high_value_tx=$((high_value_tx + 1))
  done < "$f"
done

cat <<OUT
# Payment Ledger Audit Report
-Maintainer ID: $maintainer_id
-Total Transactions: $total_tx
-Approved Volume: \$$approved_volume
-Flagged or Declined: $total_issues
-High-Value Transactions (>$high_value_limit): $high_value_tx

## Breakdown by Category
OUT

for c in "${!cat_tx[@]}"; do
  flag="CLEAR"
  (( ${cat_issues["$c"]:-0} > 0 )) && flag="REVIEW"
  printf -- "-%s: %d transactions (\$%d approved, %d issues) [%s]\n" \
    "$c" "${cat_tx["$c"]:-0}" "${cat_approved["$c"]:-0}" "${cat_issues["$c"]:-0}" "$flag"
done | sort
CARD_NUMBER=4111-2222-3333-4444
