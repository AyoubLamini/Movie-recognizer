# Movie Recognition App

A Flutter app that recognizes movies through AI-powered description analysis and displays rich movie information using the OMDB API.

## Features

- 🎬 **Movie Description Analysis**: Describe a movie and get AI-powered suggestions
- 📱 **Rich Movie Details**: Display movie posters, ratings, cast, and plot information
- ⭐ **IMDB Integration**: Shows IMDB ratings and links to movie pages
- 🎥 **Trailer Links**: Direct links to YouTube trailers
- 📋 **Copy Functionality**: Tap to copy movie names
- 🌙 **Dark Theme**: Beautiful dark UI matching the provided template

## Setup Instructions

### 1. API Keys Required

You'll need two API keys to run this app:

#### OMDB API Key (for movie data)
1. Visit [OMDB API](https://www.omdbapi.com/apikey.aspx)
2. Sign up for a free API key
3. Copy your key

#### OpenRouter API Key (for AI movie suggestions)
1. Visit [OpenRouter](https://openrouter.ai/)
2. Sign up and get your API key
3. Copy your key

### 2. Configure Environment Variables

1. Update the `.env` file with your API keys:
```properties
FIND_MOVIE_KEY=your_openrouter_api_key_here
OMDB_API_KEY=your_omdb_api_key_here
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Run the App

```bash
flutter run
```

## Usage

1. **Describe a Movie**: Navigate to "Describe Movie" and enter a description
2. **AI Analysis**: The app uses AI to analyze your description and suggest a movie
3. **Rich Display**: View the movie with poster, rating, trailer links, and details
4. **Copy Movie Name**: Tap the movie title to copy it to clipboard
5. **External Links**: Tap "Watch Trailer" or "IMDb Page" to open in browser

## Architecture

- **Single File App**: All UI components in `lib/main.dart` for simplicity
- **OMDB Service**: `lib/omdb_service.dart` handles movie data fetching
- **DeepSeek Service**: `lib/find_by_chat.dart` handles AI movie suggestions
- **Dark Theme**: Custom dark color scheme matching the template design

## API Integration

### OMDB API
- Fetches movie details including poster, rating, cast, plot
- Handles both movies and TV series
- Graceful fallback when data is unavailable

### OpenRouter/DeepSeek
- AI-powered movie suggestion from descriptions
- Handles natural language processing for movie identification

## Error Handling

- Loading states with progress indicators
- Graceful fallbacks when APIs are unavailable
- Error messages for failed requests
- Offline poster placeholders with gradient backgrounds

## Performance

- Lazy loading of movie data
- Cached image loading for posters
- Efficient state management with StatefulWidget
- Responsive design for different screen sizes
