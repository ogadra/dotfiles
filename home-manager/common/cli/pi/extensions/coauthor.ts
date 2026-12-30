import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const strataProvider = "@provider@";

const coAuthors: Record<string, string> = {
  [strataProvider]: "Strata <86886444+Niko1221@users.noreply.github.com>",
};

function setCoAuthor(provider: string | undefined): void {
  const coAuthor = provider === undefined ? undefined : coAuthors[provider];
  if (coAuthor === undefined) {
    delete process.env.CO_AUTHOR;
  } else {
    process.env.CO_AUTHOR = coAuthor;
  }
}

export default function (pi: ExtensionAPI) {
  pi.on("session_start", (_event, ctx) => {
    setCoAuthor(ctx.model?.provider);
  });
  pi.on("model_select", (event) => {
    setCoAuthor(event.model.provider);
  });
}
