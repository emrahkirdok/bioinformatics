# Project 2 — A phylogenomic tree from metagenome-assembled genomes (MAGs)

**Applied Bioinformatics — command-line tutorial project**
Time: about 3 hours. Compute: a cluster with Slurm and Singularity (every step is short).

## 1. The biological question

A metagenome is sequenced, assembled into contigs, and the contigs are sorted ("binned")
into draft genomes: **metagenome-assembled genomes**, MAGs. A MAG has no name. The first
question is always *what is it?*, and the most robust answer comes from a phylogenetic tree
built from many conserved genes.

You are given 14 anonymous MAGs, `MAG_01` … `MAG_14`, all recovered from **human oral
metagenomes** (saliva, dental plaque, dental calculus). You will:

1. predict the genes of every MAG,
2. find 16 universal ribosomal proteins in each of them with profile HMMs,
3. align each protein, trim the alignments and concatenate them,
4. infer a maximum-likelihood tree, root it and read it,
5. compare your tree with the taxonomy that the submitters assigned.

Using a concatenated set of ribosomal proteins is the approach of Hug et al. (2016)
*Nature Microbiology* 1:16048, "A new view of the tree of life"; tools such as GTDB-Tk and
PhyloPhlAn automate the same idea with larger marker sets. Here you do it by hand, so you
see every step.

## 2. The data

```
data/
├── mags/MAG_01.fna.gz … MAG_14.fna.gz   14 real MAGs downloaded from NCBI GenBank (complete, unmodified)
└── markers/
    ├── ribosomal_16.hmm                 16 Pfam profile HMMs of ribosomal proteins
    └── marker_list.txt                  their names
```

The MAGs are real public assemblies. Their accessions, source studies and assigned
taxonomy are in `answers/mag_metadata.tsv`. **Do not open that file until Step 10.**

## 3. Setup

Let's first create our project folder and downlad the data:

```bash
cd /arf/scratch/${USER}/Lectures
mkdir -p Project02
cd Project02
```

Then let's download the data:

```bash
wget https://github.com/emrahkirdok/bioinformatics/raw/refs/heads/main/03-projects/project-02/data.tar.gz
tar -xzvf data.tar.gz
```

Now let's check if the data exist:

```bash
ls data
```

The tools run from Singularity containers, and the steps run as Slurm jobs on the cluster.
All commands are run from the project root.

Download the containers with the commands in the previous topics. You do this only once.

Create the output folders:

```bash
mkdir -p logs
mkdir -p results/genomes results/proteins results/hmm results/markers results/aln results/tree
```

The `logs` folder must exist before you submit a job, because Slurm writes its messages there.

### How to run a tool

Every tool is started with `singularity exec`, the container, and then the command:

```bash
singularity exec containers/seqkit_2.3.1.sif seqkit version
```

Commands such as `awk`, `sort` and `grep` are already on the system and do not need a container.

### How to submit a job

Short commands that only look at a file can be typed in the terminal. The analysis steps are
submitted as jobs. Each step below names its job file. Submit it like this:

```bash
sbatch scripts/01_prepare_mags.sh
```

If the job file is not in your copy of the project, write it yourself: copy the `#SBATCH` lines
from `../sbatch-example.sh` without changing them, and add the commands of the step.

Check your jobs, and read the messages when a job is finished:

```bash
squeue -u $USER
ls logs
```

Each step needs the results of the step before it. Wait until a job is finished before you
submit the next one, and look at its `.err` file if a result is missing.

## Step 1 — Get to know the MAGs

