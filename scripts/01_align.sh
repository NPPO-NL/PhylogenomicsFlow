#!/bin/bash
source config.sh

mkdir -p "$OUTDIR/1_alignments"
mkdir -p "$OUTDIR/6_logs"

# Summary log
SUMMARY_LOG="$OUTDIR/6_logs/alignments_summary.tsv"
echo -e "gene\tseq_count\talign_length" > "$SUMMARY_LOG"

# Count input multifasta files
input_count=$(find "$INPUT_DIR" -name "*.fasta" | wc -l)
echo "Input multifasta files: $input_count" >> "$LOGFILE"

# Align with parallel
find "$INPUT_DIR" -name "*.fasta" | parallel -j "$THREADS" '
    infile={}
    gene=$(basename {} .fasta)
    outfile="'$OUTDIR'/1_alignments/${gene}.aln.fasta"

    if [ ! -f "$outfile" ]; then
        '$MAFFT' --quiet "$infile" > "$outfile" 2>> "'$LOGFILE'"
    fi

    # Collect concise info
    seq_count=$(grep -c ">" "$outfile")

    align_length=$(awk "/^>/ {if (seq) {print length(seq); exit} next} {seq = seq \$0} END {if (seq) print length(seq)} " "$outfile")
    
    echo -e "${gene}\t${seq_count}\t${align_length}" >> "'$SUMMARY_LOG'"
'

# Count output alignments
output_count=$(find "$OUTDIR/1_alignments" -name "*.aln.fasta" | wc -l)
echo "Alignments created: $output_count" >> "$LOGFILE"

echo "Alignment completed. Summary: $SUMMARY_LOG"
