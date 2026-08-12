export interface MovieDetails {
  title: string;
  year: string;
  rated: string;
  released: string;
  runtime: string;
  genre: string;
  director: string;
  writer: string;
  actors: string;
  plot: string;
  language: string;
  country: string;
  awards: string;
  poster: string;
  imdbRating: string;
  imdbID: string;
  type: string;
  totalSeasons?: string;
  displayType: string;
  imdbUrl: string;
  trailerSearchUrl: string;
}

export interface MatchInfo {
  movieName: string;
  releaseYear: string;
  confidence: string;
  explanation?: string;
}

export interface RecognitionResultData {
  movie: MovieDetails;
  match: MatchInfo;
  analyzeTime: string;
  type: 'image' | 'video' | 'text';
  inputDescription?: string;
}

export interface RecognitionResponse {
  success: boolean;
  data?: RecognitionResultData;
  error?: string;
}
