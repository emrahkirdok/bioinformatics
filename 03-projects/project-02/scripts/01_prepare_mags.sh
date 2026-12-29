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

mkdir -p results/genomes

# containers
SINGULARITY_SEQKIT=containers/seqkit_2.3.1.sif

# decompress the MAGs
for f in data/mags/*.fna.gz; do
    gunzip -c $f > results/genomes/$(basename $f .gz)
done

# summarise the MAGs
singularity exec ${SINGULARITY_SEQKIT} seqkit stats -a -T results/genomes/*.fna | cut -f1,4,5,13,16 | column -t > results/genome_stats.txt
