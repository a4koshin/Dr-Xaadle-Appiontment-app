import Image from "next/image";

import { site } from "@/lib/site";

/**
 * Redesigned after rejecting faded full-bleed photo.
 * Mobbin refs:
 * - Ease: mint panels + clear photo (not washed overlay)
 * - Employment Hero: text left / framed portrait right
 * - Clockwise: mint brand field on white
 * - Headspace: airy white copy + strong CTA
 */
export function HeroSection() {
  return (
    <section className="relative overflow-hidden bg-white pt-24 sm:pt-28">
      {/* Soft mint atmosphere — no photo wash */}
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_100%_0%,rgba(63,180,137,0.14),transparent_42%),radial-gradient(ellipse_at_0%_80%,rgba(230,247,240,0.7),transparent_40%)]" />

      <div className="relative mx-auto grid min-h-[calc(100svh-5rem)] w-full max-w-6xl items-center gap-10 px-5 pb-14 pt-8 sm:px-8 lg:grid-cols-[1.05fr_0.95fr] lg:gap-14 lg:pb-20 lg:pt-10">
        {/* Copy */}
        <div className="max-w-xl">
          <p className="animate-rise font-[family-name:var(--font-display)] text-4xl font-extrabold leading-[0.95] tracking-tight text-ink sm:text-5xl md:text-6xl">
            {site.name}
          </p>

          <div className="nav-underline mt-5 h-[3px] w-16 rounded-full bg-brand" />

          <h1 className="animate-rise-delay mt-6 font-[family-name:var(--font-display)] text-2xl font-semibold leading-tight tracking-tight text-ink sm:text-3xl">
            {site.tagline}
          </h1>

          <p className="animate-rise-delay-2 mt-4 max-w-md text-base leading-relaxed text-ink-soft sm:text-lg">
            {site.description}
          </p>

          <div className="animate-rise-delay-2 mt-8 flex flex-wrap gap-3">
            <a
              href={site.playStoreUrl === "#" ? "/support" : site.playStoreUrl}
              className="inline-flex items-center justify-center rounded-full bg-brand px-6 py-3.5 text-sm font-semibold text-white shadow-[0_12px_28px_rgba(63,180,137,0.28)] transition hover:bg-brand-dark"
            >
              Get on Google Play
            </a>
            <a
              href={site.appStoreUrl === "#" ? "/support" : site.appStoreUrl}
              className="inline-flex items-center justify-center rounded-full border border-line bg-white px-6 py-3.5 text-sm font-semibold text-ink transition hover:border-brand/40 hover:text-brand-dark"
            >
              Download on App Store
            </a>
          </div>
        </div>

        {/* Crisp framed portrait — Employment Hero / Ease style */}
        <div className="animate-rise-delay relative mx-auto w-full max-w-md lg:max-w-none">
          <div className="absolute -inset-3 rounded-[2rem] bg-mist sm:-inset-4 sm:rounded-[2.5rem]" />
          <div className="absolute -right-4 top-8 hidden h-28 w-28 rounded-full bg-brand/20 blur-2xl sm:block" />
          <div className="absolute -bottom-6 -left-6 hidden h-32 w-32 rounded-full bg-brand/15 blur-2xl sm:block" />

          <div className="relative overflow-hidden rounded-[1.75rem] bg-field shadow-[0_24px_60px_rgba(6,26,64,0.12)] sm:rounded-[2rem]">
            <div className="relative aspect-[4/5] w-full">
              <Image
                src="/doctor.png"
                alt="Dr. Xaadle"
                fill
                priority
                className="hero-media object-cover object-[center_12%]"
                sizes="(max-width: 1024px) 90vw, 480px"
              />
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
