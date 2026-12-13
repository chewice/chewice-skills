---
name: scripting-style
description: Write, edit, review or refactor project-local exploratory research scripts in R, Python, Bash or notebooks (.R, .py, .sh, .ipynb). Use for GZDlab-style linear analysis, real data previews and reproducible steps. Exclude environment setup, public libraries, packages, general CLIs and workflow platforms.
---

# Scripting Style

> **Write the analysis, not an application around the analysis.**

Organize the work so a researcher can read, run, inspect and modify it in analysis order. Keep scientific choices visible. Simplify the machinery without reducing the requested scientific scope. Write comments, headings and user-facing explanations in the user's language and project style.

## Match the request

- **Plan or review only** — Deliver the requested plan, task prompt, handoff or findings. Do not run the proposed analysis or change files outside that request. Do not create extra specs, plans, checklists or workflow documents.
- **Local edit** — Inspect the target and relevant same-type neighbors. Read only the matching guide sections for the operation and its dependencies. For example, a legend edit in R needs the [plotting section](references/r-analysis.md#plot-directly-with-the-appropriate-tools). Preserve unrelated code, layout and execution behavior.
- **New analysis or substantial extension** — Read the guide for the target type. Work from the confirmed inputs, current question and downstream needs. Add the next step once its scientific basis is clear.
- **Style refactor** — Read the relevant type guide and any user-specified same-type reference. Follow the requested reading order even when an existing abstraction needs to change. Preserve scientific choices, results and execution contracts. Use the [R comparisons](references/r-style-comparisons.md) only for relevant R structure or readability questions.

| Target | Guide | Template for a new file without a closer project example |
| --- | --- | --- |
| `.R` | [R analysis](references/r-analysis.md) | [R](templates/linear-analysis.R) |
| `.py` | [Python analysis](references/python-analysis.md) | [Python](templates/linear-analysis.py) |
| `.sh` | [Bash analysis](references/bash-analysis.md) | [Bash](templates/external-analysis.sh) |
| `.ipynb` | [Notebook analysis](references/notebook-analysis.md) | [Python notebook](templates/linear-analysis.ipynb) |

Match each file to its own guide. For a notebook, identify the kernel and source language first. The notebook template assumes a Python kernel starting in the notebook directory. Replace all placeholders, including the Bash step title, and remove irrelevant blocks. Do not transfer section syntax, execution models or cell structure between file types.

User-supplied same-type examples take priority. For new code, consult the [GZDlab index](examples/example-index.yaml) only if the user supplies a source root or it resolves unambiguously in the workspace. Choose at most one primary example and one useful complement per type. If unavailable, use the guide and note that no source example was read. Do not guess paths or search the user's machine. Keep example sources read-only and borrow organization only. Never inherit methods, scientific parameters, conclusions, machine paths, installation steps or session cleanup.

## Work from evidence

**Explore in one session.** Write the current fragment, execute a line, selection or cell, inspect the actual result, then decide the next dependent step. Reuse the current R/Python process or notebook kernel. An ordinary interactive session is sufficient. Only consider `persistent-analysis-session` when expensive repeated loads or a specific persistence requirement justify it. Do not create a service as part of a routine script edit.

**Inspect what drives decisions.** After reading data, show real content such as a small matrix slice or a table head. Dimensions alone cannot show identifiers, encoding or values. Slice sparse objects before any dense conversion. Check type after extraction or conversion when it matters. After a consequential transformation show the summary, plot or diagnostic needed for the next choice. Keep previews local and small. Show a plot before basing a decision on it.

**Separate exploration from replay.** When a decision is unresolved, do not use Run All, repeated fresh processes or loops to bypass inspection. Proceed when the evidence suffices. Ask only about consequential choices the evidence cannot settle. Leave the specific question visible and omit dependent calls until resolved. For code-only work, leave meaningful previews in the code and report what remains unverified. If interactive inspection is unavailable, explain the gap.

Once inputs, methods and parameters are confirmed, use a complete script, sequential notebook or simple loop with explicit checks and stopping conditions. On failure, stop the affected branch and dependent summaries. Never treat stale output as a successful rerun. Recompute affected downstream steps after a relevant change when execution is in scope. Keep replay independent of unrecorded session state by retaining the inputs, dependencies, decisions and order needed to reconstruct the result.

## Protect the scientific question

1. Reuse official or validated processed inputs after checking provenance, version, identifiers and scientific definition. Rebuild missing, incompatible or scientifically changed inputs, or when requested. If the project requires first-party releases, start the formal chain from them once and reuse verified derivatives thereafter. Author-published processed data can qualify. Apply this restriction only where specified.
2. Read usable formats directly. Transform or rename for a current operation, clearer representation or known consumer. Make assumptions and information loss explicit. Verify real fields, levels, grouping, model terms, units and layers against the object. Never force them to match a publication or expectation.
3. Assert conditions whose violation could silently invalidate the result. Check sample and feature identity, alignment, key cardinality, orientation and comparison validity as applicable. Handle actual exceptions separately after the established direct operation. Recheck the whole set if exceptions can collide with accepted rows. Avoid speculative recovery, broad exception suppression, silent sample loss, imputation or method substitution.
4. Keep the estimand, comparison unit, sample selection, parameter decisions, test family and correction scope visible. A requested output name does not establish a statistical method. Preserve prespecified thresholds. Discuss changes to these decisions as method changes. Do not tune toward significance, pass unresolved placeholders onward, fabricate data dependencies or invent settings to complete a script.
5. Compare alternatives only when warranted, using comparable evidence. Record the rationale for selection, distinguish exploratory choices from fixed ones and preserve meaningful negative findings and failed attempts. Interpret only results actually inspected. State remaining limitations.

## Make the analysis readable

Use the script or notebook directory as the working directory. Initialize it once per session following the type guide. For R, follow the [explicit relative startup sequence](references/r-analysis.md#enter-the-script-directory-from-the-project-root). Keep relative paths near their reads and writes, including project APIs and intermediate archives. Avoid machine-specific paths, root discovery and repeated directory changes.

Use analysis-step headings that describe the actual operation. Keep short comments about meaning, decisions and limitations beside the affected code. Separate preparation, transformation, inspection and saving groups with one blank line. Use spacing for small groups. Split expressions at meaningful intermediate results, keeping simple expressions compact. Use names a researcher can follow, including familiar abbreviations. Avoid narrating syntax or filling a predetermined chapter outline.

Prefer top-level sections in one analysis. Split files at genuine boundaries such as independent inputs or outputs, substantial computation, current reuse or human handoff. Avoid wrapping an analysis in `main()` or `run_analysis()` or adding a CLI, configuration layer, runner, registry, retries or pipeline for hypothetical reuse.

Inspect a representative case before extracting an unfamiliar repeated calculation. Retain narrow parsers, numerical kernels, parallel workers and stable plotting functions when useful. Keep dependencies explicit and define helpers before use. Leave sampling, feature selection, comparisons, statistical choices and interpretation visible at the call site. After inlining check for collisions, redundant aliases and switches. Preserve meaningful comparisons, resume modes and scientific checks.

For a supplied API, read [API boundaries](references/api-usage-boundary.md). Use its documented contract, inspect returns and respect excluded internals. Fix owned causes and affected callers within scope rather than adding fallback paths. Report opaque mismatches. Leave environments, editor settings and package development to separate tasks.

## Save and verify

- Follow the existing layout. Otherwise use `scripts/` for formal code and `output/` for products. In numbered workflows each producing stage owns its output directory, including needed coverage and exception tables. Downstream readers use those paths explicitly. Honor user-specified exceptions. For layout decisions, logs, temporary files, repairs or moves, consult [output and replay rules](references/output-layout.md).
- Save for a real downstream consumer, expensive reuse, human handoff or necessary evidence. Ordinary previews can stay in memory. Avoid immediate save/reload and redundant serialization. Do not automatically create a README, report, status file or evidence bundle.
- Show preparation, plotting, display and saving in reading order. Choose plotting tools by object and purpose. Set dimensions and units near export. At each write show the result, destination, filename and relevant writer options. Complete substantive processing before writing. Avoid generic save wrappers and object lookup. Retain purposeful loops and streaming writes.
- By default reruns replace this analysis's generated products at their intended paths. Do not add existence guards, automatic skips, backups, timestamps, overwrite prompts or directory deletion. Respect no-overwrite requests. Protect raw inputs, human-edited sources, unrelated files, research evidence and explicitly protected records.
- Verify actual resolved paths and downstream reads. A style-only change preserves file names, formats, ordering, writer options and append/overwrite behavior unless requested otherwise. Check scientific behavior separately from readability. A reader should be able to locate the input, explain the transformation, change a decision and trace its effects. Report what was tested, what was inspected only and any remaining gaps. Line counts and parse success cannot establish equivalence.

## Maintenance only

For example intake or changes to this skill, follow the [iteration interface](references/iteration-interface.md). Use [public source notes](references/public-repo-patterns.md) only for supplementary evidence or maintenance. Routine analysis never requires the maintenance workflow.
