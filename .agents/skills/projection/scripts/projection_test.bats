#!/usr/bin/env bats

# Tests for projection, alongside it.
#
# Run: bats .agents/skills/projection/scripts/projection_test.bats
#
# Needs uv and, on the first run, network: uv installs tree-sitter and the grammar pack
# into its cache. Each test builds a throwaway git repo with a small Clojure project and a
# two-crate Rust workspace.

SCRIPT="$BATS_TEST_DIRNAME/projection"

setup() {
  REPO=$(mktemp -d)
  cd "$REPO"
  git init -q -b main
  git config user.email t@example.com
  git config user.name t
  mkdir -p src/app/http crates/core/src/db crates/cli/src

  cat > src/app/core.clj <<'EOF'
(ns app.core
  (:require [app.db :as db]
            [clojure.string :as str]
            [app.http [server :as s]]))
(defn handler "doc" [req] (db/q req))
(defn- helper [] 1)
(def ^:private secret 1)
(defprotocol Store (put! [this k v]))
(defrecord Mem [state])
EOF
  printf '(ns app.db (:require #?(:clj [app.util :as u])))\n(defn q ([sql] sql) ([sql opts] sql))\n' > src/app/db.cljc
  printf '(ns app.util)\n(defn now [] 1)\n' > src/app/util.clj
  printf '(ns app.http.server (:require app.util))\n(defn start [port] port)\n' > src/app/http/server.clj

  printf '[workspace]\nmembers = ["crates/*"]\n' > Cargo.toml
  printf '[package]\nname = "my-core"\n' > crates/core/Cargo.toml
  printf '[package]\nname = "cli"\n' > crates/cli/Cargo.toml
  cat > crates/core/src/lib.rs <<'EOF'
pub mod db;
mod util;
#[cfg(test)]
mod tests;
pub fn run(x: u8) -> u8 { util::helper(); x }
pub(crate) fn hidden() {}
EOF
  printf 'pub mod conn;\n' > crates/core/src/db/mod.rs
  cat > crates/core/src/db/conn.rs <<'EOF'
/// A connection
pub struct Conn { pub url: String }
impl Conn { pub fn open(url: &str) -> Self { crate::util::helper(); todo!() } fn private(&self) {} }
EOF
  printf 'pub fn helper() {}\n' > crates/core/src/util.rs
  printf 'use crate::run;\n' > crates/core/src/tests.rs
  printf 'use my_core::{run, db::conn::Conn};\nfn main() { run(1); }\n' > crates/cli/src/main.rs

  git add -A
  git commit -qm base
}

teardown() {
  cd /
  rm -rf "$REPO"
}

ids() { jq -r '.entities[].id'; }
rels() { jq -r '.relationships[] | "\(.from) -> \(.to)"'; }

# ── Clojure ────────────────────────────────────────────────────────────────────

