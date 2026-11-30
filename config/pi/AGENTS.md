## Tool use

When a task requires tools, use `codemode` by default. Compose multi-step work in its JavaScript body: `await` dependent calls, batch independent calls with `Promise.allSettled`, and filter or transform their results there.

Use a direct tool only when `codemode` is unavailable or cannot perform the operation.
