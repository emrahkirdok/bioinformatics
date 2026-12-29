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

mkdir -p results/aln

# containers
SINGULARITY_MAFFT=containers/mafft_7.505.sif
SINGULARITY_TRIMAL=containers/trimal_1.5.0.sif

for k in $(cat data/markers/marker_list.txt); do
    # align the marker
    singularity exec ${SINGULARITY_MAFFT} mafft --auto --quiet results/markers/$k.faa > results/aln/$k.aln.faa

    # trim the alignment
    singularity exec ${SINGULARITY_TRIMAL} trimal -in results/aln/$k.aln.faa -out results/aln/$k.trim.faa -gappyout

    # trimal keeps the residue count in the header ("MAG_01 123 bp"), remove it
    sed -i 's/ .*//' results/aln/$k.trim.faa
done
