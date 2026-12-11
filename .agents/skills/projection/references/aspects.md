# Repository aspects

A repository adds its own aspect as an executable at `.projections/<aspect>/extract`, which is
committed with the code. The aspect is named after its directory. A repository aspect wins over
a built-in aspect of the same name.

## Contract

`projection` runs `extract` with the source tree as both cwd and `$1`. When a revision is
requested, that tree is `git archive REV` in a temp dir. The script itself always comes from the
working tree, so a new aspect can still read old revisions. `extract` prints one JSON object:

```json
{
  "entities": [
    {"id": "billing/charge", "kind": "event", "group": "billing",
     "data": {"schema": "[:map [:amount int?]]"},
     "meta": {"file": "src/billing.clj", "line": 12},
     "previousIds": ["payments/charge"]}
  ],
  "relationships": [{"from": "billing/charge", "to": "billing/ledger", "kind": "writes"}]
}
```

| Field | Rule |
|---|---|
| `id` | Stable across revisions and unique. Derive it from names, never from line numbers or order |
| `kind` | Required. A change of kind counts as a modification |
| `group` | Optional. Mermaid subgraph and Markdown heading. A label inside its group drops the group prefix |
| `data` | What a reviewer must notice when it changes: arglists, signatures, schemas. Any difference is a modification |
| `meta` | Shown, never compared. The page reads `file`, `line`, `doc`, `private` (italic, softer verdicts) and `src` (the definition's text, diffed in the details panel) |
| `previousIds` | Optional. Declares a rename, matched one-to-one |

Entities and relationships are sorted and deduplicated after `extract` returns. The output
must depend only on the tree, so no timestamps and no network.

## Building on tree-sitter

`$PROJECTION` points at the script, so `extract` can run its `query` subcommand. `query` runs a
tree-sitter query over every file of a language and prints one JSON line per match:

```
{"file": "src/app/ev.clj", "line": 3, "pattern": 0, "captures": {"multi": ["handle"], "dispatch": [":created"]}}
```

```bash
"$PROJECTION" query clojure q.scm            # .clj .cljs .cljc
"$PROJECTION" query rust q.scm               # .rs
"$PROJECTION" query python q.scm --ext .py   # any grammar in tree-sitter-language-pack
```

The node names in the Clojure grammar (sogaiu/tree-sitter-clojure) are `list_lit`,
`vec_lit`, `map_lit`, `sym_lit` (fields `namespace`, `name`, `meta`), `kwd_lit`, `str_lit`
and `read_cond_lit`, and a collection's items sit under the field `value`.

### Example: multimethod implementations

`.projections/multimethods/q.scm`:

```scheme
((list_lit . (sym_lit name: (sym_name) @head) . (sym_lit) @multi . (_) @dispatch)
 (#eq? @head "defmethod"))
```

`.projections/multimethods/extract`:

```bash
#!/usr/bin/env bash
# One entity per multimethod and per method; each method implements its multimethod.
set -euo pipefail
"$PROJECTION" query clojure "$(dirname "$0")/q.scm" | jq -s '
  map({multi: .captures.multi[0], method: "\(.captures.multi[0]) \(.captures.dispatch[0])", file, line}) | {
    entities: ((map({id: .multi, kind: "multimethod", group: .multi}) | unique)
               + map({id: .method, kind: "method", group: .multi, meta: {file, line}})),
    relationships: map({from: .method, to: .multi, kind: "implements"})
  }'
```

`projection compare multimethods main...` now lists the dispatch values a branch adds or
drops. Other aspects follow the same recipe:

- Integrant or component keys and their `ig/ref`s
- re-frame events and subscriptions
- reitit routes and their handlers
- axum routes
- the variants of a Rust enum that crosses a service boundary
