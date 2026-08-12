import { FastifyInstance } from 'fastify';
import { OAuth2Client } from 'google-auth-library';
import { env } from '../config/env.js';
import { prisma } from '../services/prisma.service.js';
import { z } from 'zod';

const client = new OAuth2Client(env.GOOGLE_CLIENT_ID);

export async function authRoutes(fastify: FastifyInstance) {
  fastify.post('/auth/google', async (request, reply) => {
    const schema = z.object({ idToken: z.string() });
    const parsed = schema.safeParse(request.body);

    if (!parsed.success) {
      return reply.status(400).send({ success: false, error: 'idToken is required' });
    }

    try {
      const ticket = await client.verifyIdToken({
        idToken: parsed.data.idToken,
        audience: [
          env.GOOGLE_CLIENT_ID,
          '503901379411-jqkj1po9c7rreagl2jg34hu6tegfqbcu.apps.googleusercontent.com'
        ],
      });

      const payload = ticket.getPayload();
      if (!payload || !payload.email || !payload.name) {
        return reply.status(401).send({ success: false, error: 'Invalid Google payload' });
      }

      const { sub: googleId, email, name, picture: avatarUrl } = payload;

      const user = await prisma.user.upsert({
        where: { googleId },
        update: { name, avatarUrl },
        create: { googleId, email, name, avatarUrl },
      });

      const token = fastify.jwt.sign({ id: user.id, email: user.email, name: user.name });

      return reply.send({ success: true, token, user });
    } catch (err: any) {
      request.log.error(err);
      return reply.status(401).send({ success: false, error: 'Auth failed: ' + (err.stack || err.message) });
    }
  });

  // Fetch current user details (including credits)
  fastify.get('/auth/me', { preHandler: [fastify.authenticate] }, async (request, reply) => {
    try {
      const user = await prisma.user.findUnique({
        where: { id: (request.user as any).id },
        select: { id: true, name: true, email: true, avatarUrl: true, credits: true },
      });
      if (!user) {
        return reply.status(404).send({ success: false, error: 'User not found' });
      }
      return reply.send({ success: true, user });
    } catch (err: any) {
      request.log.error(err);
      return reply.status(500).send({ success: false, error: 'Failed to fetch profile' });
    }
  });
}
