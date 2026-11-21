import type { Metadata } from "next";

import { LegalShell } from "@/components/legal-shell";
import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Privacy Policy",
  description: `How ${site.name} collects, uses, and protects your personal and health information.`,
};

export default function PrivacyPage() {
  return (
    <LegalShell
      title="Privacy Policy"
      subtitle={`This Privacy Policy explains how ${site.name} collects, uses, shares, and protects information when you use our mobile application and related services.`}
      updated={site.lastUpdated}
    >
      <p>
        {site.name} (“we”, “us”, or “our”) provides telehealth booking,
        payments, messaging, and video consultations. By using the app, you
        agree to this Policy. If you do not agree, please do not use the
        service.
      </p>

      <h2>1. Who we are</h2>
      <p>
        Controller: {site.legalName}, operating in {site.region}. Privacy
        requests:{" "}
        <a href={`mailto:${site.privacyEmail}`}>{site.privacyEmail}</a>. General
        support:{" "}
        <a href={`mailto:${site.supportEmail}`}>{site.supportEmail}</a>.
      </p>

      <h2>2. Information we collect</h2>
      <h3>Account &amp; identity</h3>
      <ul>
        <li>Full name, phone number, and email address (when provided)</li>
        <li>Authentication data (for example OTP verification or sign-in tokens)</li>
        <li>Profile photo, if you upload one</li>
      </ul>

      <h3>Health &amp; consultation data</h3>
      <ul>
        <li>
          Appointment details (scheduled time, visit type, queue number, status)
        </li>
        <li>
          Triage information you submit (symptoms, severity, duration, notes)
        </li>
        <li>
          Optional health profile details (for example blood type, weight,
          allergies)
        </li>
        <li>Chat messages exchanged during care</li>
        <li>Prescriptions and renewal requests issued through the app</li>
        <li>Reviews or reports you submit after a consultation</li>
      </ul>

      <h3>Payments</h3>
      <ul>
        <li>Payment method choice (EVC Plus or E-Dahab)</li>
        <li>Phone number used for mobile money</li>
        <li>
          Transaction references, amounts, status, and timestamps from our
          payment provider
        </li>
      </ul>
      <p>
        We do not store your mobile-money PIN. Payment authorization is handled
        by the payment provider.
      </p>

      <h3>Device &amp; technical data</h3>
      <ul>
        <li>Device identifiers and push notification tokens</li>
        <li>App version, basic diagnostics, and connection quality signals</li>
        <li>IP address and standard server logs needed to operate the API</li>
      </ul>

      <h3>Video consultations</h3>
      <p>
        Video and audio sessions use encrypted real-time connections with access
        tokens. We process technical call metadata (for example join times and
        session status). We do not use consultation recordings as a product
        feature unless clearly disclosed and consented to in a future update.
      </p>

      <h2>3. How we use information</h2>
      <ul>
        <li>Create and manage your account</li>
        <li>Book, confirm, remind, and complete appointments</li>
        <li>Process payments and issue receipts</li>
        <li>Enable chat and video consultations with your doctor</li>
        <li>Deliver prescriptions and related care documents</li>
        <li>Send service notifications (approvals, reminders, messages)</li>
        <li>Improve reliability, prevent fraud, and secure the service</li>
        <li>Comply with legal obligations and respond to support requests</li>
      </ul>

      <h2>4. How we share information</h2>
      <p>We share information only as needed to provide care and run the app:</p>
      <ul>
        <li>
          <strong>Your doctor:</strong> appointment, triage, chat, call access,
          and relevant health profile details for consultations you book
        </li>
        <li>
          <strong>Payment providers:</strong> data required to initiate and
          verify mobile-money payments
        </li>
        <li>
          <strong>Infrastructure providers:</strong> hosting, push notifications,
          and real-time communication services that process data on our
          instructions
        </li>
        <li>
          <strong>Legal authorities:</strong> when required by applicable law or
          to protect rights, safety, and security
        </li>
      </ul>
      <p>We do not sell your personal information.</p>

      <h2>5. Legal bases (where applicable)</h2>
      <p>
        Where required, we process data based on contract performance (to provide
        the service you request), consent (for optional profile or marketing
        choices), legitimate interests (security and service improvement), and
        legal obligations.
      </p>

      <h2>6. Data retention</h2>
      <p>
        We retain account, appointment, payment, chat, and prescription records
        for as long as needed to provide the service, meet clinical and legal
        record-keeping needs, resolve disputes, and enforce our agreements.
        When you delete your account, we delete or anonymize personal data that
        is no longer required, except where retention is legally necessary.
      </p>

      <h2>7. Your choices &amp; rights</h2>
      <ul>
        <li>Access or update profile information in the app</li>
        <li>Request a copy of your data by contacting us</li>
        <li>Request correction of inaccurate information</li>
        <li>Delete your account from in-app privacy settings where available</li>
        <li>Disable push notifications in device settings</li>
        <li>Contact us to withdraw consent for optional processing</li>
      </ul>
      <p>
        Email{" "}
        <a href={`mailto:${site.privacyEmail}`}>{site.privacyEmail}</a> for
        privacy requests. We may need to verify your identity before fulfilling
        a request.
      </p>

      <h2>8. Security</h2>
      <p>
        We use industry-standard safeguards such as encrypted transport (HTTPS),
        authenticated API access, access controls, and encrypted consultation
        connections. No method of transmission or storage is 100% secure; please
        protect your device and login credentials.
      </p>

      <h2>9. Children’s privacy</h2>
      <p>
        The app is not directed to children under 13 (or the minimum age required
        in your country). We do not knowingly collect personal information from
        children. If you believe a child has provided data, contact us and we
        will take appropriate steps to delete it.
      </p>

      <h2>10. International processing</h2>
      <p>
        Your information may be processed on servers in {site.region} or in other
        countries where our service providers operate. We take steps reasonably
        designed to protect information according to this Policy.
      </p>

      <h2>11. Third-party links &amp; stores</h2>
      <p>
        The Apple App Store and Google Play are operated by third parties. Their
        privacy practices apply to store accounts, billing through the store (if
        any), and device permissions managed by the operating system.
      </p>

      <h2>12. Changes to this Policy</h2>
      <p>
        We may update this Privacy Policy from time to time. We will post the
        revised version on this page and update the “Last updated” date. Material
        changes may also be communicated in the app or by email/SMS where
        appropriate.
      </p>

      <h2>13. Contact</h2>
      <p>
        Privacy questions:{" "}
        <a href={`mailto:${site.privacyEmail}`}>{site.privacyEmail}</a>
        <br />
        Support:{" "}
        <a href={`mailto:${site.supportEmail}`}>{site.supportEmail}</a>
        <br />
        Website:{" "}
        <a href={site.url}>{site.url}</a>
      </p>
    </LegalShell>
  );
}
