# Dr. Xaadle — Landing & Legal Site

Public website for **Dr. Xaadle** with App Store / Google Play legal pages.

## Pages

| Path | Purpose |
|---|---|
| `/` | Product landing page |
| `/privacy` | Privacy Policy (store privacy URL) |
| `/terms` | Terms of Service |
| `/support` | Support / contact URL |

## Setup

```bash
cd client
npm install
npm run dev
```

Open [http://localhost:3000](http://localhost:3000).

## Store listing URLs

After you deploy (for example to `https://drxaadle.com`):

- **Privacy Policy:** `https://drxaadle.com/privacy`
- **Terms:** `https://drxaadle.com/terms`
- **Support:** `https://drxaadle.com/support`

Update contact emails and store links in `lib/site.ts` before launch.
