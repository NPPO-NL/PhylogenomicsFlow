# PhylogenomicsFlow
version 1.0

## Overview
This pipeline transforms single-copy ortholog (SCO) sequences into robust 
phylogenomic trees. It performs alignment, trimming, gene tree inference, 
quality filtering, and reconstructs species relationships using three 
complementary approaches:

- **ASTRAL species tree** – coalescent-based summary from filtered gene trees.
- **FastTree supermatrix tree** – concatenated alignments analyzed as a single 
superalignment.
- **IQ-TREE supermatrix tree** – concatenated alignments analyzed with a modern 
AA model and bootstrap supports; shows two support values per branch 
(UFboot and SH-aLRT).

A **methods.txt** file is generated (source: output folder) stating the data 
and tools used to produce the ASTRAL, FastTree and IQ-Tree trees. 

---

## Key Steps and Parameters

### Alignment & Trimming
Sequences are aligned with **MAFFT**, then trimmed using **ClipKit**. QC 
parameters like `MIN_TAXA`, `MIN_LENGTH`, and `MAX_GAP_PROP` ensure only 
informative alignments proceed.

### Gene Tree Inference
Each trimmed alignment is used to infer a gene tree via **FastTree**. Tree 
statistics are computed to filter poorly resolved or noisy genes.

### Species Tree Reconstruction
Filtered gene trees feed into **ASTRAL** for a coalescent-based species tree.

### Supermatrix Analysis
Filtered alignments are concatenated into a supermatrix and analyzed with 
**FastTree** or **IQ-TREE**. IQ-TREE provides:

- **UFboot** – ultrafast bootstrap (alignment resampling)  
- **SH-aLRT** – branch test for approximate likelihood ratio  

Both support values help distinguish branches strongly supported by overall 
alignment signal versus those with statistical uncertainty.

---


## Preparing the Pipeline

1. **Input folder:** Copy SCO sequences from OrthoFinder into `SCO_fasta/`. 
Each gene should be a separate `.fasta` file.  
2. **Taxon names:** Ensure consistent labels. Remove extra identifiers 
(e.g., gene names).  
3. **Pipeline structure:** Ensure `scripts/` contains all sub-scripts 
(`01_align.sh`–`07_supermatrix_fasttree.sh`) and `config.sh` is present.

---

## Config File (`config.sh`)

| Parameter | Description | Impact / Notes |
|-----------|-------------|----------------|
| INPUT_DIR | Directory containing SCO fasta files | Pipeline reads sequences from this folder |
| OUTDIR | Base output directory | All outputs, logs, and subfolders are created here |
| THREADS | Number of CPU threads | Controls parallelization for alignment and tree inference |
| EXPECTED_TAXA | Expected taxa per SCO | Used in QC to flag missing sequences |
| MIN_TAXA | Minimum taxa per gene | Influences which alignments proceed |
| MIN_LENGTH | Minimum alignment length | Filters short/low-information alignments |
| MAX_GAP_PROP | Max proportion of gaps | Filters highly gapped alignments |
| CLIPKIT_MODE | ClipKit trimming mode | Trimming stringency/strategy |
| MAFFT | Command for multiple sequence alignment | Default: `mafft --auto` |
| FASTTREE | Command for gene tree inference | Default: `FastTree -lg -gamma` |
| IQTREE | Command for supermatrix inference | Default: `iqtree2 -nt AUTO -m MFP -mset LG,WAG,JTT -mrate G -bb 1000 -alrt 1000` |
| LOGFILE | Central pipeline log | All stdout/stderr messages appended here |

*Tip:* Stricter thresholds reduce noise but may exclude informative genes.

---

## General Usage

```bash
# Ensure config.sh paths and parameters are correct
conda activate phylogenomics
bash pipeline.sh
```

---

## Folder Structure

```text
SCO_fasta/ *(Input SCO AA multifasta files)*
scripts/ *(Pipeline scripts)*
config.sh *(Pipeline configuration)*
pipeline.sh *(Central pipeline script)*
rename_fasta.sh *(Optional script for renaming fasta headers and ensuring .fasta format)
output/ *(methods.txt)*  
├─ 1_alignments/  *(Raw alignments  )*
├─ 2_trimmed_alignments/ *(Trimmed and QC-passed alignments)*
├─ 3_fasttrees/ *(Gene trees from trimmed alignments)*
├─ 4_selection/  
│ ├─ trimmed_alignments/ *(Filtered trimmed alignments for supermatrix)*
│ ├─ FastTrees/ *(Filtered gene trees for ASTRAL)*
│ └─ tree_stats/ *(Tree statistics (scores.tsv))*
├─ 5_final_trees/  
│ ├─ ASTRAL/ *(Species tree)*
│ ├─ FastTree/ *(FastTree supermatrix tree)*
│ └─ iqtree/ *(IQ-TREE supermatrix tree)*
└─ 6_logs/ *(Log files)*
```

---

## A Word on Support Values and Branch Lengths

When interpreting the trees, it is useful to think about what the numbers 
actually tell about the underlying data.

### 1. Support values
- **ASTRAL (coalescent-based):** Local Posterior Probability (0–1) indicates 
how many gene trees support a given branch. If most gene trees agree on a 
split, LPP will be near 1.0; if there’s a lot of gene tree conflict, due to 
incomplete lineage sorting or gene tree error, the support will drop. It’s a 
direct measure of concordance across the gene trees, not the sequences 
themselves.
- **FastTree supermatrix:** Bootstrap values (0–100%) reflect how stable a 
branch is when we resample the alignment. High bootstrap means the alignment 
strongly favors that split. Low bootstrap can indicate either insufficient 
signal in the data or conflicting sites.
- **IQ-TREE supermatrix:** Provides two complementary support metrics per 
branch:
  - **UFboot** – an ultrafast bootstrap approximating alignment resampling 
  support; useful for speed and robustness.
  - **SH-aLRT** – an approximate likelihood ratio test giving branch-level 
  statistical reliability. Often, one will look for branches supported by 
  both metrics as a sign of strong evidence.

### 2. Branch lengths
- **ASTRAL:** In coalescent units, branch lengths reflect how many gene 
lineages fail to coalesce along a branch. Short branches often correspond to 
rapid speciation events, where discordance between gene trees is common. Long 
branches suggest deeper divergence and less likelihood of incomplete lineage 
sorting. Remember, these lengths are not in substitutions per site, so they 
tell us about lineage history rather than sequence evolution.
- **FastTree & IQ-TREE:** Branch lengths are in substitutions per site, 
showing the amount of molecular change. Longer branches = more sequence 
divergence; shorter branches = either recent divergence or highly conserved 
regions.

### 3. Combined interpretation
By looking across ASTRAL, FastTree, and IQ-TREE trees, you can dissect the 
phylogenetic signal:

- Short ASTRAL branches with low LPP often flag rapid radiations; it tells you 
that gene trees are conflicting or incomplete.

- Long branches in supermatrix trees with high bootstrap or UFboot/SH-aLRT 
support show that, at the sequence level, divergence is clear and well-resolved.

- Comparing these metrics helps distinguish genuine biological patterns 
(e.g., bursts of speciation) from artifacts due to limited or noisy data. In 
practice, I often cross-check branches with high ASTRAL support but low 
supermatrix bootstrap, or vice versa, to decide which relationships are robust 
versus those that need caution in interpretation.

---

