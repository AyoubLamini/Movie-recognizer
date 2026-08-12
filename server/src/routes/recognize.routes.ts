import { FastifyInstance, FastifyPluginOptions } from 'fastify';
import { MediaService } from '../services/media.service.js';
import { GeminiService } from '../services/gemini.service.js';
import { OmdbService } from '../services/omdb.service.js';
import { CreditsService } from '../services/credits.service.js';
import { RecognitionResponse } from '../types/index.js';
export async function recognizeRoutes(fastify: FastifyInstance, _options: FastifyPluginOptions) {
  // Health check endpoint
  fastify.get('/health', async () => {
    return {
      status: 'ok',
      service: 'movie-recognition-backend',
      timestamp: new Date().toISOString(),
    };
  });

  // Recognize from Image (multipart/form-data)
  fastify.post('/recognize/image', { preHandler: [fastify.authenticate] }, async (request, reply): Promise<RecognitionResponse | any> => {
    const startTime = Date.now();
    const userId = (request.user as any).id;
    console.log(`\n📥 [POST /api/recognize/image] Incoming request from ${request.ip}`);

    try {
      await CreditsService.deduct(userId, 5, 'Image Recognition');
    } catch (err: any) {
      if (err.name === 'InsufficientCredits') {
        return reply.status(402).send({ success: false, error: 'Insufficient credits. Requires 5 credits.' });
      }
      return reply.status(500).send({ success: false, error: 'Failed to process credits.' });
    }

    try {
      const file = await request.file();
      if (!file) {
        console.warn('⚠️ No image file uploaded in request.');
        reply.status(400);
        return { success: false, error: 'No image file uploaded.' };
      }

      console.log(`🖼️ Processing image: ${file.filename} (${file.mimetype})`);
      const buffer = await file.toBuffer();
      if (!buffer || buffer.length === 0) {
        reply.status(400);
        return { success: false, error: 'Uploaded image file is empty.' };
      }

      // 1. Process & compress image with Sharp
      const processedBuffer = await MediaService.processImage(buffer);

      // 2. Identify with Gemini
      const match = await GeminiService.identifyFromImage(processedBuffer);
      console.log(`🎬 AI Identified: "${match.movieName}" (${match.releaseYear}) with ${match.confidence} confidence`);

      // 3. Fetch enriched details from OMDb
      const movie = await OmdbService.getMovieDetails(match.movieName, match.releaseYear);

      const elapsedSec = ((Date.now() - startTime) / 1000).toFixed(1);
      console.log(`✅ Success in ${elapsedSec}s: "${movie.title}"`);

      return {
        success: true,
        data: {
          movie,
          match,
          analyzeTime: `${elapsedSec} s`,
          type: 'image',
        },
      };
    } catch (error: any) {
      try {
        await CreditsService.refund(userId, 5, 'Refund: Image Recognition Failed');
      } catch (refundErr) {
        console.error('⚠️ Failed to refund credits:', refundErr);
      }
      console.error('❌ Image Recognition Error:', error.message || error);
      return reply.send({
        success: false,
        error: error.message || 'Could not identify movie from image. Please try another image.',
      });
    }
  });

  // Recognize from Video (multipart/form-data)
  fastify.post('/recognize/video', { preHandler: [fastify.authenticate] }, async (request, reply): Promise<RecognitionResponse | any> => {
    const startTime = Date.now();
    const userId = (request.user as any).id;
    console.log(`\n📥 [POST /api/recognize/video] Incoming request from ${request.ip}`);

    try {
      await CreditsService.deduct(userId, 15, 'Video Recognition');
    } catch (err: any) {
      if (err.name === 'InsufficientCredits') {
        return reply.status(402).send({ success: false, error: 'Insufficient credits. Requires 15 credits.' });
      }
      return reply.status(500).send({ success: false, error: 'Failed to process credits.' });
    }

    try {
      const file = await request.file();
      if (!file) {
        console.warn('⚠️ No video file uploaded in request.');
        reply.status(400);
        return { success: false, error: 'No video file uploaded.' };
      }

      console.log(`🎥 Processing video: ${file.filename} (${file.mimetype})`);
      const buffer = await file.toBuffer();
      if (!buffer || buffer.length === 0) {
        reply.status(400);
        return { success: false, error: 'Uploaded video file is empty.' };
      }

      // 1. Extract and compress representative frames
      const frames = await MediaService.extractVideoFrames(buffer, file.filename);
      console.log(`🎞️ Extracted ${frames.length} frames for analysis`);

      // 2. Identify with Gemini
      const match = await GeminiService.identifyFromVideoFrames(frames);
      console.log(`🎬 AI Identified: "${match.movieName}" (${match.releaseYear}) with ${match.confidence} confidence`);

      // 3. Fetch enriched details from OMDb
      const movie = await OmdbService.getMovieDetails(match.movieName, match.releaseYear);

      const elapsedSec = ((Date.now() - startTime) / 1000).toFixed(1);
      console.log(`✅ Success in ${elapsedSec}s: "${movie.title}"`);

      return {
        success: true,
        data: {
          movie,
          match,
          analyzeTime: `${elapsedSec} s`,
          type: 'video',
        },
      };
    } catch (error: any) {
      try {
        await CreditsService.refund(userId, 15, 'Refund: Video Recognition Failed');
      } catch (refundErr) {
        console.error('⚠️ Failed to refund credits:', refundErr);
      }
      console.error('❌ Video Recognition Error:', error.message || error);
      return reply.send({
        success: false,
        error: error.message || 'Could not identify movie from video. Please try another clip.',
      });
    }
  });

  // Recognize from Text Description (JSON body)
  fastify.post<{ Body: { description?: string } }>(
    '/recognize/text',
    { preHandler: [fastify.authenticate] },
    async (request, reply): Promise<RecognitionResponse | any> => {
      const startTime = Date.now();
      const userId = (request.user as any).id;
      const description = request.body?.description?.trim();
      console.log(`\n📥 [POST /api/recognize/text] Incoming request from ${request.ip}`);
      console.log(`📝 Description: "${description}"`);

      try {
        await CreditsService.deduct(userId, 2, 'Text Recognition');
      } catch (err: any) {
        if (err.name === 'InsufficientCredits') {
          return reply.status(402).send({ success: false, error: 'Insufficient credits. Requires 2 credits.' });
        }
        return reply.status(500).send({ success: false, error: 'Failed to process credits.' });
      }

      if (!description) {
        await CreditsService.refund(userId, 2, 'Refund: Missing description');
        reply.status(400);
        return { success: false, error: 'Please provide a movie description.' };
      }

      try {
        // 1. Identify with Gemini
        const match = await GeminiService.identifyFromText(description);
        console.log(`🎬 AI Identified: "${match.movieName}" (${match.releaseYear}) with ${match.confidence} confidence`);

        // 2. Fetch enriched details from OMDb
        const movie = await OmdbService.getMovieDetails(match.movieName, match.releaseYear);

        const elapsedSec = ((Date.now() - startTime) / 1000).toFixed(1);
        console.log(`✅ Success in ${elapsedSec}s: "${movie.title}"`);

        return {
          success: true,
          data: {
            movie,
            match,
            analyzeTime: `${elapsedSec} s`,
            type: 'text',
            inputDescription: description,
          },
        };
      } catch (error: any) {
        try {
          await CreditsService.refund(userId, 2, 'Refund: Text Recognition Failed');
        } catch (refundErr) {
          console.error('⚠️ Failed to refund credits:', refundErr);
        }
        console.error('❌ Text Recognition Error:', error.message || error);
        return reply.send({
          success: false,
          error: error.message || 'Could not identify movie from description. Please add more details.',
        });
      }
    }
  );
}
