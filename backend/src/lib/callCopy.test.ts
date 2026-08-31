import { describe, expect, it } from "vitest";
import { callSystemMessageText, formatCallDuration } from "./callCopy";

describe("call copy", () => {
  it("formats duration as mm:ss", () => {
    expect(formatCallDuration(0)).toBe("00:00");
    expect(formatCallDuration(272)).toBe("04:32");
  });

  it("uses the connected and missed system message templates", () => {
    expect(callSystemMessageText("ended", 272)).toBe("Audio call • 04:32");
    expect(callSystemMessageText("ended", 272, "video")).toBe(
      "Video call • 04:32",
    );
    expect(callSystemMessageText("missed", null)).toBe("Missed audio call");
    expect(callSystemMessageText("missed", null, "video")).toBe(
      "Missed video call",
    );
    expect(callSystemMessageText("declined", null, "video")).toBe(
      "Missed video call",
    );
  });
});
