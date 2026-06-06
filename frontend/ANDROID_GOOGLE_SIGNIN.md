# Android Google Sign-In setup

## 1. Firebase (project `dr-xaadle-b980d`)

1. [Firebase Console](https://console.firebase.google.com) → **dr-xaadle-b980d**
2. **Project settings** → Android app `com.kooshin.drxaadle`
3. Add **SHA-1**: `39:78:B0:DF:C2:85:60:11:AB:1F:BC:45:DD:6B:85:14:C5:4C:C0:82`
4. **Authentication** → **Google** → Enable
5. Download **google-services.json** → replace `android/app/google-services.json`  
   `oauth_client` must **not** be empty.

## 2. Web OAuth client (Google Cloud)

1. [Credentials](https://console.cloud.google.com/apis/credentials?project=dr-xaadle-b980d)
2. **Create credentials** → **OAuth client ID** → **Web application**
3. Copy the **Client ID** (ends with `.apps.googleusercontent.com`)

## 3. Backend `.env`

```env
GOOGLE_CLIENT_ID=512953409471-a4984i55e1sbbaheuo4qjlairplll38q.apps.googleusercontent.com
GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

Restart the backend. The app loads `GOOGLE_WEB_CLIENT_ID` from `GET /api/auth/google-config`.

## 4. Rebuild the app

```bash
cd frontend && flutter clean && flutter pub get && flutter run
```

Ensure `appConstants.baseUrl` points to your machine IP (phone and PC on same Wi‑Fi).
