import { FastifyInstance } from 'fastify';
import { prisma } from '../services/prisma.service.js';
import { z } from 'zod';

const addSchema = z.object({
  imdbID: z.string().min(1),
  title: z.string().min(1),
  year: z.string().optional().default(''),
  poster: z.string().optional().default(''),
  imdbRating: z.string().optional().default('N/A'),
  displayType: z.string().optional().default('Movie'),
  imdbUrl: z.string().optional().default(''),
  trailerUrl: z.string().optional().default(''),
});

const updateSchema = z.object({
  watched: z.boolean().optional(),
  rating: z.number().int().min(1).max(10).nullable().optional(),
});

export async function watchlistRoutes(fastify: FastifyInstance) {
  // List current user's watchlist
  fastify.get('/watchlist', { preHandler: [fastify.authenticate] }, async (request, reply) => {
    try {
      const items = await prisma.watchlistItem.findMany({
        where: { userId: (request.user as any).id },
        orderBy: { createdAt: 'desc' },
      });
      return reply.send({ success: true, items });
    } catch (err: any) {
      request.log.error(err);
      return reply.status(500).send({ success: false, error: 'Failed to fetch watchlist' });
    }
  });

  // Add a movie/series to the watchlist
  fastify.post('/watchlist', { preHandler: [fastify.authenticate] }, async (request, reply) => {
    const parsed = addSchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.status(400).send({ success: false, error: 'Invalid watchlist item payload' });
    }

    try {
      const item = await prisma.watchlistItem.upsert({
        where: {
          userId_imdbID: {
            userId: (request.user as any).id,
            imdbID: parsed.data.imdbID,
          },
        },
        update: {},
        create: {
          ...parsed.data,
          userId: (request.user as any).id,
        },
      });
      return reply.send({ success: true, item });
    } catch (err: any) {
      request.log.error(err);
      return reply.status(500).send({ success: false, error: 'Failed to add to watchlist' });
    }
  });

  // Update watched status / personal rating for a watchlist item
  fastify.patch('/watchlist/:imdbID', { preHandler: [fastify.authenticate] }, async (request, reply) => {
    const { imdbID } = request.params as { imdbID: string };
    const parsed = updateSchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.status(400).send({ success: false, error: 'Invalid update payload' });
    }

    try {
      const result = await prisma.watchlistItem.updateMany({
        where: { userId: (request.user as any).id, imdbID },
        data: parsed.data,
      });
      if (result.count === 0) {
        return reply.status(404).send({ success: false, error: 'Watchlist item not found' });
      }
      const item = await prisma.watchlistItem.findFirst({
        where: { userId: (request.user as any).id, imdbID },
      });
      return reply.send({ success: true, item });
    } catch (err: any) {
      request.log.error(err);
      return reply.status(500).send({ success: false, error: 'Failed to update watchlist item' });
    }
  });

  // Remove a movie/series from the watchlist
  fastify.delete('/watchlist/:imdbID', { preHandler: [fastify.authenticate] }, async (request, reply) => {
    const { imdbID } = request.params as { imdbID: string };
    try {
      await prisma.watchlistItem.deleteMany({
        where: { userId: (request.user as any).id, imdbID },
      });
      return reply.send({ success: true });
    } catch (err: any) {
      request.log.error(err);
      return reply.status(500).send({ success: false, error: 'Failed to remove from watchlist' });
    }
  });
}
