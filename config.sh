#!/bin/bash




### Input
# Copy the SCOs AA fasta files from Orthofinder to this directory. Make sure the gene sequence labels are the same across the files. Orthofinder might include the gene-identifier, which needs to be removed.
INPUT_DIR="./SCO_fasta"


### Output base
OUTDIR="./output"

### Threads
THREADS=16

### Taxa
# Adjust according to your dataset. In case of SCOs, all taxa are expected to be present
EXPECTED_TAXA=72
MIN_TAXA=71


### ClipKit
CLIPKIT_MODE="kpic-smart-gap"


### Alignment filtering

# Minimum alignment length (AA)
MIN_LENGTH=100
# Maximum percentage of gaps in the alignment
MAX_GAP_PROP=0.1


### Tree Filtering

# Minimum pairwise distance (removes near-zero trees)
MIN_TREE_DIST=1e-4
# Upper percentile cutoff (e.g. remove top 10%)
TREE_UPPER_PERCENTILE=90


### Tools

MAFFT="mafft --auto"
FASTTREE="FastTree -lg -gamma"

### Logging
LOGFILE="./output/6_logs/pipeline.log"
