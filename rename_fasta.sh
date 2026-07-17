#!/bin/bash

for file in ./SCO_fasta/*; do
    # Get filename without extension
    base="${file%.*}"
    
    # Define new filename with .fasta extension
    newfile="${base}.fasta"

    # Process headers and write to temp file
    sed -E 's/^>gnl\|ncbi\|/>/; s/^>([^_]+)_.*/>\1/' "$file" > "${newfile}.tmp"

    # Replace original (or create renamed file)
    mv "${newfile}.tmp" "$newfile"

    # Remove original if name changed
    if [[ "$file" != "$newfile" ]]; then
        rm "$file"
    fi
done
