#!/bin/bash

#SBATCH -J alignment

#SBATCH -p barbun
#SBATCH -N 1
#SBATCH -n 1
#SBATCH -c 20
#SBATCH --time=01:00:00

#SBATCH -o logs/%x-%j-%N-%u.out
#SBATCH -e logs/%x-%j-%N-%u.err

# stop if a command fails
set -euo pipefail

mkdir -p results/proteins

# containers
SINGULARITY_PRODIGAL=containers/prodigal_2.6.3.sif

# predict the genes of each MAG
for f in results/genomes/*.fna; do
    m=$(basename $f .fna)
    singularity exec ${SINGULARITY_PRODIGAL} prodigal -i $f -a results/proteins/$m.faa -p single -q -o /dev/null
done
