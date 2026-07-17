#!/bin/bash
#=============================================
# STEP 7: SUPERMATRIX + FASTTREE + IQ-TREE
#=============================================
source config.sh

#---------------------------------------------
# Input/Output directories
#---------------------------------------------
INPUT_ALIGN="$OUTDIR/4_selection/trimmed_alignments"

FINAL_DIR="$OUTDIR/5_final_trees"
FASTTREE_DIR="$FINAL_DIR/FastTree"
IQTREE_DIR="$FINAL_DIR/iqtree"

# Create directories
mkdir -p "$FINAL_DIR" "$FASTTREE_DIR" "$IQTREE_DIR"

# Output files
SUPERMATRIX="$FINAL_DIR/supermatrix.fasta"
PARTITIONS="$FINAL_DIR/supermatrix_partitions.txt"
FASTTREE_OUT="$FASTTREE_DIR/supermatrix-FastTree.nwk"

#---------------------------------------------
# Concatenate alignments properly with padding
#---------------------------------------------
echo "Building supermatrix from selected alignments..."

python3 <<EOF
from Bio import SeqIO
from collections import OrderedDict
import os

input_dir = "$INPUT_ALIGN"
supermatrix_file = "$SUPERMATRIX"
partitions_file = "$PARTITIONS"

gene_files = sorted([f for f in os.listdir(input_dir) if f.endswith(".fasta")])
if len(gene_files) == 0:
    raise RuntimeError("No trimmed alignments found in $INPUT_ALIGN")

all_taxa = OrderedDict()
gene_lengths = {}

for gf in gene_files:
    path = os.path.join(input_dir, gf)
    seqs = list(SeqIO.parse(path, "fasta"))
    gene_lengths[gf] = len(seqs[0].seq)
    for s in seqs:
        all_taxa[s.id] = None

supermatrix = {taxon: "" for taxon in all_taxa}

start = 1
with open(partitions_file, "w") as pf:
    for gf in gene_files:
        path = os.path.join(input_dir, gf)
        seqs = {s.id: str(s.seq) for s in SeqIO.parse(path, "fasta")}
        length = gene_lengths[gf]

        for taxon in supermatrix:
            if taxon in seqs:
                supermatrix[taxon] += seqs[taxon]
            else:
                supermatrix[taxon] += "-" * length

        end = start + length - 1
        pf.write(f"{gf} = {start}-{end}\n")
        start = end + 1

with open(supermatrix_file, "w") as smf:
    for taxon, seq in supermatrix.items():
        smf.write(f">{taxon}\n{seq}\n")

print(f"Supermatrix saved to {supermatrix_file}")
print(f"Partitions saved to {partitions_file}")
EOF

#---------------------------------------------
# Run FastTree
#---------------------------------------------
echo "Running FastTree..."
$FASTTREE "$SUPERMATRIX" > "$FASTTREE_OUT"
echo "FastTree completed. Tree saved to $FASTTREE_OUT"

#---------------------------------------------
# Run IQ-TREE
#---------------------------------------------
echo "Running IQ-TREE..."

iqtree \
  -s "$SUPERMATRIX" \
  -nt AUTO \
  -m MFP -mset LG,WAG,JTT -mrate G \
  -bb 1000 \
  -alrt 1000 \
  -pre "$IQTREE_DIR/supermatrix-iqtree"

echo "IQ-TREE completed. Outputs in $IQTREE_DIR"

#---------------------------------------------
# Summary
#---------------------------------------------
NUM_TAXA=$(grep -c ">" "$SUPERMATRIX")
NUM_GENES=$(wc -l < "$PARTITIONS")

echo "Supermatrix contains $NUM_TAXA taxa and $NUM_GENES genes."
echo "Step 7 complete."
