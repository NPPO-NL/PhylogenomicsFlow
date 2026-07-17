#!/bin/bash
set -e

#==========================
# PIPELINE: PHILOGENOMICS
#==========================
source config.sh

# Create folder structure
mkdir -p $OUTDIR/{1_alignments,2_trimmed_alignments,3_fasttrees,4_selection,5_final_trees,6_logs}

# Start fresh log
echo "Pipeline started: $(date)" > "$LOGFILE"

#------------------------------------------
# STEP 1: Align sequences
#------------------------------------------
echo "=== STEP 1: Align sequences ===" | tee -a "$LOGFILE"
bash scripts/01_align.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 2: Trim + QC
#------------------------------------------
echo "=== STEP 2: Trim + QC ===" | tee -a "$LOGFILE"
bash scripts/02_trim_filter.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 3: Build gene trees (FastTree)
#------------------------------------------
echo "=== STEP 3: Build gene trees (FastTree) ===" | tee -a "$LOGFILE"
bash scripts/03_fasttree.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 4: Tree statistics
#------------------------------------------
echo "=== STEP 4: Tree statistics ===" | tee -a "$LOGFILE"
bash scripts/04_tree_stats.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 5: Filter trees based on stats
#------------------------------------------
echo "=== STEP 5: Filter trees ===" | tee -a "$LOGFILE"
bash scripts/05_filter_trees.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 6: Build ASTRAL species tree
#------------------------------------------
echo "=== STEP 6: ASTRAL species tree ===" | tee -a "$LOGFILE"
bash scripts/06_astral.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 7: Concatenate selected alignments & FastTree & iqtree supermatrix
#------------------------------------------
echo "=== STEP 7: Supermatrix & FastTree ===" | tee -a "$LOGFILE"
bash scripts/07_supermatrix_trees.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# STEP 8: Generate Materials & Methods
#------------------------------------------
echo "=== STEP 8: Materials & Methods ===" | tee -a "$LOGFILE"
bash scripts/08_methods.sh 2>&1 | tee -a "$LOGFILE"

#------------------------------------------
# Pipeline finished
#------------------------------------------
echo "Pipeline finished: $(date)" | tee -a "$LOGFILE"
