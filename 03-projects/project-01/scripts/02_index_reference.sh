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

# containers
SINGULARITY_BWA=containers/bwa_0.7.17.sif
SINGULARITY_SAMTOOLS=containers/samtools_1.19.sif

# index the reference
singularity exec ${SINGULARITY_BWA} bwa index data/reference/CBF_locus.fa
singularity exec ${SINGULARITY_SAMTOOLS} samtools faidx data/reference/CBF_locus.fa
