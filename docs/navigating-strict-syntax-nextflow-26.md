# Navigating Strict Syntax in Nextflow 26

Nextflow released a new major version in April 2026 that enforces strict syntax rules by default. This means most pipelines written prior to this release will be incompatible with the latest versions of Nextflow. Developers may find in-depth coverage on how to migrate code to strict syntax in:

- [nf-core's *Migrating to strict syntax*](https://nf-co.re/docs/developing/migration-guides/strict-syntax)
- [*Why parameters are strings all of a sudden*](https://nf-co.re/blog/2026/parameter-types)
- [*Preparing for strict syntax*](https://docs.seqera.io/nextflow/strict-syntax)
- [*Migrating to static typing*](https://docs.seqera.io/nextflow/tutorials/static-types)
- [*What's New in Nextflow 26.04—Strict Syntax, Records, Static Typing, Module Registry*](https://seqera.io/blog/nextflow-26-04/)

## Strict Syntax and Static Types

Nextflow has long-standing issues with vague error messages and lack of fine-grained control over data structures, leading to frustrating pipeline failures and debugging *ad nauseam*. The nf-core tools template and community-developed plugins aim to address these needs, for example nf-schema, which validates input parameters using type checking.

In Nextflow 26, these issues are addressed through native *strict syntax*. In addition, Nextflow now supports static types, which enables precise and robust data structures and subsequently vastly improves error handling, logging, and runtime stability.

*Historically, unrestricted access to Groovy allowed experienced developers to implement functionality that Nextflow itself lacked. However, this also encouraged non-robust implementations, such as using for and while loops which are not part of the standard DSL. The long-term goal for Nextflow is to evolve independently of Groovy and become a standalone programming language, abstracting Groovy away from the programming interface.*

## Resources for Nextflow 26

### Software Installation

Install the latest stable release of Nextflow v26 and the latest version of nf-core tools, which is *strict syntax* compliant, with pinned versions. This training was created and tested with Nextflow v26.04.4 and nf-core tools 4.0.2.

Install Nextflow by following the [Nextflow installation guide](https://docs.seqera.io/nextflow/install). Nextflow requires Java 17 or later. The self-install steps are:

```bash
curl -s https://get.nextflow.io | bash
chmod +x nextflow
mkdir -p $HOME/.local/bin/
mv nextflow $HOME/.local/bin/
export NXF_VER='26.04.4'   # Run the tested Nextflow version
```

Ensure `$HOME/.local/bin` is on your `PATH` (e.g. add `export PATH="$PATH:$HOME/.local/bin"` to `~/.bashrc`). `NXF_VER` makes the launcher download and run the pinned version.

Install nf-core tools by following the [nf-core tools installation guide](https://nf-co.re/docs/get_started/environment_setup/nf-core-tools), for example with pip in a Python (3.8+) virtual environment:

```bash
python3 -m venv ~/venvs/nf-core
source ~/venvs/nf-core/bin/activate
pip install nf-core==4.0.2
```

If your cluster provides [**environment modules**](# "Versioned software packages provided on an HPC system"), `module load nextflow/26.04.4 nf-core/4.0.2` is an alternative. Module names and available versions vary by system; run `module avail nextflow` to list them.

!!! warning
    Always specify a specific software version when installing or loading software. For example, `module load nextflow` will load the system default, which is not static. Not specifying a version undermines the reproducibility of an analysis and greatly increases the chance of unexpected failures in production.

Nextflow supports `NXF_SYNTAX_PARSER` as an environment variable:

```bash
export NXF_SYNTAX_PARSER=v1 # Legacy behavior
export NXF_SYNTAX_PARSER=v2 # Strict syntax enforcement (default)
```

Nextflow also supports the `NXF_VER` environment variable to ensure a particular version is used. This is highly suggested for production job scripts:

```bash
export NXF_VER='26.04.4'
nextflow run <args>
```

### Nextflow Configuration File for HPC

Institutional configuration files are not part of the pipeline code base and may also need updates for strict syntax. Check that the [nf-core/configs](https://github.com/nf-core/configs) profile for your system has been updated for strict syntax; when using a version-controlled copy, refresh it from upstream and run an integration test. See the [Nextflow HPC Config File Usage Guide](nextflow-config-usage-guide.md) for more information.

### Community Support

The [nf-core Slack](https://nf-co.re/join/slack) and the [Seqera Community Forum](https://community.seqera.io/) are available to address questions regarding Nextflow v26 and strict syntax.

### Trainings

Refer to [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md) to run current pipelines on HPC, [*Writing Bioinformatics Workflows in Nextflow*](writing-bioinformatics-workflows-in-nextflow.md) to develop strict-syntax-compatible pipeline code, and [*Engineering Production-Ready Nextflow Pipelines*](engineering-production-ready-nextflow-pipelines.md) to apply production-oriented practices.

The official [Nextflow Training](https://training.nextflow.io/) portal provides additional self-paced material, including strict syntax and static typing.

### Additional Resources

- [nf-core/rnaseq](https://nf-co.re/rnaseq/3.26.0) is one of the first pipelines to migrate to strict syntax; it is a great reference for modern Nextflow code implementations.
- VS Code users will be interested in the [Nextflow language server](https://docs.seqera.io/nextflow/vscode), which recently integrated support for automatically applying strict syntax to legacy code bases. Additionally, it provides inline syntax hints, debugging suggestions, and more.
