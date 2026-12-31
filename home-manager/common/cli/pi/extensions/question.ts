import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

const done = "選択を終える";

const parameters = Type.Object({
  questions: Type.Array(
    Type.Object({
      question: Type.String({ description: "What the user must decide" }),
      multiSelect: Type.Boolean({ description: "True when several options may be chosen" }),
      options: Type.Array(
        Type.Object({
          label: Type.String({ description: "Choice the user sees" }),
          description: Type.Optional(Type.String({ description: "Why this choice" })),
        }),
        { description: "Choices, with the recommended one first" },
      ),
    }),
  ),
});

type Question = {
  question: string;
  multiSelect: boolean;
  options: { label: string; description?: string }[];
};

const failure = (text: string) => {
  return {
    content: [{ type: "text" as const, text }],
    details: { error: text },
    isError: true,
  };
};

const displays = (options: Question["options"]): string[] => {
  const seen = new Set<string>();
  const labels: string[] = [];
  for (const option of options) {
    const label = option.description === undefined ? option.label : `${option.label} — ${option.description}`;
    if (label === done || seen.has(label)) {
      throw new Error(`option label collides: ${option.label}`);
    }
    seen.add(label);
    labels.push(label);
  }
  return labels;
};

const askUserQuestion = (pi: ExtensionAPI) => {
  pi.registerTool({
    name: "AskUserQuestion",
    label: "AskUserQuestion",
    description:
      "Ask the user one or more questions and wait for their choices. Call this before ending the turn when the next step depends on their decision.",
    promptSnippet: "Ask the user to decide with options",
    promptGuidelines: [
      "Call AskUserQuestion before ending the turn when the next step depends on the user's decision.",
      "Put the recommended option first and end its label with (Recommended).",
      "Set multiSelect to true only when several options may be chosen together.",
    ],
    parameters,
    executionMode: "sequential",
    execute: async (_toolCallId, params, _signal, _onUpdate, ctx) => {
      if (!ctx.hasUI) return failure("AskUserQuestion needs an interactive UI.");
      const questions: Question[] = params.questions;
      if (questions.length === 0) return failure("AskUserQuestion received no questions.");
      const answers: { question: string; selected: string[] }[] = [];
      for (const question of questions) {
        if (question.options.length === 0) return failure("A question has no options.");
        let labels: string[];
        try {
          labels = displays(question.options);
        } catch (error) {
          const message = error instanceof Error ? error.message : "option labels collide";
          return failure(message);
        }
        if (!question.multiSelect) {
          const choice = await ctx.ui.select(question.question, labels);
          if (choice === undefined || choice === null) return failure("The user dismissed the question.");
          const index = labels.indexOf(choice);
          if (index < 0) return failure("The selection is not one of the options.");
          answers.push({ question: question.question, selected: [question.options[index].label] });
          continue;
        }
        const selected: string[] = [];
        const remaining = labels.map((label, index) => ({ label, index }));
        for (;;) {
          const choice = await ctx.ui.select(question.question, [...remaining.map((item) => item.label), done]);
          if (choice === undefined || choice === null) return failure("The user dismissed the question.");
          if (choice === done) break;
          const picked = remaining.findIndex((item) => item.label === choice);
          if (picked < 0) return failure("The selection is not one of the options.");
          selected.push(question.options[remaining[picked].index].label);
          remaining.splice(picked, 1);
        }
        answers.push({ question: question.question, selected });
      }
      return {
        content: [{ type: "text" as const, text: JSON.stringify(answers) }],
        details: { answers },
      };
    },
  });
};

export default askUserQuestion;
