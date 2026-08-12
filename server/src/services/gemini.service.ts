import { GoogleGenerativeAI, Part } from '@google/generative-ai';
import { env } from '../config/env.js';
import { MatchInfo } from '../types/index.js';

export class GeminiService {
  private static genAI = new GoogleGenerativeAI(env.GEMINI_API_KEY);
  private static modelName = 'gemini-3.1-flash-lite';

  private static getModel() {
    return this.genAI.getGenerativeModel({
      model: this.modelName,
      generationConfig: {
        temperature: 0.2,
        maxOutputTokens: 256,
      },
    });
  }

  /**
   * Helper to convert Buffer to Gemini inline Part
   */
  private static bufferToGenerativePart(buffer: Buffer, mimeType: string = 'image/jpeg'): Part {
    return {
      inlineData: {
        data: buffer.toString('base64'),
        mimeType,
      },
    };
  }

  /**
   * Parse model response in "movie name|release year|confidence%" or text format
   */
  private static parseResponse(text: string): MatchInfo {
    console.log('[GeminiService] Raw AI Response:\n', text);
    const cleanText = text.replace(/\*\*/g, '').replace(/"/g, '').trim();

    // Check if the response contains '|'
    const pipeLine = cleanText.split('\n').find((l) => l.includes('|'));
    let movieName = '';
    let releaseYear = 'N/A';
    let confidence = '90%';

    if (pipeLine) {
      const parts = pipeLine.split('|').map((p) => p.trim());
      if (parts.length >= 1) movieName = parts[0];
      if (parts.length >= 2) releaseYear = parts[1];
      if (parts.length >= 3) confidence = parts[2];
    } else {
      // Extract year with regex
      const yearMatch = cleanText.match(/\b(19\d\d|20\d\d)\b/);
      if (yearMatch) {
        releaseYear = yearMatch[0];
      }
      // Extract confidence with regex
      const confMatch = cleanText.match(/\b(\d{1,3})%/);
      if (confMatch) {
        confidence = `${confMatch[1]}%`;
      }
      // First non-empty line as candidate title
      const firstLine = cleanText.split('\n').map((s) => s.trim()).filter((s) => s.length > 0)[0] || '';
      // Remove year in parenthesis e.g. "Inception (2010)" -> "Inception"
      movieName = firstLine.replace(/\(\d{4}\)/g, '').replace(/^(movie|title|film)\s*:\s*/i, '').trim();
    }

    // Clean up title
    movieName = movieName.replace(/^["'`]|["'`]$/g, '').trim();

    // Filter invalid identification answers
    const lower = movieName.toLowerCase();
    if (
      !movieName ||
      lower.startsWith('error') ||
      lower.startsWith('failed') ||
      lower.includes('not found') ||
      lower.includes('unknown') ||
      lower.includes('cannot identify') ||
      lower.includes('not enough')
    ) {
      throw new Error('Could not identify a movie or TV show. Please try with clearer media or more details.');
    }

    const matchedYear = releaseYear.match(/\b(19\d\d|20\d\d)\b/);
    const cleanConf = confidence.replace('%', '').trim();
    const finalConfidence = cleanConf && !isNaN(Number(cleanConf)) ? `${cleanConf}%` : '90%';

    return {
      movieName,
      releaseYear: matchedYear ? matchedYear[0] : releaseYear,
      confidence: finalConfidence,
    };
  }

  /**
   * Identify movie from a single processed image
   */
  static async identifyFromImage(imageBuffer: Buffer): Promise<MatchInfo> {
    const model = this.getModel();
    const prompt =
      'You are a movie and TV series identifier expert. Analyze this image (screenshot, scene, poster, or actor in character) and identify the exact movie or TV series.\n' +
      'Respond ONLY in this exact format: movie name|release year|confidence% (for example: Inception|2010|95%). If you cannot identify it, reply: not found.';

    const imagePart = this.bufferToGenerativePart(imageBuffer, 'image/jpeg');

    const result = await model.generateContent([prompt, imagePart]);
    const response = result.response.text();

    return this.parseResponse(response);
  }

  /**
   * Identify movie from multiple video frames
   */
  static async identifyFromVideoFrames(frameBuffers: Buffer[]): Promise<MatchInfo> {
    const model = this.getModel();
    const prompt =
      'You are a movie and TV series identifier expert. Analyze these consecutive frames from a video clip and identify the exact movie or TV series.\n' +
      'All frames belong to the same video. Use all visual cues (actors, costumes, cinematography, subtitles, setting) together.\n' +
      'Respond ONLY in this exact format: movie name|release year|confidence% (for example: The Dark Knight|2008|95%). If you cannot identify it, reply: not found.';

    const parts: (string | Part)[] = [prompt];
    for (const frame of frameBuffers) {
      parts.push(this.bufferToGenerativePart(frame, 'image/jpeg'));
    }

    const result = await model.generateContent(parts);
    const response = result.response.text();

    return this.parseResponse(response);
  }

  /**
   * Identify movie from user text description
   */
  static async identifyFromText(description: string): Promise<MatchInfo> {
    const model = this.getModel();
    const prompt =
      'You are a movie and TV series identifier expert. Based on the user description, identify the exact movie or TV series.\n' +
      'Respond ONLY in this exact format: movie name|release year|confidence% (for example: Interstellar|2014|95%). If no match is found, reply: not found.\n\n' +
      `User Description: ${description}`;

    const result = await model.generateContent([prompt]);
    const response = result.response.text();

    return this.parseResponse(response);
  }
}
