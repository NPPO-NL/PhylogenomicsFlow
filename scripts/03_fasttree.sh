#!/bin/bash
source config.sh

# Directories
ALIGN_DIR="$OUTDIR/2_trimmed_alignments"
TREE_DIR="$OUTDIR/3_fasttrees"
LOG_DIR="$OUTDIR/6_logs"

mkdir -p "$TREE_DIR" "$LOG_DIR"

SUMMARY_LOG="$LOG_DIR/fasttree_summary.tsv"
echo -e "gene\tstatus" > "$SUMMARY_LOG"

process_tree() {
    file="$1"
    gene=$(basename "$file" .trim.fasta)

    treefile="$TREE_DIR/${gene}.tree"

    # Run FastTree
    FastTree -lg -gamma "$file" > "$treefile" 2>/dev/null

    # Check output
    if [ -s "$treefile" ]; then
        echo -e "${gene}\tOK" >> "$SUMMARY_LOG"
    else
        echo -e "${gene}\tFAILED" >> "$SUMMARY_LOG"
        rm -f "$treefile"
    fi
}

export -f process_tree
export TREE_DIR SUMMARY_LOG

# Run in parallel
find "$ALIGN_DIR" -name "*.trim.fasta" | parallel -j "$THREADS" process_tree {}

echo "FastTree complete."
echo "Trees generated: $(ls $TREE_DIR | wc -l)"
echo "Summary log: $SUMMARY_LOG"
