import { describe, expect, it } from "vitest";
import {
  assertAvCallAllowed,
  canPlaceAvCall,
  AV_CALL_WINDOW_ENDED_MESSAGE,
  withAvCallFields,
} from "../lib/avCallWindow";

describe("canPlaceAvCall / assertAvCallAllowed", () => {
  const now = new Date("2026-09-07T12:00:00.000Z");

  it("allows APPROVED appointments", () => {
    expect(
      canPlaceAvCall({ status: "APPROVED", completedAt: null }, now),
    ).toBe(true);
    expect(() =>
      assertAvCallAllowed({ status: "APPROVED", completedAt: null }, now),
    ).not.toThrow();
  });

  it("allows COMPLETED within 24 hours of completedAt", () => {
    const completedAt = new Date("2026-09-07T11:00:00.000Z");
    expect(
      canPlaceAvCall({ status: "COMPLETED", completedAt }, now),
    ).toBe(true);
  });

  it("rejects COMPLETED after 24 hours", () => {
    const completedAt = new Date("2026-09-06T11:00:00.000Z");
    expect(
      canPlaceAvCall({ status: "COMPLETED", completedAt }, now),
    ).toBe(false);
    expect(() =>
      assertAvCallAllowed({ status: "COMPLETED", completedAt }, now),
    ).toThrow(AV_CALL_WINDOW_ENDED_MESSAGE);
  });

  it("rejects COMPLETED without completedAt", () => {
    expect(
      canPlaceAvCall({ status: "COMPLETED", completedAt: null }, now),
    ).toBe(false);
  });

  it("rejects PENDING, DECLINED, and CANCELLED", () => {
    expect(canPlaceAvCall({ status: "PENDING" }, now)).toBe(false);
    expect(canPlaceAvCall({ status: "DECLINED" }, now)).toBe(false);
    expect(canPlaceAvCall({ status: "CANCELLED" }, now)).toBe(false);
  });

  it("attaches canPlaceAvCall on serialized appointments", () => {
    const stamped = withAvCallFields(
      {
        id: "a1",
        status: "COMPLETED",
        completedAt: new Date("2026-09-07T11:30:00.000Z"),
      },
      now,
    );
    expect(stamped.canPlaceAvCall).toBe(true);

    const expired = withAvCallFields(
      {
        id: "a2",
        status: "COMPLETED",
        completedAt: new Date("2026-09-05T12:00:00.000Z"),
      },
      now,
    );
    expect(expired.canPlaceAvCall).toBe(false);
  });
});
