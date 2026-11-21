import type { Metadata } from "next";
import Link from "next/link";

import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Support",
  description: `Get help with ${site.name} bookings, payments, consultations, and account issues.`,
};

const topics = [
  {
    title: "Bookings & queue",
    body: "Need to change a visit time or check your queue number? Open the appointment in the app or email us with your phone number and booking time.",
  },
  {
    title: "Payments & receipts",
    body: "If a payment was deducted but the booking did not confirm, include the payment reference from your SMS or receipt so we can investigate.",
  },
  {
    title: "Calls & chat",
    body: "For video or messaging issues, tell us your device model, app version, and approximately when the problem happened.",
  },
  {
    title: "Privacy & account deletion",
    body: "Privacy requests and account deletion can be started from in-app settings or by emailing our privacy address.",
  },
] as const;

export default function SupportPage() {
  return (
    <div className="bg-white">
      <div className="border-b border-line bg-white px-5 pb-12 pt-28 sm:px-8">
        <div className="mx-auto max-w-3xl">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-brand-dark">
            Support
          </p>
          <h1 className="mt-3 font-[family-name:var(--font-display)] text-4xl font-bold tracking-tight text-ink sm:text-5xl">
            We’re here to help
          </h1>
          <div className="mt-4 h-[3px] w-16 bg-brand" />
          <p className="mt-5 max-w-2xl text-base leading-relaxed text-ink-soft">
            Use this page as your public support URL for App Store and Google
            Play listings.
          </p>
        </div>
      </div>

      <div className="mx-auto max-w-3xl px-5 py-12 sm:px-8 sm:py-16">
        <div className="rounded-[28px] border border-line bg-mist/70 px-6 py-8 sm:px-8">
          <p className="text-xs font-semibold uppercase tracking-[0.18em] text-brand-dark">
            Email us
          </p>
          <a
            href={`mailto:${site.supportEmail}`}
            className="mt-3 block font-[family-name:var(--font-display)] text-2xl font-bold tracking-tight text-ink sm:text-3xl"
          >
            {site.supportEmail}
          </a>
          <p className="mt-3 text-sm leading-relaxed text-ink-soft">
            Typical response time: within 1–2 business days. Privacy requests:{" "}
            <a
              href={`mailto:${site.privacyEmail}`}
              className="font-medium text-brand-dark underline underline-offset-3"
            >
              {site.privacyEmail}
            </a>
          </p>
        </div>

        <div className="mt-12 space-y-8">
          {topics.map((topic) => (
            <div key={topic.title}>
              <h2 className="font-[family-name:var(--font-display)] text-xl font-bold tracking-tight text-ink">
                {topic.title}
              </h2>
              <p className="mt-2 text-base leading-relaxed text-ink-soft">
                {topic.body}
              </p>
            </div>
          ))}
        </div>

        <div className="mt-12 flex flex-wrap gap-3 border-t border-line pt-8">
          <Link
            href="/privacy"
            className="rounded-full bg-brand px-5 py-2.5 text-sm font-semibold text-white transition hover:bg-brand-dark"
          >
            Privacy Policy
          </Link>
          <Link
            href="/terms"
            className="rounded-full border border-line bg-white px-5 py-2.5 text-sm font-semibold text-ink transition hover:border-brand/40"
          >
            Terms of Service
          </Link>
        </div>
      </div>
    </div>
  );
}
