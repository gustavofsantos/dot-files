---
name: critical-review
description: Critically review the current change and cut it down to the smallest diff that still does the job, removing slop, needless guards, and duplicated tests.
disable-model-invocation: true
---

# Critical Review

Review the current implementation. Be critical. Remove what doesn't make sense so the
solution is simpler and more direct. The goal is the fewest changed lines that still deliver
what the task asked for.

Scope is the change itself: the branch diff against its base, plus uncommitted work. Read the
whole diff first, then the code around each hunk.

For every hunk, ask whether the task needs it. Cut, or rewrite smaller:

- slop: comments that narrate the code, docstrings that repeat the signature, leftover logs
- guards, locks, retries, fallbacks, and validation for states that cannot happen on that path
- speculative generality: options, parameters, config, abstractions, or helpers with one caller
- new code that duplicates something the codebase already has
- tests that repeat another test's promise, test the framework, or pin implementation details
- incidental churn: renames, reformatting, reordering, and refactors the task didn't call for
- files, branches, and code paths nothing reaches

Keep the behavior the task asked for, and keep a test when it is the only one enforcing a
promise. Leave code outside the diff alone, except to revert churn this change introduced.
When unsure whether something is needed, keep it and say why.

Run the tests after cutting. Report the diff size before and after, what you removed and why,
and anything suspicious you kept. List bugs you found; don't fix them here.
