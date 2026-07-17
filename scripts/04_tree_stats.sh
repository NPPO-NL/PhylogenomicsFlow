#!/bin/bash
source config.sh


# Directories
TREE_DIR="$OUTDIR/3_fasttrees"
STATS_DIR="$OUTDIR/4_selection/stats"
LOG_DIR="$OUTDIR/6_logs"

mkdir -p "$STATS_DIR" "$LOG_DIR"

OUTPUT="$STATS_DIR/scores.tsv"

# Header
echo -e "gene\tleaves\tdichotomies\tmax_pairwise_dist" > "$OUTPUT"

process_tree() {
    tree="$1"
    gene=$(basename "$tree" .tree)

    # Extract stats
    stats=$(nw_stats "$tree")

    leaves=$(echo "$stats" | grep "#leaves" | cut -d ':' -f2 | xargs)
    dich=$(echo "$stats" | grep "#dichotomies" | cut -d ':' -f2 | xargs)

    # Max pairwise distance
    maxdist=$(nw_distance "$tree" | sort -nr | head -n 1)

    # Fallbacks (avoid empty values)
    leaves=${leaves:-NA}
    dich=${dich:-NA}
    maxdist=${maxdist:-NA}

    echo -e "${gene}\t${leaves}\t${dich}\t${maxdist}"
}

export -f process_tree

# Parallel execution
find "$TREE_DIR" -name "*.tree" | parallel -j "$THREADS" process_tree {} >> "$OUTPUT"

echo "Tree stats completed."
echo "Output: $OUTPUT"
echo "Number of trees processed: $(($(wc -l < "$OUTPUT") - 1))"
