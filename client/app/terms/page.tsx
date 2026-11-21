import type { Metadata } from "next";

import { LegalShell } from "@/components/legal-shell";
import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Terms of Service",
  description: `Terms that govern your use of the ${site.name} telehealth application.`,
};

export default function TermsPage() {
  return (
    <LegalShell
      title="Terms of Service"
      subtitle={`These Terms govern your access to and use of the ${site.name} mobile app and related services.`}
      updated={site.lastUpdated}
    >
      <p>
        By creating an account or using {site.name}, you agree to these Terms of
        Service (“Terms”). If you do not agree, do not use the app.
      </p>

      <h2>1. About the service</h2>
      <p>
        {site.name} is a telehealth platform that helps patients book
        consultations, pay consultation fees, message and video-call a doctor,
        and receive digital prescriptions and related care documents.
      </p>
      <p>
        The app facilitates remote consultations. It does not replace emergency
        services. If you have a medical emergency, call your local emergency
        number immediately.
      </p>

      <h2>2. Eligibility</h2>
      <ul>
        <li>You must be legally able to enter a binding agreement.</li>
        <li>
          You must provide accurate registration information and keep it
          updated.
        </li>
        <li>
          If you use the app on behalf of someone else, you confirm you have
          authority to do so.
        </li>
      </ul>

      <h2>3. Accounts</h2>
      <p>
        You are responsible for activity under your account and for protecting
        your device and login methods (including OTP codes). Notify us promptly
        at{" "}
        <a href={`mailto:${site.supportEmail}`}>{site.supportEmail}</a> if you
        suspect unauthorized access.
      </p>

      <h2>4. Appointments &amp; queue</h2>
      <ul>
        <li>
          Booking creates a reservation that may expire if payment is not
          completed in time.
        </li>
        <li>
          A daily queue number may be assigned when you book; it is shown on
          your confirmation and receipt.
        </li>
        <li>
          Doctors may approve or decline appointment requests based on clinical
          and scheduling judgment.
        </li>
        <li>
          You should join video consultations on time and ensure a stable
          connection when possible.
        </li>
      </ul>

      <h2>5. Fees &amp; payments</h2>
      <p>
        Consultation fees are shown before payment. Payments are processed
        through supported mobile-money methods (such as EVC Plus or E-Dahab) via
        our payment partners. Successful payments generate a receipt in the app.
      </p>
      <p>
        Refunds, if any, are handled according to appointment outcomes (for
        example declined visits after successful payment) and applicable payment
        provider rules. Contact support for refund status questions.
      </p>

      <h2>6. Medical disclaimer</h2>
      <p>
        Information and care provided through the app depend on the information
        you share and the professional judgment of the consulting clinician.
        {site.name} is a technology platform and is not itself a hospital or
        insurer. No outcome is guaranteed. Always seek in-person care when
        advised or when symptoms worsen.
      </p>

      <h2>7. Acceptable use</h2>
      <p>You agree not to:</p>
      <ul>
        <li>Misrepresent your identity or medical information</li>
        <li>Harass clinicians, staff, or other users</li>
        <li>Attempt to disrupt, reverse engineer, or abuse the service</li>
        <li>Use the app for unlawful, fraudulent, or harmful purposes</li>
        <li>Upload illegal, abusive, or infringing content</li>
      </ul>

      <h2>8. Prescriptions &amp; records</h2>
      <p>
        Prescriptions and care documents issued in the app are provided by the
        consulting clinician for the patient under consultation. You are
        responsible for following clinical instructions and local pharmacy or
        regulatory requirements.
      </p>

      <h2>9. Intellectual property</h2>
      <p>
        The {site.name} name, branding, app design, and software are owned by us
        or our licensors. You receive a limited, non-exclusive, non-transferable
        license to use the app for personal, lawful telehealth purposes.
      </p>

      <h2>10. Privacy</h2>
      <p>
        Our{" "}
        <a href="/privacy">Privacy Policy</a> explains how we collect and use
        personal information. By using the app, you also acknowledge that
        Policy.
      </p>

      <h2>11. Service availability</h2>
      <p>
        We aim for reliable uptime but do not guarantee uninterrupted access.
        Features may change, and maintenance, network issues, or third-party
        outages (payments, push, video) can affect availability.
      </p>

      <h2>12. Suspension &amp; termination</h2>
      <p>
        We may suspend or terminate access if you violate these Terms, create
        risk for others, or misuse the platform. You may stop using the app and
        request account deletion as described in the Privacy Policy and in-app
        settings.
      </p>

      <h2>13. Disclaimers &amp; limitation of liability</h2>
      <p>
        To the fullest extent permitted by law, the service is provided “as is”
        and “as available.” We disclaim warranties of merchantability, fitness
        for a particular purpose, and non-infringement. We are not liable for
        indirect, incidental, special, consequential, or punitive damages, or
        for losses arising from medical decisions, payment-provider failures,
        network outages, or unauthorized device access, except where liability
        cannot be limited under applicable law.
      </p>

      <h2>14. Governing law</h2>
      <p>
        These Terms are governed by the laws of {site.region}, without regard to
        conflict-of-law principles, unless mandatory consumer protections in
        your country require otherwise.
      </p>

      <h2>15. Changes</h2>
      <p>
        We may update these Terms by posting a new version on this page and
        updating the “Last updated” date. Continued use after changes become
        effective constitutes acceptance of the revised Terms.
      </p>

      <h2>16. Contact</h2>
      <p>
        Questions about these Terms:{" "}
        <a href={`mailto:${site.supportEmail}`}>{site.supportEmail}</a>
        <br />
        Website: <a href={site.url}>{site.url}</a>
      </p>
    </LegalShell>
  );
}
