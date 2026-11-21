import Link from "next/link";

import { HeroSection } from "@/components/hero-section";

const steps = [
  {
    title: "Book a visit",
    copy: "Pick a time, share symptoms, and reserve your place in the daily queue.",
  },
  {
    title: "Pay securely",
    copy: "Confirm with EVC Plus or E-Dahab. You get a clear digital receipt.",
  },
  {
    title: "Meet your doctor",
    copy: "Join the video consultation, chat in-app, and receive your prescription.",
  },
] as const;

export default function HomePage() {
  return (
    <>
      <HeroSection />

      <section
        id="how-it-works"
        className="border-y border-line bg-white px-5 py-20 sm:px-8"
      >
        <div className="mx-auto max-w-6xl">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-brand-dark">
            How it works
          </p>
          <h2 className="mt-3 max-w-xl font-[family-name:var(--font-display)] text-3xl font-bold tracking-tight text-ink sm:text-4xl">
            From booking to consultation in three steps.
          </h2>

          <ol className="mt-12 grid gap-10 md:grid-cols-3 md:gap-8">
            {steps.map((step, index) => (
              <li key={step.title} className="relative">
                <span className="font-[family-name:var(--font-display)] text-5xl font-extrabold leading-none text-mist">
                  0{index + 1}
                </span>
                <h3 className="mt-4 text-xl font-semibold text-ink">
                  {step.title}
                </h3>
                <p className="mt-2 text-sm leading-relaxed text-ink-soft sm:text-base">
                  {step.copy}
                </p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      <section className="bg-white px-5 py-20 sm:px-8">
        <div className="mx-auto flex max-w-6xl flex-col gap-8 border border-line bg-[linear-gradient(135deg,#ffffff_0%,#e6f7f0_100%)] px-6 py-10 sm:px-10 md:flex-row md:items-end md:justify-between">
          <div className="max-w-xl">
            <p className="text-xs font-semibold uppercase tracking-[0.2em] text-brand-dark">
              For store review
            </p>
            <h2 className="mt-3 font-[family-name:var(--font-display)] text-3xl font-bold tracking-tight text-ink sm:text-4xl">
              Privacy &amp; terms are ready for App Store and Play Store.
            </h2>
            <p className="mt-4 text-base leading-relaxed text-ink-soft">
              Use these public URLs in your store listings, privacy questionnaire,
              and in-app legal links.
            </p>
          </div>

          <div className="flex flex-wrap gap-3">
            <Link
              href="/privacy"
              className="inline-flex rounded-full bg-brand px-6 py-3 text-sm font-semibold text-white transition hover:bg-brand-dark"
            >
              Privacy Policy
            </Link>
            <Link
              href="/terms"
              className="inline-flex rounded-full border border-line bg-white px-6 py-3 text-sm font-semibold text-ink transition hover:border-brand/40"
            >
              Terms of Service
            </Link>
            <Link
              href="/support"
              className="inline-flex rounded-full border border-line bg-white px-6 py-3 text-sm font-semibold text-ink transition hover:border-brand/40"
            >
              Support
            </Link>
          </div>
        </div>
      </section>
    </>
  );
}
