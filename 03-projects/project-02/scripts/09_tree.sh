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

mkdir -p results/tree

# containers
SINGULARITY_FASTTREE=containers/fasttree_2.1.11.sif
SINGULARITY_NEWICK_UTILS=containers/newick_utils_1.6.sif

# build the tree
singularity exec ${SINGULARITY_FASTTREE} FastTree -lg -gamma -quiet results/aln/concatenated.faa > results/tree/mags.fasttree.nwk

# root the tree with the archaeal MAG (see Step 9 of the README)
singularity exec ${SINGULARITY_NEWICK_UTILS} nw_reroot results/tree/mags.fasttree.nwk MAG_12 > results/tree/mags.rooted.nwk

# show the tree
singularity exec ${SINGULARITY_NEWICK_UTILS} nw_display results/tree/mags.rooted.nwk
