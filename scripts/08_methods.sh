#!/bin/bash
#=============================================
# STEP 8: GENERATE MATERIALS & METHODS
#=============================================
source config.sh

METHODS_OUT="$OUTDIR/methods.txt"

#---------------------------------------------
# Collect counts
#---------------------------------------------
NUM_INPUT=$(find "$INPUT_DIR" -name "*.fasta" | wc -l)

NUM_TRIMMED=$(find "$OUTDIR/2_trimmed_alignments" -name "*.trim.fasta" 2>/dev/null | wc -l)

NUM_SELECTED=$(wc -l < "$OUTDIR/4_selection/stats/selected_genes.txt" 2>/dev/null)

NUM_TREES=$(find "$OUTDIR/4_selection/FastTrees" -name "*.tree" 2>/dev/null | wc -l)

NUM_TAXA="$EXPECTED_TAXA"

#---------------------------------------------
# Tool versions (hardcoded or dynamic)
#---------------------------------------------
MAFFT_VER=$(mafft --version 2>&1 | head -n 1)
FASTTREE_VER=$(FastTree -help 2>&1 | head -n 1)
IQTREE_VER=$(iqtree -version 2>&1 | head -n 1)

#---------------------------------------------
# Write Methods
#---------------------------------------------
cat <<EOF > "$METHODS_OUT"
Phylogenomic analyses
---------------------

Single-copy ortholog (SCO) amino acid sequence datasets comprising ${NUM_INPUT} genes across ${NUM_TAXA} taxa were used for phylogenomic inference. Each gene was aligned individually using MAFFT (${MAFFT_VER}) with the --auto setting.

Resulting alignments were trimmed using ClipKit (mode: ${CLIPKIT_MODE}) to remove poorly aligned and phylogenetically uninformative sites.

Trimmed alignments were filtered based on quality criteria, retaining only those with a minimum alignment length of ${MIN_LENGTH} amino acids, at least ${MIN_TAXA} taxa, and a maximum gap proportion of ${MAX_GAP_PROP}. A total of ${NUM_TRIMMED} alignments passed these filters.

Maximum-likelihood gene trees were inferred for each retained alignment using FastTree (${FASTTREE_VER}) under the LG substitution model with gamma-distributed rate heterogeneity.

Gene trees were further filtered by excluding trees with extremely low phylogenetic signal (minimum pairwise distance < ${MIN_TREE_DIST}) and those in the upper ${TREE_UPPER_PERCENTILE}% of the pairwise distance distribution. After filtering, ${NUM_SELECTED} gene trees were retained.

A species tree was inferred from the filtered gene trees using ASTRAL (v5.7.8) with a posterior probability cutoff of 0.5.

In addition, the filtered alignments corresponding to the selected gene trees were concatenated into a supermatrix, with missing taxa represented as gap characters. The resulting supermatrix was used to infer phylogenetic trees using FastTree and IQ-TREE (${IQTREE_VER}). For IQ-TREE, model selection was performed among LG, WAG, and JTT substitution models with gamma-distributed rate heterogeneity, and branch support was assessed using 1,000 ultrafast bootstrap and SH-aLRT replicates.

EOF

echo "Materials & Methods written to: $METHODS_OUT"
