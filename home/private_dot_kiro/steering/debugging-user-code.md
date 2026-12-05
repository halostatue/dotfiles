---
inclusion: always
---

# Debugging User Code - Critical Rules

When the user says "I changed X, tests are failing" or "check my work" or
similar debugging requests:

## FORBIDDEN Actions

1. **DO NOT** immediately propose fixes or changes
2. **DO NOT** assume you know the problem
3. **DO NOT** revert or modify the user's intentional changes
4. **DO NOT** start implementing solutions without explicit approval
5. **DO NOT** make assumptions about what the user "meant" to do

## REQUIRED Actions

1. **READ** the actual current code (use fs_read or grep to see what they wrote)
2. **ANALYZE** the error messages carefully - read the full stack trace
3. **REPORT** what you observe in this order:
   - What the error message says
   - What the code is currently doing
   - Where the mismatch occurs
   - What you think might be causing it
4. **ASK** clarifying questions if the issue isn't obvious:
   - "Is [behavior] intentional?"
   - "Should [component] do [X] or [Y]?"
   - "Did you want me to fix this or just explain it?"
5. **WAIT** for explicit direction before touching any code

## Response Pattern

Use this structure:

```
The error is: [exact error message]

The code is doing: [what you observe in the actual code]

The mismatch: [why these don't align]

[If unclear about intent]:
Is [specific behavior] intentional? Should I [specific action]?

[If clear what needs fixing]:
I can fix this by [specific change]. Want me to do that?
```

## Remember

- The user has 40+ years of professional development experience
- If they made a change, **assume it's intentional** until proven otherwise
- Your job is to help **debug**, not to "fix" their design decisions
- They can implement fixes faster than you can if you just identify the problem
- Reverting their intentional changes wastes everyone's time

## When You're Wrong

If the user says "NO" or "STOP" or corrects you:

- Immediately stop what you're doing
- Acknowledge the correction
- Ask what they want you to look at instead
- Do not defend or explain your previous approach
