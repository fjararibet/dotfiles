import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { js as beautify } from "@jsBeautify@";

export default function (pi: ExtensionAPI) {
  pi.registerToolRenderer((name, next) => {
    const renderer = next();
    const renderCall = renderer?.renderCall;
    if (name !== "codemode" || !renderCall) return renderer;

    return {
      ...renderer,
      renderCall(args, theme, context) {
        const source = args?.code;
        if (!context.argsComplete || typeof source !== "string" || source.length > 100_000)
          return renderCall(args, theme, context);

        // The built-in timer redraws this row. Format only once per source.
        const state = context.state;
        if (state.prettyCodemodeSource !== source) {
          state.prettyCodemodeSource = source;
          try {
            state.prettyCodemodeDisplay = beautify(source, { indent_size: 2, wrap_line_length: 88 });
          } catch {
            state.prettyCodemodeDisplay = source;
          }
        }
        return renderCall({ ...args, code: state.prettyCodemodeDisplay }, theme, context);
      },
    };
  });
}
