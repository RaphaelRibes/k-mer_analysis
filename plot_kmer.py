import os
import matplotlib.pyplot as plt
import numpy as np
from tqdm.auto import tqdm

if __name__ == "__main__":
    # List of sample identifiers to be analyzed
    samples = ["ESP099", "F11018", "F11023", "F20043", "F20089", "F34065", "F66014", "F66027"]

    # Define the results directory relative to the script's location
    RESULTS_BASE_DIR = "results"

    # Ensure the results directory exists
    os.makedirs(RESULTS_BASE_DIR, exist_ok=True)

    # Initialize a string to store area under curve results
    areatxt = "Area under curve:\n"

    # For each sample, plot k-mer multiplicity curves and compute area under the curve
    for sample in tqdm(samples, desc="Plotting k-mer curves"):
        areatxt += " - " + sample + "\n"

        # Construct the path to the k-mer matrix file in the results directory
        matrix_file_path = os.path.join(RESULTS_BASE_DIR, sample, f"{sample}_k31-main.mx")

        # Check if the matrix file exists before proceeding
        if not os.path.exists(matrix_file_path):
            print(f"Warning: Matrix file not found for sample {sample}. Skipping plot.")
            areatxt += "\t - Matrix file not found.\n\n"
            continue

        # Read the k-mer matrix file for the current sample
        with open(matrix_file_path, 'r') as f:
            lines = f.readlines()

        matrix = []

        # Parse the matrix, skipping comment lines
        for line in lines:
            if line.startswith('#'):
                continue
            else:
                matrix.append(line.strip().split(' '))

        matrix = np.array(matrix)
        matrix = matrix.astype(int)
        x_values = np.arange(matrix.shape[0])

        plt.figure(figsize=(5, 5))
        # Plot the first three columns of the matrix and compute their area under the curve
        for i in range(3):
            plt.plot(matrix[3:, i], label=f'X{i}')
            area = np.trapz(matrix[:, i], x_values)
            areatxt += "\t - X" + str(i) + ": " + str(area) + "\n"
        plt.xlim(3, 300)
        plt.ylim(0, 1e7)
        plt.xlabel("Multiplicité des k-mers")
        plt.ylabel("Nombre de k-mers distincts")
        plt.legend()
        plt.grid()
        plt.tight_layout()
        # Save the k-mer plot to a 'results' folder
        plt.savefig(os.path.join(RESULTS_BASE_DIR, f"{sample}_kmer.png"), dpi=300)
        areatxt += "\n"
        plt.close()

    # Write the area under curve results to a file in the results folder
    with open(os.path.join(RESULTS_BASE_DIR, "area.txt"), 'w') as f:
        f.write(areatxt)