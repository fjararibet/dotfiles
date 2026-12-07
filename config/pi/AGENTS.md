## Tool use

Use the native `read` and `edit` tools directly to inspect files and make targeted changes. For everything else, use `codemode`.

Compose multi-step work in codemode JavaScript, not Bash. `await` dependent calls, batch independent calls with `Promise.allSettled`, and handle branching, iteration, filtering, and formatting in JavaScript. When you need a shell command, call `tools.bash` for that one operation and use its result in JavaScript rather than building a shell pipeline or script.