Download the job script:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/01_prepare_mags.sh -P scripts
```

Job file: `scripts/01_prepare_mags.sh`

```bash
for f in data/mags/*.fna.gz; do
    gunzip -c $f > results/genomes/$(basename $f .gz)
done

grep -c '>' results/genomes/*.fna
singularity exec containers/seqkit_2.3.1.sif seqkit stats -a -T results/genomes/*.fna | cut -f1,4,5,13,16 | column -t
```

**Questions**
1. Which MAG is the most fragmented? Which is the most contiguous? Which statistic tells you?
2. GC content ranges widely. Group the MAGs by GC content. Do you expect MAGs with similar GC to be related? Keep your guess and check it at the end.

## Step 2 — Predict genes

Download the job script:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/02_gene_prediction.sh -P scripts
```

Job file: `scripts/02_gene_prediction.sh`

```bash
singularity exec containers/prodigal_2.6.3.sif prodigal -i results/genomes/MAG_01.fna -a results/proteins/MAG_01.faa -p single -q -o /dev/null
grep -c '>' results/proteins/MAG_01.faa
head -2 results/proteins/MAG_01.faa
```

The protein names are `contigname_genenumber`. Now all of them:

```bash
for f in results/genomes/*.fna; do
    m=$(basename $f .fna)
    singularity exec containers/prodigal_2.6.3.sif prodigal -i $f -a results/proteins/$m.faa -p single -q -o /dev/null
done

grep -c '>' results/proteins/*.faa
```

**Question**
3. Roughly how many genes per megabase do you find? Is this what you expect for prokaryotes?

## Step 3 — Search for the marker proteins

Download the job script:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/03_marker_search.sh -P scripts
```

Job file: `scripts/03_marker_search.sh`

```bash
cat data/markers/marker_list.txt
grep -E '^(NAME|ACC|LENG|GA)' data/markers/ribosomal_16.hmm | head -8

for f in results/proteins/*.faa; do
    m=$(basename $f .faa)
    singularity exec containers/hmmer_3.4.sif hmmsearch --cut_ga --tblout results/hmm/$m.tbl data/markers/ribosomal_16.hmm $f > /dev/null
done

grep -v '^#' results/hmm/MAG_01.tbl | awk '{print $3, $1, $5, $6}' | column -t
```

Columns printed: marker, protein, E-value, bit score. `--cut_ga` uses the curated
"gathering" threshold stored in each Pfam model instead of an arbitrary E-value.

## Step 4 — One best hit per marker per MAG


```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/04_best_hits.sh -P scripts
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/05_marker_counts.sh -P scripts
```

Job files: `scripts/04_best_hits.sh`, `scripts/05_marker_counts.sh`

A marker can hit more than one protein in a genome. Look at `Ribosomal_L1` in `MAG_03`:

```bash
grep -v '^#' results/hmm/MAG_03.tbl | awk '$3=="Ribosomal_L1" {print $1, $5, $6}'
```

We keep only the best-scoring protein. The trick: sort by MAG, marker and descending score,
then keep the first line of each (MAG, marker) pair.

```bash
for t in results/hmm/*.tbl; do
    m=$(basename $t .tbl)
    grep -v '^#' $t | awk -v m=$m '{print m"\t"$3"\t"$1"\t"$6}'
done | sort -k1,1 -k2,2 -k4,4gr | awk '!seen[$1,$2]++' > results/best_hits.tsv

head results/best_hits.tsv
```

Count the markers per MAG:

```bash
( echo -e "MAG\tn_markers"
  for f in results/genomes/*.fna; do
      m=$(basename $f .fna)
      echo -e "$m\t$(awk -v m=$m '$1==m' results/best_hits.tsv | wc -l)"
  done ) > results/marker_counts.tsv

cat results/marker_counts.tsv
```

**Questions**
4. Which markers are missing from which MAGs? (Hint: `cut -f2 results/best_hits.tsv | sort | uniq -c`.)
5. One MAG has no marker at all, although it has more than 1,600 predicted genes. Look at its assembly statistics from Step 1. Why are ribosomal protein genes (and rRNA genes) so often missing from MAGs? What does this mean for a tree-based classification of that MAG?
6. Explain what `awk '!seen[$1,$2]++'` does.

MAGs with too few markers cannot be placed reliably. Keep those with at least 8:

```bash
awk 'NR>1 && $2>=8 {print $1}' results/marker_counts.tsv > results/mags_kept.txt
cat results/mags_kept.txt
```

## Step 5 — Collect the sequences, one file per marker

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/06_marker_sequences.sh -P scripts
```

Job file: `scripts/06_marker_sequences.sh`

For the tree, every sequence must carry the name of its MAG, not of its protein.

```bash
for k in $(cat data/markers/marker_list.txt); do
    : > results/markers/$k.faa                  # create / empty the file
    for m in $(cat results/mags_kept.txt); do
        p=$(awk -v m=$m -v k=$k '$1==m && $2==k {print $3}' results/best_hits.tsv)
        if [ -n "$p" ]; then
            singularity exec containers/seqkit_2.3.1.sif seqkit grep -p "$p" results/proteins/$m.faa \
              | singularity exec containers/seqkit_2.3.1.sif seqkit replace -p '.+' -r "$m" \
              | sed 's/\*$//' >> results/markers/$k.faa
        fi
    done
done

grep -c '>' results/markers/*.faa
```

## Step 6 — Align and trim

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/07_align_and_trim.sh -P scripts
```

Job file: `scripts/07_align_and_trim.sh`

```bash
for k in $(cat data/markers/marker_list.txt); do
    singularity exec containers/mafft_7.505.sif mafft --auto --quiet results/markers/$k.faa > results/aln/$k.aln.faa
    singularity exec containers/trimal_1.5.0.sif trimal -in results/aln/$k.aln.faa -out results/aln/$k.trim.faa -gappyout
    sed -i 's/ .*//' results/aln/$k.trim.faa     # trimal adds the length to the header; remove it
