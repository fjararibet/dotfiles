## Tool use

Use the native `read`, `write` and `edit` tools directly to inspect files and make targeted changes. For everything else, use `codemode`.

Use `tools.bash` for each shell or CLI operation. Keep shell pipelines scoped to a single operation, and use JavaScript to combine results across operations.

For ad hoc parsing, filtering, sorting, and aggregation, use JavaScript directly in codemode; don’t delegate that work to Python or another interpreter through `tools.bash` unless the task requires it.

Use direct tool calls as a fallback for operations that require them.


## Documentation

Do not write comments nor docs unless specifically asked to.

## Testing

Do not write tests to the repository. Testing can be done in temporary files.
