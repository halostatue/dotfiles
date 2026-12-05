---
inclusion: always
---

# Editing files

- Edit files only with the editor tool. Never use `sed`, `awk`, Python, or
  other scripts to change file contents.
- Strip ANSI escape codes from command output with `ansifilter`, not `sed`.
