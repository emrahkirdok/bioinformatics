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

mkdir -p results/vcf

# containers
SINGULARITY_BCFTOOLS=containers/bcftools_1.19.sif

# call the variants of all samples together
singularity exec ${SINGULARITY_BCFTOOLS} bcftools mpileup -f data/reference/CBF_locus.fa -a AD,DP -q 20 -Q 20 results/bam/*.sorted.bam -Ou \
  | singularity exec ${SINGULARITY_BCFTOOLS} bcftools call -mv -Oz -o results/vcf/raw.vcf.gz

singularity exec ${SINGULARITY_BCFTOOLS} bcftools index results/vcf/raw.vcf.gz
