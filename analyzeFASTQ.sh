#!/bin/bash
#SBATCH --job-name=single_fastq_analysis # Base name, customized by submission script
#SBATCH --partition=agap_bigmem
#SBATCH --output=logs/%x-%j.out         # Standard output file
#SBATCH --error=logs/%x-%j.err          # Standard error file
#SBATCH --ntasks=1                      # Ensure this matches your CPUS_PER_TASK request if specified

# --- Script Best Practices ---
set -e
set -u
set -o pipefail

# --- Argument Validation ---
if [ -z "${1-}" ]; then
    echo "Error: Folder path not provided as an argument." >&2
    exit 1
fi

FOLDER_PATH="$1"

# --- Path and Name Configuration ---
BASE_NAME=$(basename "$FOLDER_PATH")

# Use an absolute path for the results directory
RESULTS_BASE_DIR="/lustre/USER/K-MERS/results"
RESULTS_DIR="${RESULTS_BASE_DIR}/${BASE_NAME}"

# The previous check for pixi.toml is no longer needed since we are using an absolute path for the working directory
# if [ ! -f "pixi.toml" ]; then
#     echo "Error: pixi.toml not found in the current directory." >&2
#     echo "Please create it to define the software environment." >&2
#     exit 1
# fi

echo "--- Starting K-mer Analysis (Jellyfish, KAT) for: $FOLDER_PATH ---"
echo "Job ID: $SLURM_JOB_ID"
echo "Node: $SLURMD_NODENAME"
echo "CPUs: $SLURM_CPUS_PER_TASK"

# --- Analysis Parameters ---
KMER_SIZE=31
THREADS=${SLURM_CPUS_PER_TASK:-1} # Default to 1 if not in SLURM

# --- File and Directory Definitions ---
HAP_INPUT_PATH="/storage/replicated/cirad/projects/GE2POP/2024_AGRODIV/02_results/03_results_on_assembly/01_assemblies/${BASE_NAME}_final_hap.fasta.gz"
INPUT_READS_PATTERN="$FOLDER_PATH/*.fastq.gz"

# Output files will now be in a 'results' directory inside the program
JF_OUTPUT="${RESULTS_DIR}/${BASE_NAME}_k${KMER_SIZE}.jf"
HISTO_OUTPUT="${RESULTS_DIR}/${BASE_NAME}_k${KMER_SIZE}.histo"
LOG_FILE="${RESULTS_DIR}/${BASE_NAME}_analysis_k${KMER_SIZE}.log"

KAT_COMP_PREFIX="${RESULTS_DIR}/${BASE_NAME}_k${KMER_SIZE}"
KAT_MATRIX_INPUT="${KAT_COMP_PREFIX}-main.mx"

# --- Setup ---
echo ""
echo "Creating results directory: $RESULTS_DIR"
mkdir -p "$RESULTS_DIR"
# Initialize log file
echo "Analysis Log for $BASE_NAME (k=$KMER_SIZE) - Job $SLURM_JOB_ID" > "$LOG_FILE"
date >> "$LOG_FILE"
echo "--------------------------------------------------------" >> "$LOG_FILE"

# --- Helper Function to Run or Skip Steps ---
run_step() {
    local name="$1"
    local output_file="$2"
    local cmd="$3"

    echo "--- Step: $name ---" | tee -a "$LOG_FILE"
    # Overwrite is now a function of whether the output file exists
    if [ -s "$output_file" ]; then # -s checks if file exists and is not empty
        echo "Output '$output_file' already exists. Skipping." | tee -a "$LOG_FILE"
        return 0
    fi

    echo "Executing command:" | tee -a "$LOG_FILE"
    echo "$cmd" >> "$LOG_FILE"

    if eval "$cmd" >> "$LOG_FILE" 2>&1; then
        echo "Step '$name' completed successfully." | tee -a "$LOG_FILE"
    else
        echo "ERROR: Step '$name' failed. Check log for details: $LOG_FILE" | tee -a /dev/stderr "$LOG_FILE"
        exit 1
    fi

    if [ ! -s "$output_file" ]; then
        echo "ERROR: Output file '$output_file' was not created or is empty after step '$name'." | tee -a /dev/stderr "$LOG_FILE"
        exit 1
    fi
}

# --- Input File Validation ---
shopt -s nullglob
INPUT_FILES=($FOLDER_PATH/*.fastq.gz)
shopt -u nullglob

if [ ${#INPUT_FILES[@]} -eq 0 ] || [ ! -e "${INPUT_FILES[0]}" ]; then
    echo "Erreur : Aucun fichier d'entrée .fastq.gz valide n'a été trouvé pour le pattern '$INPUT_READS_PATTERN'" | tee -a "$LOG_FILE"
    exit 1
fi

if [ ! -f "$HAP_INPUT_PATH" ]; then
    echo "Error: Haploid reference file not found: '$HAP_INPUT_PATH'" | tee -a "$LOG_FILE"
    exit 1
fi
echo "Found ${#INPUT_FILES[@]} input read file(s)." | tee -a "$LOG_FILE"


# --- Analysis Pipeline ---

# 1. Jellyfish Count
CMD_JF_COUNT="pixi run -e analysis jellyfish count -m $KMER_SIZE -s 100M -t $THREADS -o '$JF_OUTPUT' -C <(zcat \"\${INPUT_FILES[@]}\")"
run_step "Jellyfish Count" "$JF_OUTPUT" "$CMD_JF_COUNT"

# 2. Jellyfish Histo
CMD_JF_HISTO="pixi run -e analysis jellyfish histo -h 1000000 -t $THREADS '$JF_OUTPUT' > '$HISTO_OUTPUT'"
run_step "Jellyfish Histo" "$HISTO_OUTPUT" "$CMD_JF_HISTO"

# 3. KAT Comp
CMD_KAT_COMP="pixi run -e analysis kat comp -o '$KAT_COMP_PREFIX' -t $THREADS -m $KMER_SIZE '$JF_OUTPUT' '$HAP_INPUT_PATH' || true"
run_step "KAT Comp" "$KAT_MATRIX_INPUT" "$CMD_KAT_COMP"


# --- Finalization ---
echo "--------------------------------------------------------" >> "$LOG_FILE"
date >> "$LOG_FILE"
echo "K-mer analysis completed for $BASE_NAME." | tee -a "$LOG_FILE"
echo "All results are in $RESULTS_DIR"

exit 0