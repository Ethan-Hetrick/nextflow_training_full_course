# Nextflow HPC Config File Usage Guide

## Background

A Nextflow configuration file provides the settings needed to reliably execute Nextflow on a particular set of HPC resources: the scheduler, queues or partitions, resource limits, container runtime, and cache locations. This guide describes how to use the public, community-maintained [nf-core/configs](https://github.com/nf-core/configs) repository for this purpose. The same approach is used throughout the [Nextflow training collection](index.md), for production pipelines, and as a reference standard for running Nextflow on shared systems.

## Usage Guide

nf-core/configs contains institutional configuration files for many universities, institutes, and computing centers. Each is registered as a named profile and stored under [`conf/<institution>.config`](https://github.com/nf-core/configs/tree/master/conf), with matching documentation under [`docs/<institution>.md`](https://github.com/nf-core/configs/tree/master/docs). In our experience, these config files work out-of-the-box with most nf-core pipelines, however [process-specific configurations](https://docs.seqera.io/nextflow/config#process-selectors) may be necessary depending on the specific resource requirements of a given analysis.

1. Search the [list of available configs](https://nf-co.re/configs) for your institution or cluster and read its documentation page.
2. nf-core pipelines load nf-core/configs automatically, so select the profile by name: `-profile <institution>`.
3. For pipelines that do not use the nf-core template, download the file and pass it with `-c`:

```bash
curl -fsSL -o hpc.config \
    https://raw.githubusercontent.com/nf-core/configs/master/conf/<institution>.config
nextflow run <pipeline> -c hpc.config <pipeline args>
```

!!! note "No Config for Your Cluster?"
    If no profile exists for your system, ask your HPC administrators whether they maintain a site configuration, or start from the [minimal site config](#minimal-site-config) below. Consider [contributing it to nf-core/configs](https://github.com/nf-core/configs#adding-a-new-config) so others can benefit.

!!! warning "Important"
    The `master` branch of nf-core/configs is updated continually, **which means profiles are subject to change.** It is advised when using shared config files for production workflows that the version used is pinned or that a copy is version controlled in the production pipeline code base so that runtime remains stable.

    Pin an nf-core pipeline to a specific nf-core/configs commit with `--custom_config_version <commit_sha>`, or version control a copy in nf-core specifications:

```bash
curl -fsSL -o conf/hpc.config \
    https://raw.githubusercontent.com/nf-core/configs/<commit_sha>/conf/<institution>.config
cat >> nextflow.config <<'EOF'

profiles {
    hpc {
        includeConfig 'conf/hpc.config'
    }
}
EOF
git add conf/hpc.config nextflow.config
git commit -m "conf: add hpc.config"
```

!!! note
    nf-core pipeline templates already contain a `profiles { }` block in `nextflow.config`. Add the `hpc` entry inside the existing block rather than creating a second one.

!!! warning
    Systems without internet access cannot fetch nf-core/configs at runtime. Clone the repository to shared storage and point pipelines at it with `--custom_config_base /path/to/nf-core-configs`, or use the version-controlled copy described above.

### Utilize Profiles

Nextflow profiles are used to select runtime configuration settings to easily deploy pipelines to various [execution scenarios](https://docs.seqera.io/nextflow/executor) like HPC, local, and cloud. The most common profile combination for production pipelines on HPC is `-profile <institution>,singularity`, which utilizes many HPC nodes in parallel for pipeline execution and ensures every process is containerized using Singularity, optimizing throughput and runtime stability.

| Profile | Use Case |
| --- | --- |
| **`<institution>`** | **Recommended profile for everyday and production use**. Institutional profile from nf-core/configs (or `hpc` for a version-controlled copy). Configures the scheduler executor, queues/partitions, and resource limits for the cluster. |
| **singularity** / **apptainer** | **Recommended container profile.** Enables Singularity/Apptainer features and disables other container software. Many institutional profiles already enable it. |
| **docker** | Container profile for workstations and cloud instances where Docker is available. Docker is usually unavailable on shared HPC systems. |
| **test** | Small test dataset and parameters defined by the pipeline. Useful for confirming the pipeline and configuration work before running real data. |
| **debug** | Defined by nf-core pipelines. Enables additional logging and keeps task work files for troubleshooting. |

!!! tip "Profile Order"
    Profiles are applied in the order listed, with later profiles taking precedence. Inspect the resolved settings with `nextflow config -profile <institution>,singularity <pipeline>`.

### Custom HPC Queue Process Labels

Shared config files can contain process labels which function to utilize certain HPC queues or partitions. Process labels typically configure generic resources that may be applied to multiple pipeline processes (e.g. `process_high` and `process_low`). More information about using process labels are found [here](https://docs.seqera.io/nextflow/config#process-selectors).

For example, a site config may define:

`process_gpu`: Uses the cluster's GPU queue/partition for process execution

`process_highmem`: Uses the cluster's high-memory queue/partition for process execution

Check your institution's documentation page in nf-core/configs for the labels and queues it provides.

### Minimal Site Config

The following example illustrates the settings a site config typically provides. Replace every queue, partition, path, and limit with values appropriate for your cluster.

```groovy title="conf/hpc.config"
params {
    config_profile_description = 'Example HPC cluster profile'
}

process {
    executor       = 'slurm'           // or 'sge', 'pbspro', 'lsf', ...
    queue          = 'standard'        // default partition/queue
    resourceLimits = [ cpus: 64, memory: 500.GB, time: 72.h ]

    withLabel: 'process_gpu' {
        queue           = 'gpu'
        clusterOptions  = '--gres=gpu:1'
        containerOptions = '--nv'
    }

    withLabel: 'process_highmem' {
        queue = 'highmem'
    }
}

executor {
    queueSize       = 100
    pollInterval    = '30 sec'
    submitRateLimit = '10/1min'
}

singularity {
    enabled    = true
    autoMounts = true
    // Image cache location; NXF_SINGULARITY_CACHEDIR can also set this
    cacheDir   = '/path/to/shared/singularity_cache'
}
```

### HPC Job Script Example

Below is an HPC job submission script template for Nextflow job submission. The compute resources defined in this example are almost always sufficient when using an institutional HPC profile, as heavy computation will be executed on designated HPC nodes. **Increasing CPUs and RAM in this context will not fix process resource errors, nor will improve performance of a pipeline. Process resources are dictated strictly through Nextflow configuration files.**

<u><strong>Edit the below example accordingly—do not simply copy/paste the below example verbatim.</strong></u>

=== "SLURM"

    ```bash
    #!/bin/bash

    # Job configuration example
    #SBATCH --output=nextflow.out
    #SBATCH --error=nextflow.err
    #SBATCH --job-name=nextflow
    #SBATCH --cpus-per-task=4 # <-- No need to increase!
    #SBATCH --time=72:00:00   # <-- Modify based on expected run time
    #SBATCH --mem=32G         # <-- No need to increase!
    #SBATCH --partition=<partition> # <-- A standard partition that permits long-running jobs

    # Load Nextflow (environment module, or a self-installed nextflow on PATH)
    module load nextflow/25.10.4 # <-- ALWAYS load a specific software version!

    # Force Nextflow to use desired version
    export NXF_VER='25.10.4'

    # Run pipeline
    nextflow run nf-core/<pipeline_name> \
        -revision X.X.X \
        -profile <institution>,singularity \
        -resume \
        <pipeline args>
    ```

=== "SGE"

    ```bash
    #!/bin/bash

    # Load global profile settings
    source /etc/profile

    # Job configuration example
    #$ -o nextflow.out
    #$ -e nextflow.err
    #$ -N nextflow
    #$ -pe smp 4 # <-- No need to increase!
    #$ -l h_rt=72:00:00 # <-- Modify based on expected run time
    #$ -l h_vmem=32G # <-- No need to increase!
    #$ -q <queue> # <-- A standard queue that permits long-running jobs
    #$ -cwd

    # Load Nextflow (environment module, or a self-installed nextflow on PATH)
    module load nextflow/25.10.4 # <-- ALWAYS load a specific software version!

    # Force Nextflow to use desired version
    export NXF_VER='25.10.4'

    # Run pipeline
    nextflow run nf-core/<pipeline_name> \
        -revision X.X.X \
        -profile <institution>,singularity \
        -resume \
        <pipeline args>
    ```

## Related Training

- Practice applying an institutional configuration while running an existing pipeline in [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md).
- Learn how to copy and version-control the institutional configuration in a pipeline project in [*Writing Bioinformatics Workflows in Nextflow*](writing-bioinformatics-workflows-in-nextflow.md).
- For configuration compatibility with Nextflow 26, see [*Navigating Strict Syntax in Nextflow 26*](navigating-strict-syntax-nextflow-26.md).

## Ongoing Maintenance and Communication

nf-core/configs is maintained by the nf-core community and the institutions that contribute profiles. Changes are visible in the repository's [commit history](https://github.com/nf-core/configs/commits/master), and questions can be raised in the `#configs` channel of the [nf-core Slack](https://nf-co.re/join/slack) or as [GitHub issues](https://github.com/nf-core/configs/issues).

Users are encouraged to stay informed and periodically review the latest updates to ensure smooth operation of their pipelines. Contact your HPC support team if you require computational assistance specific to your cluster.
