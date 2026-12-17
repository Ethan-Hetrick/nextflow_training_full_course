# Nextflow Trainings

This collection of hands-on courses teaches how to run, write, and engineer bioinformatics pipelines with [Nextflow](https://www.nextflow.io/) and [nf-core](https://nf-co.re/). The material is site-agnostic: exercises use public test data from [nf-core/test-datasets](https://github.com/nf-core/test-datasets) and public institutional profiles from [nf-core/configs](https://github.com/nf-core/configs), so they can be completed on any Linux workstation or HPC cluster with a container runtime such as Singularity/Apptainer.

!!! info "Tested Version"
    This training was created and tested with Nextflow v26.04.4 and nf-core tools 4.0.2.

## Courses

### [Running Nextflow Pipelines on HPC](running-nextflow-pipelines-on-hpc.md)

Run and troubleshoot existing Nextflow and nf-core pipelines on an HPC cluster using community best practices. Activities include working in the shell and HPC sessions, installing pinned software, applying public nf-core institutional configuration profiles, submitting scheduler jobs (e.g. SLURM or SGE), creating samplesheets, inspecting logs and work directories, reviewing execution reports, and cleaning temporary files. Familiarity with shell commands and HPC concepts is helpful.

### [Writing Bioinformatics Workflows in Nextflow](writing-bioinformatics-workflows-in-nextflow.md)

Write Nextflow code and build an end-to-end bioinformatics pipeline using nf-core conventions and tools. Activities include using variables and data structures, connecting processes with channels, implementing modules and subworkflows, creating an nf-core pipeline template, configuring parameters and schemas, installing nf-core modules, linting the codebase, and running the pipeline on HPC. Familiarity with shell commands, HPC concepts, basic programming, and Nextflow operations is helpful.

### [Engineering Production-Ready Nextflow Pipelines](engineering-production-ready-nextflow-pipelines.md)

Extend an existing Nextflow pipeline using production-oriented engineering practices. Activities include adding and normalizing multiple input types, branching channels based on metadata and quality-control metrics, configuring nf-test integration tests, automating checks with continuous integration, documenting behavior, reviewing execution metrics, and tuning process resources. Experience developing Nextflow pipelines is helpful.

## Reference Articles

### [Nextflow HPC Config File Usage Guide](nextflow-config-usage-guide.md)

A usage guide for selecting, version-controlling, and applying public Nextflow HPC configuration files.

### [Navigating Strict Syntax in Nextflow 26](navigating-strict-syntax-nextflow-26.md)

Review Nextflow 26 strict-syntax changes, migration resources, and supporting tools when maintaining code written for earlier releases.
