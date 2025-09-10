#!/bin/bash

OVERWRITE=false
CLEANUP=false

while getopts "oc" flag; do
  case $flag in
    o) OVERWRITE=true ;;
    c) CLEANUP=true ;;
    *) echo "Usage: $0 [-o] [-c]" ; exit 1 ;;
  esac
done

# Get the directory of the current script
SCRIPT_DIR=$(dirname "$(readlink -f "$0")")

RAW_FASTQS=/storage/replicated/cirad/projects/GE2POP/2024_AGRODIV/01_raw_data/01_preliminary_data/RAW_FASTQS
OUTPUTDIR=$RAW_FASTQS/analyses

# For each folders in /lustre/USER/GenomAsm4pg/results
for folder in $RAW_FASTQS/*; do
    # Check if the folder is a directory
    if [ -d "$folder" ]; then
        # Extract the base name of the folder
        base_name=$(basename "$folder")
        mkdir -p "$folder/analysis"

        # If the name is stats, skip it
        if [ "$base_name" == "stats" ] || [ "$base_name" == "test" ] || [ "$base_name" == "analyses" ]; then
            echo "Skipping folder: $base_name"
            continue
        fi

        if [ "$CLEANUP" = true ]; then
          rm -rf "$folder/analysis"
          echo "Removed analysis for $(basename "$folder")"
          mkdir -p "$folder/analysis"
        fi

        sbatch --job-name="$base_name" \
            --cpus-per-task=16 \
            --mem=100G \
            --partition=agap_bigmem \
            --chdir="$SCRIPT_DIR" \
            "$SCRIPT_DIR/analyzeFASTQ.sh" "$folder" "$OVERWRITE"

        echo "Submitted analysis for $(basename "$folder")"
    fi
done