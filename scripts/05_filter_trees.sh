#!/bin/bash
#===================================================
# STEP 5: FILTER TREES BASED ON DISTANCE METRICS
#===================================================
source config.sh

STATS="$OUTDIR/4_selection/stats/scores.tsv"
TREE_DIR="$OUTDIR/3_fasttrees"
ALIGN_DIR="$OUTDIR/2_trimmed_alignments"

OUT_TREE_DIR="$OUTDIR/4_selection/FastTrees"
OUT_ALIGN_DIR="$OUTDIR/4_selection/trimmed_alignments"
LOG_DIR="$OUTDIR/6_logs"

mkdir -p "$OUT_TREE_DIR" "$OUT_ALIGN_DIR" "$LOG_DIR"

FILTERED_LIST="$OUTDIR/4_selection/stats/selected_genes.txt"

#---------------------------------------
# Step 0: Header message
#---------------------------------------
echo "=======================================" | tee -a "$LOGFILE"
echo "STEP 5: Filtering trees based on distance metrics" | tee -a "$LOGFILE"
echo "Min distance cutoff: $MIN_TREE_DIST" | tee -a "$LOGFILE"
echo "Upper percentile: $TREE_UPPER_PERCENTILE" | tee -a "$LOGFILE"
echo "---------------------------------------" | tee -a "$LOGFILE"

#---------------------------------------
# Step 1: Extract distances from stats
#---------------------------------------
cut -f1,4 "$STATS" | tail -n +2 > "$LOG_DIR/distances.tsv"

#---------------------------------------
# Step 2: Remove near-zero trees
#---------------------------------------
awk -v min="$MIN_TREE_DIST" '$2 >= min' "$LOG_DIR/distances.tsv" > "$LOG_DIR/distances.filtered.tsv"

# Count trees below min
NUM_BELOW_MIN=$(awk -v min="$MIN_TREE_DIST" '$2 < min' "$LOG_DIR/distances.tsv" | wc -l)
echo "Trees below min distance ($MIN_TREE_DIST): $NUM_BELOW_MIN" | tee -a "$LOGFILE"

#---------------------------------------
# Step 3: Compute percentile cutoff for upper distance
#---------------------------------------
cut -f2 "$LOG_DIR/distances.filtered.tsv" | sort -n > "$LOG_DIR/dist_values.txt"
TOTAL=$(wc -l < "$LOG_DIR/dist_values.txt")

if [ "$TOTAL" -eq 0 ]; then
    echo "ERROR: No trees passed MIN_TREE_DIST filter" | tee -a "$LOGFILE"
    exit 1
fi

CUTOFF_INDEX=$(( TOTAL * TREE_UPPER_PERCENTILE / 100 ))
if [ "$CUTOFF_INDEX" -lt 1 ]; then
    CUTOFF_INDEX=1
fi

MAX_DIST=$(awk -v idx="$CUTOFF_INDEX" 'NR==idx {print $1}' "$LOG_DIR/dist_values.txt")
echo "Computed max distance cutoff (percentile $TREE_UPPER_PERCENTILE): $MAX_DIST" | tee -a "$LOGFILE"

# Count trees above max
NUM_ABOVE_MAX=$(awk -v max="$MAX_DIST" '$2 > max' "$LOG_DIR/distances.tsv" | wc -l)
echo "Trees above max distance ($MAX_DIST): $NUM_ABOVE_MAX" | tee -a "$LOGFILE"

#---------------------------------------
# Step 4: Select genes within min-max range
#---------------------------------------
awk -v min="$MIN_TREE_DIST" -v max="$MAX_DIST" '
$2 >= min && $2 <= max {print $1}
' "$LOG_DIR/distances.tsv" > "$FILTERED_LIST"

NUM_SELECTED=$(wc -l < "$FILTERED_LIST")
echo "Selected genes: $NUM_SELECTED" | tee -a "$LOGFILE"

#---------------------------------------
# Step 5: Copy trees and alignments
#---------------------------------------
while read gene; do
    tree="$TREE_DIR/${gene}.tree"
    aln="$ALIGN_DIR/${gene}.trim.fasta"

    [ -f "$tree" ] && cp "$tree" "$OUT_TREE_DIR/"
    [ -f "$aln" ] && cp "$aln" "$OUT_ALIGN_DIR/"
done < "$FILTERED_LIST"

#---------------------------------------
# Step 6: Summary
#---------------------------------------
echo "Filtering complete." | tee -a "$LOGFILE"
echo "Trees copied to: $OUT_TREE_DIR" | tee -a "$LOGFILE"
echo "Alignments copied to: $OUT_ALIGN_DIR" | tee -a "$LOGFILE"
echo "=======================================" | tee -a "$LOGFILE"
