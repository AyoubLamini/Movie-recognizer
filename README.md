# Movie Recognition App

A cross-platform Flutter app and Fastify backend that uses Google's Gemini AI to identify movies from images, short video clips, or text descriptions, enriched with rich details from the OMDb API.

## 🌟 Features

- **Google Authentication**: Secure login using Google Sign-in on Android, iOS, and Web.
- **JWT Protection**: Backend API secured with fastify-jwt tokens.
- **Multimodal AI Recognition**:
  - 🖼️ **Images**: Upload a movie screenshot or poster.
  - 🎥 **Video**: Upload a short video clip/scene.
  - 📝 **Text**: Describe a movie's plot or quotes.
- **Rich Movie Details**: High-quality posters, IMDB ratings, cast, and plot information powered by OMDb.
- **Watchlist**: Save recognized movies/shows to a personal watchlist, mark them as watched, and leave a personal rating.
- **Credits System**: Each user starts with a credit balance that's deducted per recognition request (2 credits for text, 5 for images, 15 for video), with automatic refunds on failed requests. "Get Credits" prompts (watch an ad or subscribe) appear when the balance runs low.

## 🏗️ Architecture

## 🏗️ Architecture

- **Frontend**: Flutter (Mobile & Web)
- **Backend**: Fastify (Node.js)
- **Database**: SQLite (via Prisma ORM)
- **AI Model**: Google Gemini (gemini-3.1-flash-lite)
- **External Data**: OMDb API

## 🚀 Setup Instructions

### 1. API Keys & OAuth Credentials Required

You will need the following credentials:

1. **Google Gemini API Key**: Get it from [Google AI Studio](https://aistudio.google.com/).
2. **OMDb API Key**: Get it from [OMDb API](https://www.omdbapi.com/).
3. **Google OAuth Client IDs**: 
   - An **Android Client ID** (mapped to your SHA-1 key for Flutter).
   - A **Web Client ID** (for the backend server to verify tokens).

### 2. Backend Setup (Fastify)

1. Navigate to the server folder:
   ```bash
   cd server
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Create a `.env` file in the `server/` directory:
   ```properties
   PORT=3000
   HOST=0.0.0.0
   GEMINI_API_KEY=your_gemini_api_key
   OMDB_API_KEY=your_omdb_api_key
   JWT_SECRET=super_secret_jwt_key
   GOOGLE_CLIENT_ID=your_web_oauth_client_id
   ```
4. Initialize the Prisma SQLite database:
   ```bash
   npx prisma db push
   ```
5. Start the development server:
   ```bash
   npm run dev
   ```

### 3. Frontend Setup (Flutter)

1. Return to the root folder:
   ```bash
   cd ..
   ```
2. Create a `.env` file in the root directory:
   ```properties
   GOOGLE_CLIENT_ID=your_web_oauth_client_id
   ```
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Run the app:
   ```bash
   flutter run
   ```

## 🔒 Security

This application uses a secure handshake between the Flutter App and Fastify Backend:
1. Flutter gets an `idToken` from the native Google Sign-in flow.
2. The Fastify backend cryptographically verifies the token using `google-auth-library`.
3. Fastify issues a signed `JWT` and stores the user in the SQLite database.
4. All AI inference endpoints (`/api/recognize/*`) are protected by a Fastify middleware requiring this JWT via the `Authorization: Bearer <token>` header.
