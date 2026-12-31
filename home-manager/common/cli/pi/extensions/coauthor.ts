import type {
  ExtensionAPI,
  ExtensionHandler,
  ModelSelectEvent,
  SessionStartEvent,
} from "@earendil-works/pi-coding-agent";

const strataProvider = "@provider@";

const coAuthors: Record<string, string> = {
  [strataProvider]: "Strata <86886444+Niko1221@users.noreply.github.com>",
};

const setCoAuthor = (provider: string | undefined): void => {
  const coAuthor = provider === undefined ? undefined : coAuthors[provider];
  if (coAuthor === undefined) {
    delete process.env.CO_AUTHOR;
  } else {
    process.env.CO_AUTHOR = coAuthor;
  }
};

const onSessionStart: ExtensionHandler<SessionStartEvent> = (_event, ctx) => {
  setCoAuthor(ctx.model?.provider);
};

const onModelSelect: ExtensionHandler<ModelSelectEvent> = (event) => {
  setCoAuthor(event.model.provider);
};

const coAuthorExtension = (pi: ExtensionAPI) => {
  pi.on("session_start", onSessionStart);
  pi.on("model_select", onModelSelect);
};

export default coAuthorExtension;
