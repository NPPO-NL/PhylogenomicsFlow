#!/bin/bash
source config.sh

# Directories
ALIGN_DIR="$OUTDIR/1_alignments"
TRIM_DIR="$OUTDIR/2_trimmed_alignments"
LOG_DIR="$OUTDIR/6_logs"

mkdir -p "$TRIM_DIR" "$LOG_DIR"

# Outputs
VALID_GENES="$LOG_DIR/valid_genes_step2.txt"
SUMMARY_LOG="$LOG_DIR/trim_summary.tsv"

# Initialize files
> "$VALID_GENES"
echo -e "gene\tstatus\tlength\ttaxa\tgap_prop" > "$SUMMARY_LOG"

process_alignment() {
    file="$1"
    gene=$(basename "$file" .aln.fasta)

    trimmed="$TRIM_DIR/${gene}.trim.fasta"

    # Run ClipKit
    clipkit "$file" -m "$CLIPKIT_MODE" -o "$trimmed" &>/dev/null || {
        echo -e "${gene}\tFAILED\tNA\tNA\tNA" >> "$SUMMARY_LOG"
        return
    }

    # QC with Python
    result=$(python3 - <<EOF
from Bio import SeqIO

file = "$trimmed"
seqs = list(SeqIO.parse(file, "fasta"))

if len(seqs) == 0:
    print("FAILED\tNA\tNA\tNA")
    exit()

taxa = len(seqs)
length = len(seqs[0].seq)

total = taxa * length
gaps = sum(str(s.seq).count('-') for s in seqs)
gap_prop = gaps / total if total > 0 else 1

if length < $MIN_LENGTH or taxa < $MIN_TAXA or gap_prop > $MAX_GAP_PROP:
    print(f"FAILED\t{length}\t{taxa}\t{gap_prop:.4f}")
else:
    print(f"OK\t{length}\t{taxa}\t{gap_prop:.4f}")
EOF
)

    status=$(echo "$result" | cut -f1)

    if [ "$status" = "OK" ]; then
        echo "$gene" >> "$VALID_GENES"
    else
        rm -f "$trimmed"
    fi

    echo -e "${gene}\t${result}" >> "$SUMMARY_LOG"
}

export -f process_alignment
export TRIM_DIR VALID_GENES SUMMARY_LOG MIN_LENGTH MIN_TAXA MAX_GAP_PROP CLIPKIT_MODE

# Run in parallel
find "$ALIGN_DIR" -name "*.aln.fasta" | parallel -j "$THREADS" process_alignment {}

echo "QC filtering complete."
echo "Valid genes: $(wc -l < "$VALID_GENES")"
echo "Summary log: $SUMMARY_LOG"
