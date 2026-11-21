import Link from "next/link";

import { site } from "@/lib/site";

export function SiteFooter() {
  return (
    <footer className="border-t border-line bg-white text-ink">
      <div className="mx-auto grid w-full max-w-6xl gap-10 px-5 py-14 sm:px-8 md:grid-cols-[1.4fr_1fr_1fr]">
        <div>
          <p className="font-[family-name:var(--font-display)] text-2xl font-bold tracking-tight text-ink">
            {site.name}
          </p>
          <p className="mt-3 max-w-sm text-sm leading-relaxed text-ink-soft">
            Telehealth for patients who need clear booking, secure payments, and
            real consultations — without the clinic wait.
          </p>
        </div>

        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.18em] text-brand-dark">
            Legal
          </p>
          <ul className="mt-4 space-y-3 text-sm text-ink-soft">
            <li>
              <Link href="/privacy" className="transition hover:text-brand-dark">
                Privacy Policy
              </Link>
            </li>
            <li>
              <Link href="/terms" className="transition hover:text-brand-dark">
                Terms of Service
              </Link>
            </li>
            <li>
              <Link href="/support" className="transition hover:text-brand-dark">
                Support
              </Link>
            </li>
          </ul>
        </div>

        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.18em] text-brand-dark">
            Contact
          </p>
          <ul className="mt-4 space-y-3 text-sm text-ink-soft">
            <li>
              <a
                href={`mailto:${site.supportEmail}`}
                className="transition hover:text-brand-dark"
              >
                {site.supportEmail}
              </a>
            </li>
            <li>
              <a
                href={`mailto:${site.privacyEmail}`}
                className="transition hover:text-brand-dark"
              >
                {site.privacyEmail}
              </a>
            </li>
          </ul>
        </div>
      </div>

      <div className="border-t border-line">
        <div className="mx-auto flex w-full max-w-6xl flex-col gap-2 px-5 py-5 text-xs text-muted sm:flex-row sm:items-center sm:justify-between sm:px-8">
          <p>
            © {site.copyrightYear} {site.legalName}. All rights reserved.
          </p>
          <p>Built for App Store &amp; Google Play compliance.</p>
        </div>
      </div>
    </footer>
  );
}
