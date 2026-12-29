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

mkdir -p results/hmm

# containers
SINGULARITY_HMMER=containers/hmmer_3.4.sif

# search the marker proteins in each MAG
for f in results/proteins/*.faa; do
    m=$(basename $f .faa)
    singularity exec ${SINGULARITY_HMMER} hmmsearch --cut_ga --tblout results/hmm/$m.tbl data/markers/ribosomal_16.hmm $f > /dev/null
done
