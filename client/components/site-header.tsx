"use client";

import Image from "next/image";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";

import { site } from "@/lib/site";

const links = [
  { href: "/#how-it-works", label: "How it works" },
  { href: "/privacy", label: "Privacy" },
  { href: "/terms", label: "Terms" },
  { href: "/support", label: "Support" },
] as const;

function isActive(pathname: string, href: string) {
  if (href.startsWith("/#")) {
    return pathname === "/";
  }
  return pathname === href;
}

export function SiteHeader() {
  const pathname = usePathname();
  const [open, setOpen] = useState(false);

  useEffect(() => {
    setOpen(false);
  }, [pathname]);

  useEffect(() => {
    document.body.style.overflow = open ? "hidden" : "";
    return () => {
      document.body.style.overflow = "";
    };
  }, [open]);

  return (
    <>
      <header className="fixed inset-x-0 top-0 z-40">
        <div className="mx-auto max-w-6xl px-4 pt-4 sm:px-6">
          {/* Pattern: Headspace clarity + Garden floating pill + brand CTA */}
          <div className="flex h-14 items-center justify-between gap-3 rounded-full border border-line bg-white/95 px-2 pl-3 shadow-[0_8px_30px_rgba(6,26,64,0.06)] backdrop-blur-md sm:h-16 sm:px-3 sm:pl-4">
            <Link
              href="/"
              className="flex shrink-0 items-center gap-2.5 rounded-full py-1 pr-2"
              onClick={() => setOpen(false)}
            >
              <Image
                src="/app-icon.png"
                alt=""
                width={34}
                height={34}
                className="h-8 w-8 rounded-[10px] object-cover sm:h-9 sm:w-9"
                priority
              />
              <span className="font-[family-name:var(--font-display)] text-[15px] font-bold tracking-tight text-ink sm:text-base">
                {site.name}
              </span>
            </Link>

            <nav className="hidden items-center gap-1 md:flex">
              {links.map((link) => {
                const active = isActive(pathname, link.href);
                return (
                  <Link
                    key={link.href}
                    href={link.href}
                    className={[
                      "rounded-full px-3.5 py-2 text-sm font-medium transition",
                      active
                        ? "bg-mist text-brand-dark"
                        : "text-ink-soft hover:bg-field hover:text-ink",
                    ].join(" ")}
                  >
                    {link.label}
                  </Link>
                );
              })}
            </nav>

            <div className="flex items-center gap-2">
              <Link
                href="/support"
                className="hidden rounded-full px-3 py-2 text-sm font-medium text-ink-soft transition hover:text-ink lg:inline-flex"
              >
                Contact
              </Link>
              <Link
                href={site.playStoreUrl === "#" ? "/support" : site.playStoreUrl}
                className="inline-flex items-center justify-center rounded-full bg-brand px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-dark sm:px-5"
              >
                Get the app
              </Link>

              <button
                type="button"
                aria-label={open ? "Close menu" : "Open menu"}
                aria-expanded={open}
                onClick={() => setOpen((value) => !value)}
                className="inline-flex h-10 w-10 items-center justify-center rounded-full text-ink transition hover:bg-field md:hidden"
              >
                <span className="relative block h-3.5 w-4">
                  <span
                    className={[
                      "absolute left-0 top-0 block h-[1.5px] w-4 rounded-full bg-ink transition",
                      open ? "translate-y-[6px] rotate-45" : "",
                    ].join(" ")}
                  />
                  <span
                    className={[
                      "absolute left-0 top-[6px] block h-[1.5px] w-4 rounded-full bg-ink transition",
                      open ? "opacity-0" : "",
                    ].join(" ")}
                  />
                  <span
                    className={[
                      "absolute left-0 top-[12px] block h-[1.5px] w-4 rounded-full bg-ink transition",
                      open ? "-translate-y-[6px] -rotate-45" : "",
                    ].join(" ")}
                  />
                </span>
              </button>
            </div>
          </div>
        </div>
      </header>

      {/* Mobile sheet */}
      <div
        className={[
          "fixed inset-0 z-30 bg-ink/20 backdrop-blur-[2px] transition md:hidden",
          open ? "pointer-events-auto opacity-100" : "pointer-events-none opacity-0",
        ].join(" ")}
        onClick={() => setOpen(false)}
        aria-hidden={!open}
      />
      <div
        className={[
          "fixed inset-x-4 top-[4.75rem] z-30 origin-top rounded-[28px] border border-line bg-white p-3 shadow-[0_20px_50px_rgba(6,26,64,0.12)] transition md:hidden",
          open
            ? "pointer-events-auto translate-y-0 scale-100 opacity-100"
            : "pointer-events-none -translate-y-2 scale-[0.98] opacity-0",
        ].join(" ")}
      >
        <nav className="flex flex-col gap-1">
          {links.map((link) => {
            const active = isActive(pathname, link.href);
            return (
              <Link
                key={link.href}
                href={link.href}
                onClick={() => setOpen(false)}
                className={[
                  "rounded-2xl px-4 py-3 text-base font-medium transition",
                  active
                    ? "bg-mist text-brand-dark"
                    : "text-ink hover:bg-field",
                ].join(" ")}
              >
                {link.label}
              </Link>
            );
          })}
        </nav>
        <div className="mt-2 border-t border-line pt-3">
          <Link
            href="/support"
            onClick={() => setOpen(false)}
            className="flex items-center justify-center rounded-full bg-brand px-4 py-3 text-sm font-semibold text-white"
          >
            Contact support
          </Link>
        </div>
      </div>
    </>
  );
}
