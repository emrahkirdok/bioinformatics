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
SINGULARITY_SAMTOOLS=containers/samtools_1.19.sif

# one line per sample: reads, breadth, mean depth and mean mapping quality
for s in N1 N2 S1 S2; do
    singularity exec ${SINGULARITY_SAMTOOLS} samtools coverage results/bam/${s}.sorted.bam \
      | awk -v s=$s 'NR==2{print s, "reads="$4, "breadth="$6"%", "meandepth="$7, "meanMAPQ="$9}'
done | column -t > results/bam/mapping_summary.txt
