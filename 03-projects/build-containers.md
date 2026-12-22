# Project 1 — Build a container from environment.yml

`CONTAINERS.md` shows how to download one ready container per tool. This document shows the
other way: build one container yourself that has all the tools listed in `environment.yml`.

Run all commands on the Linux system, from the project root.

## 1. Create a writable container

Download Miniconda as a folder that we can change:

```bash
apptainer build --sandbox miniconda3-container docker://continuumio/miniconda3
```

Copy the YAML file into the container:

```bash
cp environment.yml miniconda3-container/opt/environment.yml
```

## 2. Open the container

```bash
apptainer shell --no-home --writable --fakeroot miniconda3-container
```

The commands in step 3 are typed inside the container.

## 3. Install the tools

Load the container settings:

```bash
source /.singularity.d/env/90-environment.sh
```

Create the conda environment from the YAML file. Its name, `appbio`, is written in the file:

```bash
conda env create -f /opt/environment.yml
```

Activate the environment and check some tools:

```bash
conda activate appbio
fastp --version
samtools --version
bcftools --version
```

If `conda activate` gives an error about `conda init`, run this line and try again:

```bash
source /opt/conda/etc/profile.d/conda.sh
```

Add the environment to the container settings, so the tools are found without `conda activate`:

```bash
echo 'export PATH=/opt/conda/envs/appbio/bin:$PATH' >> /.singularity.d/env/90-environment.sh
```

Leave the container:

```bash
exit
```

## 4. Build the final container

```bash
mkdir -p containers
apptainer build containers/miniconda3-container.sif ./miniconda3-container
```

## 5. Use the container

All tools are in the same container:

```bash
apptainer exec containers/miniconda3-container.sif bwa index data/reference/CBF_locus.fa
apptainer exec containers/miniconda3-container.sif samtools faidx data/reference/CBF_locus.fa
```

The README and the job files use the containers from `CONTAINERS.md`. To use this container
there, write `containers/miniconda3-container.sif` in place of the other container names.

## Add another tool

Add the name of the tool to `environment.yml`, delete the `miniconda3-container` folder, and
repeat the steps. The YAML file is then always a correct list of what is in the container.
