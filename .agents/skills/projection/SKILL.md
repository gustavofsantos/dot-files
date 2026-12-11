---
name: projection
description: >
  Show a repository's structure (Clojure namespaces and public vars, Rust modules and pub API,
  or a repo-defined aspect) as a diagram or list for one revision or for what changed between
  two, extracted with tree-sitter. Use on "projection", "show the namespace/module graph", "what
  changed structurally / in the API on this branch", or to plan a structure and then check the
  code against it.
---

# Projection

A projection is one aspect of a system extracted from the code into JSON, so it can be drawn
and compared without reading the code itself. There are three steps:

- **extract**: tree-sitter reads one revision and produces an extraction.
- **compare**: matches two extractions by entity id.
- **render**: draws the result as Mermaid, or as Markdown when the aspect has no relationships.

```bash
P="$HOME/.agents/skills/projection/scripts/projection"
"$P" aspects                                   # built-ins, plus this repo's .projections/*
"$P" extract clj-namespaces | "$P" render      # working tree, uncommitted work included
"$P" compare clj-public-api main... | "$P" render --format markdown
"$P" compare rust-modules main...HEAD | "$P" render | pele -o /tmp/modules.png --width 1600
```

`compare` takes a RANGE:

- `A...` compares the merge-base of A and HEAD with the working tree. Use it to review the
  current branch.
- `A...B` compares from the merge-base of A and B.
- `A..B` compares the two revisions as they are.
- `A` alone compares A with the working tree.

To compare saved extractions instead, pass `--before FILE` and/or `--after FILE`. A side left
out is the working tree. The script needs `uv`. On its first run, `uv` installs tree-sitter
and the grammars.

## Steps

1. **Pick the aspect** that answers the question:
   - `clj-namespaces`: which in-repo namespaces require which.
   - `clj-public-api`: public vars with arglists, protocol methods and record fields.
   - `rust-modules`: crates and modules, and which module uses which.
   - `rust-public-api`: items declared plain `pub`, with signatures, plus trait impls.

   If none of these fits and the question will come up again, write a repo aspect
   (`references/aspects.md`). If it is a one-off, answer it directly.
2. **Run it.**
   - To review a change, use `compare` from the merge-base, never from the tip of `main`.
   - To understand code as it stands, use `extract`.
   - If a graph is too big to read, narrow the question rather than cutting nodes by hand.
     A comparison already shows only the changes and what they touch; `--all` shows
     everything.
3. **Show it.**
   - Render the Mermaid to an image with `pele` when the reader is a person, or keep it as
     text when it feeds back into your own work.
   - Lead with the summary line, then the diagram or list.
   - Name what the picture means for the change. For example, "`app.core` no longer depends
     on `app.db`; billing sits in between now", or "`handler` gained a required arg: every
     caller breaks".
   - Leave out unchanged entities unless the question is about them.
4. **Plan, then verify** (optional):
   - Extract the current state to a file and edit it into the structure you intend: add and
     remove entities and relationships, and give a renamed entity `previousIds`. This file is
     the plan.
   - Once the code is written, run `compare ASPECT --before plan.json`. If no changes are
     left, the code matches the plan. Anything that remains is either unfinished work or a
     deliberate departure from the plan, so say which.
   - Keep a plan that must outlive the session in the vault's `artifacts/`. Otherwise keep it
     in `/tmp`.

## Reading the output

- **Mermaid styles**:
  - Added entities are green, removed ones are red and dashed, modified ones are amber, and
    renamed ones are indigo.
  - Added relationships are thick green, removed ones are dashed red.
- **Ids carry identity.** An entity whose id changes counts as removed plus added, unless the
  newer extraction lists the old id in `previousIds`.
- **What counts as modified.** An entity is modified when its `kind` or `data` changes.
  `meta` (file, line) never counts.
- **What the aspects see.** They read syntax only, not types or macro expansion:
  - `rust-public-api` lists items declared `pub`, even inside private modules.
  - `clj-namespaces` drops requires of namespaces that are not in the repo (libraries).
  - Top-level forms behind reader conditionals are not read as public vars.