done

singularity exec containers/seqkit_2.3.1.sif seqkit stats results/aln/*.aln.faa | column -t
singularity exec containers/seqkit_2.3.1.sif seqkit stats results/aln/*.trim.faa | column -t
```

Look at one alignment in the terminal:

```bash
singularity exec containers/seqkit_2.3.1.sif seqkit fx2tab results/aln/Ribosomal_S19.trim.faa | cut -f1,2 | cut -c1-110
```

**Questions**
7. How many columns did trimming remove from each alignment? Why remove columns at all?
8. Which MAG looks most different from the others in the S19 alignment?

## Step 7 — Concatenate into a supermatrix

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/08_concatenate.sh -P scripts
```

Job file: `scripts/08_concatenate.sh`

Every MAG gets one long sequence: marker 1 + marker 2 + … + marker 16. When a MAG lacks
a marker, it gets gaps (`-`) of the right length. First put everything into one long table
(marker, MAG, aligned sequence), then let `awk` build the matrix.

```bash
for k in $(cat data/markers/marker_list.txt); do
    singularity exec containers/seqkit_2.3.1.sif seqkit fx2tab results/aln/$k.trim.faa | awk -v k=$k '{print k"\t"$1"\t"$2}'
done > results/aln/all_markers.tsv

awk -F'\t' '
    NR==FNR { mags[++n]=$1; next }                       # 1st file: list of MAGs
    { seq[$1,$2]=$3; len[$1]=length($3)                  # 2nd file: the long table
      if (!($1 in seen)) { seen[$1]; order[++nk]=$1 } }
    END {
      for (i=1; i<=n; i++) {
        s=""
        for (j=1; j<=nk; j++) {
          k=order[j]
          if ((k,mags[i]) in seq) s = s seq[k,mags[i]]
          else { g=sprintf("%*s", len[k], ""); gsub(/ /,"-",g); s = s g }
        }
        print ">" mags[i] "\n" s
      }
    }' results/mags_kept.txt results/aln/all_markers.tsv > results/aln/concatenated.faa

singularity exec containers/seqkit_2.3.1.sif seqkit stats results/aln/concatenated.faa
```

**Questions**
9. How long is the supermatrix? Check that it equals the sum of the 16 trimmed alignment lengths, using one command line.
10. What fraction of each MAG's row is gaps? (Hint: `seqkit fx2tab -n -B -` reports the percentage of a given character.)

## Step 8 — Infer the tree

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-02/scripts/09_tree.sh -P scripts
```

Job file: `scripts/09_tree.sh`

```bash
singularity exec containers/fasttree_2.1.11.sif FastTree -lg -gamma results/aln/concatenated.faa > results/tree/mags.fasttree.nwk
cat results/tree/mags.fasttree.nwk
singularity exec containers/newick_utils_1.6.sif nw_display results/tree/mags.fasttree.nwk
```

The Newick file is the tree; the numbers after the closing brackets are local support
values (0–1), the numbers after the colons are branch lengths in substitutions per site.
(`nw_display` shows underscores as spaces.)

## Step 9 — Root the tree

The job of Step 8, `sbatch/09_tree.sh`, also roots the tree. The commands below show how it is done.

FastTree's output is unrooted; the drawing just starts somewhere. One leaf sits on a very
long branch, far from everything else. Find it:

```bash
singularity exec containers/newick_utils_1.6.sif nw_distance -n -m p results/tree/mags.fasttree.nwk | sort -k2,2gr | head
```

Go back to its S19 alignment row, its GC content, and its `hmmsearch` scores. This MAG is
not a bacterium. An archaeon among bacteria is a natural **outgroup**:

```bash
singularity exec containers/newick_utils_1.6.sif nw_reroot results/tree/mags.fasttree.nwk MAG_12 > results/tree/mags.rooted.nwk
singularity exec containers/newick_utils_1.6.sif nw_display results/tree/mags.rooted.nwk
```

**Questions**
11. Which groups of MAGs have strong support (≥ 0.95)? Which branches are poorly supported, and where in the tree are they — near the tips or deep?
12. Propose how many phyla are present, based only on the tree.

## Step 10 — Reveal the names

```bash
column -t -s $'\t' answers/mag_metadata.tsv | less -S
singularity exec containers/newick_utils_1.6.sif nw_rename results/tree/mags.rooted.nwk answers/leaf_names.tsv | singularity exec containers/newick_utils_1.6.sif nw_display -w 110 -
```

**Questions**
13. Does every well-supported clade correspond to one phylum? List the clades and their phyla.
14. *Porphyromonas gingivalis*, *Tannerella forsythia* and *Treponema denticola* form the "red complex" of periodontal disease. Are they a clade? What does that tell you about the difference between an ecological group and a phylogenetic group?
15. Was your GC-content guess from Question 2 right? Find one pair of MAGs with similar GC that are unrelated, and one related pair with different GC.
16. The relationships *between* phyla have low support. Give two reasons why 2,485 amino-acid positions from 13 genomes cannot resolve them.
17. `MAG_14` was labelled by its submitter but could not enter our tree. Suggest two other ways to check its identity from the command line.

## Challenges

- **A.** Change the threshold in Step 4 from 8 to 16 markers (complete data only) and rebuild the tree. Does the topology change?
- **B.** Build 16 single-gene trees in a loop and compare them with the concatenated tree using `nw_topology` and `diff`. Which markers disagree, and why is a single short protein a weak marker?
- **C.** Use the IQ-TREE container from `CONTAINERS.md`: `singularity exec containers/iqtree_2.3.6.sif iqtree2 -s results/aln/concatenated.faa -m MFP -B 1000`. Compare the ultrafast bootstrap values with FastTree's local supports.
- **D.** Download two reference genomes of your choice from NCBI (for example an *Escherichia coli* and a *Bacillus subtilis*), add them to `results/genomes/` and rerun everything. This is where your loop-based scripts pay off.
- **E.** Write the whole analysis as one script and compare it with `scripts/run_all.sh`.

## Files for the instructor

`answers/` contains the MAG metadata (accession, organism, phylum, BioProject, source,
CheckM values), a leaf-renaming table, the expected marker counts and the expected rooted
tree. `scripts/run_all.sh` is the complete solution, and `sbatch/` has the same solution as one
job file per step. Remove `scripts/` and `sbatch/` before giving the project to students if you
want them to write the pipeline themselves; they need
`answers/` only from Step 10.

Tested with Prodigal 2.6.3, HMMER 3.4, MAFFT 7.505, trimAl 1.5, FastTree 2.1.11,
seqkit 2.3 and newick_utils 1.6. Support values and branch lengths can differ slightly
between versions; the supported clades should not.
