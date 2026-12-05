---
inclusion: always
---

# Shell (fish)

- The user's default shell is fish. Single-quote any pattern containing `$`;
  fish expands `$` inside double quotes.
- No heredocs (`<<'EOF'`); fish does not support them. Use a file-writing tool
  instead.
- Use `$status`, not `$?`, for the last exit code.