@test "namespaces link through prefix lists and reader conditionals, and libraries stay out" {
  run bash -c "'$SCRIPT' extract clj-namespaces | jq -r '.relationships[] | \"\(.from) -> \(.to)\"'"
  [ "$status" -eq 0 ]
  [ "$output" = "app.core -> app.db
app.core -> app.http.server
app.db -> app.util
app.http.server -> app.util" ]
}

@test "the public API leaves out defn- and ^:private and keeps every arity" {
  out=$("$SCRIPT" extract clj-public-api)
  [ "$(echo "$out" | ids | tr '\n' ' ')" = "app.core/Mem app.core/Store app.core/handler app.db/q app.http.server/start app.util/now " ]
  [ "$(echo "$out" | jq -c '.entities[] | select(.id == "app.db/q") | .data.arglists')" = '["[sql]","[sql opts]"]' ]
}

@test "a changed arglist is a modification, the API change a reviewer must see" {
  sed -i.bak 's/(defn handler "doc" \[req\]/(defn handler "doc" [req opts]/' src/app/core.clj
  out=$("$SCRIPT" compare clj-public-api)
  [ "$(echo "$out" | jq -r '.entities[] | select(.status == "modified") | .id')" = "app.core/handler" ]
  [ "$(echo "$out" | jq -c '.summary | del(.verdicts)')" = '{"added":0,"removed":0,"modified":1,"renamed":0,"relationships":{"added":0,"removed":0}}' ]
  [ "$(echo "$out" | jq -r '.entities[] | select(.status == "modified") | "\(.verdict): \(.reason)"')" = "breaking: no longer takes 1 arg(s)" ]
}

# ── Rust ───────────────────────────────────────────────────────────────────────

@test "modules come from the file layout, cfg(test) modules are left out, and crates link by name" {
  out=$("$SCRIPT" extract rust-modules)
  [ "$(echo "$out" | ids | tr '\n' ' ')" = "cli my_core my_core::db my_core::db::conn my_core::util " ]
  [ "$(echo "$out" | rels)" = "cli -> my_core
cli -> my_core::db::conn
my_core -> my_core::util
my_core::db::conn -> my_core::util" ]
}

@test "the Rust API holds plain pub items and pub methods, signatures without bodies" {
  out=$("$SCRIPT" extract rust-public-api)
  [ "$(echo "$out" | ids | tr '\n' ' ')" = "my_core::db::conn::Conn my_core::db::conn::Conn::open my_core::run my_core::util::helper " ]
  [ "$(echo "$out" | jq -r '.entities[] | select(.id == "my_core::run") | .data.sig')" = "pub fn run(x: u8) -> u8" ]
}

# ── Revisions ──────────────────────────────────────────────────────────────────

@test "a branch compared from its merge-base ignores what landed on main since" {
  git checkout -qb feat
  printf '(ns app.billing (:require [app.db :as db]))\n' > src/app/billing.clj
  git add -A && git commit -qm billing
  git checkout -q main
  printf '(ns app.audit)\n' > src/app/audit.clj
  git add -A && git commit -qm audit
  git checkout -q feat

  out=$("$SCRIPT" compare clj-namespaces main...feat)
  [ "$(echo "$out" | jq -r '.entities[] | select(.status != "unchanged") | "\(.status) \(.id)"')" = "added app.billing" ]
}

@test "a revision is read from git, not from the working tree" {
  echo '(defn extra [] 1)' >> src/app/util.clj
  [ "$("$SCRIPT" extract clj-public-api HEAD | jq '[.entities[] | select(.id == "app.util/extra")] | length')" -eq 0 ]
  [ "$("$SCRIPT" extract clj-public-api | jq '[.entities[] | select(.id == "app.util/extra")] | length')" -eq 1 ]
}

@test "a planned extraction compared with the code shows the work still missing" {
  "$SCRIPT" extract clj-namespaces |
    jq '.entities += [{id: "app.billing", kind: "namespace", group: "app", data: {}}]' > plan.json
  out=$("$SCRIPT" compare clj-namespaces --before plan.json)
  [ "$(echo "$out" | jq -r '.entities[] | select(.status != "unchanged") | "\(.status) \(.id)"')" = "removed app.billing" ]
}

@test "a declared previous id turns remove-and-add into a rename" {
  "$SCRIPT" extract clj-namespaces > before.json
  jq '(.entities[] | select(.id == "app.util")) |= (.id = "app.time" | .previousIds = ["app.util"])
      | (.relationships[] | select(.to == "app.util")) |= (.to = "app.time")' before.json > after.json
  out=$("$SCRIPT" compare clj-namespaces --before before.json --after after.json)
  [ "$(echo "$out" | jq -c '.summary | del(.verdicts)')" = '{"added":0,"removed":0,"modified":0,"renamed":1,"relationships":{"added":0,"removed":0}}' ]
}

@test "an unknown revision fails with git's reason and exit 2" {
  run "$SCRIPT" compare clj-namespaces nope...HEAD
  [ "$status" -eq 2 ]
  [[ "$output" == *"nope"* ]]
}

# ── Render ─────────────────────────────────────────────────────────────────────

@test "a comparison renders only what changed and what it touches, styled by status" {
  printf '(ns app.http.server)\n' > src/app/http/server.clj
  out=$("$SCRIPT" compare clj-namespaces | "$SCRIPT" render)
  [[ "$out" == flowchart* ]]
  [[ "$out" == *'["server"]'* ]]
  [[ "$out" == *'["util"]'* ]]
  [[ "$out" != *'["core"]'* ]]
  [[ "$out" == *"-.->"* ]]
  [[ "$out" == *"linkStyle 0 stroke:#dc2626"* ]]
}

@test "an aspect without relationships renders as markdown" {
  out=$("$SCRIPT" extract clj-public-api | "$SCRIPT" render)
  [[ "$out" == "## clj-public-api @ working-tree"* ]]
  [[ "$out" == *'- `app.db/q` (defn)'* ]]
}

# ── Repository aspects ─────────────────────────────────────────────────────────

@test "a repo aspect built on query runs against the requested revision" {
  mkdir -p .projections/multimethods
  cat > .projections/multimethods/q.scm <<'EOF'
((list_lit . (sym_lit name: (sym_name) @head) . (sym_lit) @multi . (_) @dispatch)
 (#eq? @head "defmethod"))
EOF
  cat > .projections/multimethods/extract <<'EOF'
#!/usr/bin/env bash
"$PROJECTION" query clojure "$(dirname "$0")/q.scm" |
  jq -s '{entities: map({id: "\(.captures.multi[0]) \(.captures.dispatch[0])", kind: "method"}), relationships: []}'
EOF
  chmod +x .projections/multimethods/extract
  printf '(ns app.ev)\n(defmulti h :t)\n(defmethod h :a [e] e)\n' > src/app/ev.clj
  git add -A && git commit -qm ev
  printf '(defmethod h :b [e] e)\n' >> src/app/ev.clj

  [ "$("$SCRIPT" aspects | grep -c '^multimethods')" -eq 1 ]
  [ "$("$SCRIPT" extract multimethods HEAD | ids)" = "h :a" ]
  [ "$("$SCRIPT" compare multimethods HEAD | jq -r '.entities[] | select(.status == "added") | .id')" = "h :b" ]
}

# ── Calls and verdicts ─────────────────────────────────────────────────────────

@test "calls resolve :as aliases, :refer and same-namespace names, and skip #_ forms" {
  cat > src/app/core.clj <<'CLJ'
(ns app.core
  (:require [app.db :as db]
            [app.util :refer [now]]))
(defn- helper [x] #_(app.http.server/start 1) x)
(defn handler "doc" [req] (db/q (helper req)) (now))
CLJ
  run bash -c "'$SCRIPT' extract clj-calls | jq -r '.relationships[] | \"\(.from) -> \(.to)\"'"
  [ "$output" = "app.core/handler -> app.core/helper
app.core/handler -> app.db/q
app.core/handler -> app.util/now" ]
}

@test "a defmethod of another namespace's multimethod is named after that multimethod" {
  printf '(ns app.ev)\n(defmulti handle :t)\n' > src/app/ev.clj
  printf '(ns app.ev-impl (:require [app.ev :as ev]))\n(defmethod ev/handle :paid [e] e)\n' > src/app/ev_impl.clj
  out=$("$SCRIPT" extract clj-calls)
  [ "$(echo "$out" | jq -r '.entities[] | select(.kind == "defmethod") | "\(.id) \(.group)"')" = "app.ev/handle :paid app.ev-impl" ]
  [ "$(echo "$out" | jq -r '.relationships[] | select(.kind == "implements") | .to')" = "app.ev/handle" ]
}

@test "verdicts: a lost arity breaks, a new arity adds, a new body is behavior" {
  sed -i.bak 's/(defn q (\[sql\] sql) (\[sql opts\] sql))/(defn q [sql opts] sql)/' src/app/db.cljc
  sed -i.bak 's/(defn start \[port\] port)/(defn start ([port] port) ([port host] port))/' src/app/http/server.clj
  sed -i.bak 's/(defn now \[\] 1)/(defn now [] 2)/' src/app/util.clj
  out=$("$SCRIPT" compare clj-calls)
  v() { echo "$out" | jq -r --arg id "$1" '.entities[] | select(.id == $id) | "\(.verdict): \(.reason)"'; }
  [ "$(v app.db/q)" = "breaking: no longer takes 1 arg(s)" ]
  [ "$(v app.http.server/start)" = "additive: now also takes 2 arg(s)" ]
  [ "$(v app.util/now)" = "behavior: body changed" ]
}

@test "the reading order puts a changed function before the changed functions that call it" {
  sed -i.bak 's/(defn handler "doc" \[req\] (db\/q req))/(defn handler "doc" [req] (db\/q req 1))/' src/app/core.clj
  sed -i.bak 's/(defn q (\[sql\] sql)/(defn q ([sql] (str sql))/' src/app/db.cljc
  [ "$("$SCRIPT" compare clj-calls | jq -c '.order')" = '["app.db/q","app.core/handler"]' ]
}

# ── Review page ────────────────────────────────────────────────────────────────

@test "review writes one self-contained page with every applicable aspect" {
  echo '(defn extra [] "</script><b>")' >> src/app/util.clj
  run "$SCRIPT" review HEAD -o "$REPO/review.html"
  [ "$status" -eq 0 ]
  [ "$output" = "$REPO/review.html" ]
  page=$(cat review.html)
  [[ "$page" == *"cytoscape"* ]]
  [[ "$page" != *'src="http'* ]]
  [ "$(grep -c '</script><b>' review.html)" -eq 0 ]
  data=$(sed -n 's|.*<script id="data" type="application/json">\(.*\)</script>.*|\1|p' review.html)
  [ "$(echo "$data" | jq -r '[.docs[].aspect] | join(" ")')" = "clj-calls clj-public-api clj-namespaces rust-modules rust-public-api" ]
  [ "$(echo "$data" | jq -r '.range')" = "HEAD + working tree" ]
}
