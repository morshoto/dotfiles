---
name: kaggle-submit
description: Use when the user asks to prepare standalone Kaggle submission folders, render notebook metadata from kaggle.yml, push a Kaggle notebook, or submit to a competition.
---

# kaggle-submit

Use this skill to prepare a local Kaggle notebook package or manage an authorized push, output download, or competition submission.

## Goals

- Read `kaggle.yml`.
- Select the active profile from top-level `profile:` unless the user overrides it.
- Build a separate work directory for each independently staged candidate or control.
- Render `kernel-metadata.json` for that directory's runnable notebook.
- Push the notebook with `kaggle kernels push`.
- Optionally wait for completion and download output.
- Optionally submit the output file to the competition.

## Important distinction

There are two different operations:

1. Kernel push
   - Uploads or updates a Kaggle notebook version.
   - Uses the profile's `notebook`, `kernel`, and `sources` config.
   - This is not a competition submission.

2. Competition submit
   - Submits a local output file such as `submission.zip` or `submission.csv`.
   - Uses the profile's `submit.competition`, `submit.file`, and `submit.message`.

Do not say the competition submission is complete unless `kaggle competitions submit` or the Python API equivalent has actually succeeded.

## Expected config

The repository should contain `kaggle.yml` shaped like this:

```yaml
profile: rtx-pro-6000

profiles:
  rtx-pro-6000:
    notebook: nb/train_028-controlled_ablation_sweep.ipynb
    parent:
      url: https://www.kaggle.com/code/...
      kernel: someone/example-kernel
      title: Example kernel
    kernel:
      id: bloodymonday/train-028-controlled-ablation-sweep
      title: train_028_controlled_ablation_sweep
      code_file: train_028-controlled_ablation_sweep.ipynb
      language: python
      kernel_type: notebook
      is_private: true
      enable_gpu: true
      enable_internet: false
      accelerator: NvidiaRtxPro6000
      timeout: 43200
    sources:
      competition_sources:
        - nvidia-nemotron-model-reasoning-challenge
      dataset_sources: []
      kernel_sources: []
      model_sources: []
    submit:
      competition: nvidia-nemotron-model-reasoning-challenge
      file: submission.zip
      message: experiment message
```

`parent:` is optional. The helper script should ignore unknown keys and only rely on the fields above.

## Default workflow

1. Inspect the repository's submission layout and select the requested candidate, notebook, and profile when `kaggle.yml` is used.
2. Create or reuse a dedicated folder for that candidate. Use the repository's numbering and naming convention. Give variants under the same issue distinct folders and reuse their existing folders on retries. Place one runnable notebook alongside its matching `kernel-metadata.json`. Check that `code_file` names that notebook and that the kernel ID belongs to the intended candidate.
3. Use the repository's local stager if available. Reuse verified metadata already in a standalone package. For a preparation-only request, finish after validating the local package.
4. For an authorized remote action, check Kaggle API availability.
   - Prefer the `kaggle` CLI if it is available.
   - If the CLI is missing but `kaggle.api.kaggle_api_extended.KaggleApi` imports, use the Python API fallback.
5. For an authorized notebook push, use `kaggle kernels push -p <candidate-folder>` or the repository's push helper. If the repository ships `scripts/kaggle/kaggle_submit.sh`, its push command is:

```bash
bash scripts/kaggle/kaggle_submit.sh --profile <profile> --push-only
```

6. If the user explicitly wants the final competition submission too, follow the competition's submission method. A code competition uses the exact approved notebook version. For a file-based submission with the repository helper, run:

```bash
bash scripts/kaggle/kaggle_submit.sh --profile <profile> --submit
```

## Safety checks

- When staging from `kaggle.yml`, confirm the selected profile exists.
- Fail if the notebook path does not exist.
- Fail if `kernel.id`, `kernel.code_file`, or `submit.competition` is missing when needed.
- Use a clean staging copy for the selected candidate if a previous run left stale files.
- Print the selected profile, notebook path, kernel id, and submit target.

Before competition submit:

- Verify the output file exists locally.
- If the file is supposed to come from Kaggle output, download it first.
- Do not submit a stale local `submission.zip` without checking its origin.

## Output style

Report:

- candidate folder
- selected profile
- notebook path
- kernel id
- Kaggle push result
- kernel version if available
- whether this was only a kernel push or also a competition submission
- final submission result if submitted
