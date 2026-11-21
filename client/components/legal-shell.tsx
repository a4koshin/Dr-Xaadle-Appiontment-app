import type { ReactNode } from "react";

type LegalShellProps = {
  title: string;
  subtitle: string;
  updated: string;
  children: ReactNode;
};

export function LegalShell({
  title,
  subtitle,
  updated,
  children,
}: LegalShellProps) {
  return (
    <div className="bg-white">
      <div className="border-b border-line bg-white px-5 pb-12 pt-28 sm:px-8">
        <div className="mx-auto max-w-3xl">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-brand-dark">
            Legal
          </p>
          <h1 className="mt-3 font-[family-name:var(--font-display)] text-4xl font-bold tracking-tight text-ink sm:text-5xl">
            {title}
          </h1>
          <div className="mt-4 h-[3px] w-16 bg-brand" />
          <p className="mt-5 max-w-2xl text-base leading-relaxed text-ink-soft">
            {subtitle}
          </p>
          <p className="mt-6 text-sm text-muted">Last updated: {updated}</p>
        </div>
      </div>

      <article className="legal-prose mx-auto max-w-3xl px-5 py-12 sm:px-8 sm:py-16">
        {children}
      </article>
    </div>
  );
}
