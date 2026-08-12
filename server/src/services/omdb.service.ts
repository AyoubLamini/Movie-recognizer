import { env } from '../config/env.js';
import { MovieDetails } from '../types/index.js';

export class OmdbService {
  private static baseUrl = 'https://www.omdbapi.com/';

  /**
   * Fetch complete movie details from OMDb by title and optional year
   */
  static async getMovieDetails(title: string, releaseYear?: string): Promise<MovieDetails> {
    const cleanTitle = title.trim();
    const yearMatch = releaseYear ? releaseYear.match(/\b(19\d\d|20\d\d)\b/) : null;
    const yearParam = yearMatch ? `&y=${yearMatch[0]}` : '';

    try {
      // 1. First attempt: search with title and year
      const url1 = `${this.baseUrl}?apikey=${env.OMDB_API_KEY}&t=${encodeURIComponent(cleanTitle)}${yearParam}&plot=full`;
      const res1 = await fetch(url1);
      if (res1.ok) {
        const data1 = (await res1.json()) as any;
        if (data1.Response === 'True') {
          return this.formatMovieDetails(data1);
        }
      }

      // 2. Fallback attempt: search by title only if year search failed
      if (yearParam) {
        const url2 = `${this.baseUrl}?apikey=${env.OMDB_API_KEY}&t=${encodeURIComponent(cleanTitle)}&plot=full`;
        const res2 = await fetch(url2);
        if (res2.ok) {
          const data2 = (await res2.json()) as any;
          if (data2.Response === 'True') {
            return this.formatMovieDetails(data2);
          }
        }
      }
    } catch (error) {
      console.warn('OMDb request error:', error);
    }

    // 3. Fallback movie details if not found on OMDB
    return this.createFallbackDetails(cleanTitle, releaseYear || 'N/A');
  }

  private static formatMovieDetails(raw: Record<string, any>): MovieDetails {
    const title = raw.Title || '';
    const type = (raw.Type || 'movie').toLowerCase();
    const totalSeasons = raw.totalSeasons;
    const imdbID = raw.imdbID || '';

    let displayType = 'Movie';
    if (type === 'series') {
      displayType = totalSeasons ? `TV Series • ${totalSeasons} seasons` : 'TV Series';
    } else if (type === 'episode') {
      displayType = 'TV Episode';
    }

    return {
      title,
      year: raw.Year || '',
      rated: raw.Rated || 'N/A',
      released: raw.Released || '',
      runtime: raw.Runtime || '',
      genre: raw.Genre || '',
      director: raw.Director || '',
      writer: raw.Writer || '',
      actors: raw.Actors || '',
      plot: raw.Plot || '',
      language: raw.Language || '',
      country: raw.Country || '',
      awards: raw.Awards || '',
      poster: raw.Poster && raw.Poster !== 'N/A' ? raw.Poster : '',
      imdbRating: raw.imdbRating || 'N/A',
      imdbID,
      type,
      totalSeasons,
      displayType,
      imdbUrl: imdbID ? `https://www.imdb.com/title/${imdbID}/` : `https://www.imdb.com/find?q=${encodeURIComponent(title)}`,
      trailerSearchUrl: `https://www.youtube.com/results?search_query=${encodeURIComponent(title)}+trailer`,
    };
  }

  private static createFallbackDetails(title: string, year: string): MovieDetails {
    return {
      title,
      year,
      rated: 'N/A',
      released: 'N/A',
      runtime: 'N/A',
      genre: 'N/A',
      director: 'N/A',
      writer: 'N/A',
      actors: 'N/A',
      plot: 'Detailed movie metadata not found on OMDb, but identified by AI.',
      language: 'N/A',
      country: 'N/A',
      awards: 'N/A',
      poster: '',
      imdbRating: 'N/A',
      imdbID: '',
      type: 'movie',
      displayType: 'Movie / Show',
      imdbUrl: `https://www.imdb.com/find?q=${encodeURIComponent(title)}`,
      trailerSearchUrl: `https://www.youtube.com/results?search_query=${encodeURIComponent(title)}+trailer`,
    };
  }
}
