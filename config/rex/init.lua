-- Rex configuration.
--
-- Project sessionizer: jump between Rex sessions, and create one on first use
-- for every known project and each of its git worktrees.
--
--   cmd+shift+o  pick a running session, a project or a worktree
--   cmd+shift+g  pick a project, then a branch; the branch gets a worktree
--                (made by git-add-worktree) and a session of its own.
--                "New branch…" starts one from the project's HEAD.
--
-- Projects come from ~/.projects: one directory per line, `~` expanded, blank
-- lines and `#` comments ignored, glob patterns (`~/Workplace/*`) expanded.
-- Worktrees live where git-add-worktree puts them:
-- ${WORKTREES_HOME:-~/.worktrees}/<project>/<branch, / replaced by ->.

local HOME = os.getenv("HOME")
local PROJECTS_FILE = os.getenv("PROJECTS_FILE") or (HOME .. "/.projects")
local WORKTREES_HOME = (os.getenv("WORKTREES_HOME") or (HOME .. "/.worktrees")):gsub("/+$", "")

local SHELL_FLAVOR = "com.superlogical.terminal.shell"

---------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function lines(s)
  local out = {}
  for line in (s or ""):gmatch("[^\r\n]+") do
    out[#out + 1] = line
  end
  return out
end

local function basename(path)
  return path:match("([^/]+)/*$") or path
end

local function dirname(path)
  return path:match("^(.*)/[^/]+/*$") or "."
end

local function tilde(path)
  if path:sub(1, #HOME) == HOME then
    return "~" .. path:sub(#HOME + 1)
  end
  return path
end

-- Run argv, return trimmed stdout, or nil and stderr when it fails.
local function run(argv, cwd)
  local r = rex.exec(argv, cwd and { cwd = cwd } or {})
  if not r or not r.ok then
    return nil, r and r.stderr or "exec failed"
  end
  return trim(r.stdout), nil
end

local function note(msg)
  pcall(rex.log, msg)
end

-- A pick answers with the chosen id, or nil when dismissed. Accept a table
-- carrying the id as well, in case a version of Rex answers with one.
local function chosen_id(answer)
  if type(answer) == "table" then
    return answer.id or answer.value
  end
  return answer
end

local function typed_text(answer)
  if type(answer) == "table" then
    answer = answer.value or answer.text or answer.input
  end
  if type(answer) ~= "string" then
    return nil
  end
  answer = trim(answer)
  return answer ~= "" and answer or nil
end

---------------------------------------------------------------------------
-- projects and worktrees
---------------------------------------------------------------------------

-- Listing every worktree costs one `git worktree list` per project, which
-- adds up to seconds when run one after another. SCAN runs them all at once
-- and writes the answer to a cache file, so a picker reads the cache and
-- never waits for git.
--
-- The cache holds, per project, `D<TAB><dir>` followed by that repo's
-- `git worktree list --porcelain` output.
local CACHE = HOME .. "/.cache/rex/projects.txt"

-- sh script. $1 = cache file, then one ~/.projects pattern per argument.
local SCAN = [[
cache=$1; shift
tmp=$(mktemp -d) || exit 1
for p in "$@"; do
  case "$p" in
    *[*?[]*) for d in $p; do [ -d "$d" ] && echo "$d"; done ;;
    *) [ -d "$p" ] && echo "$p" ;;
  esac
done | awk '!seen[$0]++' > "$tmp/dirs"
i=0
while IFS= read -r d; do
  i=$((i+1))
  git -C "$d" worktree list --porcelain > "$tmp/$i" 2>/dev/null </dev/null &
done < "$tmp/dirs"
wait
i=0
while IFS= read -r d; do
  i=$((i+1))
  printf 'D\t%s\n' "$d"
  cat "$tmp/$i"
done < "$tmp/dirs" > "$tmp/out"
mkdir -p "$(dirname "$cache")"
mv "$tmp/out" "$cache.new" && mv "$cache.new" "$cache"
rm -rf "$tmp"
]]

-- The patterns of ~/.projects: `~` expanded, comments and blanks dropped.
local function project_patterns()
  local f = io.open(PROJECTS_FILE, "r")
  if not f then
    return {}
  end
  local out = {}
  for raw in f:lines() do
    local line = trim(raw:gsub("#.*$", ""))
    if line ~= "" then
      if line:sub(1, 1) == "~" then
        line = HOME .. line:sub(2)
      end
      out[#out + 1] = line
    end
  end
  f:close()
  return out
end

local function scan_args(prefix)
  local argv = {}
  for _, a in ipairs(prefix) do
    argv[#argv + 1] = a
  end
  argv[#argv + 1] = CACHE
  for _, p in ipairs(project_patterns()) do
    argv[#argv + 1] = p
  end
  return argv
end

-- Rebuild the cache now, and wait for it.
local function refresh_now()
  rex.exec(scan_args({ "sh", "-c", SCAN, "_" }))
end

-- Rebuild the cache in a detached process, and return at once.
local function refresh_later()
  rex.exec(scan_args({ "sh", "-c", 'nohup sh -c "$@" >/dev/null 2>&1 &', "_", SCAN, "_" }))
end

-- Read the cache: a list of { path, kind = "project" | "worktree", branch? },
-- each project followed by its linked worktrees. The first entry git prints
-- for a repo is its main tree, which is the project itself.
local function read_cache()
  local f = io.open(CACHE, "r")
  if not f then
    return nil
  end
  local out, seen = {}, {}
  local function add(entry)
    if not seen[entry.path] then
      seen[entry.path] = true
      out[#out + 1] = entry
    end
  end
  local project, current, first
  for line in f:lines() do
    local dir = line:match("^D\t(.+)$")
    if dir then
      project, current, first = dir, nil, true
      add({ path = dir, kind = "project" })
    else
      local path = line:match("^worktree (.+)$")
      if path then
        current = nil
        if first then
          first = false
        elseif path ~= project then
          current = { path = path, kind = "worktree" }
          add(current)
        end
      elseif current then
        local branch = line:match("^branch refs/heads/(.+)$")
        if branch then
          current.branch = branch
        end
      end
    end
  end
  f:close()
  return out
end

-- Every project directory, each followed by its linked worktrees. Answers
-- from the cache and refreshes it behind the caller, so the next call sees
-- worktrees made in the meantime. Only the very first call has to wait.
local function project_dirs()
  local found = read_cache()
  if not found then
    refresh_now()
    return read_cache() or {}
  end
  refresh_later()
  return found
end

local function dir_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

-- Session label for a directory: <project>-<branch> for a worktree under
-- WORKTREES_HOME (or the older <project>-worktrees/<branch> layout), the
-- directory's own name otherwise. `.` and `:` become `_`.
local function session_name(path)
  local parent = dirname(path)
  local parent_name = basename(parent)
  local name
  if dirname(parent) == WORKTREES_HOME then
    name = parent_name .. "-" .. basename(path)
  elseif parent_name:match("%-worktrees$") then
    name = parent_name:gsub("%-worktrees$", "") .. "-" .. basename(path)
  else
    name = basename(path)
  end
  return (name:gsub("[%.:]", "_"))
end

---------------------------------------------------------------------------
-- sessions
---------------------------------------------------------------------------

local function sessions()
  local r = rex.call("session.list")
  return (r and r.sessions) or {}
end

local function find_session(label)
  for _, s in ipairs(sessions()) do
    if s.label == label then
      return s.session_id
    end
  end
end

-- The session for dir, made on first use, then shown in the app.
local function go_to_dir(dir)
  local name = session_name(dir)
  local id = find_session(name)
  if not id and not dir_exists(dir) then
    -- The cache listed a worktree that has since been removed.
    note("sessionizer: " .. dir .. " no longer exists")
    refresh_later()
    return
  end
  if not id then
    local created = rex.call("session.create", {
      label = name,
      initial_windows = {
        {
          window_label = "shell",
          layout = { block = { flavor = SHELL_FLAVOR, options = { cwd = dir } } },
        },
      },
    })
    id = created and created.session_id
  end
  if not id then
    note("sessionizer: could not create a session for " .. dir)
    return
  end
  rex.client.queue("session.select", { session_id = id })
end

---------------------------------------------------------------------------
-- actions
---------------------------------------------------------------------------

rex.action({
  name = "sessionizer",
  title = "Go to Session or Project…",
  run = function()
    local items, named = {}, {}

    for _, s in ipairs(sessions()) do
      named[s.label] = true
      items[#items + 1] = { id = "session:" .. s.session_id, title = s.label, subtitle = "session" }
    end

    for _, p in ipairs(project_dirs()) do
      local name = session_name(p.path)
      if not named[name] then
        items[#items + 1] = {
          id = "dir:" .. p.path,
          title = name,
          subtitle = tilde(p.path),
          detail = p.kind == "worktree" and ("worktree · " .. (p.branch or "detached")) or "project",
        }
      end
    end

    local id = chosen_id(rex.ui.pick({ title = "Go to session or project", items = items }))
    if not id then
      return
    end
    local kind, value = id:match("^(%a+):(.+)$")
    if kind == "session" then
      rex.client.queue("session.select", { session_id = value })
    elseif kind == "dir" then
      go_to_dir(value)
    end
  end,
})

-- Branch names of a repo: local first, then origin's that have no local one.
local function branches_of(repo)
  local out = run({
    "git", "-C", repo, "for-each-ref", "--format=%(refname)", "refs/heads", "refs/remotes/origin",
  })
  local names, have, remote = {}, {}, {}
  for _, ref in ipairs(lines(out)) do
    local lb = ref:match("^refs/heads/(.+)$")
    local rb = ref:match("^refs/remotes/origin/(.+)$")
    if lb then
      have[lb] = true
      names[#names + 1] = lb
    elseif rb and rb ~= "HEAD" then
      remote[#remote + 1] = rb
    end
  end
  for _, rb in ipairs(remote) do
    if not have[rb] then
      names[#names + 1] = rb
    end
  end
  return names
end

rex.action({
  name = "worktree",
  title = "Open Worktree of a Project…",
  run = function()
    local repos = {}
    for _, p in ipairs(project_dirs()) do
      if p.kind == "project" then
        repos[#repos + 1] = { id = p.path, title = basename(p.path), subtitle = tilde(p.path) }
      end
    end

    local repo = chosen_id(rex.ui.pick({ title = "Project", items = repos }))
    if not repo then
      return
    end

    local items = { { id = "new", title = "New branch…", subtitle = "from " .. basename(repo) .. " HEAD" } }
    for _, b in ipairs(branches_of(repo)) do
      items[#items + 1] = { id = "branch:" .. b, title = b }
    end

    local id = chosen_id(rex.ui.pick({ title = "Branch in " .. basename(repo), items = items }))
    if not id then
      return
    end

    local branch
    if id == "new" then
      branch = typed_text(rex.ui.input({ title = "New branch in " .. basename(repo) }))
    else
      branch = id:match("^branch:(.+)$")
    end
    if not branch then
      return
    end

    -- git-add-worktree prints the worktree's path last, and reuses the
    -- worktree a branch already has.
    local out, err = run({ "git-add-worktree", branch }, repo)
    if not out then
      note("worktree: " .. (err or "git-add-worktree failed"))
      return
    end
    local lines_out = lines(out)
    local path = lines_out[#lines_out]
    if path then
      go_to_dir(path)
    end
  end,
})

rex.bind("cmd+shift+o", "sessionizer")
rex.bind("cmd+shift+g", "worktree")
