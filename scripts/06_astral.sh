#!/bin/bash

source config.sh


# Directories

INPUT_TREES="$OUTDIR/4_selection/FastTrees"
ASTRAL_DIR="$OUTDIR/5_final_trees/ASTRAL"
mkdir -p "$ASTRAL_DIR"

# Concatenated gene trees file
ALL_TREES="$ASTRAL_DIR/selected_gene_trees.tre"
SPECIES_TREE="$ASTRAL_DIR/species_tree.nwk"

#---------------------------------------------
# Check for gene trees
#---------------------------------------------
NUM_TREES=$(ls -1 "$INPUT_TREES"/*.tree 2>/dev/null | wc -l)
if [ "$NUM_TREES" -eq 0 ]; then
    echo "ERROR: No gene trees found in $INPUT_TREES"
    exit 1
fi
echo "Found $NUM_TREES gene trees. Concatenating..."

#---------------------------------------------
# Concatenate all gene trees
#---------------------------------------------
cat "$INPUT_TREES"/*.tree > "$ALL_TREES"
echo "Concatenated gene trees saved to $ALL_TREES"

#---------------------------------------------
# Run ASTRAL
#---------------------------------------------
echo "Running ASTRAL..."
astral \
    -i "$ALL_TREES" \
    -o "$SPECIES_TREE" \
    -t $THREADS \
    -c 0.5 2>&1 | tee -a "$LOGFILE"
    
    
#=============================
# CLEAN THE TREE FOR VIEWERS (PRESERVE SUPPORT)
#=============================
CLEAN_TREE="$ASTRAL_DIR/species_tree_clean.nwk"
echo "Cleaning tree for downstream viewers..."

python3 <<EOF
from Bio import Phylo
import re

input_tree = "$SPECIES_TREE"
output_tree = "$CLEAN_TREE"

# Read the ASTRAL tree
tree = Phylo.read(input_tree, "newick")

# Function to extract pp1 support from node name like: N3'[pp1=0.94;pp2=0.02;pp3=0.04]'
def extract_pp1(name):
    if name is None:
        return None
    m = re.search(r"pp1=([\d\.]+)", name)
    if m:
        return float(m.group(1))
    return None

# Replace internal node names with pp1 support
for clade in tree.get_nonterminals():
    pp1 = extract_pp1(clade.name)
    if pp1 is not None:
        clade.name = str(round(pp1, 2))  # keep 2 decimals for bootstrap-style display
    else:
        clade.name = None

# Optional: round branch lengths
for clade in tree.find_clades():
    if clade.branch_length is not None:
        clade.branch_length = round(clade.branch_length, 5)

# Write cleaned tree
Phylo.write(tree, output_tree, "newick")
EOF

echo "Clean tree saved to $CLEAN_TREE"

#---------------------------------------------
# Summary
#---------------------------------------------
if [ -f "$SPECIES_TREE" ]; then
    echo "Species tree successfully generated: $SPECIES_TREE"
    echo "ASTRAL step completed."
else
    echo "ERROR: Species tree not created!"
    exit 1
fi
