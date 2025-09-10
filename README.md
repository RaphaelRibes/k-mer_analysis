# K-mer Analysis Pipeline

This project is a bioinformatics pipeline for performing k-mer analysis on FASTQ files using Jellyfish and KAT, and then plotting the results.

## Project Structure

```
.
├── analyzeFASTQ.sh     # Main analysis script for a single sample
├── dispatcher.sh       # Dispatches analysis jobs for multiple samples
├── pixi.toml           # Project dependencies and environment configuration
├── plot_kmer.py        # Script to plot the k-mer analysis results
├── logs/               # Directory for SLURM output logs
└── results/            # Directory for analysis and plot outputs (will be created)
```

## Dependencies

This project uses `pixi` to manage dependencies and environments. The required tools are defined in `pixi.toml`:
- **Analysis Environment (`analysis`):**
  - `jellyfish`
  - `kat`
- **Plotting Environment (`plot`):**
  - `python`
  - `matplotlib`
  - `tqdm`
  - `numpy`

To install all dependencies, run:
```bash
pixi install
```

## Usage

The pipeline consists of two main stages: running the k-mer analysis and plotting the results.

### 1. Running the Analysis

The analysis is designed to be run on a SLURM cluster.

The `dispatcher.sh` script submits an analysis job for each sample directory found in `/storage/replicated/cirad/projects/GE2POP/2024_AGRODIV/01_raw_data/01_preliminary_data/RAW_FASTQS`.

To start the analysis for all samples, you can use the `start` task defined in `pixi.toml`:

```bash
pixi run start
```

Or run the dispatcher script directly:

```bash
./dispatcher.sh
```

The script accepts the following options:
- `-o`: Overwrite existing results.
- `-c`: Clean up previous analysis directories before running.

The `analyzeFASTQ.sh` script performs the following steps for each sample:
1.  **Jellyfish Count**: Counts k-mers in the input FASTQ files.
2.  **Jellyfish Histo**: Generates a histogram of k-mer frequencies.
3.  **KAT Comp**: Compares the k-mers from the sample against a haploid reference assembly.

The results of the analysis are stored in subdirectories within `/lustre/USER/K-MERS/results`.

### 2. Plotting the Results

After the analysis is complete, you can generate plots from the output matrices.

First, ensure the `results` from the analysis are accessible in a `results` directory in the project root. The `plot_kmer.py` script expects the following structure:

```
results/
├── SAMPLE_ID_1/
│   └── SAMPLE_ID_1_k31-main.mx
├── SAMPLE_ID_2/
│   └── SAMPLE_ID_2_k31-main.mx
...
```

The `plot_kmer.py` script reads the `.mx` matrix files for a hardcoded list of samples, generates a k-mer multiplicity plot for each, and calculates the area under the curve.

To run the plotting script, use the `plot` task:

```bash
pixi run plot
```

This will execute `plot_kmer.py` within the `plot` environment. The output plots (`.png` files) and a summary file (`area.txt`) will be saved in the `results` directory.

