#!/usr/bin/env bash
# Team project Git workflow demo: repo, module branches, PRs, review, conflict resolution.
# Requirements: git and GitHub CLI (gh), logged in with:  gh auth login
# Usage: bash setup_team_repo.sh [repo-name]
set -euo pipefail

REPO="${1:-team-project}"
mkdir "$REPO" && cd "$REPO"

# ---------- 1. Set up the repository ----------
git init -b main
cat > README.md <<'EOF'
# Team Project
A team project with separate modules: auth, database, ui.

## Workflow
1. Create a branch per module: feature/<module>
2. Open a Pull Request into main
3. At least one teammate reviews and approves
4. Merge the PR; resolve any conflicts first
EOF
cat > config.txt <<'EOF'
app_name=TeamProject
version=1.0
EOF
mkdir auth database ui
touch auth/.gitkeep database/.gitkeep ui/.gitkeep
git add . && git commit -m "Initial project structure"

gh repo create "$REPO" --public --source=. --remote=origin --push

# ---------- 2. Branches for individual modules ----------
git checkout -b feature/auth
echo 'def login(user, pwd): return True' > auth/auth.py
git add . && git commit -m "auth: add login function"
git push -u origin feature/auth

git checkout main
git checkout -b feature/database
echo 'def connect(): return "db connected"' > database/db.py
git add . && git commit -m "database: add connect function"
git push -u origin feature/database

git checkout main
git checkout -b feature/ui
echo '<h1>Team Project</h1>' > ui/index.html
# Intentional conflict: both ui and database branches edit the same line of config.txt
sed -i 's/version=1.0/version=1.1-ui/' config.txt
git add . && git commit -m "ui: add homepage and bump version"
git push -u origin feature/ui

git checkout feature/database
sed -i 's/version=1.0/version=1.1-db/' config.txt
git add . && git commit -m "database: bump version"
git push

# ---------- 3. Pull requests + code review + merge ----------
gh pr create --base main --head feature/auth \
  --title "Add auth module" --body "Adds login function. Please review."
gh pr create --base main --head feature/database \
  --title "Add database module" --body "Adds DB connection. Please review."
gh pr create --base main --head feature/ui \
  --title "Add UI module" --body "Adds homepage."

# A teammate reviews (you cannot approve your own PR on GitHub).
# Teammates run:  gh pr review <number> --approve --body "LGTM"
# Then merge:
echo "Waiting for review. After a teammate approves PR #1, run:"
echo "  gh pr merge 1 --merge --delete-branch"
read -rp "Press Enter once PR #1 (auth) is approved and you want to merge it... "
gh pr merge 1 --merge --delete-branch

read -rp "Press Enter once PR #2 (database) is approved... "
gh pr merge 2 --merge --delete-branch

# ---------- 4. Resolve the conflict in PR #3 (ui) ----------
git checkout main && git pull origin main
git checkout feature/ui
if ! git merge main; then
  echo "Conflict detected in config.txt. Resolving..."
  # Keep a combined, correct value
  cat > config.txt <<'EOF'
app_name=TeamProject
version=1.1
EOF
  git add config.txt
  git commit -m "Resolve merge conflict in config.txt"
fi
git push
read -rp "Press Enter once PR #3 (ui) is approved... "
gh pr merge 3 --merge --delete-branch

echo
echo "Done. Your repository link:"
gh repo view --json url -q .url
